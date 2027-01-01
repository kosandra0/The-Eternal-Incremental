extends Node
## Cuts out scenery for the website: pictures without a background. --profile=NAME --out=FOLDER

const KINDS := {"round": 4.0, "blossom": 3.8, "pine": 3.6, "bushes": 2.9, "flowers": 1.0, "grass": 0.9, "signpost": 1.9, "lamp": 2.2, "stall": 3.6, "cottage": 4.2, "camp": 3.9, "cart": 3.4, "hives": 2.6}


func _ready() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args(): if a.begins_with("--out="): out = a.trim_prefix("--out=")
	var r: Dictionary = Content.realms[0]
	var vp := SubViewport.new()
	vp.size = Vector2i(640, 640)
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_CLEAR_COLOR
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(r.amb)
	we.environment.ambient_light_energy = float(r.amb_e)
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(r.sun)
	sun.light_energy = float(r.sun_e)
	sun.rotation_degrees = Vector3(-44, 30, 0)
	sun.shadow_enabled = true
	vp.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	cam.current = true
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/env.gdshader")
	mat.set_shader_parameter("wind", 0.0)
	var e := ForgeEnv.new(0)
	var jobs := []
	for k: String in KINDS:
		var f := Forge.new()
		if k in ["signpost", "lamp", "stall", "cottage", "camp", "cart", "hives"]: Scenery.piece(f, k, e)
		else: e.prop(f, k)
		jobs.append([k, f.mesh(), float(KINDS[k]), 1, 0.0])
	var flag := Forge.new()
	Mason.pennant(flag, Vector3.ZERO, 1.9, "#b5533c", 0.9)
	jobs.append(["flag", flag.mesh(), 2.3, 12, 1.0])
	for j: Array in jobs:
		var m := MeshInstance3D.new()
		m.mesh = j[1]
		m.material_override = mat
		vp.add_child(m)
		mat.set_shader_parameter("wind", j[4])
		cam.size = j[2]
		var mid := Vector3(0.35 if j[0] == "flag" else 0.0, j[2] * 0.44, 0)
		cam.position = mid + Vector3(0, 1.6, 8)
		cam.look_at(mid)
		for i: int in j[3]:
			mat.set_shader_parameter("clock", i * TAU / 5.2 / 12.0)
			for w in 3: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_png("%s/cut_%s%s.png" % [out, j[0], "_%02d" % i if j[3] > 1 else ""])
		m.queue_free()
	get_tree().quit()
