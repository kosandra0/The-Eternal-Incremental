class_name Tray
extends CanvasLayer
## The game beside the clock: an icon in the system tray, and a small card with the live battle, the wave and the earnings.
## The card is the game's own window, made small. So there is only one picture to draw, and none at all while the card is hidden.

const CARD := Vector2(380, 656)
const VIEW := 212.0					# height of the live picture at the top of the card
const HEAD := 74.0					# so much of it lies behind the sign with the wave
const IDLE_FPS := 30				# the battle goes on at this pace while nothing is shown

static var it: Tray
static var on := false				# the big window is put away

var root: GameRoot
var icon: StatusIndicator
var open := false					# the card is shown
var _card: Control
var _ui := {}
var _money: HBoxContainer
var _was := {}						# the window before
var _start := {}					# counters when the game went to the tray
var _note := ""
var _note_icon := "g_info"
var _t := 0.0
var _look := Vector2(-4, 0)
var _settle := 0.0					# seconds until the window has surely followed


static func possible() -> bool:
	return DisplayServer.has_feature(DisplayServer.FEATURE_STATUS_INDICATOR)


func _init(r: GameRoot) -> void:
	root = r
	layer = 80
	name = "Tray"


func _ready() -> void:
	it = self
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	if possible():
		icon = StatusIndicator.new()
		icon.icon = load("res://assets/icons/app_icon.png")
		icon.tooltip = "The Eternal-Incremental"
		icon.pressed.connect(_on_icon)
		add_child(icon)
		_show_icon()
	Events.settings_changed.connect(func(k: String) -> void:
		if k in ["general.tray_icon", "general.*"]: _show_icon())
	Events.toast.connect(note)
	Events.boss_defeated.connect(func(id: String, _f: bool) -> void: note("%s is defeated" % Content.bosses[id].name, "unlock"))
	Events.wave_failed.connect(func(w: int) -> void: note("The gate fell at wave %d. The battle goes on." % w, "warn"))
	Events.achievement_unlocked.connect(func(id: String) -> void:
		for a: Dictionary in Content.achievements: if a.id == id: note("Achievement: " + a.name, "achievement"))
	Events.run_choice.connect(func(_o: Array) -> void: note("A choice is waiting for you in the game.", "warn"))
	Events.run_finished.connect(func(r: Dictionary) -> void: note(str(r.headline), "unlock"))


func _exit_tree() -> void:
	if on: leave()
	if it == self: it = null


func _show_icon() -> void:
	if icon != null: icon.visible = on or Settings.get_value("general.tray_icon")


## The newest thing worth telling, shown on the card.
func note(t: String, kind: String = "info") -> void:
	if not on or kind == "lock": return
	_note = t.replace("\n", " · ")
	_note_icon = {"warn": "g_warn", "unlock": "g_bell", "achievement": "g_star"}.get(kind, "g_info")
	_paint_note()


func _on_icon(button: int, at: Vector2i) -> void:
	if not button in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]: return
	if not on:
		to_front()
	elif open: hide_card()
	else: show_card(at)


## Brings the big window forward.
static func to_front() -> void:
	var w := (Engine.get_main_loop() as SceneTree).root
	if w.mode == Window.MODE_MINIMIZED: w.mode = Window.MODE_WINDOWED if Settings.get_value("graphics.window_mode") == "windowed" else Window.MODE_FULLSCREEN
	w.grab_focus()


# --- going and coming back ----------------------------------------------------------------------

func enter(show_it: bool) -> void:
	if on: return
	var w := get_window()
	if w.mode == Window.MODE_MINIMIZED: to_front()
	on = true
	var s := Game.state
	_start = {"time": Time.get_ticks_msec(), "waves": s.stat_big("waves"), "kills": s.stat_big("kills"), "money": s.lifetime.duplicate()}
	_note = ""
	_was = {"mode": w.mode, "pos": w.position, "size": w.size, "min": w.min_size, "fps": Engine.max_fps, "scale": w.content_scale_mode, "factor": w.content_scale_factor,
		"bars": root.clean, "focus": root.field.cam.goal, "dist": root.field.cam.want, "shift": root.field.cam.shift, "scale3": w.scaling_3d_scale}
	root.ui.visible = false
	root.ui.process_mode = Node.PROCESS_MODE_DISABLED
	TitleBar.stow(true)
	_build()
	visible = true
	_show_icon()
	if DisplayServer.get_name() != "headless":
		w.mode = Window.MODE_WINDOWED
		w.min_size = Vector2i(1, 1)
		w.borderless = true
		w.always_on_top = true
		w.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		w.content_scale_factor = zoom()
		w.scaling_3d_scale = 1.0
	Audio.hush(not Settings.get_value("general.tray_sound"))
	if Game.saves != null: Game.save_now("tray")
	if show_it: show_card()
	else: hide_card()
	_refresh()


