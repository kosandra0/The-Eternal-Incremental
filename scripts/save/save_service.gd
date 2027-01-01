class_name SaveService
extends RefCounted
## Local saves. File = one JSON header line + gzip payload. Writes go to a temporary file that is read back and
## verified before it replaces the current save; rotating backups are kept and a damaged save is never overwritten.

const MAGIC := "TEI-SAVE"
const MAX_PAYLOAD := 16 * 1024 * 1024

var root := "user://saves"
var last_message := ""
var last_saved := 0
var recovered_from := ""


const AUTO := "timed"
const AUTO_BACKUP_EVERY := 1800

var _last_auto := -1


## `folder` is a slot of its own in another place, as practice games use it.
func _init(profile: String = "", folder: String = "") -> void:
	if not folder.is_empty():
		root = folder
	elif not profile.is_empty():
		root = "user://test_profiles/%s/saves" % profile.validate_filename()
	DirAccess.make_dir_recursive_absolute(root)


func main_path() -> String:
	return root + "/commander.sav"


# --- encoding ---------------------------------------------------------------------

static func encode(state: PlayerState, reason: String) -> PackedByteArray:
	var payload := JSON.stringify(state.to_dict(), "", false, true).to_utf8_buffer()
	var header := {"magic": MAGIC, "schema": PlayerState.SCHEMA, "build": BuildInfo.BUILD_ID, "version": BuildInfo.VERSION,
		"balance": int(Content.balance.balance_version), "created": int(Time.get_unix_time_from_system()), "reason": reason,
		"size": payload.size(), "sha256": _sha(payload), "wave": state.wave, "best": state.best_wave_ever, "rebirths": state.rebirths_total,
		"playtime": int(state.playtime)}
	var out := (JSON.stringify(header) + "\n").to_utf8_buffer()
	out.append_array(payload.compress(FileAccess.COMPRESSION_GZIP))
	return out


static func _sha(b: PackedByteArray) -> String:
	var c := HashingContext.new()
	c.start(HashingContext.HASH_SHA256)
	c.update(b)
	return c.finish().hex_encode()


static func read_header(bytes: PackedByteArray) -> Dictionary:
	var nl := bytes.find(10)
	if nl <= 0 or nl > 4096:
		return {}
	var h: Variant = JSON.parse_string(bytes.slice(0, nl).get_string_from_utf8())
	return h if h is Dictionary and h.get("magic", "") == MAGIC else {}


## Returns {"state": PlayerState, "header": Dictionary} or {"error": String}.
static func decode(bytes: PackedByteArray) -> Dictionary:
	var h := read_header(bytes)
	if h.is_empty():
		return {"error": "This is not a save file from The Eternal-Incremental."}
	for k: String in ["schema", "size"]:
		if not h.get(k) is float or h[k] < 1.0:
			return {"error": "The save is damaged (unreadable header)."}
	if int(h.schema) > PlayerState.SCHEMA:
		return {"error": "This save was made by a newer version of the game."}
	var size := int(h.get("size", 0))
	if size <= 0 or size > MAX_PAYLOAD:
		return {"error": "The save has an invalid size."}
	var payload := bytes.slice(bytes.find(10) + 1).decompress(size, FileAccess.COMPRESSION_GZIP)
	if payload.size() != size or _sha(payload) != h.get("sha256", ""):
		return {"error": "The save is damaged (checksum mismatch)."}
	var d: Variant = JSON.parse_string(payload.get_string_from_utf8())
	if not d is Dictionary:
		return {"error": "The save could not be read."}
	var migrated := SaveMigration.migrate(d, int(h.schema))
	var s := PlayerState.from_dict(migrated)
	return {"state": s, "header": h} if s != null else {"error": "The save is missing required data."}


# --- files --------------------------------------------------------------------------

