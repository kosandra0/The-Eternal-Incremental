extends Node
## Films the village of the title page for the backgrounds of the website: the camera stands still, the wind blows.
## --profile=NAME --out=FOLDER --view=a,b : one picture of each view; with --film and --write-movie one view is filmed.

const SIGHTS := ["windmill", "market", "orchard", "wells", "bridges", "clock"]
const VIEWS := {		# camera, what it looks at, angle of view
	"gate": [Vector3(-1.5, 3.4, 10.5), Vector3(-17.0, 2.6, -1.5), 34.0],
	"market": [Vector3(-3.0, 4.2, 13.0), Vector3(6.0, 1.2, -4.0), 34.0],
	"mill": [Vector3(18.0, 4.0, 15.0), Vector3(12.0, 2.0, -6.0), 36.0],
	"road": [Vector3(-14.0, 4.6, 7.0), Vector3(8.0, 0.8, -3.0), 32.0],
	"hill": [Vector3(4.0, 7.5, 17.0), Vector3(2.0, 1.0, -6.0), 36.0],
	"back": [Vector3(26.0, 5.0, 10.0), Vector3(4.0, 1.0, -2.0), 34.0],
}


func arg(k: String, or_else: String = "") -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--%s=" % k): return a.substr(k.length() + 3)
	return or_else


func _ready() -> void:
	PackFiles.mount_all()
	var m: Node = load("res://scenes/main_menu.tscn").instantiate()
	add_child(m)
	m._ui.visible = false
	var spots := ForgeEnv.new(0).landmarks()
	for i in SIGHTS.size():
		var q := MeshInstance3D.new()
		q.mesh = ModelLib.mesh("wld_" + SIGHTS[i])
		q.material_override = m._mat
		var p: Variant = spots[i % spots.size()]
		q.position = p if p is Vector3 else Vector3(p.x, 0, p.y)
		q.rotation_degrees.y = 20.0 - 13.0 * (i % 4)
		q.scale = Vector3.ONE * 1.2
		m.add_child(q)
	print("spots ", spots)
	var n := 0
	for x: Array in [["FTR-004", -2.0, 1.5, 0.6], ["FTR-006", -0.4, 2.4, -0.4], ["FTR-010", 7.5, 1.8, 0.2], ["FTR-012", 9.0, 3.0, -0.7], ["FTR-008", 15.0, 2.0, 0.4], ["FTR-016", 16.6, 3.0, -0.3]]:
		var b := Batch.make(ModelLib.fighter(x[0], 1), ModelLib.unit_material(), 1, true)
		b.begin()
		b.put(Transform3D(Basis(Vector3.UP, x[3]).scaled(Vector3.ONE * 1.2), Vector3(x[1], 0, x[2])), Color.WHITE, Color(n * 0.7, 0, 0, 0))
		b.finish()
		m.add_child(b)
		n += 1
	m.set_process(false)
	var t := 0.0
	for v: String in arg("view", "gate").split(","):
		var c: Array = VIEWS[v]
		m._cam.fov = c[2]
		m._cam.position = c[0]
		m._cam.look_at(c[1])
		var frames := int(arg("film", "0"))
		for i in maxi(frames, 20):
			t += get_process_delta_time()
			for k: ShaderMaterial in [m._mat, m._ground, ModelLib.unit_material()]: k.set_shader_parameter("clock", t)
			await get_tree().process_frame
		if frames == 0:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(arg("out") + "/v_%s.png" % v)
	get_tree().quit()