func leave() -> void:
	if not on: return
	_rest(false)
	on = false
	open = false
	visible = false
	Audio.hush(false)
	var w := get_window()
	if DisplayServer.get_name() != "headless" and w != null:
		if w.mode == Window.MODE_MINIMIZED: w.mode = Window.MODE_WINDOWED
		DisplayServer.window_set_taskbar_progress_state(DisplayServer.PROGRESS_STATE_NOPROGRESS)
		w.always_on_top = false
		w.content_scale_mode = _was.scale
		w.content_scale_factor = _was.factor
		w.borderless = TitleBar.wanted()
		w.size = _was.size
		w.position = _was.pos
		w.min_size = _was.min
		if _was.mode != Window.MODE_WINDOWED: w.mode = _was.mode
		w.scaling_3d_scale = _was.scale3
	Engine.max_fps = _was.fps
	var c := root.field.cam
	c.goal = _was.focus
	c.want = _was.dist
	c.shift = _was.shift
	c.v_offset = 0.0
	root.ui.process_mode = Node.PROCESS_MODE_INHERIT
	root.ui.visible = true
	TitleBar.stow(false)
	TitleBar.round_off()
	if _card != null: _card.queue_free()
	_card = null
	_show_icon()
	if is_inside_tree() and w != null:
		w.grab_focus()
		var t := summary()
		if not t.is_empty(): root.hud.toast(t, "info")


## What happened since the game went to the tray, in one line.
func summary() -> String:
	var waves := (Game.state.stat_big("waves") as BigNum).sub(_start.waves)
	if waves.signum() <= 0: return ""
	var t := "In the tray for %s: %s wave%s" % [NumberFormat.duration(seconds()), UI.num(waves), "" if waves.to_float() == 1.0 else "s"]
	var g := gained()
	if g.has("coins"): t += ", %s Coins" % UI.num(g.coins)
	return t


func seconds() -> float: return (Time.get_ticks_msec() - int(_start.time)) / 1000.0


## Currencies earned since the game went to the tray.
func gained() -> Dictionary:
	var out := {}
	for id: String in Content.currencies:
		var d := (Game.state.lifetime.get(id, BigNum.ZERO) as BigNum).sub(_start.money.get(id, BigNum.ZERO))
		if d.signum() > 0: out[id] = d
	return out


## Interface size of the screen: 1.25 on a screen set to 125 %.
static func zoom() -> float:
	return clampf(DisplayServer.screen_get_dpi((Engine.get_main_loop() as SceneTree).root.current_screen) / 96.0, 1.0, 3.0)


## Where the card goes: above the icon, always fully on the screen and clear of the taskbar.
static func place(size: Vector2i, anchor: Vector2i, usable: Rect2i) -> Vector2i:
	var m := 12
	var p := Vector2i(anchor.x - size.x / 2, anchor.y - size.y - m)
	return p.clamp(usable.position + Vector2i(m, m), (usable.end - size - Vector2i(m, m)).max(usable.position))


func show_card(at: Vector2i = Vector2i(-1, -1)) -> void:
	if not on: return
	open = true
	_settle = 0.5
	_rest(false)
	var w := get_window()
	if DisplayServer.get_name() != "headless":
		var size := Vector2i(CARD * zoom())
		var a := at
		var r: Rect2 = icon.get_rect() if icon != null else Rect2()
		if r.has_area(): a = Vector2i(r.get_center())
		var scr := DisplayServer.get_screen_from_rect(Rect2(a, Vector2.ONE)) if a.x >= 0 else DisplayServer.get_primary_screen()
		if scr < 0: scr = DisplayServer.get_primary_screen()
		var use := DisplayServer.screen_get_usable_rect(scr)
		if a.x < 0: a = use.end
		if w.mode != Window.MODE_WINDOWED: w.mode = Window.MODE_WINDOWED
		w.size = size
		w.position = place(size, a, use)
		w.min_size = size
		TitleBar.round_off()
	Engine.max_fps = 60 if int(_was.fps) == 0 else mini(60, int(_was.fps))
	_refresh()
	_aim(true)


func hide_card() -> void:
	open = false
	Settings.set_value("general.tray_seen", true)
	if DisplayServer.get_name() != "headless":
		get_window().mode = Window.MODE_MINIMIZED		# the engine keeps a button on the taskbar: it shows the progress of the wave and opens the game
		_settle = 0.5
	_rest(true)


