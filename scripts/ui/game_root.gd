class_name GameRoot
extends Node
## The playing screen: battlefield, floating numbers, HUD, dialogs and input.

var field: Battlefield
var layer: CanvasLayer
var ui: Control
var hud: Hud
var numbers: TextLayer
var _drag := false
var _moved := 0.0
var _away_paused := false
var clean := false				# the interface is hidden: only the field and one eye button
var _eye: GameButton
signal shown


func _ready() -> void:
	Game.arrive()
	field = Battlefield.new()
	add_child(field)
	field.picked.connect(func(k: String, a: Variant, b: Variant) -> void:
		if not clean: _on_picked(k, a, b))
	Events.run_choice.connect(func(_o: Array) -> void: set_clean(false))
	layer = CanvasLayer.new()
	add_child(layer)
	_build_ui()
	add_child(Tray.new(self))
	Game.closing = _on_close
	Events.open_screen.connect(_open)
	Events.boss_defeated.connect(_on_boss)
	Events.run_finished.connect(_on_run)
	Events.prestige_committed.connect(_on_prestige)
	Events.fighter_recruited.connect(func(_i: String) -> void: Audio.play("recruit"))
	Events.settings_changed.connect(func(k: String) -> void:
		if k in ["general.text_size", "accessibility.large_text", "accessibility.high_contrast", "general.compact_hud", "general.theme", "general.buttons", "general.tooltip_mode", "controls.bindings", "general.*", "accessibility.*", "controls.*"]:
			_rebuild_ui.call_deferred())
	Events.battlefield_rebuild.connect(_mood)
	Events.packs_changed.connect(func() -> void:
		field.dress()
		if UI.painted != Settings.get_value("general.theme") and UI.theme_open(Settings.get_value("general.theme")): _rebuild_ui.call_deferred())
	Events.mods_changed.connect(func() -> void: _rebuild_ui.call_deferred())
	get_window().files_dropped.connect(_dropped)
	Game.updater.found.connect(func() -> void: Game.updater.show_news(ui))
	Events.boss_phase_changed.connect(func(id: String, i: int) -> void:
		if i > 0: hud.banner(Content.bosses[id].phases[i].name))
	_mood()
	var page: String = Settings.get_value("general.startup_page")
	if page != "battlefield" and Game.state.tutorial_done:
		hud.open(page)
	if not Game.pending_report.is_empty():
		_offline(Game.pending_report)
		Game.pending_report = {}
	elif not Game.saves.recovered_from.is_empty():
		hud.toast("The last save was damaged. Your newest good backup was loaded.", "warn")


func _build_ui() -> void:
	ui = Control.new()
	ui.theme = UI.make_theme()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui)
	TitleBar.attach(ui)
	numbers = TextLayer.new()
	numbers.field = field
	ui.add_child(numbers)
	hud = Hud.new()
	hud.field = field
	ui.add_child(hud)
	hud.hide_asked.connect(func() -> void: set_clean(true))
	_eye = UI.button("", func() -> void: set_clean(false), "Rail", "g_eye", 26)
	_eye.name = "ShowButton"
	_eye.tooltip_text = "Show the interface (%s)" % Settings.key_name("hide_ui")
	_eye.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_eye.offset_left = -64
	_eye.offset_right = -12
	_eye.offset_top = 10
	_eye.offset_bottom = 58
	_eye.modulate.a = 0.55
	_eye.mouse_entered.connect(func() -> void: _eye.modulate.a = 1.0)
	_eye.mouse_exited.connect(func() -> void: _eye.modulate.a = 0.55)
	ui.add_child(_eye)
	set_clean(clean)


## Hides every panel, button, number and bar, or brings them all back. The battle goes on either way.
func set_clean(on: bool) -> void:
	clean = on
	hud.visible = not on
	numbers.visible = not on
	field.show_bars(not on)
	_eye.visible = on
	TitleBar.veil(on)
	if not on: shown.emit()



## A choice can become open (or closed) again when the save changes.
func _repaint() -> void:
	var was := UI.painted
	UI.paint()
	if UI.painted != was: _rebuild_ui.call_deferred()


func _rebuild_ui() -> void:
	if not is_inside_tree() or Game.state == null: return		# the page is being left
	var open := hud.current
	var y := hud.screen().scroll.scroll_vertical if hud.screen() != null else 0
	var arg: Variant = hud.screen().get("cat") if hud.screen() != null and open == "settings" else null
	layer.remove_child(ui)
	ui.queue_free()
	_build_ui()
	if not open.is_empty():
		hud.open(open, arg)
		await get_tree().process_frame
		if hud.screen() != null:
			hud.screen().scroll.scroll_vertical = y


