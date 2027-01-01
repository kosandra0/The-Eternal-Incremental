extends Node
## Visual check: starts a scripted battle, waits, saves screenshots. --wave=N --at=seconds --out=path --count=N --keep-profile
func _ready() -> void:
	var wave := 24
	var at := 9.0
	var out := "user://shot.png"
	var sets := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--wave="): wave = int(a.trim_prefix("--wave="))
		if a.begins_with("--at="): at = float(a.trim_prefix("--at="))
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
		if a.begins_with("--set="): sets.append(a.trim_prefix("--set=").split("="))
	Settings.safe_mode = true
	for s: PackedStringArray in sets: Settings.set_value(s[0], JSON.parse_string(s[1]) if JSON.parse_string(s[1]) != null else s[1])
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(1600, 900)
	setup(wave)
	if "--built" in OS.get_cmdline_user_args():
		for id: String in Content.hq_order: Game.state.hq[id] = 5
		for id: String in Content.restoration_order: Game.state.world[id] = 1
		Game.state.best_wave_ever = maxi(Game.state.best_wave_ever, 200)
	var bf := Battlefield.new()
	add_child(bf)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--look="):
			var l := a.trim_prefix("--look=").split_floats(",")
			bf.cam.look_at_point(Vector2(l[0], l[1]), l[2])
	var t0 := Time.get_ticks_msec()
	var n := 0
	var worst := 0.0
	var draws := 0
	var last := Time.get_ticks_usec()
	while (Time.get_ticks_msec() - t0) / 1000.0 < at:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		if n > 20: worst = maxf(worst, (now - last) / 1000.0)
		last = now
		n += 1
	draws = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	print("frames ", n, " avg ms ", snappedf((Time.get_ticks_msec() - t0) / float(n), 0.01), " worst ", snappedf(worst, 0.1), " draws ", draws, " prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " enemies ", Game.sim.enemies.size(), " tick us ", int(Game.tick_usec))
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	Game.running = false
	get_tree().quit()


static func setup(wave: int) -> void:
	Game.new_game()
	var s := Game.state
	s.best_wave = wave - 1
	s.best_wave_ever = wave - 1
	s.wave = wave
	for id: String in Content.fighter_order:
		if int(Content.fighters[id].wave) <= wave:
			if not Game.fighters.owned(id): Game.fighters.add_fighter(id)
			s.fighters[id].level = maxi(1, int(wave * 1.1))
			s.fighters[id].evo = clampi(wave / 30, 0, 3)
	Game.stats.dirty = true
	Game.fighters.auto_formation()
	var types := ["archer_tower", "cannon_tower", "frost_tower", "arcane_tower", "healing_station", "banner_post", "ballista", "resource_outpost", "observatory", "relay_structure", "trap_workshop"]
	var i := 0
	for lane in Game.fighters.lanes_open():
		for p in Game.build.plots_open():
			if int(Content.structures[types[i % types.size()]].unlock) <= wave:
				s.structures["%d:%d" % [lane, p]] = {"type": types[i % types.size()], "level": maxi(1, wave / 4)}
			i += 1
	Game.stats.dirty = true
	Game.enter_mode("main")