## Nothing is drawn while nobody can see it; the battle itself goes on.
func _rest(quiet: bool) -> void:
	root.field.resting = quiet
	if quiet: Engine.max_fps = IDLE_FPS
	if DisplayServer.get_name() != "headless": RenderingServer.render_loop_enabled = not quiet


# --- the card -------------------------------------------------------------------------------------

func _build() -> void:
	_ui.clear()
	_card = Control.new()
	_card.name = "Card"
	_card.theme = UI.make_theme()
	_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card)
	_build_head()
	var p := PanelContainer.new()		# below the live picture: a sheet with three parts
	var s := UI.sheet(UI.PAPER, 20, 14, 14)
	s.corner_radius_bottom_left = 0
	s.corner_radius_bottom_right = 0
	p.add_theme_stylebox_override("panel", s)
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	p.offset_top = VIEW
	_card.add_child(p)
	var v := UI.vbox(10)
	p.add_child(v)
	# the battle
	var two := UI.hbox(10)
	v.add_child(two)
	two.add_child(_gauge("field", "pg_battle", "Enemies", UI.TERRA))
	two.add_child(_gauge("gate", "pg_gate", "Gate", UI.GREEN))
	v.add_child(_earnings())
	# the newest event
	var n := UI.hbox(8)
	_ui.note_icon = UI.icon("g_bell", 20, UI.GOLD)
	n.add_child(_ui.note_icon)
	_ui.note = UI.para("", 16, UI.soft())
	_ui.note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ui.note.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_ui.note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ui.note.max_lines_visible = 2
	_ui.note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_ui.note.mouse_filter = Control.MOUSE_FILTER_PASS
	n.add_child(_ui.note)
	n.custom_minimum_size.y = 44
	n.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(n)
	# what can be done here
	var row := UI.hbox(8)
	v.add_child(row)
	for x: Array in [["pause", "Pause", "g_pause", _pause], ["speed", "Speed 1×", "g_up", _speed], ["sound", "Sound", "g_sound", _sound], ["quit", "Close", "g_close", _ask_quit]]:
		var b := UI.button(x[1], x[3], "Rail", x[2], 24)
		b.name = "Tray" + (x[0] as String).capitalize()
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.add_theme_font_size_override("font_size", 15)
		b.add_theme_constant_override("h_separation", 0)
		b.add_theme_stylebox_override("normal", UI.box(UI.CARD, Color(UI.LINE, 0.8), 1, 12, 4, 6))
		b.custom_minimum_size = Vector2(0, 60)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
		_ui[x[0]] = b
	_ui.quit.tooltip_text = "Save and close the game"
	var go := UI.button("Open the game", leave, "Terra", "g_play", 22)
	go.name = "TrayOpen"
	go.custom_minimum_size.y = 52
	v.add_child(go)
	_note = "Your fighters go on without you. Click the icon beside the clock to see this card." if not Settings.get_value("general.tray_seen") else "Your fighters go on without you."
	_note_icon = "g_info"
	_paint_note()


## Over the live picture: the same sign with wave, realm and progress as in the game, and the button that puts the card away.
func _build_head() -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.sheet(UI.PAPER, 16, 16, 6))
	p.set_anchors_preset(Control.PRESET_CENTER_TOP)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.offset_top = 10
	p.custom_minimum_size.x = 214
	_card.add_child(p)
	var v := UI.vbox(0)
	p.add_child(v)
	_ui.wave = UI.head("Wave", 24)
	_ui.realm = UI.label("", 15, UI.soft())
	for l: Label in [_ui.wave, _ui.realm]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	var away := UI.button("", hide_card, "Rail", "g_down", 20)
	away.name = "TrayHide"
	away.tooltip_text = "Put the card away. The battle goes on."
	away.add_theme_stylebox_override("normal", UI.sheet(UI.PAPER, 12, 4, 4))
	away.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	away.offset_left = -52
	away.offset_right = -10
	away.offset_top = 10
	away.offset_bottom = 50
	_card.add_child(away)


## Picture, name, value and bar: one of the two measures of the battle.
func _gauge(id: String, ic: String, title: String, k: Color) -> PanelContainer:
	var p := UI.card(UI.CARD, Color(UI.LINE, 0.8), 9)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := UI.vbox(5)
	p.add_child(v)
	var h := UI.hbox(7)
	v.add_child(h)
	h.add_child(UI.icon(ic, 30))
	var t := UI.vbox(-3)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	_ui[id + "_name"] = UI.label(title, 14, UI.soft())
	_ui[id] = UI.label("", 18, null, true)
	for l: Label in [_ui[id + "_name"], _ui[id]]:
		l.clip_text = true
		t.add_child(l)
	_ui[id + "_bar"] = UI.bar(k, 10)
	v.add_child(_ui[id + "_bar"])
	return p