## Files let go over the window: packs go where they belong.
func _dropped(files: PackedStringArray) -> void:
	for f in files:
		var is_mod := ModFiles.looks_like_mod(f)
		var r := ModFiles.take(f) if is_mod else PackFiles.take(f)
		Events.toast.emit(r[1], "unlock" if not (r[0] as String).is_empty() else "warn")
		if not is_mod and not (r[0] as String).is_empty(): Game.packs.changed()


func _mood() -> void:
	if Game.sim == null:
		return
	var r: Dictionary = Content.realms[Content.realm_index(maxi(1, Game.state.wave))]
	Audio.ambience(field.world().get("ambience", r.ambience) if field != null else r.ambience)


func _process(delta: float) -> void:
	if Game.sim == null:
		return
	WindowSettings.adapt()
	var own: String = Settings.get_value("general.track")
	Audio.music("boss" if Game.boss() != null else own if Content.tracks.has(own) else ("meadow" if Content.realm_index(Game.state.wave) % 2 == 0 else "deep"))
	if not Tray.on and not Settings.get_value("performance.background_simulation"):
		var small := get_window().mode == Window.MODE_MINIMIZED
		if small and not Game.paused:
			Game.paused = true
			_away_paused = true
		elif not small and _away_paused and get_window().has_focus():
			Game.paused = false
			_away_paused = false
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return
	var v := Vector2.ZERO
	for a: Array in [["cam_left", Vector2(1, 0)], ["cam_right", Vector2(-1, 0)], ["cam_up", Vector2(0, 1)], ["cam_down", Vector2(0, -1)]]:
		if Input.is_key_pressed(Settings.key_for(a[0])):
			v += a[1]
	if v != Vector2.ZERO:
		field.cam.pan(v * delta * 620.0)


func _notification(what: int) -> void:
	if Game.sim == null or Tray.on:		# in the tray the battle goes on, whatever has the focus
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and Settings.get_value("general.pause_on_focus_loss") and not Game.paused:
		Game.paused = true
		_away_paused = true
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN and _away_paused:
		Game.paused = false
		_away_paused = false


## The pause key is taken before any button sees it: a focused button would otherwise be pressed by the same key.
func _input(e: InputEvent) -> void:
	if not e is InputEventKey or not e.pressed or Settings.action_for(e.keycode) != "pause": return
	var f := get_viewport().gui_get_focus_owner()
	if f is LineEdit or f is TextEdit or e.ctrl_pressed or e.alt_pressed: return
	if ui.get_children().any(func(c: Node) -> bool: return c is Dialog): return
	get_viewport().set_input_as_handled()
	if not e.echo: hud.toggle_pause()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP or e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			# a list that is at its end lets the wheel through; over a menu it must never reach the camera
			if e.pressed and get_viewport().gui_get_hovered_control() == null:
				var up: bool = e.button_index == MOUSE_BUTTON_WHEEL_UP
				field.cam.zoom(1.0 if up != Settings.get_value("controls.invert_zoom") else -1.0)
		elif e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_RIGHT]:
			if e.pressed:
				_drag = true
				_moved = 0.0
			else:
				if _drag and _moved < 8.0 and e.button_index == MOUSE_BUTTON_LEFT:
					field.pick(e.position)
				_drag = false
	elif e is InputEventMouseMotion and _drag:
		_moved += e.relative.length()
		if _moved >= 8.0:
			field.cam.pan(e.relative * (-1.0 if Settings.get_value("controls.invert_drag") else 1.0))
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_ESCAPE:
			if clean: set_clean(false)
			elif hud._speeds.visible: hud._speeds.hide()
			elif hud._drawer.visible: hud._drawer.hide()
			elif not hud.current.is_empty(): hud.close()
			else: _menu()
			get_viewport().set_input_as_handled()
			return
		var a := Settings.action_for(e.keycode)
		if a.is_empty():
			return
		get_viewport().set_input_as_handled()
		match a:
			"pause": hud.toggle_pause()
			"hide_ui": set_clean(not clean)
			"advance": Game.request_advance()
			"auto_wave": Settings.set_value("game.auto_wave", not Settings.get_value("game.auto_wave"))
			"skill_1": hud.use_skill("rally")
			"skill_2": hud.use_skill("star")
			"skill_3": hud.use_skill("mend")
			"cam_reset": field.cam.reset()
			"focus_boss":
				var b := Game.boss()
				if b != null: field.cam.look_at_point(b.pos, 26.0)
				else: hud.toast("No boss on the field", "info")
			_:
				if a.begins_with("speed_"): hud.set_speed(int(a.trim_prefix("speed_")))
				elif a.begins_with("lane_"): hud.select_lane(int(a.right(1)) - 1)
				elif a.begins_with("open_"):
					if clean: set_clean(false)
					hud.toggle(a.trim_prefix("open_"))


