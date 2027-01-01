extends Screen
## Mods: those on this computer with their switches and order, adding a file, and the list on the website.

var web: WebList


func _init() -> void:
	setup("Mods", "g_puzzle")


func start() -> void:
	web = WebList.new(self)
	ModFiles.scan()
	watch(Events.mods_changed)
	watch(web.changed)


func build() -> void:
	note("Mods are small files made by players. They can change words, numbers, pictures, themes, buttons and music. They hold only data, never a program, and every value is checked.")
	section("On this computer")
	if ModFiles.known.is_empty(): note("None yet. Drop a mod file anywhere on this window, or choose one.")
	var ids := ModFiles.chosen()
	for id: String in ids: _card(id, ids.find(id), ids.size())
	for id: String in ModFiles.known: if not id in ids: _card(id, -1, 0)
	if ids.size() > 1: note("They are applied from the top down. When two change the same thing, the lower one wins.")
	if ModFiles.changes_rules(): note("A mod that changes numbers is on. Your save remembers that, so that a later leaderboard stays fair. Your progress is safe.")
	var h := UI.hbox(10)
	body.add_child(h)
	h.add_child(UI.button("Choose a file…", _choose, "Green"))
	h.add_child(UI.button("Open the folder", func() -> void:
		DirAccess.make_dir_recursive_absolute(ModFiles.folder())
		OS.shell_open(ProjectSettings.globalize_path(ModFiles.folder()))))
	h.add_child(UI.button("Look again", func() -> void:
		ModFiles.scan()
		ModFiles.apply()))
	section("From the website")
	if WebList.site().is_empty():
		var c := UI.card(UI.WARM, UI.GOLD, 12)
		body.add_child(c)
		var v := UI.vbox(3)
		c.add_child(v)
		v.add_child(UI.label("Mods are coming", 21, null, true))
		v.add_child(UI.para("The website of the game will have a list of mods. It will show up here, with one button to add a mod. Files from elsewhere work already.", 18, UI.soft()))
		return
	if not web.message.is_empty(): note(web.message)
	for m: Dictionary in web.mods: _listed(m)
	var b := UI.button("Loading…" if web.busy == "list" else "Show the list", func() -> void: web.load_list())
	b.disabled = not web.busy.is_empty()
	body.add_child(b)


func _card(id: String, place: int, many: int) -> void:
	var m: Dictionary = ModFiles.known[id]
	var on := place >= 0
	var c := UI.card(UI.GOOD if on else UI.CARD if m.error == "" else UI.DEEP, UI.GREEN if on else UI.LINE, 11)
	body.add_child(c)
	var h := UI.hbox(8)
	c.add_child(h)
	var v := UI.vbox(1)
	h.add_child(v)
	v.add_child(UI.label(m.name, 21, null, true))
	var by := " · ".join(PackedStringArray([m.version, m.author]).duplicate() if m.version != "" and m.author != "" else PackedStringArray([m.version + m.author]))
	if by != "": v.add_child(UI.label(by, 17, UI.soft()))
	if m.text != "": v.add_child(UI.para(m.text, 18))
	if m.error != "": v.add_child(UI.para("Cannot be used: " + m.error, 18, UI.RED))
	else: v.add_child(UI.para(_what(m), 17, UI.soft()))
	if on and many > 1:
		var up := UI.button("", func() -> void: ModFiles.move(id, -1), "", "g_up")
		up.disabled = place == 0
		h.add_child(UI.tip(up, "Apply earlier"))
		var down := UI.button("", func() -> void: ModFiles.move(id, 1), "", "g_down")
		down.disabled = place == many - 1
		h.add_child(UI.tip(down, "Apply later"))
	if m.error == "": h.add_child(UI.button("On" if on else "Off", func() -> void: ModFiles.switch(id, not on), "On" if on else ""))
	h.add_child(UI.tip(UI.button("", func() -> void: Dialog.confirm(get_tree().current_scene.ui, "Remove %s?" % m.name, "The mod file is deleted from the mods folder. Your progress stays.", "Remove", func() -> void: ModFiles.remove(id)), "", "g_close"), "Remove this mod"))


static func _what(m: Dictionary) -> String:
	var out := PackedStringArray()
	for p: Array in [[m.patches.size(), "changed value"], [m.themes.size(), "theme"], [m.buttons.size(), "button style"], [m.tracks.size(), "music track"], [m.pictures.size(), "picture"]]:
		if p[0] > 0: out.append("%d %s%s" % [p[0], p[1], "" if p[0] == 1 else "s"])
	return ", ".join(out) if not out.is_empty() else "Nothing inside yet"


func _listed(m: Dictionary) -> void:
	var c := UI.card(UI.CARD, UI.LINE, 11)
	body.add_child(c)
	var h := UI.hbox(8)
	c.add_child(h)
	var v := UI.vbox(1)
	h.add_child(v)
	v.add_child(UI.label(str(m.get("name", m.id)).left(60), 21, null, true))
	v.add_child(UI.label("%s · %s · %.1f MB" % [str(m.get("version", "")).left(20), str(m.get("author", "")).left(40), float(m.size) / 1000000.0], 17, UI.soft()))
	v.add_child(UI.para(str(m.get("text", "")).left(300), 18))
	var here: bool = ModFiles.known.has(m.id) and ModFiles.known[m.id].version == str(m.get("version", ""))
	if here: h.add_child(UI.label("Here", 18, UI.GREEN, true))
	else:
		var b := UI.button("Loading…" if web.busy == m.id else "Update" if ModFiles.known.has(m.id) else "Add", func() -> void: web.fetch(m), "Green")
		b.disabled = not web.busy.is_empty()
		h.add_child(b)


func _choose() -> void:
	DisplayServer.file_dialog_show("Choose a mod", OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS), "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, PackedStringArray(["*.teimod,*.zip ; Mods"]), func(ok: bool, files: PackedStringArray, _i: int) -> void:
		if not ok or files.is_empty(): return
		var r := ModFiles.take(files[0])
		Events.toast.emit(r[1], "unlock" if r[0] != "" else "warn"))