## Coins and their income, the other finds, and what the time in the tray has brought.
func _earnings() -> PanelContainer:
	var p := UI.card(UI.CARD, Color(UI.LINE, 0.8), 10)
	var v := UI.vbox(8)
	p.add_child(v)
	var h := UI.hbox(9)
	v.add_child(h)
	h.add_child(UI.icon("coins", 38))
	_ui.coins = UI.head("0", 27)
	_ui.coins.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ui.coins.clip_text = true
	h.add_child(_ui.coins)
	var r := UI.vbox(-4)
	h.add_child(r)
	_ui.rate = UI.label("", 18, UI.GREEN, true)
	r.add_child(_ui.rate)
	r.add_child(UI.label("a minute", 14, UI.soft()))
	for l: Label in r.get_children(): l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_money = UI.hbox(6)
	_money.custom_minimum_size.y = 32
	v.add_child(_money)
	v.add_child(HSeparator.new())
	var row := UI.hbox(0)
	v.add_child(row)
	for x: Array in [["time", "In the tray"], ["waves", "Waves"], ["kills", "Defeated"]]:
		var c := UI.vbox(-3)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_ui[x[0]] = UI.label("", 18, null, true)
		for l: Label in [_ui[x[0]], UI.label(x[1], 14, UI.soft())]:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			c.add_child(l)
		row.add_child(c)
	return p


func _paint_note() -> void:
	if _card == null: return
	UI.set_text(_ui.note, _note)
	_ui.note.tooltip_text = _note
	(_ui.note_icon as TextureRect).texture = UI.tex(_note_icon)


func _pause() -> void:
	Game.paused = not Game.paused
	_refresh()


## The next of the speeds the player owns.
func _speed() -> void:
	var own: Array = Game.state.speeds.duplicate()
	if own.is_empty(): return
	own.sort()
	var i := own.find(Game.speed)
	Game.set_speed(int(own[(i + 1) % own.size()]))
	Game.paused = false
	_refresh()


func _sound() -> void:
	Settings.set_value("general.tray_sound", not Settings.get_value("general.tray_sound"))
	Audio.hush(not Settings.get_value("general.tray_sound"))
	_refresh()


## Closing asks once more, on the same button.
func _ask_quit() -> void:
	if _ui.quit.has_meta("sure"):
		Game.close()
		return
	_ui.quit.set_meta("sure", true)
	_ui.quit.text = "Sure?"
	await get_tree().create_timer(3.0).timeout
	if _card != null and is_instance_valid(_ui.quit):
		_ui.quit.remove_meta("sure")
		_ui.quit.text = "Close"


func _process(delta: float) -> void:
	if not on or Game.state == null or Game.sim == null: return
	_t += delta
	_settle = maxf(0.0, _settle - delta)
	if _settle == 0.0 and DisplayServer.get_name() != "headless":
		match answer(open, get_window().mode == Window.MODE_MINIMIZED):
			"hide": hide_card()
			"leave":
				leave()
				return
	if open: _aim(false)
	if _t < 0.25: return
	_t = 0.0
	_refresh()


## The camera of the card follows the fight: the foremost enemies that somebody is fighting, or the fighters themselves.
func _aim(snap: bool) -> void:
	var sim := Game.sim
	var c := root.field.cam
	var want := Vector2(-6, 0)
	var n := 0
	var sum := Vector2.ZERO
	for f in sim.fighters:
		if f.alive:
			sum += f.pos
			n += 1
			if f.target != null and f.target.alive:
				sum += f.target.pos
				n += 1
	if n > 0: want = sum / n
	_look = want if snap else _look.lerp(want, 0.03)
	c.look_at_point(_look, 34.0)
	c.shift = 0.0
	# the sheet covers the lower part, so the middle of the picture moves up into the free part
	c.v_offset = -c.dist * tan(deg_to_rad(c.fov * 0.5)) * (1.0 - (VIEW + HEAD) / CARD.y)
	if snap:
		c.focus = c.goal
		c.dist = c.want


