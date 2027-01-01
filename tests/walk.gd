extends Node
## Walking figures for the website: strips of 12 steps, first row towards the viewer, second row away. --profile=NAME --ids=FTR-001,FTR-003 --out=FOLDER
func _ready() -> void:
	var ids := PackedStringArray()
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ids="): ids = a.trim_prefix("--ids=").split(",")
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
	var vp := SubViewport.new()
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.own_world_3d = true
	vp.size = Vector2i(400, 400)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#c8d4dc")
	env.environment.ambient_light_energy = 0.7
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#fff0d4")
	sun.light_energy = 1.1
	sun.rotation_degrees = Vector3(-42, 32, 0)
	vp.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 3.1
	var b := Basis.from_euler(Vector3(deg_to_rad(-34), 0, 0))
	cam.transform = Transform3D(b, Vector3(0, 0.95, 0) + b * Vector3(0, 0, 20))
	vp.add_child(cam)
	ModelLib.unit_material().set_shader_parameter("motion", 1.0)
	for id in ids:
		var batch := Batch.make(ModelLib.fighter(id, 1), ModelLib.unit_material(), 1, false)
		vp.add_child(batch)
		var strip := Image.create(12 * 200, 400, false, Image.FORMAT_RGBA8)
		for row in 2:
			for i in 12:
				batch.begin()
				batch.put(Transform3D(Basis(Vector3.UP, deg_to_rad(14 + 180 * row)), Vector3.ZERO), Color.WHITE, Color(TAU * i / 12.0, 1.0, 0, 0))
				batch.finish()
				for k in 2: await get_tree().process_frame
				await RenderingServer.frame_post_draw
				var img := vp.get_texture().get_image()
				img.resize(200, 200, Image.INTERPOLATE_LANCZOS)
				strip.blit_rect(img, Rect2i(0, 0, 200, 200), Vector2i(i * 200, row * 200))
		strip.save_png("%s/walk_%s.png" % [out, id])
		batch.queue_free()
	get_tree().quit()
