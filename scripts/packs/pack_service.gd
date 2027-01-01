class_name PackService
extends RefCounted
## Expansion packs of one save: buying them with what was earned by playing, fetching the file, lasting bonuses and the tales.

var game: Node
var state: PlayerState
var loading := ""				# pack whose file is on its way
var progress := 0.0
var _http: HTTPRequest


func _init(g: Node) -> void:
	game = g
	state = g.state


func owned(id: String) -> bool:
	return state.packs.has(id)


## Owned, and its file is here.
func open(id: String) -> bool:
	return owned(id) and PackFiles.mounted.has(id)


func count() -> int:
	return state.packs.size()


func reached(id: String) -> bool:
	return state.best_wave_ever + 1 >= int(Content.packs[id].wave)


## `which` is "price" (gems) or "price2" (ribbons).
func price(id: String, which: String) -> Dictionary:
	var out := {}
	var p: Dictionary = Content.packs[id][which]
	for c: String in p: out[c] = BigNum.of(float(p[c]))
	return out


func buy(id: String, which: String = "price") -> bool:
	if owned(id) or not Content.packs.has(id) or not reached(id) or not which in ["price", "price2"]: return false
	if not game.economy.spend(price(id, which), "pack"): return false
	state.packs[id] = int(Time.get_unix_time_from_system())
	state.stats["packs"] = count()
	changed()
	game.save_now("pack")
	return true


## Switches the content of every owned pack on, and brings back what a save had put aside while a file was missing.
func changed() -> void:
	Content.use(state.packs.keys())
	state.sort_out()
	game.stats.dirty = true
	game.fighters.forget_offers()
	Events.packs_changed.emit()


# --- the file ------------------------------------------------------------------------------

func can_fetch() -> bool:
	return not source().is_empty()


## Where the files are: their own address, or the folder "packs" of the website.
static func source() -> String:
	var s := str(Content.pack_data.source)
	if s.begins_with("https://") or s.begins_with("http://127.0.0.1:"): return s
	return WebList.site() + "packs" if not WebList.site().is_empty() else ""


## Downloads the file of an owned pack. "" when it began.
func fetch(id: String) -> String:
	if not owned(id): return "Unlock the pack first."
	if not loading.is_empty(): return "Another pack is on its way."
	if not can_fetch(): return "The download opens together with the game's website."
	DirAccess.make_dir_recursive_absolute(PackFiles.own_folder())
	var part := PackFiles.own_folder().path_join(str(Content.packs[id].file) + ".part")
	_http = HTTPRequest.new()
	_http.download_file = part
	_http.body_size_limit = int(Content.pack_data.limit)
	_http.timeout = 600.0
	_http.use_threads = true
	game.add_child(_http)
	_http.request_completed.connect(_fetched.bind(id, part))
	if _http.request(source().path_join(Content.packs[id].file)) != OK:
		_stop()
		return "The download could not begin."
	loading = id
	Events.packs_changed.emit()
	return ""


func _fetched(result: int, code: int, _h: PackedStringArray, _b: PackedByteArray, id: String, part: String) -> void:
	_stop()
	var e := "" if result == HTTPRequest.RESULT_SUCCESS and code == 200 else "The download did not arrive. Please try again later."
	if e.is_empty(): e = PackFiles.check(part, id)
	if e.is_empty():
		var to := PackFiles.own_folder().path_join(Content.packs[id].file)
		if FileAccess.file_exists(to): DirAccess.remove_absolute(to)
		if DirAccess.rename_absolute(part, to) != OK: e = "The file could not be stored."
	if e.is_empty(): e = PackFiles.mount(id)
	if FileAccess.file_exists(part): DirAccess.remove_absolute(part)
	if e.is_empty():
		changed()
		Events.toast.emit("%s is ready" % Content.packs[id].name, "unlock")
	else:
		Events.toast.emit(e, "warn")
		Events.packs_changed.emit()


func _stop() -> void:
	loading = ""
	progress = 0.0
	if _http != null: _http.queue_free()
	_http = null


func cancel() -> void:
	if _http == null: return
	_http.cancel_request()
	var part := _http.download_file
	_stop()
	if FileAccess.file_exists(part): DirAccess.remove_absolute(part)
	Events.packs_changed.emit()


func share() -> float:
	if _http == null: return 0.0
	return clampf(_http.get_downloaded_bytes() / maxf(1.0, float(Content.packs[loading].size)), 0.0, 1.0)


# --- bonuses and tales -----------------------------------------------------------------------

func apply(ms: ModifierSet) -> void:
	for id: String in Content.packs_on:
		var b: Dictionary = PackFiles.mounted[id]
		ms.apply(b.mods, 1.0, 1.0, Content.packs[id].name)
		if chapter(id) > 0: ms.apply(b.tale.bonus, chapter(id), 1.0, b.tale.name)


func tale(id: String) -> Dictionary:
	return PackFiles.mounted.get(id, {}).get("tale", {})


## Chapters won so far.
func chapter(id: String) -> int:
	return clampi(int(state.tales.get(id, 0)), 0, 5)


## `arg` is "deep:2". Empty when that chapter is not open.
func battle(arg: String) -> Dictionary:
	var id := arg.get_slice(":", 0)
	var n := int(arg.get_slice(":", 1))
	if not id in Content.packs_on or n < 0 or n > chapter(id): return {}
	var all: Array = tale(id).chapters
	return all[n] if n < all.size() else {}


func won(arg: String) -> bool:
	var id := arg.get_slice(":", 0)
	if int(arg.get_slice(":", 1)) != chapter(id): return false
	state.tales[id] = chapter(id) + 1
	state.stats["tales"] = state.tales.values().reduce(func(s: int, v: Variant) -> int: return s + int(v), 0)
	game.stats.dirty = true
	return true
