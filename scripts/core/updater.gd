class_name Updater
extends Node
## Looks for a newer version on the game's website and, when the player wants it, puts it in place of this one.
## The website is only read: one small list (updates.json), and the ZIP of a version. Nothing about the player is sent.
## The ZIP must have the listed size and SHA-256 checksum, and so must the program inside. The running program is renamed
## to "<name>.old" and stays until the new one has started; saves and settings lie elsewhere and are not touched.

signal changed
signal found			# a version that the player has not been told about since the start of the program

enum { IDLE, LOOKING, LOADING, PLACING, READY }

const EVERY := 4.0 * 3600.0
const MAX_ZIP := 600 * 1024 * 1024
const MAX_EXE := 1024 * 1024 * 1024

var stage := IDLE
var message := ""
var news: Dictionary = {}		# the newer version, see read_list()
var program := ""				# the file that is replaced; tests point it somewhere else
var _told := ""
var _http: HTTPRequest
var _wait := EVERY
var _thread: Thread
var _part := 0
var _have := 0				# bytes of the parts that are complete


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_feature("template"): program = OS.get_executable_path()
	tidy()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = EVERY
		look(true)


## Called once by the first scene.
func start() -> void:
	look(true)


func _exit_tree() -> void:
	if _thread != null and _thread.is_started(): _thread.wait_to_finish()


## "1.10.0" is newer than "1.9.9".
static func newer(a: String, than: String) -> bool:
	var x := a.split(".")
	var y := than.split(".")
	for i in 3:
		var d := int(x[i]) - int(y[i])
		if d != 0: return d > 0
	return false


static func _version(v: Variant) -> bool:
	if not v is String: return false
	var p := (v as String).split(".")
	return p.size() == 3 and Array(p).all(func(x: String) -> bool: return x.is_valid_int() and x.length() <= 4 and not x.begins_with("-") and not x.begins_with("+"))


static func _sum(v: Variant) -> bool:
	return v is String and v.length() == 64 and (v as String).is_valid_hex_number()


## The latest version out of updates.json, or {} when the list cannot be trusted or used.
static func read_list(text: String) -> Dictionary:
	var j := JSON.new()
	if j.parse(text) != OK or not j.data is Dictionary or not j.data.get("latest") is Dictionary: return {}
	var l: Dictionary = j.data.latest
	var w: Variant = l.get("windows")
	if not _version(l.get("version")) or not w is Dictionary: return {}
	if not _sum(w.get("sha256")) or not _sum(w.get("exe_sha256")): return {}
	for k: String in ["size", "exe_size"]:
		if not (w.get(k) is float or w.get(k) is int) or float(w[k]) < 1.0: return {}
	if float(w.size) > MAX_ZIP or float(w.exe_size) > MAX_EXE: return {}
	# The ZIP comes in one piece or, where a host limits the size of a file, in several that are joined again.
	var raw: Variant = w.get("parts", [{"url": w.get("url"), "size": w.size}])
	if not raw is Array or raw.is_empty() or raw.size() > 20: return {}
	var parts: Array = []
	var sum := 0
	for x: Variant in raw:
		if not x is Dictionary or not x.get("url") is String or not (x.get("size") is float or x.get("size") is int) or float(x.size) < 1.0 or float(x.size) > MAX_ZIP: return {}
		var url: String = x.url
		if url.contains(".."): return {}
		if not (url.begins_with("https://") or url.begins_with("http://127.0.0.1:")):
			if url.contains(":") or url.begins_with("/"): return {}
			url = WebList.site() + url
		parts.append({"url": url, "size": int(x.size)})
		sum += int(x.size)
	if sum != int(w.size): return {}
	var items: Array = l.items if l.get("items") is Array else []
	return {"version": l.version, "date": str(l.get("date", "")).left(20), "summary": str(l.get("summary", "")).left(300),
		"items": items.filter(func(x: Variant) -> bool: return x is String).slice(0, 8).map(func(x: String) -> String: return x.left(300)),
		"parts": parts, "size": int(w.size), "sha256": (w.sha256 as String).to_lower(), "exe_size": int(w.exe_size), "exe_sha256": (w.exe_sha256 as String).to_lower()}


