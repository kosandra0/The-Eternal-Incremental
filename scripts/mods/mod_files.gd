class_name ModFiles
extends RefCounted
## Mods made by players: a ZIP (.zip or .teimod) with a mod.json and data. A mod can never bring a program: only JSON, PNG and OGG are read,
## every value is checked against the game's own, and nothing outside the lists below can be changed. The files are read, never mounted.
## Format: docs/ARCHITECTURE.md, "Mods".

const FORMAT := 1
const MAX_FILE := 50000000			# of the ZIP
const MAX_OPEN := 120000000			# of everything inside
const MAX_FILES := 400
const MAX_PATCHES := 4000
const MAX_PICTURE := 1024
## Lists whose entries can be changed.
const TABLES := ["fighters", "enemies", "bosses", "structures", "hq", "relics", "plans", "research", "themes", "skies", "festivals"]
## Words that can be changed. Everything else that can be changed is a number.
const WORDS := ["name", "text", "lore", "evolution", "rule_text", "lesson", "counter", "purpose"]
const FIXED := ["id", "wave", "unlock", "max", "look", "pack", "version"]		# never changed: progress and saves depend on them

static var known: Dictionary = {}		# mod id -> what scan() found: {id, name, version, author, text, path, error, patches, themes, buttons, tracks, pictures, rules}
static var active: Array[String] = []	# mods that are applied now, in order
static var pictures: Dictionary = {}	# picture id -> texture
static var music: Dictionary = {}		# track id -> stream
static var _undo: Array = []			# [dictionary, key, value before]
static var _new: Array = []				# [dictionary, key]


static func folder() -> String:
	return Settings.path.get_base_dir().path_join("mods")


# --- finding -------------------------------------------------------------------------------

static func scan() -> void:
	known.clear()
	if not DirAccess.dir_exists_absolute(folder()): return
	for f in DirAccess.get_files_at(folder()):
		if not f.get_extension().to_lower() in ["zip", "teimod"]: continue
		var m := read(folder().path_join(f))
		if known.has(m.id): m.id = m.id + "_" + str(hash(f)).left(6)
		known[m.id] = m


## Reads and checks a mod without changing anything. `error` is empty when it can be used.
static func read(path: String) -> Dictionary:
	var m := {"id": _clean(path.get_file().get_basename()), "name": path.get_file(), "version": "", "author": "", "text": "", "path": path, "error": "", "patches": [], "themes": [], "buttons": [],
		"tracks": [], "pictures": {}, "rules": false}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_length() > MAX_FILE:
		m.error = "The file cannot be read." if f == null else "The file is larger than 50 MB."
		return m
	var open_size := unpacked(f)
	f.close()
	if open_size < 0 or open_size > MAX_OPEN:
		m.error = "This is not a ZIP file." if open_size < 0 else "The mod is too large when it is opened."
		return m
	var z := ZIPReader.new()
	if z.open(path) != OK:
		m.error = "This is not a ZIP file."
		return m
	m.error = _read(z, m)
	z.close()
	return m


## Size of everything inside a ZIP as its table of contents gives it, or -1. Read before anything is unpacked: a small file can hold a huge one.
static func unpacked(f: FileAccess) -> int:
	var n := f.get_length()
	var from := maxi(0, n - 66000)
	f.seek(from)
	var tail := f.get_buffer(n - from)
	var at := -1
	for i in range(tail.size() - 22, -1, -1):
		if tail[i] == 0x50 and tail[i + 1] == 0x4b and tail[i + 2] == 5 and tail[i + 3] == 6:
			at = i
			break
	if at < 0: return -1
	var many := tail.decode_u16(at + 10)
	var pos := tail.decode_u32(at + 16)
	var sum := 0
	for i in many:
		if pos + 46 > n: return -1
		f.seek(pos)
		var h := f.get_buffer(46)
		if h.size() < 46 or h.decode_u32(0) != 0x02014b50: return -1
		sum += h.decode_u32(24)
		pos += 46 + h.decode_u16(28) + h.decode_u16(30) + h.decode_u16(32)
	return sum