func _on_picked(kind: String, a: Variant, b: Variant) -> void:
	match kind:
		"fighter": hud.open("fighters", a)
		"guest": hud.open("wayside")
		"plot": hud.open("buildings", Vector2i(a, b))


func _open(id: String, arg: Variant) -> void:
	if clean: set_clean(false)
	if id == "menu":
		_menu()
	else:
		hud.open(id, arg)


func _menu() -> void:
	if ui.get_children().any(func(c: Node) -> bool: return c is Dialog):
		return
	var was := Game.paused
	Game.paused = true
	var d := Dialog.open(ui, "Paused", 420)
	for x: Array in [["Resume", "g_play", func() -> void: pass, "Green"], ["Guide", "g_search", func() -> void: hud.open("help"), ""], ["Settings", "nav_settings", func() -> void: hud.open("settings"), ""],
			["Update log", "pg_updates", func() -> void: hud.open("updates"), ""],
			["Save now", "g_save", func() -> void: hud.toast("Progress saved" if Game.save_now("manual") else "Saving failed: " + Game.saves.last_message, "info"), ""],
			["Keep playing in the tray", "g_tray", to_tray, ""],
			["Save and return to title", "g_back", func() -> void: get_tree().change_scene_to_file("res://scenes/main_menu.tscn"), ""]]:
		var b := UI.button(x[0], func() -> void:
			d.close()
			if x[0] != "Save and return to title": Game.paused = was
			(x[2] as Callable).call(), x[3], x[1], 24)
		b.custom_minimum_size.y = 54
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		d.content.add_child(b)
	(d.content.get_child(0) as Control).grab_focus.call_deferred()


## The window was asked to close. True: the game stays.
func _on_close() -> bool:
	if Tray.on or not Tray.possible() or ui == null: return false
	match Settings.get_value("general.on_close"):
		"quit": return false
		"tray":
			to_tray()
			return true
	for c in ui.get_children(): if c.has_meta("closing"): return false		# closed a second time: that is an answer
	var d := Dialog.open(ui, "Keep the battle going?", 560)
	d.set_meta("closing", true)
	var t := UI.para("The game can stay in the system tray, beside the clock. Your fighters keep fighting, and a click on the icon shows the wave and your earnings.", 20)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.content.add_child(t)
	var h := UI.hbox(12)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	var again := UI.toggle(false, func(_x: bool) -> void: pass)
	h.add_child(again)
	h.add_child(UI.label("Remember my answer", 19))
	d.content.add_child(h)
	d.add_button("Keep playing in the tray", func() -> void:
		if again.button_pressed: Settings.set_value("general.on_close", "tray")
		to_tray(), "Green")
	d.add_button("Close the game", func() -> void:
		if again.button_pressed: Settings.set_value("general.on_close", "quit")
		Game.close())
	d.add_button("Cancel")
	return true


func to_tray() -> void:
	if Tray.it != null: Tray.it.enter(not Settings.get_value("general.tray_seen"))


func _exit_tree() -> void:
	Game.closing = Callable()
	Game.leave()
	Audio.ambience("")


# --- reports ---------------------------------------------------------------------------------

