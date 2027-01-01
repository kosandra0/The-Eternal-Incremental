extends Node
## Frame cost of the real game scene, split by hiding parts. Needs --profile=NAME. --wave=N --speed=N --secs=N --cases=all,noui,no3d,nosim
func _ready() -> void:
	if Game.profile.is_empty():
		print("perf needs --profile=NAME")
		get_tree().quit(2)
		return
	var wave := 45
	var speed := 1
	var secs := 5.0
	var cases := PackedStringArray(["all", "noui", "no3d", "nosim", "all"])
	var open := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--wave="): wave = int(a.trim_prefix("--wave="))
		if a.begins_with("--speed="): speed = int(a.trim_prefix("--speed="))
		if a.begins_with("--secs="): secs = float(a.trim_prefix("--secs="))
		if a.begins_with("--cases="): cases = a.trim_prefix("--cases=").split(",")
		if a.begins_with("--open="): open = a.trim_prefix("--open=")
		if a.begins_with("--set="):
			var s := a.trim_prefix("--set=").split("=")
			var v: Variant = JSON.parse_string(s[1])
			Settings.set_value(s[0], v if v != null else s[1])
	var sync := "--vsync" in OS.get_cmdline_user_args()
	Settings.set_value("graphics.vsync", sync)
	Settings.set_value("graphics.fps_limit", "unlimited")
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(1600, 900)
	if not sync:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
	(load("res://tests/shot.gd") as GDScript).call("setup", wave)
	Game.state.tutorial_done = true
	if "--built" in OS.get_cmdline_user_args():
		for id: String in Content.hq_order: Game.state.hq[id] = 5
		for id: String in Content.restoration_order: Game.state.world[id] = 1
		Game.state.best_wave_ever = maxi(Game.state.best_wave_ever, 200)
	if speed > 1: Game.state.speeds.append(speed)
	Game.set_speed(speed)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pack="):		# the road wears the scenery of this expansion
			PackFiles.mount_all()
			Game.state.packs[a.trim_prefix("--pack=")] = 1
			Game.packs.changed()
			Settings.set_value("general.scenery", "pack_" + a.trim_prefix("--pack="))
	var g: Node = load("res://scenes/game.tscn").instantiate()
	get_tree().root.add_child.call_deferred(g)
	await get_tree().create_timer(0.3).timeout
	get_tree().current_scene = g
	if not open.is_empty() and open != "offline": g.hud.open(open)
	await get_tree().create_timer(6.0).timeout
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var events: Array[String] = []		# what happened just before a slow frame
	Events.wave_started.connect(func(w: int) -> void: events.append("wave %d" % w))
	Events.wave_completed.connect(func(w: int) -> void: events.append("cleared %d" % w))
	Events.save_written.connect(func(_ok: bool, _m: String) -> void: events.append("saved"))
	var known := {}
	for c in cases:
		if c.begins_with("preset-"): Settings.set_value("graphics.preset", c.trim_prefix("preset-"))
		if c.begins_with("scale-"): Settings.set_value("graphics.render_scale", float(c.trim_prefix("scale-")))
		if c.contains(":"):
			var v: Variant = JSON.parse_string(c.get_slice(":", 1)) if c.get_slice(":", 1) in ["true", "false"] else c.get_slice(":", 1)
			Settings.set_value(c.get_slice(":", 0), v)
		g.ui.visible = c != "noui"
		g.field.visible = c != "no3d"
		get_viewport().disable_3d = c == "no3d"
		Game.paused = c == "nosim"
		var f: Battlefield = g.field
		for m: ShaderMaterial in [f._env_mat, f._ground_mat]: if m != null: m.set_shader_parameter("wind", 0.0 if c == "nowind" else 1.0)
		if f._env != null:
			f._env.get_child(0).visible = c != "noground"
			for i in f._layers.size(): f._layers[i].visible = c != "noprops" and i <= f._foliage
			for i in f._life.size(): f._life[i].visible = c != "nolife"
			f._town.visible = c != "notown"
			for k: String in f._batches: f._batches[k].visible = not (c == "nofigures" and (k.begins_with("FTR") or k.begins_with("ENM"))) and not (c == "nobuildings" and not (k.begins_with("FTR") or k.begins_with("ENM")))
			f._sun.shadow_enabled = f._shadows and c != "noshadow"
		for n: Node in f.get_children():
			if n is Node3D and not n is Light3D and not n is Camera3D: n.visible = not (c in ["empty", "emptynoshadow"] or (c == "onlyground" and n != f._env))
		if c == "emptynoshadow": f._sun.shadow_enabled = false
		if c == "onlyground" and f._env != null:
			for i in f._env.get_child_count(): f._env.get_child(i).visible = i == 0
		if c == "noweather" and f._weather != null: f._weather.visible = false
		if c == "numbers":		# everything at once in its longest form, changed every frame by the running counters
			for id: String in Content.currency_order: Game.economy.grant(id, BigNum.sci(9.87, 4321), "test")
		if c == "offline":		# the largest report: twelve hours at a far wave, every kind of reward
			var rep := {"id": "perf", "elapsed": 9e5, "used": 43200.0, "cap_hours": 12.0, "efficiency": 0.5, "capped": true, "rewards": {}, "research": Content.research.keys().slice(0, 6), "expeditions": 3}
			for id: String in Content.currency_order: rep.rewards[id] = BigNum.sci(1.23, 456)
			var t1 := Time.get_ticks_usec()
			g._offline(rep)
			print("report of the time away opened in %.1f ms" % ((Time.get_ticks_usec() - t1) / 1000.0))
		await get_tree().create_timer(0.4 if not (c.begins_with("preset") or c.begins_with("scale") or c.contains(":")) else 1.2).timeout
		var t: Array[float] = []
		var last := Time.get_ticks_usec()
		var until := last + int(secs * 1e6)
		var proc := 0.0
		var cpu := 0.0
		var gpu := 0.0
		var tick := 0.0
		while last < until:
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			t.append((now - last) / 1000.0)
			for k: String in g.field._batches: if not known.has(k):
				known[k] = true
				events.append("new " + k)
			if now - last > 30000: print("  %.0f ms, just before: %s" % [(now - last) / 1000.0, events])
			events.clear()
			if now - last > 45000: print("  slow frame %.0f ms at %.1f s: wave %d t %.1f tick %.1f ms new batches %s" % [(now - last) / 1000.0, (now - until) / 1e6 + secs, Game.state.wave, Game.sim.wave_time, Game.tick_usec / 1000.0, g.field._batches.keys().slice(-4)])
			last = now
			proc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
			cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp)
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
			tick += Game.tick_usec / 1000.0
		var n := t.size()
		t.sort()
		print("scale %.2f " % get_window().scaling_3d_scale, "%-6s frames %d avg %.2f p95 %.2f worst %.1f | process %.2f render cpu %.2f gpu %.2f tick %.2f | draws %d prims %d enemies %d" % [c, n, secs * 1000.0 / n, t[int(n * 0.95)], t[n - 1], proc / n, cpu / n, gpu / n, tick / n,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), Game.sim.enemies.size()])
	Game.running = false
	get_tree().quit()
