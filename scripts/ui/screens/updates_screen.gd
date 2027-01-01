class_name UpdatesScreen
extends Screen
## Update log with unread markers. Read state lives beside the settings, so it survives without a save.

const PATH := "read_notes"
static var kind := "All"


func _init() -> void:
	setup("Update log", "nav_journal")


static func _file() -> String:
	return Settings.path.get_base_dir().path_join("read_notes.json")


static func read_ids() -> Array:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(_file())) if FileAccess.file_exists(_file()) else []
	return v if v is Array else []


static func mark(ids: Array) -> void:
	var f := FileAccess.open(_file(), FileAccess.WRITE)
	if f != null: f.store_string(JSON.stringify(ids))


static func unread_count() -> int:
	var r := read_ids()
	return Content.patch_notes.filter(func(e: Dictionary) -> bool: return not e.version in r).size()


func build() -> void:
	var h := UI.hbox(8)
	bar.add_child(h)
	h.add_child(UI.label("You are playing %s, build %s" % [BuildInfo.VERSION, BuildInfo.BUILD_ID], 18, UI.soft()))
	h.add_child(UI.gap())
	h.add_child(UI.button("Copy build details", func() -> void:
		DisplayServer.clipboard_set("The Eternal-Incremental %s, build %s (%s), %s, %s" % [BuildInfo.VERSION, BuildInfo.BUILD_ID, BuildInfo.COMMIT, OS.get_name(), RenderingServer.get_video_adapter_name()])
		Events.toast.emit("Copied", "info"), "Flat"))
	if Content.patch_notes.is_empty():
		note("No notes yet.")
		return
	var kinds := ["All"]
	for e: Dictionary in Content.patch_notes:
		for s: Dictionary in e.sections:
			if not s.title in kinds: kinds.append(s.title)
	bar.add_child(tabs(kinds, kind, func(n: String) -> void:
		kind = n
		rebuild()))
	var r := read_ids()
	for e: Dictionary in Content.patch_notes:
		var c := UI.card(UI.CARD, UI.TERRA if not e.version in r else UI.LINE, 14)
		body.add_child(c)
		var v := UI.vbox(6)
		c.add_child(v)
		var t := UI.hbox(10)
		v.add_child(t)
		t.add_child(UI.head("Version %s" % e.version, 25))
		t.add_child(UI.label(e.date, 18, UI.soft()))
		t.add_child(UI.gap())
		if not e.version in r:
			t.add_child(UI.button("Mark as read", func() -> void:
				mark(r + [e.version])
				rebuild()))
		v.add_child(UI.para(e.summary, 20))
		for s: Dictionary in e.sections:
			if kind != "All" and s.title != kind: continue
			v.add_child(UI.label(s.title, 21, UI.GREEN, true))
			for x: String in s.items: v.add_child(UI.para("•  " + x, 19))