func _refresh() -> void:
	if Game.state == null or Game.sim == null: return
	var sim := Game.sim
	var wave: int = sim.wave.index if sim.wave != null else Game.state.wave
	var per_min := Game.tracker.rate("coins").mulf(60.0)
	if icon != null:
		var tip := "The Eternal-Incremental\nWave %d%s\n%s Coins a minute" % [wave, " (paused)" if Game.paused else "", UI.num(per_min)]
		if icon.tooltip != tip: icon.tooltip = tip
	if on and DisplayServer.get_name() != "headless":
		DisplayServer.window_set_taskbar_progress_state(DisplayServer.PROGRESS_STATE_PAUSED if Game.paused else DisplayServer.PROGRESS_STATE_NORMAL)
		DisplayServer.window_set_taskbar_progress_value(progress())
	if not open or _card == null: return
	UI.set_text(_ui.wave, "Wave %d" % wave)
	var b := Game.boss()
	var realm: String = Content.modes[Game.mode].name if Game.mode != "main" and Content.modes.has(Game.mode) else Content.realms[Content.realm_index(maxi(1, wave))].name
	UI.set_text(_ui.realm, realm + (" · paused" if Game.paused else ""))
	if b != null:
		UI.set_text(_ui.field_name, "Boss")
		UI.set_text(_ui.field, Content.bosses[b.id].name)
		_ui.field_bar.value = b.frac
	else:
		var all := maxi(1, sim.wave.spawns.size() if sim.wave != null else 1)
		var left := enemies_left()
		UI.set_text(_ui.field_name, "Enemies")
		UI.set_text(_ui.field, "Wave cleared" if left == 0 else "%d left" % left)
		_ui.field_bar.value = clampf(float(left) / all, 0.0, 1.0)
	var g := clampf(sim.gate_hp.ratio(sim.gate_max), 0.0, 1.0)
	UI.set_text(_ui.gate, "%d%%" % roundi(g * 100.0))
	_ui.gate_bar.value = g
	UI.set_text(_ui.coins, UI.num(Game.economy.balance("coins")))
	UI.set_text(_ui.rate, "+" + UI.num(per_min))
	UI.set_text(_ui.time, NumberFormat.duration(seconds()))
	UI.set_text(_ui.waves, UI.num((Game.state.stat_big("waves") as BigNum).sub(_start.waves)))
	UI.set_text(_ui.kills, UI.num((Game.state.stat_big("kills") as BigNum).sub(_start.kills)))
	var got := gained()
	var key := str(got.keys())
	if _money.get_meta("key", "-") != key:
		_money.set_meta("key", key)
		UI.clear(_money)
		for id: String in got.keys().slice(0, 4):
			var h := UI.pill(id, 20, "", 15)
			h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.set_meta("id", id)
			h.tooltip_text = Content.currency_name(id) + " earned in the tray"
			_money.add_child(h)
		if got.is_empty(): _money.add_child(UI.label("What you earn here is counted from now on.", 15, UI.soft()))
	for h in _money.get_children():
		if h.has_meta("id") and got.has(h.get_meta("id")): UI.set_text(h.get_meta("label"), "+" + UI.num(got[h.get_meta("id")]))
	_face(_ui.pause, "g_play" if Game.paused else "g_pause", "Go on" if Game.paused else "Pause")
	_ui.pause.tooltip_text = "The battle stands still" if Game.paused else "Stop the battle for a while"
	_ui.speed.text = "Speed %d×" % Game.speed
	_ui.speed.tooltip_text = "Change to the next battle speed you own"
	var loud: bool = Settings.get_value("general.tray_sound")
	_face(_ui.sound, "g_sound" if loud else "g_mute", "Sound on" if loud else "Silent")
	_ui.sound.tooltip_text = "Sound while the game is in the tray"


func _face(b: GameButton, ic: String, text: String) -> void:
	b.change_face(UI.tex(ic))
	b.face.id = ic
	b.text = text


## How much of the wave, or of its boss, is done.
static func progress() -> float:
	var b := Game.boss()
	if b != null: return clampf(1.0 - b.frac, 0.0, 1.0)
	if Game.sim == null or Game.sim.wave == null: return 0.0
	return clampf(1.0 - float(enemies_left()) / maxi(1, Game.sim.wave.spawns.size()), 0.0, 1.0)


## The button on the taskbar can bring the window back or put it away without asking the tray: follow it.
static func answer(is_open: bool, minimized: bool) -> String:
	if is_open and minimized: return "hide"
	if not is_open and not minimized: return "leave"
	return ""


## Enemies of this wave that still have to be defeated.
static func enemies_left() -> int:
	var sim := Game.sim
	if sim == null or sim.wave == null: return 0
	var n := 0
	for e in sim.enemies: if e.alive: n += 1
	return n + sim.waiting_enemies()
