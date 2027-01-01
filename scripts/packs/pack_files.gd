class_name PackFiles
extends RefCounted
## Expansion files. A pack is one file, eternal_<id>.pcz (a ZIP), that is opened only when its size and SHA-256 checksum are exactly those
## written in data/packs/packs.json inside the game. Everything else is left alone and never opened.

static var mounted: Dictionary = {}		# pack id -> bundle of its content, see bundle()
static var _pictures: Dictionary = {}


## Where packs are looked for: beside the game, and in the player's own folder.
static func own_folder() -> String:
	return Settings.path.get_base_dir().path_join("packs")


static func folders() -> PackedStringArray:
	return [OS.get_executable_path().get_base_dir().path_join("packs"), own_folder()]


static func shelf(id: String) -> Dictionary:
	return Content.packs.get(id, {})


## The file of a pack if one is there, whether it is right or not. A file of the right size goes before one from an earlier version.
static func find(id: String, where: PackedStringArray = folders()) -> String:
	var old := ""
	for d: String in where:
		var p := d.path_join(str(shelf(id).get("file", id)))
		if not FileAccess.file_exists(p): continue
		var f := FileAccess.open(p, FileAccess.READ)
		if f != null and f.get_length() == int(shelf(id).get("size", 0)): return p
		if old.is_empty(): old = p
	return old


## "" when the file is exactly the published one.
static func check(path: String, id: String) -> String:
	var s := shelf(id)
	if s.is_empty() or str(s.sha256).length() != 64: return "This game does not know that pack."
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null: return "The file cannot be read."
	var n := f.get_length()
	f.close()
	if n != int(s.size): return "The file is not complete, or belongs to another version of the game."
	if FileAccess.get_sha256(path) != s.sha256: return "The file was changed or damaged. Please download it again."
	return ""


static func mount(id: String) -> String:
	if mounted.has(id): return ""
	var data := "res://packs/%s/pack.json" % id
	# The project folder holds the packs unpacked; an exported game never does.
	if OS.has_feature("template") or not FileAccess.file_exists(data):
		var p := find(id)
		if p.is_empty(): return "The file is not on this computer."
		var e := check(p, id)
		if not e.is_empty(): return e
		if not ProjectSettings.load_resource_pack(ProjectSettings.globalize_path(p), false): return "The file cannot be opened."
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(data))
	if not d is Dictionary or d.get("id", "") != id: return "The file holds no pack."
	mounted[id] = bundle(d)
	return ""


static func mount_all() -> void:
	var ready: PackedStringArray = []
	for id: String in Content.packs:
		if find(id).is_empty() and OS.has_feature("template"): continue
		var e := mount(id)
		if e.is_empty(): ready.append(id)
		else: push_warning("Pack %s: %s" % [id, e])
	if not ready.is_empty() and OS.has_feature("template"): print("Expansions ready: ", ", ".join(ready))


## The parts of a pack in the lists that Content takes.
static func bundle(d: Dictionary) -> Dictionary:
	return {"id": d.id, "mods": d.mods, "tale": d.tale, "themes": [d.theme], "buttons": [d.button], "sceneries": [d.scenery], "tracks": [d.track],
		"factions": [d.faction], "fighters": d.fighters, "synergies": [d.synergy], "relics": [d.relic], "plans": [d.plan]}


## True when one of these packs brings this thing. Used while a save is read, before its packs are switched on.
static func brings(kind: String, id: String, owned: Dictionary) -> bool:
	for p: String in owned:
		if mounted.has(p) and mounted[p].has(kind) and mounted[p][kind].any(func(x: Dictionary) -> bool: return x.id == id): return true
	return false


## Copies a file the player chose into their own folder. Returns [pack id, message]; the id is "" when it was refused.
static func take(path: String) -> Array:
	var name := path.get_file()
	for id: String in Content.packs:
		if str(shelf(id).file).to_lower() != name.to_lower() and FileAccess.get_sha256(path) != shelf(id).sha256: continue
		var e := check(path, id)
		if not e.is_empty(): return ["", e]
		if mounted.has(id): return [id, "%s is already here." % shelf(id).name]
		DirAccess.make_dir_recursive_absolute(own_folder())
		var to := own_folder().path_join(shelf(id).file)
		if ProjectSettings.globalize_path(path) != ProjectSettings.globalize_path(to) and DirAccess.copy_absolute(path, to) != OK: return ["", "The file could not be copied."]
		e = mount(id)
		return [id if e.is_empty() else "", e if not e.is_empty() else "%s is ready." % shelf(id).name]
	return ["", "This is no pack of this game."]


## Pictures and sounds inside a pack are plain files.
static func picture(path: String) -> Texture2D:
	if not _pictures.has(path):
		var img := Image.new()
		var ok := FileAccess.file_exists(path) and img.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) == OK
		if ok: img.generate_mipmaps()
		_pictures[path] = ImageTexture.create_from_image(img) if ok else null
	return _pictures[path]


static func sound(path: String) -> AudioStream:
	return AudioStreamOggVorbis.load_from_buffer(FileAccess.get_file_as_bytes(path)) if FileAccess.file_exists(path) else null