## `quiet`: asked by the game itself, which then says nothing when there is no news.
func look(quiet: bool = false) -> void:
	if quiet and not Settings.get_value("updates.check") or stage != IDLE: return
	if WebList.site().is_empty():
		if not quiet: _say("Updates will come from the game's website, which is not online yet.")
		return
	_say("Looking for a new version…" if not quiet else "", LOOKING)
	if not _ask(WebList.site() + "updates.json", "", 200000, _listed.bind(quiet)) : _say("" if quiet else "The website cannot be reached.", IDLE)


func _listed(ok: bool, body: PackedByteArray, quiet: bool) -> void:
	var l := read_list(body.get_string_from_utf8()) if ok else {}
	if l.is_empty():
		_say("" if quiet else ("The website cannot be reached. Please try again later." if not ok else "The list of versions cannot be read."), IDLE)
		return
	if not newer(l.version, BuildInfo.VERSION):
		news = {}
		_say("" if quiet else "You have the newest version.", IDLE)
		return
	news = l
	_say("Version %s is here." % l.version, IDLE)
	if Settings.get_value("updates.auto") and can_place().is_empty(): fetch()
	elif not quiet or _told != l.version:
		_told = l.version
		found.emit()


## Why this copy of the game cannot replace itself, or "".
func can_place() -> String:
	if program.is_empty(): return "Only the finished game can update itself."
	var t := program.get_base_dir().path_join("update.test")
	var f := FileAccess.open(t, FileAccess.WRITE)
	if f == null: return "The game may not write into its own folder. Please download the new version from the website."
	f.close()
	DirAccess.remove_absolute(t)
	var d := DirAccess.open(program.get_base_dir())
	if d != null and not news.is_empty() and d.get_space_left() < int(news.size) * 2 + int(news.exe_size) + 50000000: return "There is not enough free space for the new version."
	return ""


func _zip() -> String:
	return program.get_base_dir().path_join("update.zip.part")


func fetch() -> void:
	if news.is_empty() or stage != IDLE: return
	var e := can_place()
	if not e.is_empty():
		_say(e)
		return
	_have = 0
	_part = 0
	_say("Loading version %s…" % news.version, LOADING)
	_next()


func _piece(i: int) -> String:
	return "%s%d" % [_zip(), i]


func _next() -> void:
	var p: Dictionary = news.parts[_part]
	if not _ask(p.url, _piece(_part), int(p.size) + 1, _loaded):
		_clean()
		_say("The website cannot be reached.", IDLE)


func share() -> float:
	return clampf((_have + (_http.get_downloaded_bytes() if _http != null else 0)) / float(news.size), 0.0, 1.0) if stage == LOADING else (1.0 if stage > LOADING else 0.0)


func _clean() -> void:
	_drop(_zip())
	for i in 20: _drop(_piece(i))


func cancel() -> void:
	if stage != LOADING or _http == null: return
	_http.cancel_request()
	_http.queue_free()
	_http = null
	_clean()
	_say("The download was stopped.", IDLE)


func _loaded(ok: bool, _b: PackedByteArray) -> void:
	if not ok:
		_clean()
		_say("The download did not arrive. Please try again later.", IDLE)
		return
	_have += int(news.parts[_part].size)
	_part += 1
	if _part < news.parts.size():
		_next()
		return
	_say("Checking and putting it in place…", PLACING)
	_thread = Thread.new()
	_thread.start(func() -> void:
		var e := join(range(_part).map(_piece), _zip())
		if e.is_empty(): e = place(_zip(), news, program)
		_placed.call_deferred(e))


func _placed(e: String) -> void:
	_thread.wait_to_finish()
	_thread = null
	_clean()
	if e.is_empty():
		_say("Version %s is in place. It starts with the next start of the game." % news.version, READY)
		found.emit()
	else: _say(e, IDLE)


static func join(pieces: Array, zip: String) -> String:
	var out := FileAccess.open(zip, FileAccess.WRITE)
	if out == null: return "The new version could not be written."
	for p: String in pieces:
		var f := FileAccess.open(p, FileAccess.READ)
		if f == null: return "The download did not arrive. Please try again later."
		while f.get_position() < f.get_length(): out.store_buffer(f.get_buffer(8388608))
		f.close()
		_drop(p)
	out.close()
	return ""