func write(state: PlayerState, reason: String = "autosave", backup: bool = false) -> bool:
	var bytes := encode(state, reason)
	var tmp := main_path() + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return _fail("Could not open the save folder (error %d)." % FileAccess.get_open_error())
	f.store_buffer(bytes)
	f.flush()
	var err := f.get_error()
	f.close()
	if err != OK:
		return _fail("Could not write the save (error %d)." % err)
	if FileAccess.get_file_as_bytes(tmp) != bytes:
		return _fail("The save could not be verified after writing.")
	if FileAccess.file_exists(main_path()):
		# Keep the previous file until the new one is in place, so an interruption always leaves a valid save.
		var prev := main_path() + ".prev"
		if FileAccess.file_exists(prev):
			DirAccess.remove_absolute(prev)
		DirAccess.rename_absolute(main_path(), prev)
	if DirAccess.rename_absolute(tmp, main_path()) != OK:
		return _fail("Could not replace the save file.")
	last_saved = int(Time.get_unix_time_from_system())
	last_message = reason
	if backup:
		_rotate(reason)
	elif Settings.get_value("save.auto_backup") and last_saved - _newest_auto() > AUTO_BACKUP_EVERY:
		_rotate(AUTO)
	Events.save_written.emit(true, reason)
	return true


func _fail(text: String) -> bool:
	last_message = text
	push_error("Save failed: " + text)
	Events.save_written.emit(false, text)
	return false


## Copies the save that was just written. Timed copies and copies of important moments are limited separately,
## so half-hourly backups never push out the one made before a Rebirth.
func _rotate(reason: String) -> bool:
	var name := "backup_%d_%s.sav" % [int(Time.get_unix_time_from_system() * 10.0), reason.replace(" ", "-").validate_filename()]
	if DirAccess.copy_absolute(main_path(), root + "/" + name) != OK:
		return false
	var timed := reason == AUTO
	if timed:
		_last_auto = int(Time.get_unix_time_from_system())
	var list := backups().filter(func(b: Dictionary) -> bool: return (b.name as String).ends_with("_%s.sav" % AUTO) == timed)
	var keep := clampi(int(Settings.get_value("save.backup_count")), 1, 20)
	while list.size() > keep:
		DirAccess.remove_absolute(list.pop_back().path)
	return true


func _newest_auto() -> int:
	if _last_auto < 0:
		_last_auto = 0
		for b in backups():
			if (b.name as String).ends_with("_%s.sav" % AUTO):
				_last_auto = maxi(_last_auto, int(b.header.get("created", 0)))
	return _last_auto


## Newest first: [{path, header}]
func backups() -> Array:
	var out := []
	for f in DirAccess.get_files_at(root):
		if f.begins_with("backup_") and f.ends_with(".sav"):
			var h := read_header(FileAccess.get_file_as_bytes(root + "/" + f))
			out.append({"path": root + "/" + f, "name": f, "header": h})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.name > b.name)
	return out


func backup_now(state: PlayerState) -> bool:
	return write(state, "manual", true)


## Loads the best valid save. A damaged main file is set aside, never overwritten.
func load_best() -> PlayerState:
	recovered_from = ""
	var tried_main := false
	var candidates := [main_path(), main_path() + ".prev", main_path() + ".tmp"]
	for b: Dictionary in backups():
		candidates.append(b.path)
	for path: String in candidates:
		if not FileAccess.file_exists(path):
			continue
		var r := decode(FileAccess.get_file_as_bytes(path))
		if r.has("state"):
			if path != main_path():
				recovered_from = path.get_file()
			last_saved = int(r.header.created)
			if int(r.header.schema) < PlayerState.SCHEMA:
				_keep_original(path, int(r.header.schema))
			return r.state
		push_warning("%s: %s" % [path.get_file(), r.error])
		if path == main_path() and not tried_main:
			tried_main = true
			DirAccess.copy_absolute(path, root + "/damaged_%d.sav" % int(Time.get_unix_time_from_system()))
	return null


## Before a save of an older format is used, an exact copy is kept. It is never rotated away.
func _keep_original(path: String, schema: int) -> void:
	var bytes := FileAccess.get_file_as_bytes(path)
	var copy := "%s/before_update_%d_%s.sav" % [root, schema, _sha(bytes).left(8)]
	if FileAccess.file_exists(copy):
		return
	if DirAccess.copy_absolute(path, copy) != OK or FileAccess.get_file_as_bytes(copy) != bytes:
		push_error("The copy of the old save could not be verified: " + copy)


func exists() -> bool:
	return FileAccess.file_exists(main_path()) or FileAccess.file_exists(main_path() + ".prev") or backups().size() > 0


func export_to(state: PlayerState, path: String) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(encode(state, "export"))
	f.close()
	return decode(FileAccess.get_file_as_bytes(path)).has("state")


func import_from(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {"error": "The file could not be opened."}
	if f.get_length() > MAX_PAYLOAD:
		return {"error": "The file is too large to be a save."}
	return decode(f.get_buffer(f.get_length()))