func _offline(r: Dictionary) -> void:
	if not Settings.get_value("general.welcome_back"):
		Game.idle.claim(r)
		hud.toast("Away for %s. Rewards collected." % NumberFormat.duration(r.elapsed), "unlock")
		return
	var detail: String = Settings.get_value("game.offline_report_detail")
	var d := Dialog.open(ui, "Welcome back, Commander", 600)
	var l := UI.para("The outpost kept working for %s." % NumberFormat.duration(r.used), 21)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.content.add_child(l)
	Dialog.reward_lines(d.content, r.rewards)
	for id: String in r.research:
		d.content.add_child(UI.label("Research finished: " + Content.research[id].name, 20, UI.GREEN))
	if r.expeditions > 0:
		d.content.add_child(UI.label("%d expedition%s waiting to be collected" % [r.expeditions, "" if r.expeditions == 1 else "s"], 20, UI.GREEN))
	if detail != "compact":
		var t := "Away %s. Offline limit %s. Efficiency %s of your average income." % [NumberFormat.duration(r.elapsed), NumberFormat.duration(r.cap_hours * 3600.0), NumberFormat.percent(r.efficiency, 0)]
		if r.capped: t += " The limit was reached: Away Planning upgrades extend it."
		if detail == "detailed": t += " Based on wave %d, %s Coins per second." % [int(Game.state.snapshot.get("wave", 1)), UI.num(Game.state.snapshot.get("coins_ps", BigNum.ZERO))]
		d.content.add_child(UI.para(t, 18, UI.soft()))
	d.add_button("Collect", func() -> void:
		if Game.idle.claim(r):
			Audio.play("claim")
			Game.save_now("offline claim"), "Green")


func _on_boss(id: String, first: bool) -> void:
	var r := Game.boss_report()
	if not first:
		var t := PackedStringArray()
		for k: String in r.rewards: t.append("%s %s" % [UI.num(r.rewards[k]), Content.currency_name(k, UI.num(r.rewards[k]))])
		hud.toast("%s defeated in %s\n%s" % [Content.bosses[id].name, NumberFormat.clock(r.time), ", ".join(t)], "unlock")
		return
	await get_tree().create_timer(1.4).timeout
	if clean: await shown		# the report waits until the player looks at the interface again
	var d := Dialog.open(ui, "%s is defeated" % Content.bosses[id].name, 640)
	var h := UI.hbox(20)
	d.content.add_child(h)
	h.add_child(UI.icon("portraits/" + id, 170))
	var v := UI.vbox(6)
	h.add_child(v)
	v.add_child(UI.label("First victory · %s" % NumberFormat.clock(r.time), 20, UI.soft()))
	Dialog.reward_lines(v, r.rewards)
	v.add_child(UI.label("%d echoes of %s" % [r.echo[1], Content.fighters[r.echo[0]].name], 19, UI.soft()))
	d.content.add_child(UI.head("Damage", 22))
	_damage(d.content, r.fighters)
	d.add_button("Continue", Callable(), "Green")


func _damage(box: Container, table: Array) -> void:
	var top: BigNum = table[0][1] if table.size() > 0 else BigNum.ONE
	for i in mini(6, table.size()):
		var f: Array = table[i]
		var h := UI.hbox(8)
		h.add_child(UI.face(f[0], 34) if f[0] != "structures" else UI.icon("nav_buildings", 34))
		var n := UI.label(Content.fighters[f[0]].name if f[0] != "structures" else "Structures", 18)
		n.custom_minimum_size.x = 160
		h.add_child(n)
		var b := UI.bar(UI.TERRA, 14)
		b.value = (f[1] as BigNum).ratio(top)
		h.add_child(b)
		h.add_child(UI.label(UI.num(f[1]), 18, null, true))
		box.add_child(h)


func _on_run(r: Dictionary) -> void:
	if clean: set_clean(false)
	var d := Dialog.open(ui, r.headline, 620)
	d.content.add_child(UI.label("%s · %s · %d enemies defeated" % [Content.modes[r.mode].name, NumberFormat.clock(r.time), r.kills], 19, UI.soft()))
	Dialog.reward_lines(d.content, r.rewards)
	for n: String in r.notes:
		d.content.add_child(UI.para(n, 20, UI.GREEN))
	if r.fighters.size() > 0:
		d.content.add_child(UI.head("Damage", 22))
		_damage(d.content, r.fighters)
	Audio.play("achievement" if r.cleared else "wave_clear")
	d.add_button("Back to the outpost", Callable(), "Green")
	d.done.connect(func() -> void:
		if Game.mode != "main": Game.enter_mode("main"))


func _on_prestige(layer_id: String) -> void:
	_repaint()
	hud.close()
	Audio.play("rebirth")
	hud.banner(PrestigeService.TITLE[layer_id])
	var flash := ColorRect.new()
	flash.color = Color("#fff4d6") if not Settings.get_value("accessibility.reduce_flashes") else Color("#8fae6a")
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(flash)
	var tw := create_tween()
	tw.tween_property(flash, "modulate:a", 0.0, 1.4)
	tw.tween_callback(flash.queue_free)
