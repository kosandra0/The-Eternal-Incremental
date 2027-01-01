extends Node3D
## Renders contact sheets of the forge's models: --what=fighters|enemies|bosses|props|structures --evo=N --out=path


func _ready() -> void:
	var what := "fighters"
	var evo := 0
	var out := "user://sheet.png"
	var pick: Array = []
	var yaw := 22.0
	var cols := 6
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--what="): what = a.trim_prefix("--what=")
		if a.begins_with("--evo="): evo = int(a.trim_prefix("--evo="))
		if a.begins_with("--ids="): pick = Array(a.trim_prefix("--ids=").split(","))
		if a.begins_with("--yaw="): yaw = float(a.trim_prefix("--yaw="))
		if a.begins_with("--cols="): cols = int(a.trim_prefix("--cols="))
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/unit.gdshader")
	mat.set_shader_parameter("motion", 0.0)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#e6dcc4")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#c4d2dc")
	env.environment.ambient_light_energy = 0.65
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#fff0d0")
	sun.light_energy = 1.05
	sun.rotation_degrees = Vector3(-48, 35, 0)
	add_child(sun)
	var list: Array = []
	match what:
		"fighters":
			
			var t0 := Time.get_ticks_msec()
			for id: String in (pick if not pick.is_empty() else Content.fighter_order): list.append(CastFighters.build(id, evo))
			print("built in %d ms" % (Time.get_ticks_msec() - t0))
		"animals":
			for id: String in Fauna.ids(): list.append(Fauna.build(id))
		_:
			var s: GDScript = load("res://tools/forge/cast_%s.gd" % what)
			for id: String in (pick if not pick.is_empty() else s.call("ids")): list.append(s.call("build", id))
	if what == "bosses": cols = 4
	var gap: float = {"fighters": 1.9, "enemies": 2.1, "bosses": 3.4, "animals": 1.5}.get(what, 4.0)
	var total := 0
	var t := ""
	for i in list.size():
		var f: Forge = list[i]
		total += f.tris()
		t += "%d " % f.tris()
		var mi := MeshInstance3D.new()
		mi.mesh = f.mesh()
		mi.material_override = mat
		mi.position = Vector3((i % cols - (cols - 1) * 0.5) * gap, -(i / cols) * gap * 1.2, 0)
		mi.rotation_degrees.y = yaw
		add_child(mi)
	print("tris: ", t, " total ", total)
	var rows := ceili(list.size() / float(cols))
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = rows * gap * 1.2 + 0.3
	add_child(cam)
	cam.position = Vector3(0, -(rows - 1) * gap * 0.6 + gap * 0.4, 30)
	cam.position += Vector3(0, 30 * tan(deg_to_rad(22)), 0)
	cam.rotation_degrees.x = -22
	get_window().size = Vector2i(1500, 1000)
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()