static func _read(z: ZIPReader, m: Dictionary) -> String:
	var files := z.get_files()
	if files.size() > MAX_FILES: return "The mod has more than %d files." % MAX_FILES
	if not "mod.json" in files: return "There is no mod.json inside."
	var total := 0
	var parts := {}
	for n in files:
		if n.ends_with("/"): continue
		if ".." in n or n.begins_with("/") or ":" in n or "\\" in n: return "A file name inside is not allowed: %s" % n.left(60)
		if not n.get_extension().to_lower() in ["json", "png", "ogg", "txt", "md"]: return "Mods hold only data, pictures and sound. This one has %s." % n.left(60)
		if n.get_extension().to_lower() in ["txt", "md"]: continue
		var b := z.read_file(n)
		total += b.size()
		if total > MAX_OPEN: return "The mod is too large when it is opened."
		parts[n] = b
	var head: Variant = JSON.parse_string((parts["mod.json"] as PackedByteArray).get_string_from_utf8())
	if not head is Dictionary: return "mod.json cannot be read."
	if not head.get("id") is String or _clean(head.id) != head.id or (head.id as String).is_empty(): return "mod.json needs an id of small letters, digits and _ (up to 24)."
	m.id = head.id
	for k: String in ["name", "version", "author", "text"]:
		if head.has(k): m[k] = str(head[k]).left(300 if k == "text" else 60)
	if int(_num(head.get("format", 1), 1.0)) > FORMAT: return "The mod was made for a later version of the game."
	for n: String in parts:
		if n == "mod.json": continue
		var e := ""
		var kind := n.get_slice("/", 0)
		if n.ends_with(".json"):
			var d: Variant = JSON.parse_string((parts[n] as PackedByteArray).get_string_from_utf8())
			if d == null: return "%s cannot be read." % n
			match kind:
				"changes": e = _changes(d, m)
				"themes": e = _theme(d, m, n)
				"buttons": e = _button(d, m, n)
				_: e = "%s is in a folder the game does not know." % n
		elif n.ends_with(".png") and kind == "pictures": e = _picture(parts[n], m, n)
		elif n.ends_with(".ogg") and kind == "music": e = _track(parts[n], m, n)
		else: e = "%s is in a folder the game does not know." % n
		if not e.is_empty(): return e
	return ""


static func _clean(s: String) -> String:
	var out := ""
	for c in s.to_lower().left(24): out += c if c in "abcdefghijklmnopqrstuvwxyz0123456789_" else "_"
	return out


static func _num(v: Variant, or_else: float) -> float:
	return float(v) if (v is float or v is int) and is_finite(float(v)) else or_else


## changes/*.json: {"fighters": {"FTR-001": {"name": "...", "hp": 3.2, "attack.coef": 0.5}}, ...}
static func _changes(d: Variant, m: Dictionary) -> String:
	if not d is Dictionary: return "A change file must be a list of tables."
	for t: String in d:
		if not t in TABLES: return "“%s” cannot be changed by mods." % t.left(40)
		if not d[t] is Dictionary: return "“%s” must hold entries." % t
		for id: String in d[t]:
			var of: Dictionary = Content.get(t)
			if not of.has(id) or of[id].has("pack"): return "%s has no entry %s." % [t, id.left(40)]
			if not d[t][id] is Dictionary: return "%s must hold values." % id
			for key: String in d[t][id]:
				var at := _at(of[id], key)
				var old: Variant = at[0].get(at[1]) if at.size() == 2 else null
				var v: Variant = d[t][id][key]
				if at.is_empty() or old == null or key.get_slice(".", 0) in FIXED: return "%s of %s cannot be changed." % [key.left(40), id]
				if old is String:
					if not key in WORDS or not v is String: return "%s of %s cannot be changed." % [key.left(40), id]
					v = (v as String).left(400)
				elif old is float or old is int:
					if not (v is float or v is int) or not is_finite(float(v)): return "%s of %s must be a number." % [key.left(40), id]
					v = limit(float(old), float(v))
					m.rules = true
				else: return "%s of %s cannot be changed." % [key.left(40), id]
				m.patches.append([t, id, key, v])
				if m.patches.size() > MAX_PATCHES: return "The mod changes more than %d values." % MAX_PATCHES
	return ""


## A number may become a twentieth or twenty times of what it was, and keeps its sign, so no mod can stop the game with a zero or an endless one.
static func limit(old: float, v: float) -> float:
	if is_zero_approx(old): return clampf(v, -1.0, 1.0)
	return clampf(v, minf(old * 0.05, old * 20.0), maxf(old * 0.05, old * 20.0))


## [dictionary, key] for "attack.coef", or [] when there is no such place.
static func _at(d: Dictionary, key: String) -> Array:
	var parts := key.split(".")
	for i in parts.size() - 1:
		if not d.get(parts[i]) is Dictionary: return []
		d = d[parts[i]]
	return [d, parts[-1]] if d.has(parts[-1]) else []


