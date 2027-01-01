extends Screen
## The guide: ask anything in your own words, read a short answer and let the hand show the way.

static var asked := ""
static var group := "First steps"
var open_entry: Dictionary = {}
var _list: VBoxContainer
var _edit: LineEdit
var _wait := 0.0


func _init() -> void:
	setup("Guide", "pg_help")


func start() -> void:
	if arg is String and not (arg as String).is_empty(): asked = arg
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", UI.box(UI.CARD, UI.GOLD, 2, 16, 14, 4))
	add_child(row)
	move_child(row, head.get_index() + 1)
	var h := UI.hbox(10)
	row.add_child(h)
	h.add_child(UI.icon("g_search", 26, UI.BROWN))
	_edit = LineEdit.new()
	_edit.placeholder_text = "Ask anything: move buildings, more coins, boss…"
	_edit.text = asked
	_edit.clear_button_enabled = true
	_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_edit.custom_minimum_size.y = 46
	_edit.add_theme_font_size_override("font_size", UI.fs(21))
	_edit.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	_edit.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_edit.text_changed.connect(func(t: String) -> void:
		asked = t
		open_entry = {}
		_wait = 0.15)
	_edit.text_submitted.connect(func(_t: String) -> void:
		var r := GuideBook.search(asked, 1)
		if not r.is_empty(): _open(r[0]))
	h.add_child(_edit)
	_edit.grab_focus.call_deferred()


func _process(delta: float) -> void:
	super(delta)
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			to_top()
			rebuild()


func _open(e: Dictionary) -> void:
	open_entry = e
	to_top()
	rebuild()


func build() -> void:
	if not open_entry.is_empty():
		_entry(open_entry)
		return
	if not asked.strip_edges().is_empty():
		var found := GuideBook.search(asked)
		if found.is_empty():
			note("Nothing fits “%s”. Try one plain word, such as coins, boss, gear or sound." % asked)
			return
		for e: Dictionary in found: _row(e)
		return
	bar.add_child(tabs(GuideBook.GROUPS, group, func(n: String) -> void:
		group = n
		to_top()
		rebuild()))
	for t: Dictionary in GuideBook.index():
		if t.kind == group: _row(t)
	if group == "First steps":
		var b := UI.button("Show the lessons again", func() -> void:
			Game.state.tutorial = 0
			Game.state.tutorial_done = false
			Events.toast.emit("The lessons are back in the corner card", "info"), "", "g_auto")
		if Game.state != null: body.add_child(b)


func _pic(e: Dictionary, px: int) -> TextureRect:
	var ic: String = e.icon
	if ic.begins_with("face:"): return UI.face(ic.trim_prefix("face:"), px)
	return UI.icon(ic, px, UI.BROWN if ic.begins_with("g_") else null)


func _closed(e: Dictionary) -> bool:
	return Game.state != null and int(e.wave) > Game.state.best_wave_ever + 1


func _row(e: Dictionary) -> void:
	var b := UI.button("", func() -> void: _open(e), "Rail")
	b.custom_minimum_size.y = 68
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_stylebox_override("normal", UI.box(UI.CARD, Color(UI.LINE, 0.55), 1, 14, 12, 6))
	var h := UI.hbox(12)
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(h)
	h.add_child(_pic(e, 40))
	var v := UI.vbox(0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	v.add_child(UI.label(e.title, 20, null, true))
	var l := UI.label((e.text as String).get_slice("\n", 0), 16, UI.soft())
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(l)
	if _closed(e): h.add_child(UI.chip("Wave %s" % NumberFormat.group(int(e.wave)), UI.BROWN))
	elif not e.kind in GuideBook.GROUPS: h.add_child(UI.chip(e.kind, UI.BLUE))
	var go := UI.icon("g_back", 18, UI.LINE.darkened(0.15))
	go.flip_h = true
	h.add_child(go)
	for c: Node in h.find_children("*", "Control", true, false): (c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(b)


func _entry(e: Dictionary) -> void:
	bar.add_child(UI.button("Back", func() -> void:
		open_entry = {}
		rebuild(), "", "g_back"))
	var h := UI.hbox(16)
	body.add_child(h)
	h.add_child(_pic(e, 84))
	var v := UI.vbox(4)
	h.add_child(v)
	var t := UI.head(e.title, 27)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	if _closed(e): v.add_child(UI.para("Opens at wave %s. Your best wave is %s." % [NumberFormat.group(int(e.wave)), NumberFormat.group(Game.state.best_wave_ever)], 18, UI.TERRA))
	for line: String in (e.text as String).split("\n", false): body.add_child(UI.para(line, 20))
	var steps: Array = e.steps
	if steps.is_empty(): return
	if Game.state == null or not get_tree().current_scene is GameRoot:
		note("Open a game, and the hand shows you the way.")
		return
	var go := UI.button("Show me", func() -> void: _show(e), "Green", "g_hand", 30)
	go.custom_minimum_size = Vector2(210, 60)
	go.add_theme_font_size_override("font_size", UI.fs(23))
	go.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	go.set_meta("guide", "guide_show")
	body.add_child(go)
	if steps[0].has("open"): return
	section("Step by step")
	var n := 0
	var page := ""
	for s: Dictionary in steps:
		var line := ""
		if s.has("page") and s.page != page:
			page = s.page
			line = "%s, %s%s. " % [Pages.GROUPS[Pages.group_of(page)][0], Pages.ALL[page][0], (", " + str(s.tab)) if s.has("tab") else ""]
		if s.has("say"):
			n += 1
			var r := UI.hbox(12)
			body.add_child(r)
			var num := PanelContainer.new()
			num.add_theme_stylebox_override("panel", UI.box(UI.GREEN_B, UI.GREEN_B, 0, 15, 0, 0))
			num.custom_minimum_size = Vector2(30, 30)
			num.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			var d := UI.label(str(n), 17, null, true)
			d.add_theme_color_override("font_color", Color.WHITE)
			d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			num.add_child(d)
			r.add_child(num)
			r.add_child(UI.para(line + str(s.say), 19))


func _show(e: Dictionary) -> void:
	var g := get_tree().current_scene as GameRoot
	if e.steps[0].has("open"): Events.open_screen.emit(e.steps[0].open[0], e.steps[0].open[1])
	else: g.hud.guide.start(e.title, e.steps)
