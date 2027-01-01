class_name WebList
extends RefCounted
## The list of mods on the game's website, fetched only when the player asks for it. A listed file is taken only with the listed size and checksum.

signal changed

var host: Node
var mods: Array = []
var message := ""
var busy := ""			# "list", or the id of the mod on its way
var _http: HTTPRequest


func _init(h: Node) -> void:
	host = h


## Address of the website with a "/" at the end, or "" while there is none.
static func site() -> String:
	var s := str(Content.links.get("website", ""))
	for a in OS.get_cmdline_user_args():		# a copy of the website on this very computer, for tests
		if a.begins_with("--website=http://127.0.0.1:"): s = a.trim_prefix("--website=")
	if s.is_empty() or not (s.begins_with("https://") or s.begins_with("http://127.0.0.1:")): return ""
	return s if s.ends_with("/") else s + "/"


func _ask(address: String, limit: int, file: String, done: Callable) -> bool:
	_http = HTTPRequest.new()
	_http.body_size_limit = limit
	_http.timeout = 300.0
	_http.use_threads = true
	if not file.is_empty(): _http.download_file = file
	host.add_child(_http)
	_http.request_completed.connect(func(r: int, code: int, _h: PackedStringArray, b: PackedByteArray) -> void:
		_http.queue_free()
		_http = null
		busy = ""
		done.call(r == HTTPRequest.RESULT_SUCCESS and code == 200, b)
		changed.emit())
	if _http.request(address) == OK: return true
	_http.queue_free()
	_http = null
	busy = ""
	message = "The website cannot be reached."
	return false


func load_list() -> void:
	if site().is_empty() or not busy.is_empty(): return
	busy = "list"
	message = ""
	_ask(site() + "mods/index.json", 1000000, "", func(ok: bool, b: PackedByteArray) -> void:
		var d: Variant = JSON.parse_string(b.get_string_from_utf8()) if ok else null
		mods = []
		if not d is Dictionary or not d.get("mods") is Array:
			message = "The website cannot be reached."
			return
		for m: Variant in d.mods:
			if m is Dictionary and m.get("id") is String and m.get("file") is String and (m.file as String).is_valid_filename() and str(m.get("sha256", "")).length() == 64 and ModFiles._num(m.get("size"), 0.0) > 0.0: mods.append(m)
		if mods.is_empty(): message = "Mods are coming. There are none on the website yet.")
	changed.emit()


func fetch(m: Dictionary) -> void:
	if site().is_empty() or not busy.is_empty(): return
	busy = m.id
	message = ""
	DirAccess.make_dir_recursive_absolute(ModFiles.folder())
	var part := ModFiles.folder().path_join("download.part")
	_ask(site() + "mods/" + (m.file as String).uri_encode(), ModFiles.MAX_FILE, part, func(ok: bool, _b: PackedByteArray) -> void:
		if not ok: message = "The download did not arrive. Please try again later."
		elif FileAccess.get_sha256(part) != m.sha256: message = "The file is not the one on the list, so it was thrown away."
		else:
			var r := ModFiles.take(part)
			message = r[1]
		if FileAccess.file_exists(part): DirAccess.remove_absolute(part))
	changed.emit()
