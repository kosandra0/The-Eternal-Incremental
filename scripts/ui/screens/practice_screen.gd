extends Screen
## Practice games and the test book.

const TABS := ["Games", "Test book"]
static var tab := "Games"
static var filter := "All"


func _init() -> void:
	setup("Practice", "nav_modes")


func start() -> void:
	if arg is String and arg in TABS: tab = arg


func build() -> void:
	bar.add_child(tabs(TABS, tab, func(n: String) -> void:
		tab = n
		to_top()
		rebuild()))
	if not Game.practice.is_empty():
		var c := UI.card(UI.DEEP, UI.GREEN, 10)
		bar.add_child(c)
		var h := UI.hbox(10)
		c.add_child(h)
		h.add_child(UI.para("You are in the practice game “%s”. Your real save is resting." % PracticeGames.game(Game.practice).name, 19))
		h.add_child(UI.button("Back to my game", func() -> void: Game.go_home(), "Terra"))
	if tab == "Games": _games()
	else: _tests()


func _games() -> void:
	note("Ready-made games at six places of the road, to try what comes later. Each one has a save of its own. Nothing you do there reaches your real game, and nothing can be taken back with you. They show things you have not met yet.")
	for g: Dictionary in PracticeGames.games():
		var here: bool = Game.practice == g.id
		var c := UI.card(UI.CARD, UI.GREEN if here else UI.LINE, 12)
		body.add_child(c)
		var v := UI.vbox(6)
		c.add_child(v)
		var h := UI.hbox(8)
		v.add_child(h)
		h.add_child(UI.head(g.name, 24))
		h.add_child(UI.gap())
		h.add_child(UI.label("Wave %s" % NumberFormat.fmt(BigNum.of(float(g.wave)), 0), 19, UI.soft()))
		v.add_child(UI.para(g.text, 19))
		var b := HFlowContainer.new()
		b.add_theme_constant_override("h_separation", 8)
		v.add_child(b)
		if here: b.add_child(UI.label("You are here", 19, UI.GREEN, true))
		else: b.add_child(UI.button("Go on" if PracticeGames.begun(g.id) else "Play", func() -> void: Game.go_practice(g.id, false), "Green"))
		if PracticeGames.begun(g.id): b.add_child(UI.button("Start again", func() -> void: Game.go_practice(g.id, true)))


func _tests() -> void:
	note("%d things to try, in an order that makes sense. Press Go there, follow the steps, then say whether it works. Your answers stay on this computer until you copy or save the report." % PracticeGames.tests().size())
	var top := HFlowContainer.new()
	top.add_theme_constant_override("h_separation", 8)
	top.add_theme_constant_override("v_separation", 8)
	body.add_child(top)
	for f: String in ["All", "Not tried", "Problems"]:
		top.add_child(UI.button(f, func() -> void:
			filter = f
			rebuild(), "On" if f == filter else ""))
	top.add_child(UI.button("Copy report", func() -> void:
		DisplayServer.clipboard_set(PracticeGames.report())
		Events.toast.emit("Report copied", "info"), "Green"))
	top.add_child(UI.button("Save report…", _save_report, "Green"))
	var l := UI.label("%d work, %d with a problem, %d not tried" % [PracticeGames.count("works"), PracticeGames.count("problem"), PracticeGames.count("")], 19, null, true)
	body.add_child(l)
	var shown := 0
	for i in PracticeGames.tests().size():
		var t: Dictionary = PracticeGames.tests()[i]
		var res: String = PracticeGames.entry(t.id).get("result", "")
		if filter == "Not tried" and not res.is_empty() or filter == "Problems" and res != "problem": continue
		shown += 1
		_test(i + 1, t, res)
	if shown == 0: note("Nothing here.")


func _test(n: int, t: Dictionary, res: String) -> void:
	var c := UI.card(UI.CARD, {"works": UI.GREEN, "problem": UI.RED}.get(res, UI.LINE), 12)
	body.add_child(c)
	var v := UI.vbox(5)
	c.add_child(v)
	var h := UI.hbox(8)
	v.add_child(h)
	var name := UI.head("%d. %s" % [n, t.name], 21)
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(name)
	h.add_child(UI.label("%d min" % int(t.minutes), 18, UI.soft()))
	var k := 0
	for s: String in t.steps:
		k += 1
		v.add_child(UI.para("%d)  %s" % [k, s], 19))
	v.add_child(UI.para("Right when: " + t.expect, 19, UI.GREEN))
	var b := HFlowContainer.new()
	b.add_theme_constant_override("h_separation", 8)
	b.add_theme_constant_override("v_separation", 6)
	v.add_child(b)
	var place: String = t.get("game", "")
	if not place.is_empty() and Game.practice != place:
		b.add_child(UI.button("Go there: " + PracticeGames.game(place).name, func() -> void: Game.go_practice(place, false)))
	elif Game.running and not str(t.get("page", "")).is_empty():
		b.add_child(UI.button("Open " + Pages.ALL[t.page][0], func() -> void: Events.open_screen.emit(t.page, null)))
	for x: Array in [["Works", "works", "Green"], ["Problem", "problem", "Terra"]]:
		b.add_child(UI.button(x[0], func() -> void:
			PracticeGames.write(t.id, "result", "" if res == x[1] else x[1])
			rebuild(), "On" if res == x[1] else ""))
	var e := LineEdit.new()
	e.placeholder_text = "What went wrong?" if res == "problem" else "A note, if you like"
	e.text = str(PracticeGames.entry(t.id).get("note", ""))
	e.max_length = PracticeGames.NOTE_LENGTH
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.text_changed.connect(func(x: String) -> void: PracticeGames.write(t.id, "note", x))
	v.add_child(e)


func _save_report() -> void:
	DisplayServer.file_dialog_show("Save the test report", OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS), "eternal-incremental-tests.txt", false, DisplayServer.FILE_DIALOG_MODE_SAVE_FILE, PackedStringArray(["*.txt ; Text"]),
		func(ok: bool, files: PackedStringArray, _i: int) -> void:
			if not ok or files.is_empty(): return
			var f := FileAccess.open(files[0], FileAccess.WRITE)
			if f != null: f.store_string(PracticeGames.report())
			Events.toast.emit("Report saved" if f != null else "The report could not be saved", "info" if f != null else "warn"))