static func _theme(d: Variant, m: Dictionary, n: String) -> String:
	var like: Dictionary = Content.themes.hearth
	if not d is Dictionary or not d.get("colours") is Dictionary: return "%s needs colours." % n
	var k := {}
	for c: String in like.colours:
		if not d.colours.get(c) is String or not Color.html_is_valid(d.colours[c]): return "%s: the colour “%s” is missing or wrong." % [n, c]
		k[c] = d.colours[c]
	for bg: String in ["card", "paper"]:
		if contrast(Color(k.ink), Color(k[bg])) < 4.5: return "%s: the text could not be read on “%s”." % [n, bg]
	m.themes.append({"id": "mod_%s_%s" % [m.id, _clean(n.get_file().get_basename())], "name": str(d.get("name", m.name)).left(40), "text": str(d.get("text", "From the mod %s." % m.name)).left(160),
		"dark": d.get("dark", false) == true, "unlock": {}, "colours": k, "mod": m.id})
	return ""


static func contrast(a: Color, b: Color) -> float:
	var l := func(c: Color) -> float:
		var q := c.srgb_to_linear()
		return 0.2126 * q.r + 0.7152 * q.g + 0.0722 * q.b + 0.05
	var x: float = l.call(a)
	var y: float = l.call(b)
	return maxf(x, y) / minf(x, y)


static func _button(d: Variant, m: Dictionary, n: String) -> String:
	if not d is Dictionary or not d.get("radius") is Array or d.radius.size() != 4: return "%s needs a radius with four corners." % n
	var b := {"id": "mod_%s_%s" % [m.id, _clean(n.get_file().get_basename())], "name": str(d.get("name", m.name)).left(40), "text": str(d.get("text", "")).left(160), "unlock": {}, "mod": m.id,
		"radius": d.radius.map(func(v: Variant) -> int: return clampi(int(_num(v, 8.0)), 0, 24)), "border": clampi(int(_num(d.get("border"), 2.0)), 0, 5), "bottom": clampi(int(_num(d.get("bottom"), 3.0)), 0, 8)}
	if d.has("detail"): b["detail"] = clampi(int(_num(d.detail, 5.0)), 1, 8)
	if d.has("skew"): b["skew"] = clampf(_num(d.skew, 0.0), -0.3, 0.3)
	if d.has("drop"): b["drop"] = clampi(int(_num(d.drop, 3.0)), 0, 8)
	if d.has("glow"): b["glow"] = clampi(int(_num(d.glow, 4.0)), 0, 10)
	m.buttons.append(b)
	return ""


## pictures/icons/coins.png or pictures/portraits/FTR-001_0.png replaces that picture of the game.
static func _picture(b: PackedByteArray, m: Dictionary, n: String) -> String:
	var id := n.trim_prefix("pictures/").trim_suffix(".png")
	if not ResourceLoader.exists("res://assets/%s.png" % id) or not id.get_slice("/", 0) in ["icons", "portraits"]: return "The game has no picture %s." % id.left(60)
	# the size stands in the first bytes, so a picture that is far too large is never unpacked
	if b.size() < 33 or b.slice(0, 8) != PackedByteArray([137, 80, 78, 71, 13, 10, 26, 10]): return "%s is no PNG." % n
	var w := (b[16] << 24) | (b[17] << 16) | (b[18] << 8) | b[19]
	var h := (b[20] << 24) | (b[21] << 16) | (b[22] << 8) | b[23]
	if w < 1 or h < 1 or w > MAX_PICTURE or h > MAX_PICTURE: return "%s is larger than %d pixels." % [n, MAX_PICTURE]
	m.pictures[id] = b
	return ""


static func _track(b: PackedByteArray, m: Dictionary, n: String) -> String:
	if b.size() < 100 or b.slice(0, 4) != PackedByteArray([79, 103, 103, 83]): return "%s is no OGG file." % n
	m.tracks.append({"id": "mod_%s_%s" % [m.id, _clean(n.get_file().get_basename())], "name": n.get_file().get_basename().capitalize().left(40), "text": "From the mod %s." % m.name, "mod": m.id, "data": b})
	return ""


# --- switching on and off ------------------------------------------------------------------

