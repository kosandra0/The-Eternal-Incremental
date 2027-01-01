extends Node
## Bakes every model to assets/models and writes the asset manifest. Options: --only=units|creatures|env --realm=N --ids=ENM-021,BOS-013 (creatures)
## --pack=deep,ashen: the scenery of expansion packs on all three road layouts, to packs/<id>/models/

var out := "res://assets/models/"
var manifest: Array = []
var pick: Array = []


func _ready() -> void:
	var only := ""
	var realm := -1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="): only = a.trim_prefix("--only=")
		if a.begins_with("--ids="): pick = Array(a.trim_prefix("--ids=").split(","))
		if a.begins_with("--realm="): realm = int(a.trim_prefix("--realm="))
		if a.begins_with("--pack="):
			for p: String in a.trim_prefix("--pack=").split(","): _pack(p)
			get_tree().quit()
			return
	DirAccess.make_dir_recursive_absolute(out)
	if only != "env":
		# --only=fighters | fighters_lo | creatures bake one part, so parts can run side by side
		for lo in [false, true]:
			Forge.quality = 0.62 if lo else 1.0
			var suf := "_lo" if lo else ""
			if only in ["", "units", "fighters_lo" if lo else "fighters"]:
				for id: String in Content.looks:
					if not Content.fighters.has(id) or Content.fighters[id].get("catalogue", false): continue
					for evo in 4: _save("%s_%d%s" % [id, evo, suf], CastFighters.build(id, evo).mesh(), "fighter")
			if only in ["", "units", "creatures"]:
				for id: String in CastEnemies.ids(): if pick.is_empty() or id in pick: _save(id + suf, CastEnemies.build(id).mesh(), "enemy")
				for id: String in CastBosses.ids(): if pick.is_empty() or id in pick: _save(id + suf, CastBosses.build(id).mesh(), "boss")
		if only in ["", "units", "animals"]:
			Forge.quality = 0.55
			for id: String in Fauna.ids(): _save("ANI-" + id, Fauna.build(id).mesh(), "animal")
		Forge.quality = 1.0
		if only in ["", "units", "structures"]:
			for id: String in CastStructures.ids(): _save(id, CastStructures.build(id).mesh(), "structure")
			for id: String in Scenery.LANDMARKS: _save("wld_" + id, Scenery.landmark(id).mesh(), "landmark")
		_manifest(only if only != "" else "units")
	if only in ["", "env"]:
		if realm <= 0: _ground_noise()
		for i in Content.realms.size():
			if realm >= 0 and i != realm: continue
			var e := ForgeEnv.new(i)
			var id: String = Content.realms[i].id
			_save("env_%s_ground" % id, e.ground(), "terrain")
			var p := e.props()
			var l := e.life()
			p[0].set_meta("solid", e.solid())		# animals walk around these
			for k in p.size(): _save("env_%s_props%d" % [id, k], p[k], "scenery")
			for k in l.size(): _save("env_%s_life%d" % [id, k], l[k], "scenery")
			print("baked ", id)
		if realm < 0: _manifest("env")
	get_tree().quit()


func _pack(id: String) -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://packs/%s/pack.json" % id))
	out = "res://packs/%s/models/" % id
	DirAccess.make_dir_recursive_absolute(out)
	for i in Route.data().layouts.size():
		var e := ForgeEnv.new(i, d.scenery)
		_save("env_%s_%d_ground" % [d.scenery.id, i], e.ground(), "terrain")
		var n := 0
		for m in e.props():
			_save("env_%s_%d_props%d" % [d.scenery.id, i, n], m, "scenery")
			n += 1
		n = 0
		for m in e.life():
			_save("env_%s_%d_life%d" % [d.scenery.id, i, n], m, "scenery")
			n += 1
	print("baked ", id, " triangles ", manifest.reduce(func(s: int, m: Dictionary) -> int: return s + m.triangles, 0))
	manifest.clear()


## One tiling picture with four patterns: broad patches, fine grain, pebble distance, pebble shade.
func _ground_noise() -> void:
	const N := 256
	var pics := []
	for i in 4:
		var n := FastNoiseLite.new()
		n.seed = 40 if i > 1 else 7 + i
		n.noise_type = FastNoiseLite.TYPE_CELLULAR if i > 1 else FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = [0.016, 0.06, 0.07, 0.07][i]
		n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE if i == 2 else FastNoiseLite.RETURN_CELL_VALUE
		n.fractal_type = FastNoiseLite.FRACTAL_NONE if i > 1 else FastNoiseLite.FRACTAL_FBM
		n.fractal_octaves = 3
		pics.append(n.get_seamless_image(N, N, false, false, 0.12, true))
	var data := PackedByteArray()
	data.resize(N * N * 4)
	var raw := pics.map(func(p: Image) -> PackedByteArray: return p.get_data())
	for k in 4:
		var src: PackedByteArray = raw[k]
		for i in N * N: data[i * 4 + k] = src[i]
	var img := Image.create_from_data(N, N, false, Image.FORMAT_RGBA8, data)
	img.save_png("res://assets/textures/ground_noise.png")


func _save(id: String, m: ArrayMesh, kind: String) -> void:
	var n := 0
	for part: ArrayMesh in [m] + Array(m.get_meta("tiles", [])):
		for s in part.get_surface_count(): n += part.surface_get_array_index_len(s) / 3
	m.resource_name = id
	var err := ResourceSaver.save(m, out + id + ".res", ResourceSaver.FLAG_COMPRESS)
	if err != OK: push_error("bake %s: %d" % [id, err])
	manifest.append({"id": id, "kind": kind, "triangles": n, "source": "tools/forge", "licence": "original work"})


func _manifest(what: String) -> void:
	var path := "res://assets/manifest_%s.json" % what
	if not pick.is_empty():		# only some were baked: keep the lines of the others
		var fresh := manifest.map(func(m: Dictionary) -> String: return m.id)
		manifest = JSON.parse_string(FileAccess.get_file_as_string(path)).assets.filter(func(m: Dictionary) -> bool: return not m.id in fresh) + manifest
		for m: Dictionary in manifest: m.triangles = int(m.triangles)
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"generated_by": "tools/bake/bake.gd", "assets": manifest}, "\t"))
	f.close()
	manifest.clear()
