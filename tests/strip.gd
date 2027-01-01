extends Node
## Visual check of something that moves: a strip of pictures one after the other.
## --wave=N --do=star|rally|mend|gate|boss|training --boss=BOS-001 --from=seconds --every=seconds --look=x,z,dist --out=path
func _ready() -> void:
	var o := {"wave": "24", "do": "", "from": "4", "every": "0.15", "look": "", "out": "user://strip.png", "boss": "", "n": "6"}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a: o[a.get_slice("=", 0).trim_prefix("--")] = a.get_slice("=", 1)
	Settings.safe_mode = true
	Settings.set_value("graphics.particle_quality", "medium")
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(960, 540)
	(load("res://tests/shot.gd") as GDScript).setup(int(o.wave))
	if o.do == "training": Game.enter_mode("training")
	var bf := Battlefield.new()
	add_child(bf)
	if o.look != "":
		var l: PackedFloat64Array = (o.look as String).split_floats(",")
		bf.cam.look_at_point(Vector2(l[0], l[1]), l[2])
	await get_tree().create_timer(float(o.from)).timeout
	if o.boss != "":
		Game.sim._spawn_boss(o.boss, 0, 0)
		var b: SimUnits.Enemy = Game.sim.enemies.back()
		b.s = Game.sim.routes[0].length - 19.0
		b.hp = b.hp.mulf(1e9)
		b.max_hp = b.hp
		for f in Game.sim.fighters:
			f.max_hp = f.max_hp.mulf(1e6)
			f.hp = f.max_hp
		for i in 1500:		# until it prepares something
			if b.tell > 0.0: break
			await get_tree().process_frame
	if o.do in ["star", "rally", "mend"]:
		if o.do == "mend": for f in Game.sim.fighters: f.hp = f.hp.mulf(0.3)
		print("skill used: ", Game.use_skill(o.do))
	var pic := Image.create(1440, 270 * int(ceil(int(o.n) / 3.0)), false, Image.FORMAT_RGB8)
	for i in int(o.n):
		if o.do == "gate": Game.sim.gate_hp = Game.sim.gate_max.mulf([0.9, 0.6, 0.5, 0.25, 0.0, 0.0][mini(i, 5)])
		if i > 0 or o.do in ["gate"]: await get_tree().create_timer(float(o.every)).timeout
		await RenderingServer.frame_post_draw
		var g := get_viewport().get_texture().get_image()
		g.convert(Image.FORMAT_RGB8)
		g.resize(480, 270, Image.INTERPOLATE_LANCZOS)
		pic.blit_rect(g, Rect2i(0, 0, 480, 270), Vector2i(480 * (i % 3), 270 * (i / 3)))
	pic.save_png(o.out)
	Game.running = false
	get_tree().quit()
