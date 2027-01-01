extends Node
## The system tray with a real window: goes to the tray, measures the window from outside, takes pictures of the card and comes back.
## tray_walk.tscn -- --profile=tray --wave=45 --stay=4 --out=folder
var bad := 0

func check(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	if not ok: bad += 1

func wait(s: float) -> void: await get_tree().create_timer(s).timeout

func _ready() -> void:
	var wave := 45
	var out := "user://"
	var stay := 4.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--wave="): wave = int(a.trim_prefix("--wave="))
		if a.begins_with("--stay="): stay = float(a.trim_prefix("--stay="))
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
	(load("res://tests/shot.gd") as GDScript).call("setup", wave)
	Game.state.tutorial_done = true
	Settings.set_value("general.welcome_back", false)
	WindowSettings.apply()
	var g: GameRoot = load("res://scenes/game.tscn").instantiate()
	get_tree().root.add_child.call_deferred(g)
	await wait(0.3)
	get_tree().current_scene = g
	await wait(3.0)
	var w := get_window()
	var before := [w.position, w.size, w.borderless, w.mode, w.content_scale_mode]
	check(Tray.possible(), "this computer has a system tray")
	await wait(2.0)
	check(Tray.it.icon.get_rect().has_area(), "the icon is in the tray, its place is %s" % Tray.it.icon.get_rect())
	print("big window ", before)
	g._on_close()
	await wait(0.5)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/tray_ask.png")
	for c in g.ui.get_children(): if c.has_meta("closing"): c.close()
	Tray.it.enter(true)
	await wait(3.0)
	check(w.size == Vector2i(Tray.CARD * Tray.zoom()), "the card has its size: %s at %s" % [w.size, w.position])
	check(DisplayServer.screen_get_usable_rect(w.current_screen).encloses(Rect2i(w.position, w.size)), "the card is fully on the screen")
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/tray_card.png")
	await wait(stay)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/tray_card2.png")
	# put away: nothing is drawn, the battle goes on
	Tray.it.hide_card()
	var t0 := Game.state.playtime
	var k0 := Game.state.stat_big("kills")
	var f0 := Engine.get_frames_drawn()
	var p0 := Engine.get_process_frames()
	await wait(6.0)
	print("hidden 6 s: played ", snappedf(Game.state.playtime - t0, 0.1), " s, defeated ", Game.state.stat_big("kills").sub(k0), ", frames drawn ", Engine.get_frames_drawn() - f0, ", steps ", Engine.get_process_frames() - p0, ", speed reached ", Game.reached_speed, ", window at ", w.position)
	check(absf(Game.state.playtime - t0 - 6.0) < 0.6, "the battle keeps its pace while hidden")
	check(not RenderingServer.render_loop_enabled, "nothing is drawn while hidden")
	Tray.it._on_icon(MOUSE_BUTTON_LEFT, Vector2i.ZERO)
	await wait(0.6)
	check(Tray.it.open and RenderingServer.render_loop_enabled, "a click on the icon shows the card")
	check(w.size == Vector2i(Tray.CARD * Tray.zoom()) and w.mode == Window.MODE_WINDOWED, "the card has its size again: %s at %s" % [w.size, w.position])
	w.mode = Window.MODE_MINIMIZED		# as the button on the taskbar does
	await wait(1.0)
	check(Tray.on and not Tray.it.open, "the card is put away with the button on the taskbar")
	w.mode = Window.MODE_WINDOWED
	await wait(1.0)
	check(not Tray.on, "the button on the taskbar opens the game")
	await wait(1.5)
	var after := [w.position, w.size, w.borderless, w.mode, w.content_scale_mode]
	check(before == after, "the big window is back as it was: %s" % [after])
	await wait(3.0)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/tray_back.png")
	print("tray: ", bad, " wrong")
	get_tree().quit(1 if bad > 0 else 0)

