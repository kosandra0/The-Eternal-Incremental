class_name Hud
extends Control
## Everything that is always on screen: resources, wave state, boss bar, squad, controls, goals and messages.

const MATERIALS := ["timber", "stone", "iron", "arcane_dust"]
const PANEL_W := 640.0

var field: Battlefield
var current := ""
var panel: PanelContainer
var stage: Control

var _money: Dictionary = {}
var _rate: Label
var _rail: Dictionary = {}
var _dots: Dictionary = {}
var _wave_title: Label
var _wave_sub: Label
var _tip_wave := -1
var _wave_bar: ProgressBar
var _boss_box: PanelContainer
var _boss_name: Label
var _boss_bar: ProgressBar
var _boss_text: Label
var _boss_hp: Label
var _gate: ProgressBar
var _gate_text: Label
var _squad: HFlowContainer
var _squad_views: Array = []
var _speed: GameButton
var _speeds: SpeedPanel
var _drawer: ResourceDrawer
var _subnav: HFlowContainer
var _dock: VBoxContainer
var _last_page: Dictionary = {}		# group -> page last opened there
var _note_dots: Dictionary = {}		# page -> true when something can be done there
var _goal_small := false
var _goal_min: GameButton
var _pause: GameButton
var _auto: Button
var _next: Button
var _prev: Button
var _skills: Dictionary = {}
var _goal: PanelContainer
var _goal_title: Label
var _goal_text: Label
var _goal_row: HBoxContainer
var _goal_go: Button
var _goal_skip: Button
var _toasts: VBoxContainer
var _fps: Label
var _banner: Label
var _leave: Button
var _top: VBoxContainer
var _dps: Label
var _mats: HBoxContainer
var _top_row: HBoxContainer
var _t := 0.0
var _slow := 0.0
var _screen: Screen
var _squad_dirty := true
var _tween: Tween
var _saved: Label
signal hide_asked
var _milestone: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_top()
	_build_rail()
	stage = Control.new()
	stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	stage.offset_left = 96
	stage.offset_top = 54
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stage)
	_build_wave()
	_build_bottom()
	_build_goal()
	_build_panel()
	_toasts = UI.vbox(6)
	_toasts.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_toasts.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_toasts.offset_left = -380
	_toasts.offset_right = -12
	_toasts.offset_top = -160
	_toasts.offset_bottom = -160
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(_toasts)
	_banner = UI.on_dark(UI.head("", 46), 12)
	_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner.offset_top = 210
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.modulate.a = 0.0
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(_banner)
	Events.formation_changed.connect(func() -> void: _squad_dirty = true)
	Events.fighter_evolved.connect(func(_i: String) -> void: _squad_dirty = true)
	Events.mode_changed.connect(func(_m: String) -> void: _squad_dirty = true)
	Events.lane_selected.connect(func(_l: int) -> void: _squad_dirty = true)
	Events.speed_changed.connect(_refresh)
	Events.toast.connect(toast)
	Events.unlock_reached.connect(func(t: String, _i: String) -> void:
		toast(t, "unlock"))
	Events.achievement_unlocked.connect(_on_achievement)
	Events.milestone_reached.connect(_on_milestone)
	Events.run_choice.connect(_doors)
	Events.wave_completed.connect(_on_wave_done)
	Events.wave_failed.connect(func(w: int) -> void:
		banner("The line broke on wave %d" % w, UI.TERRA)
		Audio.play("wave_fail"))
	Events.realm_changed.connect(func(i: int) -> void: banner(Content.realms[i].name))
	Events.research_completed.connect(func(id: String) -> void: toast("Research complete: " + Content.research[id].name, "unlock"))
	Events.save_written.connect(func(ok: bool, msg: String) -> void:
		if not ok: toast("Saving failed: " + msg, "warn"))
	_speeds = SpeedPanel.new(self)
	_speeds.visible = false
	add_child(_speeds)
	_drawer = ResourceDrawer.new(self)
	_drawer.visible = false
	_drawer.position = Vector2(108, 58)
	add_child(_drawer)
	_goal_small = Game.state != null and Game.state.flags.get("goal_small", false)
	_refresh()
	_refresh_slow()


# --- construction ----------------------------------------------------------------------

func _panel_box(bg: Color = UI.PAPER, r: int = 12, mx: int = 10, my: int = 6) -> StyleBoxFlat:
	var s := UI.box(bg, UI.BROWN, 3, r, mx, my)
	s.shadow_color = Color(0.1, 0.06, 0.03, 0.28)
	s.shadow_size = 5
	s.shadow_offset = Vector2(0, 2)
	return s


