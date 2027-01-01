extends Node
## Clicks the game's own title bar in a real window and reports what the window did. --profile=NAME --out=DIR

var bad := 0


func _ready() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args(): if a.begins_with("--out="): out = a.trim_prefix("--out=")
	if Game.profile.is_empty():
		get_tree().quit(2)
		return
	Settings.safe_mode = true		# nothing is written
	Settings.values["graphics.window_mode"] = "windowed"
	Settings.values["graphics.resolution"] = "1280x720"
	Settings.values["graphics.title_bar"] = true
	WindowSettings.apply()
	Events.settings_changed.connect(func(k: String) -> void: WindowSettings.apply(k))
	await get_tree().process_frame
	get_tree().current_scene = null
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	await wait(1.0)
	var w := get_window()
	ok(w.borderless and w.size == Vector2i(1280, 720), "no frame of Windows, size %s" % w.size)
	ok(find("TitleBar").visible, "the bar is there on the title screen")
	await snap(out, "title")
	if "--hands" in OS.get_cmdline_user_args():		# for a script that moves the real mouse: tells what the window did
		print("HANDS ready %s %s" % [w.position, w.size])
		var was := Rect2i(w.position, w.size)
		for i in 60:
			await wait(0.1)
			if Rect2i(w.position, w.size) != was:
				was = Rect2i(w.position, w.size)
				print("HANDS %d %s" % [i, was])
		get_tree().quit()
		return
	await click("WindowMaximise")
	var free := DisplayServer.screen_get_usable_rect(w.current_screen)
	ok(absi(w.size.y - free.size.y) <= 1 and w.size.x == free.size.x and w.position == free.position, "maximise fills the screen beside the taskbar: %s of %s" % [w.size, free.size])
	print("       mode %d zoomed %s restore %s knob %s canvas %s" % [w.mode, TitleBar.it._zoomed, TitleBar.it._restore, find("WindowMaximise").get_global_rect(), get_viewport().get_visible_rect()])
	await click("WindowMaximise")
	print("       mode %d zoomed %s" % [w.mode, TitleBar.it._zoomed])
	ok(w.size == Vector2i(1280, 720), "restore brings the size back: %s" % w.size)
	(load("res://tests/shot.gd") as GDScript).call("setup", 40)
	get_tree().change_scene_to_file("res://scenes/game.tscn")
	await wait(1.5)
	var g := get_tree().current_scene as GameRoot
	ok(is_equal_approx(g.ui.offset_top, TitleBar.HEIGHT), "the game leaves room for the bar")
	await snap(out, "game")
	for t: String in ["starlit", "blossom", "frost"]:
		Game.state.best_wave_ever = 20000
		Game.state.rebirths_total = 1
		Game.state.rebirths = 1
		Settings.set_value("general.theme", t)
		await wait(0.6)
		ok(UI.painted == t, "theme %s" % t)
		await snap(out, t)
	g.set_clean(true)
	await wait(0.2)
	ok(not find("TitleBar").visible, "hiding the interface hides the bar")
	g.set_clean(false)
	Settings.set_value("graphics.title_bar", false)
	await wait(0.5)
	ok(not w.borderless and not find("TitleBar").visible and g.ui.offset_top == 0.0, "the plain frame comes back when switched off")
	Settings.set_value("graphics.title_bar", true)
	await wait(0.4)
	await click("WindowMinimise")
	ok(w.mode == Window.MODE_MINIMIZED, "minimise")
	w.mode = Window.MODE_WINDOWED
	await wait(0.5)
	ok(w.borderless and w.size == Vector2i(1280, 720), "comes back as it was: %s" % w.size)
	print("title bar: %d failed" % bad)
	Game.running = false
	get_tree().quit(1 if bad > 0 else 0)


func ok(c: bool, t: String) -> void:
	if not c: bad += 1
	print("%s  %s" % ["ok   " if c else "FAIL ", t])


func find(n: String) -> Control: return TitleBar.it.find_child(n, true, false)
func wait(t: float) -> void: await get_tree().create_timer(t).timeout


func click(n: String) -> void:
	var c := find(n)
	var at := c.get_global_transform_with_canvas() * (c.size * 0.5)
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		get_viewport().push_input(e, true)
		await get_tree().process_frame
	await wait(0.4)


func snap(out: String, n: String) -> void:
	if out.is_empty(): return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/bar_%s.png" % [out, n])
