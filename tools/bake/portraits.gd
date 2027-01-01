extends Node
## Renders portraits and icons to PNG with a transparent background. Needs a window (not headless).

var vp: SubViewport
var cam: Camera3D
var mi: MeshInstance3D


func _ready() -> void:
	vp = SubViewport.new()
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.own_world_3d = true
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
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	mi = MeshInstance3D.new()
	mi.material_override = ModelLib.unit_material()
	ModelLib.unit_material().set_shader_parameter("motion", 0.0)
	vp.add_child(mi)
	DirAccess.make_dir_recursive_absolute("res://assets/portraits")
	DirAccess.make_dir_recursive_absolute("res://assets/icons/_raw")		# finished by tools/bake/polish.py, which also removes this folder
	var n := 0
	# --part=icons | finds | fighters | rest renders one part; parts can run side by side
	var part := ""
	var pick: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="): part = a.trim_prefix("--part=")
		if a.begins_with("--ids="): pick = Array(a.trim_prefix("--ids=").split(","))
	for id: String in CastIcons.ids() if part in ["", "icons"] else []:
		if not pick.is_empty() and not id in pick: continue
		await _shoot(CastIcons.build(id).mesh(), "icons/_raw/" + id, 144, 0.0, -14.0, 1.2, false)
		n += 1
	for id: String in CastPages.ids() if part in ["", "icons"] else []:
		if not pick.is_empty() and not id in pick: continue
		await _shoot(CastPages.build(id).mesh(), "icons/_raw/" + id, 144, 0.0, -14.0, 1.2, false)
		n += 1
	for id: String in LiveIcon.FILMS if part == "films" else []:		# 24 pictures of each moving sign, all seen by the camera of the first
		var who: Callable = CastPages.build if id in CastPages.ids() else CastIcons.build
		CastPages.phase = 0.0
		var rest: Mesh = who.call(id).mesh()
		for k in LiveIcon.FRAMES:
			CastPages.phase = k / float(LiveIcon.FRAMES)
			await _shoot(who.call(id).mesh(), "icons/_raw/live_%s_%02d" % [id, k], 144, 0.0, -14.0, 1.2, false, rest)
			n += 1
		CastPages.phase = 0.0
	for id: String in CastFinds.ids() if part in ["", "finds"] else []:
		await _shoot(CastFinds.build(id).mesh(), "icons/_raw/" + id, 144, 0.0, -10.0, 1.2, false)
		n += 1
	for id: String in Content.fighter_order if part in ["", "fighters"] else []:
		if Content.fighters[id].get("catalogue", false): continue
		for evo in 4:
			await _shoot(ModelLib.fighter(id, evo), "portraits/%s_%d" % [id, evo], 176, 24.0, -8.0, 1.0, true)
			n += 1
	# --part=cat --from=0 --to=504: catalogue fighters, first evolution only
	var span := [0, 0]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--from="): span[0] = int(a.trim_prefix("--from="))
		if a.begins_with("--to="): span[1] = int(a.trim_prefix("--to="))
	var cat := Content.fighters.keys().filter(func(i: String) -> bool: return Content.fighters[i].get("catalogue", false))
	for id: String in cat.slice(span[0], span[1]) if part == "cat" else []:
		await _shoot(CastFighters.build(id, 0).mesh(), "portraits/%s" % id, 128, 24.0, -8.0, 1.0, true)
		n += 1
	# --part=pack --ids=deep: portraits of the fighters of a pack, beside its data
	for p: String in pick if part == "pack" else []:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://packs/%s/pack.json" % p))
		DirAccess.make_dir_recursive_absolute("res://packs/%s/portraits" % p)
		await _shoot(EnvPacks.relic(d.relic.id).mesh(), "../packs/%s/portraits/%s" % [p, d.relic.id], 96, 0.0, -14.0, 1.12, false)
		for f: Dictionary in d.fighters if not "--relics" in OS.get_cmdline_user_args() else []:
			Content.fighters[f.id] = f
			Content.looks[f.id] = f.look
			await _shoot(CastFighters.build(f.id, 0).mesh(), "../packs/%s/portraits/%s" % [p, f.id], 176, 24.0, -8.0, 1.0, true)
			n += 1
	for id: String in Content.people if part in ["", "people"] else []:
		await _shoot(CastFighters.build("WAY-" + id, 0).mesh(), "portraits/WAY-" + id, 176, 24.0, -8.0, 1.0, true)
		n += 1
	for id: String in (Content.enemies.keys() + Content.bosses.keys()) if part in ["", "rest", "creatures"] else []:
		if not pick.is_empty() and not id in pick: continue
		await _shoot(ModelLib.mesh(id), "portraits/" + id, 160, 24.0, -10.0, 1.08, false)
		n += 1
	for id: String in Content.structures.keys() if part in ["", "rest"] else []:
		await _shoot(ModelLib.mesh(id), "portraits/" + id, 160, 28.0, -18.0, 1.08, false)
		n += 1
	for id: String in Content.hq_order if part in ["", "rest"] else []:
		await _shoot(ModelLib.mesh("hq_" + id), "portraits/hq_" + id, 160, 28.0, -18.0, 1.08, false)
		n += 1
	print("rendered ", n)
	get_tree().quit()


func _shoot(m: Mesh, path: String, px: int, yaw: float, pitch: float, pad: float, bust: bool, frame: Mesh = null) -> void:
	mi.mesh = m
	mi.rotation_degrees = Vector3(0, yaw, 0)
	var b := Basis.from_euler(Vector3(deg_to_rad(pitch), 0, 0))
	var box := AABB()
	var first := true
	var inv := b.inverse() * Basis(Vector3.UP, deg_to_rad(yaw))
	if frame == null: frame = m
	for s in frame.get_surface_count():
		for v: Vector3 in frame.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
			var p := inv * v
			if first:
				box = AABB(p, Vector3.ZERO)
				first = false
			else:
				box = box.expand(p)
	var c := box.get_center()
	var size := maxf(box.size.x, box.size.y) * pad
	if bust:
		# head and shoulders: the upper part of the model, centred on the body axis
		size = 1.34
		c = Vector3(0.0, box.position.y + minf(box.size.y, 1.95) - 0.62, c.z)
	cam.size = size
	cam.transform = Transform3D(b, b * Vector3(c.x, c.y, c.z + 20.0))
	vp.size = Vector2i(px * 2, px * 2)
	for i in 2: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.resize(px, px, Image.INTERPOLATE_LANCZOS)
	img.save_png("res://assets/%s.png" % path)
