class_name PracticeGames
extends RefCounted
## Ready-made games at several places of the road, each in a slot of its own, and the test book: what to try there and what came of it.
## Neither ever reads or writes the real save. The games were played by the robot of tests/balance_bot.gd; tests/make_practice.gd packs them.

const LOOKS := ["general.theme", "general.buttons", "general.scenery", "general.track"]
const NOTE_LENGTH := 600

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty(): _data = JSON.parse_string(FileAccess.get_file_as_string("res://data/practice/practice.json"))
	return _data


static func games() -> Array:
	return data().games


static func game(id: String) -> Dictionary:
	for g: Dictionary in games():
		if g.id == id: return g
	return {}


static func tests() -> Array:
	return data().tests


static func folder(id: String) -> String:
	return Settings.path.get_base_dir().path_join("practice").path_join(id.validate_filename())


static func begun(id: String) -> bool:
	return FileAccess.file_exists(folder(id) + "/commander.sav")


## The prepared game, as if it had been saved a moment ago. null when it cannot be read.
static func stage_state(id: String) -> PlayerState:
	var g := game(id)
	if g.is_empty(): return null
	var s: PlayerState = null
	if str(g.get("file", "")).is_empty():
		s = PlayerState.fresh()		# Game gives it its first fighter
	else:
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/practice/" + g.file))
		if not d is Dictionary or not d.get("state") is Dictionary: return null
		s = PlayerState.from_dict(SaveMigration.migrate(d.state, int(d.schema)))
		if s == null: return null
		s.save_id = "%08x%08x" % [randi(), randi()]
	s.created_at = int(Time.get_unix_time_from_system())
	s.name = "Practice"
	s.flags["practice"] = true		# so that no later leaderboard ever takes it
	return s


# --- the test book ---------------------------------------------------------------------------

static func _file() -> String:
	return Settings.path.get_base_dir().path_join("test_book.json")


## test id -> {"result": "" | "works" | "problem", "note": text, "version": where it was tried}
static func book() -> Dictionary:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(_file())) if FileAccess.file_exists(_file()) else {}
	return v if v is Dictionary else {}


static func entry(id: String) -> Dictionary:
	var v: Variant = book().get(id, {})
	return v if v is Dictionary else {}


static func write(id: String, key: String, value: String) -> void:
	var b := book()
	var e := entry(id)
	e[key] = value.left(NOTE_LENGTH)
	e["version"] = BuildInfo.VERSION
	b[id] = e
	_store(b)


static func clear() -> void:
	_store({})


static func _store(b: Dictionary) -> void:
	var f := FileAccess.open(_file(), FileAccess.WRITE)
	if f != null: f.store_string(JSON.stringify(b, "\t"))


static func count(result: String) -> int:
	return tests().filter(func(t: Dictionary) -> bool: return entry(t.id).get("result", "") == result).size()


## Everything a developer needs, and nothing about the person: no names, folders or addresses.
static func report() -> String:
	var out := PackedStringArray(["The Eternal-Incremental: test report", "Version %s, build %s (%s)" % [BuildInfo.VERSION, BuildInfo.BUILD_ID, BuildInfo.COMMIT],
		"%s, %s, window %d x %d" % [OS.get_name(), RenderingServer.get_video_adapter_name(), DisplayServer.window_get_size().x, DisplayServer.window_get_size().y],
		"%d work, %d with a problem, %d not tried" % [count("works"), count("problem"), count("")], ""])
	for want: String in ["problem", "works", ""]:
		for i in tests().size():
			var t: Dictionary = tests()[i]
			var e := entry(t.id)
			if e.get("result", "") != want: continue
			out.append("%s  %d. %s%s" % [{"problem": "PROBLEM", "works": "works  ", "": "not yet"}[want], i + 1, t.name, "" if want.is_empty() else "  (%s)" % e.get("version", "?")])
			if not str(e.get("note", "")).strip_edges().is_empty(): out.append("         " + str(e.note).strip_edges().replace("\n", "\n         "))
	return "\n".join(out) + "\n"