func _build_top() -> void:
	var p := PanelContainer.new()
	var s := UI.box(UI.PAPER, UI.BROWN, 0, 0, 14, 4)
	s.border_width_bottom = 3
	p.add_theme_stylebox_override("panel", s)
	p.set_anchors_preset(Control.PRESET_TOP_WIDE)
	p.custom_minimum_size.y = 50
	add_child(p)
	var h := UI.hbox(16)
	_top_row = h
	p.add_child(h)
	h.add_child(_currency("coins", 30, 25))
	_rate = UI.label("", 17, UI.soft())
	UI.tip(_rate, "Average income of the last waves, before offline efficiency")
	h.add_child(_rate)
	_rate.custom_minimum_size.x = 84
	h.add_child(_currency("fighter_xp", 28, 22))
	h.add_child(_currency("training_manuals", 28, 22))
	h.add_child(_currency("gems", 28, 22))
	var sep := VSeparator.new()
	h.add_child(sep)
	_mats = UI.hbox(14)
	h.add_child(_mats)
	for m: String in MATERIALS:
		_mats.add_child(_currency(m, 26, 20))
	var more := UI.button("All", func() -> void: toggle_drawer(), "Flat", "g_plus")
	more.tooltip_text = "Every resource: exact amounts, sources and uses"
	h.add_child(more)
	h.add_child(UI.gap())
	if not Game.practice.is_empty():
		var pr := UI.button("Practice", func() -> void: toggle("practice"), "On")
		pr.tooltip_text = "This is a practice game. Your real save is not touched."
		h.add_child(pr)
	_saved = UI.label("", 16, UI.soft())
	h.add_child(_saved)
	_fps = UI.label("", 17, UI.soft())
	h.add_child(_fps)
	var eye := UI.button("", func() -> void: hide_asked.emit(), "Flat", "g_eye_off")
	eye.name = "HideButton"
	eye.tooltip_text = "Hide the interface and watch the village (%s)" % Settings.key_name("hide_ui")
	h.add_child(eye)
	var log_b := UI.button("", func() -> void: toggle("updates"), "Flat", "g_bell")
	log_b.tooltip_text = "Update log"
	h.add_child(log_b)
	var set_b := UI.button("", func() -> void: toggle("settings"), "Flat", "nav_settings", 30)
	set_b.tooltip_text = "Settings (%s)" % Settings.key_name("open_settings")
	h.add_child(set_b)
	h.add_child(UI.button("Menu", func() -> void: Events.open_screen.emit("menu", null), "Flat", "g_menu"))


func _currency(id: String, px: int, fs: int) -> HBoxContainer:
	var h := UI.hbox(5)
	h.mouse_filter = Control.MOUSE_FILTER_STOP
	h.add_child(UI.icon(id, px))
	var l := UI.label("0", fs, null, true)
	l.custom_minimum_size.x = UI.fs(fs) * (3.9 if id == "coins" else 2.9)
	h.add_child(l)
	_money[id] = [l, null, h]
	h.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT and Settings.get_value("game.exact_value_copy"):
			DisplayServer.clipboard_set(NumberFormat.fmt(Game.economy.balance(id), 0, 2))
			toast("%s copied in full" % Content.currency_name(id), "info"))
	return h


func _build_rail() -> void:
	var p := PanelContainer.new()
	var s := UI.box(UI.PAPER, UI.BROWN, 0, 0, 6, 6)
	s.border_width_right = 3
	p.add_theme_stylebox_override("panel", s)
	p.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	p.offset_top = 50
	p.offset_right = 96
	add_child(p)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	p.add_child(sc)
	var v := UI.vbox(3)
	sc.add_child(v)
	for g: String in Pages.GROUPS:
		var r: Array = Pages.GROUPS[g]
		var b := UI.button(r[0], func() -> void: toggle_group(g), "Rail", r[1], 46)
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.custom_minimum_size = Vector2(82, 96)
		b.add_theme_font_size_override("font_size", mini(UI.fs(18), 20))
		b.add_theme_constant_override("h_separation", 0)
		b.tooltip_text = "%s: %s" % [r[0], ", ".join(r[2].map(func(p: String) -> String: return Pages.ALL[p][0]))]
		v.add_child(b)
		_rail[g] = b
		var dot := _make_dot()
		b.add_child(dot)
		_dots[g] = dot


## Far along the road the numbers grow wide. What can also be read under "All" makes room, so that the menu never leaves the screen.
func _fit_top() -> void:
	var room := size.x - 30.0
	var yields: Array[Control] = [_saved, _rate]
	for i in range(MATERIALS.size() - 1, -1, -1):
		if Game.state.lifetime.has(MATERIALS[i]): yields.append(_money[MATERIALS[i]][2])
	yields.append(_money["training_manuals"][2])
	for c in yields: c.visible = c != _money["training_manuals"][2] or Game.state.lifetime.has("training_manuals")
	for c in yields:
		if _top_row.get_combined_minimum_size().x <= room: break
		c.visible = false


func _make_dot() -> Panel:
	var dot := Panel.new()
	dot.add_theme_stylebox_override("panel", UI.box(UI.TERRA, Color("#fff3dc"), 2, 8, 0, 0))
	dot.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	dot.offset_left = -18
	dot.offset_right = -3
	dot.offset_top = 3
	dot.offset_bottom = 18
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.visible = false
	return dot


func _build_wave() -> void:
	var v := VBoxContainer.new()
	_top = v
	v.add_theme_constant_override("separation", 6)
	v.set_anchors_preset(Control.PRESET_CENTER_TOP)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.offset_top = 8
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(v)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _panel_box(UI.PAPER, 12, 18, 6))
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.custom_minimum_size.x = 330
	v.add_child(p)
	var b := UI.vbox(2)
	p.add_child(b)
	_wave_title = UI.head("Wave 1", 27)
	_wave_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_child(_wave_title)
	_wave_sub = UI.label("", 17, UI.soft())
	_wave_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_child(_wave_sub)
	_wave_bar = UI.bar(UI.GOLD, 10)
	b.add_child(_wave_bar)
	_boss_box = PanelContainer.new()
	_boss_box.add_theme_stylebox_override("panel", _panel_box(Color("#43291f"), 12, 16, 8))
	_boss_box.custom_minimum_size.x = 560
	v.add_child(_boss_box)
	var bb := UI.vbox(4)
	_boss_box.add_child(bb)
	var h := UI.hbox(8)
	bb.add_child(h)
	h.add_child(UI.icon("boss_sigils", 26))
	_boss_name = UI.on_dark(UI.head("", 23), 0)
	h.add_child(_boss_name)
	h.add_child(UI.gap())
	_boss_hp = UI.on_dark(UI.label("", 19, null, true), 0)
	h.add_child(_boss_hp)
	_boss_bar = UI.bar(Color("#c8452f"), 18)
	bb.add_child(_boss_bar)
	_boss_text = UI.on_dark(UI.label("", 17), 0)
	_boss_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bb.add_child(_boss_text)
	_boss_box.visible = false