static func chosen() -> Array:
	var on: Dictionary = Settings.get_value("mods.on")
	var ids: Array = on.keys().filter(func(id: Variant) -> bool: return known.has(id) and known[id].error == "")
	ids.sort_custom(func(a: String, b: String) -> bool: return ModFiles._num(on[a], 0.0) < ModFiles._num(on[b], 0.0))
	return ids


static func switch(id: String, on: bool) -> void:
	var d: Dictionary = (Settings.get_value("mods.on") as Dictionary).duplicate()
	d.erase(id)
	if on: d[id] = 1.0 + d.values().reduce(func(a: float, v: Variant) -> float: return maxf(a, ModFiles._num(v, 0.0)), 0.0)
	Settings.set_value("mods.on", d)
	apply()


## Moves a mod earlier (-1) or later (1). The last one wins when two change the same thing.
static func move(id: String, by: int) -> void:
	var ids := chosen()
	var i := ids.find(id)
	var j := i + by
	if i < 0 or j < 0 or j >= ids.size(): return
	ids[i] = ids[j]
	ids[j] = id
	var d := {}
	for n in ids.size(): d[ids[n]] = n + 1
	Settings.set_value("mods.on", d)
	apply()


## Puts everything back as the game has it, then applies the chosen mods in order.
static func apply() -> void:
	clear()
	for id: String in chosen():
		var m: Dictionary = known[id]
		active.append(id)
		for p: Array in m.patches:
			var at := _at(Content.get(p[0])[p[1]], p[2])
			if at.is_empty(): continue
			_undo.append([at[0], at[1], at[0][at[1]]])
			at[0][at[1]] = p[3]
		for pair: Array in [["themes", Content.themes], ["buttons", Content.buttons], ["tracks", Content.tracks]]:
			for x: Dictionary in m[pair[0]]:
				if not pair[1].has(x.id): _new.append([pair[1], x.id])
				pair[1][x.id] = x
		for t: Dictionary in m.tracks: music[t.id] = t.data
		for k: String in m.pictures:
			var img := Image.new()
			if img.load_png_from_buffer(m.pictures[k]) != OK: continue
			img.generate_mipmaps()
			pictures[k] = ImageTexture.create_from_image(img)
	UI.forget_pictures()
	if Game.state != null:
		mark(Game.state)
		Game.stats.dirty = true
	Events.mods_changed.emit()


static func clear() -> void:
	for i in range(_undo.size() - 1, -1, -1): _undo[i][0][_undo[i][1]] = _undo[i][2]
	for a: Array in _new: a[0].erase(a[1])
	_undo.clear()
	_new.clear()
	active.clear()
	pictures.clear()
	music.clear()


static func changes_rules() -> bool:
	return active.any(func(id: String) -> bool: return known[id].rules)


## A save that was played with changed rules says so for good, for a fair leaderboard later.
static func mark(s: PlayerState) -> void:
	if changes_rules(): s.flags["modded"] = true


static func sound(id: String) -> AudioStream:
	return AudioStreamOggVorbis.load_from_buffer(music[id]) if music.has(id) else null


# --- files ---------------------------------------------------------------------------------

## Takes a file into the mods folder. Returns [mod id, message]; the id is "" when it was refused. A new mod starts switched off.
static func take(path: String) -> Array:
	var m := read(path)
	if m.error != "": return ["", m.error]
	DirAccess.make_dir_recursive_absolute(folder())
	var to := folder().path_join(m.id + ".teimod")
	var news := known.has(m.id)
	if ProjectSettings.globalize_path(path) != ProjectSettings.globalize_path(to):
		if news and known[m.id].path != to: DirAccess.remove_absolute(known[m.id].path)
		if DirAccess.copy_absolute(path, to) != OK: return ["", "The file could not be copied."]
	scan()
	apply()
	return [m.id, "%s %s is %s." % [m.name, m.version, "updated" if news else "here. Switch it on in System, then Mods"]]


static func remove(id: String) -> void:
	if not known.has(id): return
	var d: Dictionary = (Settings.get_value("mods.on") as Dictionary).duplicate()
	d.erase(id)
	Settings.set_value("mods.on", d)
	DirAccess.remove_absolute(known[id].path)
	scan()
	apply()


static func looks_like_mod(path: String) -> bool:
	if not path.get_extension().to_lower() in ["zip", "teimod"]: return false
	var z := ZIPReader.new()
	var ok := z.open(path) == OK and "mod.json" in z.get_files()
	if ok: z.close()
	return ok
