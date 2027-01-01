extends Node
## Films the game for the website: real battles, a moving camera, pages that open on time. Use with --fixed-fps 30, and --write-movie for a film.
## --profile=NAME (required) --ck=<robot save> or --wave=N --go=WAVE --warm=S --secs=S --hud=0|1 --pack=ID --cam=x,z,d;x,z,d --do=2:formation;5:close;6:skill rally
## --still=1.5,4 --out=<path without ending> --set=key=value

func arg(k: String, or_else: String = "") -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--%s=" % k): return a.substr(k.length() + 3)
	return or_else


func _ready() -> void:
	if Game.profile.is_empty():
		print("film needs --profile=NAME so that no real save is touched")
		get_tree().quit(1)
		return
	Settings.safe_mode = true
	Settings.set_value("graphics.preset", "high")
	Settings.set_value("graphics.anti_aliasing", "msaa_4x")
	Settings.set_value("graphics.render_scale", 1.0)
	Settings.set_value("graphics.fps_limit", "unlimited")
	Settings.set_value("performance.low_end", false)
	Settings.set_value("game.auto_wave", true)
	Settings.set_value("graphics.window_mode", "windowed")
	Settings.set_value("graphics.title_bar", false)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--set="): Settings.set_value(a.trim_prefix("--set=").get_slice("=", 0), JSON.parse_string(a.trim_prefix("--set=").get_slice("=", 1)) if a.contains("=[") or a.ends_with("true") or a.ends_with("false") else a.trim_prefix("--set=").get_slice("=", 1))
	if arg("ck") != "":
		var f := FileAccess.open(arg("ck"), FileAccess.READ)
		Game.adopt(PlayerState.from_dict(f.get_var().state))
	else: (load("res://tests/shot.gd") as GDScript).call("setup", int(arg("wave", "20")))
	Game.state.tutorial_done = true
	var pack := arg("pack")
	if pack != "":
		PackFiles.mount_all()
		Game.state.packs[pack] = 1
		Game.packs.changed()
		for q: String in ["general.theme", "general.buttons", "general.scenery", "general.track"]: Settings.set_value(q, "pack_" + pack)
		for f: Dictionary in PackFiles.mounted[pack].fighters:
			if not Game.fighters.owned(f.id):
				Game.fighters.add_fighter(f.id)
				Game.state.fighters[f.id].level = int(arg("wave", "20"))
		Game.stats.dirty = true
		Game.fighters.auto_formation()
	if arg("go") != "":
		Game.enter_mode("main")
		Game.go_to_wave(int(arg("go")))
	var g: Node = load("res://scenes/game.tscn").instantiate()
	get_tree().root.add_child.call_deferred(g)
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().current_scene = g
	var hud_on := arg("hud", "1") == "1"
	g.hud.visible = hud_on
	if not hud_on: g.numbers.visible = arg("numbers", "0") == "1"
	var way: Array = Array(arg("cam").split(";", false)).map(func(s: String) -> PackedFloat64Array: return s.split_floats(","))
	var warm := float(arg("warm", "4"))
	var secs := float(arg("secs", "8"))
	var todo: Array = Array(arg("do").split(";", false))
	var stills: Array = Array(arg("still").split(",", false))
	var t := -warm
	while t < secs:
		if not way.is_empty():
			var p := clampf(t / secs, 0.0, 1.0) * (way.size() - 1)
			var i := mini(int(p), maxi(0, way.size() - 2))
			var a: PackedFloat64Array = way[i]
			var b: PackedFloat64Array = way[mini(i + 1, way.size() - 1)]
			var u := smoothstep(0.0, 1.0, p - i)
			g.field.cam.look_at_point(Vector2(lerpf(a[0], b[0], u), lerpf(a[1], b[1], u)), lerpf(a[2], b[2], u))
		if not todo.is_empty() and t >= float((todo[0] as String).get_slice(":", 0)):
			var what: String = (todo.pop_front() as String).get_slice(":", 1)
			if what == "close": g.hud.close()
			elif what.begins_with("skill "): Game.use_skill(what.get_slice(" ", 1))
			elif what.begins_with("scroll "): create_tween().tween_property(g.hud.screen().scroll, "scroll_vertical", int(what.get_slice(" ", 1)), 1.4).set_trans(Tween.TRANS_SINE)
			else: g.hud.open(what)
		if not stills.is_empty() and t >= float(stills[0]):
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s_%s.png" % [arg("out"), stills.pop_front()])
		await get_tree().process_frame
		t += get_process_delta_time()
	print("film wave ", Game.state.wave, " enemies ", Game.sim.enemies.size())
	Game.running = false
	get_tree().quit()