func _build_bottom() -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	v.grow_vertical = Control.GROW_DIRECTION_BEGIN
	v.offset_bottom = -8
	v.offset_left = 10
	v.offset_right = -10
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(v)
	_squad = HFlowContainer.new()
	_squad.alignment = FlowContainer.ALIGNMENT_CENTER
	_squad.add_theme_constant_override("h_separation", 5)
	_squad.add_theme_constant_override("v_separation", 5)
	_squad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_squad)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _panel_box())
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(p)
	var h := UI.hbox(5)
	p.add_child(h)
	_pause = UI.button("", func() -> void: toggle_pause(), "", "g_pause")
	h.add_child(_pause)
	_speed = UI.button("1×", func() -> void: toggle_speeds(), "", "g_up")
	_speed.custom_minimum_size.x = 92
	h.add_child(_speed)
	h.add_child(VSeparator.new())
	for id: String in Game.SKILLS:
		var sk: Dictionary = Game.SKILLS[id]
		var b := UI.button("", func() -> void: use_skill(id), "", "skill_" + id, 40)
		b.custom_minimum_size = Vector2(56, 54)
		var cover := ColorRect.new()
		cover.color = Color(0.2, 0.13, 0.09, 0.62)
		cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cover.set_anchors_preset(Control.PRESET_FULL_RECT)
		b.add_child(cover)
		var l := UI.on_dark(UI.label("", 22, null, true))
		l.set_anchors_preset(Control.PRESET_FULL_RECT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(l)
		b.tooltip_text = "%s (%s)\n%s\nRecharge %d s" % [sk.name, Settings.key_name({"rally": "skill_1", "star": "skill_2", "mend": "skill_3"}[id]), sk.text, int(sk.cd)]
		h.add_child(b)
		_skills[id] = [b, cover, l]
	h.add_child(VSeparator.new())
	_prev = UI.button("", func() -> void: Game.go_to_wave(Game.state.wave - 1), "", "g_back")
	_prev.tooltip_text = "Go back one wave to earn safely"
	h.add_child(_prev)
	_next = UI.button("Next wave", func() -> void: Game.request_advance(), "Terra", "g_next")
	_next.tooltip_text = "Advance as soon as this wave is clear (%s)" % Settings.key_name("advance")
	_next.custom_minimum_size.x = 142
	h.add_child(_next)
	_auto = UI.button("Auto", func() -> void:
		Settings.set_value("game.auto_wave", not Settings.get_value("game.auto_wave"))
		Game.hold = false, "", "g_auto")
	_auto.tooltip_text = "Advance automatically after each clear (%s). Pauses after a defeat until you press Next wave." % Settings.key_name("auto_wave")
	h.add_child(_auto)
	_leave = UI.button("End run", func() -> void:
		Dialog.confirm(self, "End this run?", "You keep every reward earned so far.", "End run", Game.abandon_run, "Terra", true), "Terra", "g_close")
	h.add_child(_leave)
	var g := UI.vbox(1)
	g.custom_minimum_size.x = 112
	h.add_child(g)
	_gate_text = UI.label("Gate", 16)
	g.add_child(_gate_text)
	_gate = UI.bar(UI.GREEN, 12)
	g.add_child(_gate)
	UI.tip(g, "If the gate falls, you drop back one wave. Nothing else is lost.\nRaise it in Buildings.")
	_dps = UI.label("", 16, UI.soft())
	g.add_child(_dps)
	for c in h.get_children():
		(c as Control).size_flags_vertical = Control.SIZE_FILL


func _build_goal() -> void:
	_goal = PanelContainer.new()
	_goal.add_theme_stylebox_override("panel", _panel_box(UI.CARD, 12, 14, 10))
	_goal.position = Vector2(10, 8)
	_goal.custom_minimum_size.x = 286
	_goal.minimum_size_changed.connect(func() -> void: _goal.reset_size.call_deferred())		# the text is measured a frame later; the card shrinks with it
	stage.add_child(_goal)
	var v := UI.vbox(5)
	_goal.add_child(v)
	var gh := UI.hbox(6)
	v.add_child(gh)
	_goal_title = UI.head("", 22)
	_goal_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gh.add_child(_goal_title)
	_goal_min = UI.button("", func() -> void:
		_goal_small = not _goal_small
		Game.state.flags["goal_small"] = _goal_small
		_refresh_slow(), "Flat", "g_minus")
	_goal_min.custom_minimum_size = Vector2(34, 30)
	_goal_min.tooltip_text = "Smaller or larger card"
	gh.add_child(_goal_min)
	_goal_text = UI.para("", 18, UI.soft())
	v.add_child(_goal_text)
	var h := UI.hbox(6)
	_goal_row = h
	v.add_child(h)
	_goal_go = UI.button("Show me", func() -> void:
		var s: String = Tutorial.card().screen
		if not s.is_empty(): open(s), "Green")
	h.add_child(_goal_go)
	h.add_child(UI.gap())
	_goal_skip = UI.button("Skip lessons", func() -> void:
		Tutorial.skip()
		_refresh_slow(), "Flat")
	_goal_skip.add_theme_font_size_override("font_size", UI.fs(16))
	h.add_child(_goal_skip)


func _build_panel() -> void:
	panel = PanelContainer.new()
	var s := UI.box(UI.PAPER, UI.BROWN, 0, 0, 18, 12)
	s.border_width_left = 4
	s.shadow_color = Color(0.1, 0.06, 0.03, 0.3)
	s.shadow_size = 10
	panel.add_theme_stylebox_override("panel", s)
	panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	panel.offset_top = 50
	panel.offset_left = 0
	panel.offset_right = PANEL_W
	panel.visible = false
	add_child(panel)
	_dock = UI.vbox(8)
	panel.add_child(_dock)
	_subnav = HFlowContainer.new()
	_subnav.add_theme_constant_override("h_separation", 5)
	_subnav.add_theme_constant_override("v_separation", 5)
	_dock.add_child(_subnav)


# --- panels ------------------------------------------------------------------------------

func toggle_group(g: String) -> void:
	if Pages.group_of(current) == g: close()
	else: open(_last_page.get(g, _best_page(g)))


## The first page of a group that has something to do, or simply its first page.
func _best_page(g: String) -> String:
	var list: Array = Pages.GROUPS[g][2]
	for p: String in list:
		if _note_dots.get(p, false): return p
	return {"battle": "formation", "system": "settings", "world": "modes"}.get(g, list[0])


func toggle_drawer() -> void:
	_drawer.visible = not _drawer.visible


func toggle_speeds() -> void:
	_speeds.visible = not _speeds.visible
	if _speeds.visible:
		_speeds.refresh()
		_speeds.reset_size()
		var r := _speed.get_global_rect()
		_speeds.position = Vector2(clampf(r.position.x - 40.0, 104.0, size.x - _speeds.size.x - 8.0), r.position.y - global_position.y - _speeds.size.y - 14.0)


func buy_speed(x: int) -> void:
	if Game.speeds.buy(x):
		Audio.play("unlock")
		Game.set_speed(x)
		_speeds.celebrate(x)
		toast("%d× speed is yours for good" % x, "unlock")
		Game.save_now("speed bought")


func toggle(id: String) -> void:
	if current == id:
		close()
	else:
		open(id)


func open(id: String, arg: Variant = null) -> void:
	if not Pages.ALL.has(id):
		return
	if _screen != null:
		_screen.queue_free()
		_dock.remove_child(_screen)
	_screen = Pages.make(id, arg)
	_screen.closed.connect(close)
	_dock.add_child(_screen)
	_drawer.visible = false
	_speeds.visible = false
	if current.is_empty():
		Audio.play("open")
	current = id
	_place_top(Tutorial.card())
	field.show_slots = id == "formation"
	field.show_lane = id in ["formation", "lanes"]
	var g := Pages.group_of(id)
	_last_page[g] = id
	_build_subnav(g)
	if id != "buildings":
		field.selected_plot = Vector2i(-1, -1)
	_slide(true)
	for k: String in _rail:
		UI.look(_rail[k], "On" if k == g else "Rail")


func _build_subnav(g: String) -> void:
	UI.clear(_subnav)
	for p: String in Pages.GROUPS[g][2]:
		var b := UI.button(Pages.ALL[p][0], func() -> void: if p != current: open(p), "On" if p == current else "")
		b.add_theme_font_size_override("font_size", UI.fs(17))
		b.custom_minimum_size = Vector2(44, 38)
		if Settings.ACTIONS.has("open_" + p): b.tooltip_text = "%s (%s)" % [Pages.ALL[p][0], Settings.key_name("open_" + p)]
		_subnav.add_child(b)
		var dot := _make_dot()
		dot.visible = _note_dots.get(p, false)
		dot.set_meta("page", p)
		b.add_child(dot)


func screen() -> Screen:
	return _screen


func close() -> void:
	if current.is_empty():
		return
	current = ""
	_place_top(Tutorial.card())
	field.show_slots = false
	field.show_lane = false
	field.selected_plot = Vector2i(-1, -1)
	Audio.play("close")
	_slide(false)
	for k: String in _rail:
		UI.look(_rail[k], "Rail")


func _slide(on: bool) -> void:
	if _tween != null:
		_tween.kill()
	panel.visible = true
	var w := minf(PANEL_W * maxf(1.0, UI.size_mult * 0.95), get_viewport_rect().size.x - 420.0)
	field.cam.shift = 0.118 if on else 0.0
	var l := -w if on else 0.0
	var r := 0.0 if on else w
	if Settings.reduced_motion():
		panel.offset_left = l
		panel.offset_right = r
		stage.offset_right = l
		panel.visible = on
		if not on: _drop_screen()
		return
	if on and panel.offset_right > 0.0 and panel.offset_left >= 0.0:
		panel.offset_right = w
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(panel, "offset_left", l, 0.2)
	_tween.tween_property(panel, "offset_right", r, 0.2)
	_tween.tween_property(stage, "offset_right", l, 0.2)
	if not on:
		_tween.chain().tween_callback(func() -> void:
			panel.visible = false
			_drop_screen())


func _drop_screen() -> void:
	if _screen != null:
		_screen.queue_free()
		_screen = null


# --- actions -------------------------------------------------------------------------------

func toggle_pause() -> void:
	Game.paused = not Game.paused
	_refresh()


func set_speed(s: int) -> void:
	if Game.set_speed(s):
		Game.paused = false
	else:
		var why := Game.speeds.reason(s)
		toast("%d× speed: %s" % [s, why if not why.is_empty() else "buy it first. Open the speed panel in the battle bar."], "lock")
	_refresh()


## Keys and lane tabs lead here, so a closed lane answers in the same words everywhere.
func select_lane(l: int) -> void:
	if not Game.select_lane(l):
		toast("Lane %d unlocks at wave %d. You have cleared wave %d." % [l + 1, int(Content.balance.lanes.unlock_waves[l]), Game.state.best_wave_ever], "lock")
	else:
		field.focus_lane(l)


func use_skill(id: String) -> void:
	if Game.use_skill(id):
		Audio.play({"rally": "rally", "star": "star", "mend": "heal"}[id])
	else:
		Audio.play("deny")


func _on_wave_done(w: int) -> void:
	if w == Game.state.best_wave_ever:
		for t: Dictionary in Content.themes.values():
			if t.unlock.has("wave") and int(t.unlock.wave) > w + 1 - maxi(1, Game.last_stride) and int(t.unlock.wave) <= w + 1:
				toast("New theme: %s\nSystem, then Themes" % t.name, "unlock")
	Audio.play("wave_clear", 0.6)
	if Game.last_stride > 1:
		toast("Stride: %d waves at once" % Game.last_stride, "info")
	if Waves.realm_span(w).y == w and w == Game.state.best_wave_ever:
		banner("%s is safe" % Waves.realm_name(w))


## A turning point: one card that leaves by itself and never stops the battle.
func _on_milestone(id: String) -> void:
	var m: Dictionary = {}
	for x: Dictionary in Content.milestones:
		if x.id == id: m = x
	if m.is_empty(): return
	Audio.play("achievement")
	if _milestone != null and is_instance_valid(_milestone): _milestone.queue_free()
	var p := PanelContainer.new()
	_milestone = p
	p.add_theme_stylebox_override("panel", _panel_box(UI.CARD, 14, 22, 14))
	p.set_anchors_preset(Control.PRESET_CENTER_TOP)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.offset_top = 118
	p.custom_minimum_size.x = 480
	stage.add_child(p)
	var v := UI.vbox(6)
	p.add_child(v)
	var t := UI.head("Wave %s: %s" % [NumberFormat.group(int(m.wave)), m.name], 27)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var x := UI.para(m.text, 20)
	x.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(x)
	var r := UI.hbox(10)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(r)
	for k: String in m.rewards:
		r.add_child(UI.icon(k, 28))
		r.add_child(UI.label("+" + NumberFormat.group(int(m.rewards[k])), 20, UI.GREEN.darkened(0.15), true))
	var h := UI.hbox(10)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(h)
	h.add_child(UI.button("Good", func() -> void: p.queue_free()))
	h.add_child(UI.button("Open the Journal", func() -> void:
		p.queue_free()
		open("journal"), "Green"))
	var tw := p.create_tween()
	tw.tween_interval(14.0)
	tw.tween_property(p, "modulate:a", 0.0, 0.5)
	tw.tween_callback(p.queue_free)


## Relic Delves: the next room is the player's choice. The battle waits.
func _doors(options: Array) -> void:
	var d := Dialog.open(self, "Three doors", 760)
	var top := UI.para("Room %d of %d comes next. The last room is guarded." % [int(Game.modes.run.step) + 1, int(Content.modes.delve.steps)], 19, UI.soft())
	top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.content.add_child(top)
	for i in options.size():
		var r: Dictionary = options[i]
		var c := UI.card(UI.CARD, UI.LINE, 12)
		d.content.add_child(c)
		var h := UI.hbox(12)
		c.add_child(h)
		h.add_child(UI.icon(r.icon, 40, UI.TERRA if r.kind == "fight" else UI.GREEN))
		var v := UI.vbox(0)
		h.add_child(v)
		v.add_child(UI.head(r.name, 22))
		v.add_child(UI.para(r.text, 18, UI.soft()))
		h.add_child(UI.button("Enter", func() -> void:
			d.close()
			Game.choose(i), "Terra" if r.kind == "fight" else "Green"))


func _on_achievement(id: String) -> void:
	for a: Dictionary in Content.achievements:
		if a.id == id:
			toast("Achievement: %s\n%s" % [a.name, AchievementService.reward_text(a)], "achievement")


func banner(t: String, k: Color = Color("#fff7e6")) -> void:
	_banner.text = t
	_banner.add_theme_color_override("font_color", k if k != UI.TERRA else Color("#ffc9a8"))
	var tw := create_tween()
	_banner.modulate.a = 1.0
	tw.tween_interval(1.7)
	tw.tween_property(_banner, "modulate:a", 0.0, 0.6)


func toast(t: String, kind: String = "info") -> void:
	for c in _toasts.get_children():
		if c.get_meta("text", "") == t:
			return
	var k: Color = {"warn": UI.RED, "unlock": UI.GREEN, "achievement": UI.GOLD, "lock": UI.SOFT}.get(kind, UI.BROWN)
	var p := PanelContainer.new()
	p.set_meta("text", t)
	p.add_theme_stylebox_override("panel", _panel_box(UI.CARD, 10, 12, 8))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := UI.hbox(10)
	p.add_child(h)
	h.add_child(UI.icon({"warn": "g_warn", "unlock": "g_bell", "achievement": "g_star", "lock": "g_lock"}.get(kind, "g_info"), 26, k))
	h.add_child(UI.para(t, 19))
	_toasts.add_child(p)
	while _toasts.get_child_count() > 3:
		var old := _toasts.get_child(0)
		_toasts.remove_child(old)
		old.queue_free()
	if kind in ["warn", "lock"]: Audio.play("deny")
	elif kind == "unlock": Audio.play("unlock")
	elif kind == "achievement": Audio.play("achievement")
	var tw := create_tween()
	tw.tween_interval(5.5 if kind != "info" else 3.2 + t.length() * 0.02)
	tw.tween_property(p, "modulate:a", 0.0, 0.4)
	tw.tween_callback(p.queue_free)


# --- refresh ---------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if Game.sim == null:
		return
	_t += delta
	_slow += delta
	_bars()
	if _t >= 0.12:
		_t = 0.0
		_refresh()
	if _slow >= 0.7:
		_slow = 0.0
		_refresh_slow()


func _bars() -> void:
	var b := Game.boss()
	var sim := Game.sim
	if _boss_box.visible != (b != null):
		_boss_box.visible = b != null
	if b != null:
		_boss_bar.value = b.frac
	var g := sim.gate_hp.ratio(sim.gate_max)
	if absf(_gate.value - g) > 0.002:
		_gate.value = g
	for id: String in _skills:
		var cd: float = Game.skill_cd[id]
		var c: ColorRect = _skills[id][1]
		c.visible = cd > 0.0
		if cd > 0.0:
			c.anchor_top = 1.0 - cd / float(Game.SKILLS[id].cd)
			UI.set_text(_skills[id][2], str(ceili(cd)))
		else:
			UI.set_text(_skills[id][2], "")
	for v: Array in _squad_views:
		var f: SimUnits.Fighter = v[0]
		var bar: ProgressBar = v[1]
		var r := f.hp.ratio(f.max_hp) if f.alive else 0.0
		if absf(bar.value - r) > 0.004:
			bar.value = r
		var dim := Color.WHITE if f.alive else Color(0.55, 0.5, 0.5)
		if (v[2] as Control).modulate != dim:
			(v[2] as Control).modulate = dim
		UI.set_text(v[3], "" if f.alive else str(ceili(f.revive)))


func _refresh() -> void:
	var s := Game.state
	var sim := Game.sim
	if s == null or sim == null:
		return
	for id: String in _money:
		var v := Game.economy.balance(id)
		var m: Array = _money[id]
		if m[1] == null or not v.eq(m[1]):
			m[1] = v
			UI.set_text(m[0], UI.num(v.floorb() if v.lt(BigNum.of(1000)) else v))
	UI.set_text(_rate, "+%s/s" % UI.num(Game.idle.coins_per_second()))
	var main := Game.mode == "main"
	var total := maxi(1, sim.wave.spawns.size() if sim.wave != null else 1)
	var alive := 0
	for e in sim.enemies:
		if e.alive and not e.boss:
			alive += 1
	var left := maxi(0, total - sim._spawn_i) + alive
	_wave_bar.value = clampf(1.0 - left / float(total), 0.0, 1.0) if Game.mode != "training" else 1.0
	if main:
		var boss_in := Waves.next_boss(s.wave) - s.wave
		UI.set_text(_wave_title, "Wave %s" % NumberFormat.group(s.wave))
		var over := Game.skies.current()
		var realm: String = Waves.realm_name(s.wave) if over.is_empty() else over.name
		var extra := "Boss wave" if boss_in == 0 else "Boss in %d" % boss_in
		if sim.phase == CombatSim.Phase.FAILED: extra = "Regrouping"
		elif sim.enraged(): extra = "Enraged!"
		elif Game.hold: extra = "Holding. Press Next wave when ready"
		elif not Waves.rule(s.wave).is_empty(): extra = Waves.rule(s.wave).name
		elif boss_in == 0 and not Waves.boss_affix(s.wave).is_empty(): extra = "%s boss" % Waves.boss_affix(s.wave).name
		UI.set_text(_wave_sub, "%s  ·  %s" % [realm, extra])
		if _tip_wave != s.wave:
			_tip_wave = s.wave
			UI.tip(_wave_sub, "\n".join([Waves.realm_name(s.wave) if not over.is_empty() else "", over.get("rule_text", ""), (Waves.rule(s.wave) if boss_in > 0 else Waves.boss_affix(s.wave)).get("text", "")].filter(func(t: String) -> bool: return not t.is_empty())))
	else:
		var run: Dictionary = Game.modes.run
		UI.set_text(_wave_title, Content.modes[Game.mode].name)
		var sub := ""
		match Game.mode:
			"endless": sub = "Wave %d  ·  best %d" % [run.get("step", 1), int(Game.modes.progress("endless").get("best", 0))]
			"boss_rush": sub = "Boss %d of %d" % [run.get("step", 1), run.get("order", []).size()]
			"survival":
				var hs := Game.modes.hardships()
				sub = "%s of 10:00  ·  %s" % [NumberFormat.clock(run.get("time", 0.0)), hs[-1].name if hs.size() > 0 else "No hardship yet"]
				_wave_bar.value = float(run.get("time", 0.0)) / 600.0
			"challenge": sub = "%s  ·  wave %d of %d" % [Game.modes.challenge(run.arg).get("name", ""), run.get("step", 1), int(Game.modes.challenge(run.arg).get("waves", 1))]
			"contracts", "festival", "tale": sub = "%s  ·  wave %d of %d" % [run.offer.name, run.get("step", 1), int(run.offer.waves)]
			"hunt": sub = " and ".join(run.champion.traits.map(func(x: Dictionary) -> String: return x.name))
			"rift": sub = "Surge %d of %d  ·  %s%s" % [run.get("step", 1), int(Content.modes.rift.steps), run.get("surge", ""), "" if run.get("three", false) else ", heaviest in lane %d" % (int(run.get("lean", 0)) + 1)]
			"delve": sub = "Room %d of %d  ·  %s" % [run.get("step", 1), int(Content.modes.delve.steps), run.get("room", {}).get("name", "")]
			"citadel": sub = "Floor %d  ·  %s  ·  %d s left" % [int(run.get("floor0", 0)) + int(run.get("step", 1)), run.get("hour", {}).get("name", ""), maxi(0, ceili(float(run.limit) - sim.wave_time))]
			"gauntlet": sub = "Boss %d" % run.get("step", 1)
			"crucible": sub = "Wave %d  ·  %s" % [run.get("step", 1), " and ".join(run.get("pair", []).map(func(x: Dictionary) -> String: return x.name))]
			"training": sub = "Damage per second: " + UI.num(sim.observed_dps(15))
		UI.set_text(_wave_sub, sub)
		if _tip_wave != -int(run.get("step", 1)) - 1:
			_tip_wave = -int(run.get("step", 1)) - 1
			UI.tip(_wave_sub, "\n".join(run.get("pair", []).map(func(x: Dictionary) -> String: return "%s: %s" % [x.name, x.text])))
	var b := Game.boss()
	if b != null:
		UI.set_text(_boss_name, b.def.name)
		UI.set_text(_boss_hp, UI.num(b.hp))
		var ph: Dictionary = b.def.phases[mini(b.brain.phase, b.def.phases.size() - 1)] if b.brain != null else {}
		var t := "%s: %s" % [ph.get("name", ""), ph.get("text", "")]
		var now: String = b.brain.describe() if b.brain != null else ""
		UI.set_text(_boss_text, t + ("\n" + now if not now.is_empty() else ""))
		var left_t := float(Content.balance.wave.enrage_at) - sim.wave_time
		if left_t < 20.0 and left_t > 0.0:
			_boss_text.text += "\nEnrages in %d s" % ceili(left_t)
	UI.set_text(_gate_text, "Gate %s" % UI.num(sim.gate_hp))
	UI.set_text(_dps, "DPS " + UI.num(sim.observed_dps(int({"5s": 5, "15s": 15, "60s": 60, "encounter": 60}[Settings.get_value("game.dps_window")]))))
	var eff := Game.effective_speed()
	var slow := Game.reached_speed < eff * 0.93 and not Game.paused
	var st := "%d×" % Game.speed if not slow else "%d× (%.1f)" % [Game.speed, Game.reached_speed]
	if _speed.text != st:
		_speed.text = st
		_speed.tooltip_text = "Battle speed. Press for the other speeds." + ("\nThis computer keeps up with %.1f× right now." % Game.reached_speed if slow else "")
	UI.look(_speed, "On" if _speeds != null and _speeds.visible else "")
	UI.look(_pause, "On" if Game.paused else "")
	_pause.change_face(UI.tex("g_play" if Game.paused else "g_pause"))
	_pause.tooltip_text = "%s (%s)" % ["Resume" if Game.paused else "Pause", Settings.key_name("pause")]
	var auto: bool = Settings.get_value("game.auto_wave")
	UI.look(_auto, "On" if auto else "")
	for c: Control in [_auto, _next, _prev]:
		c.visible = main
	_leave.visible = not main
	_prev.disabled = s.wave <= 1
	_next.text = "Next wave" if not Game._advance else "After this wave"
	_next.disabled = Game._advance
	if _squad_dirty:
		_squad_dirty = false
		_build_squad.call_deferred()
	_fps.visible = Settings.get_value("graphics.show_fps")
	if _fps.visible:
		_fps.text = "%d fps" % Engine.get_frames_per_second()


## The strip shows the selected lane, so a full company does not cover the field.
func _lane_fighters() -> Array:
	var l := mini(Game.state.lane_sel, Game.sim.routes.size() - 1)
	return Game.sim.fighters.filter(func(f: SimUnits.Fighter) -> bool: return f.lane == l)


func _build_squad() -> void:
	UI.clear(_squad)
	_squad_views.clear()
	_squad.visible = not Settings.get_value("general.compact_hud")
	if Game.sim == null:
		return
	for f in _lane_fighters():
		var b := Button.new()
		b.theme_type_variation = "RailButton"
		b.custom_minimum_size = Vector2(56, 62)
		b.tooltip_text = "%s, level %d" % [f.st.def.name, int(Game.state.fighters[f.id].level)]
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		Motion.wire(b)
		b.pressed.connect(func() -> void: open("fighters", f.id))
		var i := UI.face(f.id, 50)
		i.position = Vector2(3, 2)
		b.add_child(i)
		var bar := UI.bar(UI.GREEN, 7)
		bar.position = Vector2(4, 52)
		bar.size = Vector2(48, 7)
		bar.custom_minimum_size = Vector2(48, 7)
		b.add_child(bar)
		var l := UI.on_dark(UI.label("", 24, null, true))
		l.set_anchors_preset(Control.PRESET_FULL_RECT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_child(l)
		_squad.add_child(b)
		_squad_views.append([f, bar, i, l])


func _refresh_slow() -> void:
	var s := Game.state
	if s == null or Game.sim == null:
		return
	var here := _lane_fighters()
	if _squad_views.size() != here.size() or (not here.is_empty() and _squad_views[0][0] != here[0]):
		_squad_dirty = true
	for id: String in _money:
		if id != "coins":
			(_money[id][2] as Control).visible = s.lifetime.has(id)
			(_money[id][2] as Control).tooltip_text = "%s\n%s\nFrom: %s\nFor: %s" % [Content.currency_name(id), Content.currencies[id].text, ", ".join(Content.currencies[id].sources), ", ".join(Content.currencies[id].sinks)]
	(_money["coins"][2] as Control).tooltip_text = "Coins: %s\n%s\nRight-click to copy the exact value" % [NumberFormat.fmt(Game.economy.balance("coins"), 2, 2), Content.currencies.coins.text]
	Tutorial.advance()
	var c := Tutorial.card()
	UI.set_text(_goal_title, c.title)
	UI.set_text(_goal_text, c.text)
	_goal_go.visible = not (c.screen as String).is_empty()
	_goal_text.visible = not _goal_small
	_goal_row.visible = not _goal_small
	_goal.custom_minimum_size.x = 200 if _goal_small else 286
	_goal_min.change_face(UI.tex("g_plus" if _goal_small else "g_minus"))
	_goal_skip.visible = c.has("lesson")
	_place_top(c)
	_goal.reset_size()
	var ago := int(Time.get_unix_time_from_system()) - Game.saves.last_saved
	UI.set_text(_saved, "Saved" if ago < 4 else "")
	_fit_top()
	_dot("fighters", _can_level())
	_dot("upgrades", _can_upgrade())
	_dot("headquarters", Content.hq_order.any(func(i: String) -> bool: return Game.build.hq_unlocked(i) and Game.build.hq_level(i) < int(Content.hq[i].max) and Game.economy.can_afford(Game.build.hq_cost(i))))
	_dot("research", Game.research.open() and s.research_queue.size() < Game.research.desks() and Content.research.keys().any(func(i: String) -> bool:
		return Game.research.lock_reason(i).is_empty() and Game.research.running(i).is_empty() and Game.economy.can_afford(Game.research.cost(i))))
	_dot("expeditions", s.expeditions.any(func(e: Dictionary) -> bool: return float(e.left) <= 0.0) or Game.trips.waiting() > 0)
	_dot("prestige", Game.prestige.missing("rebirth").is_empty() and (s.rebirths_total == 0 or Game.prestige.worth_it()))
	_dot("formation", Game.fighters.deployed().size() < mini(Game.fighters.deploy_limit(), s.fighters.size()))
	_dot("buildings", _can_build())
	_dot("wayside", not Game.wayside.offer().is_empty())
	_dot("events", Game.festivals.fresh())
	_dot("orders", Game.orders.open() and s.orders.is_empty() and s.stat_int("orders") == 0)
	_dot("plans", Game.plans.any_known() and s.plan.is_empty() and s.plans.is_empty())
	for g: String in _dots:
		var on: bool = Pages.GROUPS[g][2].any(func(p: String) -> bool: return _note_dots.get(p, false))
		if _dots[g].visible != on: _dots[g].visible = on
	for b in _subnav.get_children():
		var d := b.get_child(b.get_child_count() - 1)
		if d is Panel and d.has_meta("page"): (d as Panel).visible = _note_dots.get(d.get_meta("page"), false)


## With a panel open there is less room: only lessons stay, and the wave card moves beside them.
func _place_top(c: Dictionary) -> void:
	var lesson := c.has("lesson")
	_goal.visible = Game.mode == "main" and (lesson or (current.is_empty() and not Settings.get_value("general.compact_hud")))
	var x := 148.0 if _goal.visible and not current.is_empty() else 0.0
	_top.offset_left = x
	_top.offset_right = x
	_boss_box.custom_minimum_size.x = 500 if x > 0.0 else 560


func _dot(id: String, on: bool) -> void:
	_note_dots[id] = on


func _can_level() -> bool:
	if Game.fighters.any_affordable(): return true
	for id: String in Game.state.fighters:
		if Game.fighters.can_evolve(id) or Game.fighters.can_ascend(id): return true
	return Game.fighters.deployed().any(func(i: String) -> bool: return Game.fighters.level_affordable(i) >= 5)


func _can_upgrade() -> bool:
	for f: String in Content.families:
		if Game.upgrades.family_unlocked(f) and Game.upgrades.rank(f, 1) == 0 and Game.economy.can_afford(Game.upgrades.cost(f, 1)):
			return true
	return false


func _can_build() -> bool:
	for lane in Game.fighters.lanes_open():
		for p in Game.build.plots_open():
			if Game.build.structure_at(lane, p).is_empty():
				for t: String in Content.structures:
					if Game.build.unlocked(t) and Game.economy.can_afford(Game.build.cost(t, 0)):
						return true
	return false