## Checks the ZIP and swaps the program. Every step before the swap leaves the old program as it was. "" when it worked.
static func place(zip: String, l: Dictionary, target: String) -> String:
	var wrong := "The file is not the one on the list, so it was thrown away."
	var f := FileAccess.open(zip, FileAccess.READ)
	if f == null or f.get_length() != int(l.size): return wrong
	f.close()
	if FileAccess.get_sha256(zip) != l.sha256: return wrong
	var z := ZIPReader.new()
	if z.open(zip) != OK: return wrong
	var inside := ""
	for n in z.get_files():
		if n.get_file() == "TheEternalIncremental.exe": inside = n
	var fresh := target + ".new"
	var bytes := z.read_file(inside) if not inside.is_empty() else PackedByteArray()
	z.close()
	if bytes.size() != int(l.exe_size): return wrong
	f = FileAccess.open(fresh, FileAccess.WRITE)
	if f == null: return "The new version could not be written."
	f.store_buffer(bytes)
	f.close()
	bytes.clear()
	if FileAccess.get_sha256(fresh) != l.exe_sha256:
		_drop(fresh)
		return "The new version could not be written completely."
	var old := target + ".old"
	_drop(old)
	if DirAccess.rename_absolute(target, old) != OK:
		_drop(fresh)
		return "The program file could not be replaced."
	if DirAccess.rename_absolute(fresh, target) != OK:
		DirAccess.rename_absolute(old, target)
		_drop(fresh)
		return "The program file could not be replaced."
	return ""


static func _drop(path: String) -> void:
	if FileAccess.file_exists(path): DirAccess.remove_absolute(path)


## After a start: this program works, so the one before it and half-finished files can go.
func tidy() -> void:
	if program.is_empty(): return
	for e: String in [program + ".old", program + ".new"]: _drop(e)
	_clean()


func restart() -> void:
	if stage != READY: return
	if Game.running: Game.save_now("update")
	Settings.save_file()
	OS.set_restart_on_exit(true, OS.get_cmdline_args() if OS.get_cmdline_user_args().is_empty() else OS.get_cmdline_args() + PackedStringArray(["--"]) + OS.get_cmdline_user_args())
	get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)


func _say(text: String, to: int = -1) -> void:
	message = text
	if to >= 0: stage = to
	changed.emit()


func _ask(address: String, file: String, limit: int, done: Callable) -> bool:
	_http = HTTPRequest.new()
	_http.body_size_limit = limit
	_http.accept_gzip = file.is_empty()		# a ZIP that is compressed once more can grow beyond its listed size
	_http.timeout = 0.0 if not file.is_empty() else 20.0
	_http.use_threads = true
	if not file.is_empty(): _http.download_file = file
	add_child(_http)
	_http.request_completed.connect(func(r: int, code: int, _h: PackedStringArray, b: PackedByteArray) -> void:
		_http.queue_free()
		_http = null
		done.call(r == HTTPRequest.RESULT_SUCCESS and code == 200, b))
	if _http.request(address) == OK: return true
	_http.queue_free()
	_http = null
	return false


# --- what the player sees --------------------------------------------------------------------

## The sheet with the news, over the title page or the battle. The battle goes on behind it.
func show_news(parent: Node) -> void:
	if news.is_empty() or parent == null or parent.get_children().any(func(c: Node) -> bool: return c is Dialog): return
	var d := Dialog.open(parent, "Version %s is in place" % news.version if stage == READY else "Version %s is here" % news.version, 660)
	d.content.add_child(UI.label("You play %s%s" % [BuildInfo.VERSION, ". The new version is from %s." % news.date if not str(news.date).is_empty() else ""], 18, UI.soft()))
	d.content.add_child(UI.para(news.summary, 21))
	for x: String in news.items: d.content.add_child(UI.para("•  " + x, 19))
	if stage == READY:
		d.content.add_child(UI.para("It starts with the next start of the game. Your save stays as it is.", 19, UI.GREEN))
		d.add_button("Later")
		d.add_button("Start it now", restart, "Green")
		return
	var why := can_place()
	d.content.add_child(UI.para("%d MB. Your save and your settings stay as they are." % ceili(int(news.size) / 1000000.0) if why.is_empty() else why, 19, UI.soft()))
	d.add_button("Later")
	d.add_button("Open the website", func() -> void: OS.shell_open(WebList.site() + "download.html"))
	if why.is_empty(): d.add_button("Update now", func() -> void:
		fetch()
		Events.toast.emit(message + (" You can go on playing." if stage == LOADING else ""), "info"), "Green")
