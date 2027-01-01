class_name ForgeEnv
extends RefCounted
## Builds one realm: painted terrain with its three roads, plus three density layers of props.

const P := Forge.P
const X0 := -36.0
const X1 := 46.0
const Z0 := -32.0
const Z1 := 32.0

var r: Dictionary
var kit: String
var routes: Array[Route]
var noise := FastNoiseLite.new()
var rng := RandomNumberGenerator.new()
var samples: PackedVector2Array = []
var index := 0
var taken: Array = []		# [pos, radius]


## `other` is the scenery of a pack: another world over the same roads.
func _init(which: int, other: Dictionary = {}) -> void:
	index = which
	r = other if not other.is_empty() else Content.realms[index]
	kit = r.kit
	routes = Route.for_realm(index, 3)
	noise.seed = 100 + index * 17
	noise.frequency = 0.055
	rng.seed = 900 + index
	for rt in routes:
		for i in range(0, rt.points.size(), 4):
			samples.append(rt.points[i])


## Exact distance to the nearest road line, for the painted ground.
func road_line(p: Vector2) -> float:
	var d := 1e9
	for rt in routes:
		for i in range(0, rt.points.size() - 4, 4):
			d = minf(d, p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, rt.points[i], rt.points[i + 4])))
	return sqrt(d)


## Places for the restored landmarks: clear of roads, plots and each other, the nearest to the middle of the field first.
func landmarks() -> Array[Vector2]:
	var out: Array[Vector2] = []
	var picks: Array[Vector2] = []
	for i in 15:
		for j in 14: picks.append(Vector2(-10.0 + 2.6 * i, -17.0 + 2.6 * j))
	picks.sort_custom(func(a: Vector2, b: Vector2) -> bool: return (a - Vector2(4, 1)).length_squared() < (b - Vector2(4, 1)).length_squared())
	for clear: float in [3.6, 3.1]:
		for p in picks:
			if out.size() >= 10: return out
			var ok := not is_nan(free_spot(p, 1.7, clear))
			for q in out: ok = ok and q.distance_to(p) > 5.6
			if ok: out.append(p)
	return out


func road(p: Vector2) -> float:
	var d := 1e9
	for s in samples:
		d = minf(d, s.distance_squared_to(p))
	return sqrt(d)


func height(p: Vector2, d: float) -> float:
	var open := smoothstep(4.6, 10.0, d)
	var gate := smoothstep(4.0, 9.0, p.distance_to(Vector2(-19, 0)))
	var h := (noise.get_noise_2d(p.x, p.y) * 1.5 + 0.35) * open * gate
	var edge := maxf(smoothstep(20.0, 31.0, absf(p.y)), maxf(smoothstep(35.0, 45.0, p.x), smoothstep(-24.0, -35.0, p.x)))
	h += edge * (3.2 if kit != "cloudstep" and kit != "quiet" else -2.5) * (0.7 + noise.get_noise_2d(p.x * 2.0, p.y * 2.0))
	if kit == "coast":
		h -= smoothstep(-19.0, -25.0, p.y) * 5.0
	if d < 1.7:
		h -= 0.07 * (1.0 - d / 1.7)
	return h


func ground() -> ArrayMesh:
	var step := 0.55
	var nx := int((X1 - X0) / step)
	var nz := int((Z1 - Z0) / step)
	var hs := PackedFloat32Array()
	var cs := PackedColorArray()
	var ga := Color(r.ground)
	var gb := Color(r.ground2)
	var fog := Color(r.fog)
	var rock := Color(r.rock)
	hs.resize((nx + 1) * (nz + 1))
	cs.resize((nx + 1) * (nz + 1))
	var ds := PackedFloat32Array()
	ds.resize(cs.size())
	for j in nz + 1:
		for i in nx + 1:
			var p := Vector2(X0 + i * step, Z0 + j * step)
			var d := road(p)
			var k := j * (nx + 1) + i
			var h := height(p, d)
			hs[k] = h
			var n := noise.get_noise_2d(p.x * 3.0, p.y * 3.0)
			var c := ga.lerp(gb, clampf(0.5 + n * 1.3, 0.0, 1.0))
			c = c.lerp(Color(r.foliage[0]), clampf(noise.get_noise_2d(p.x * 1.3 + 50, p.y * 1.3) * 0.7, 0.0, 0.35))
			ds[k] = minf(road_line(p), maxf(0.0, p.distance_to(Vector2(-15.5, 0)) - 3.6) + 0.6)
			c = c.lerp(rock, 0.5 * smoothstep(1.8, 3.6, h))
			if kit == "coast" and h < -0.6:
				c = c.lerp(Color("#d9c08a"), 0.7)
			var far := maxf(smoothstep(22.0, 32.0, absf(p.y)), maxf(smoothstep(38.0, 46.0, p.x), smoothstep(-28.0, -36.0, p.x)))
			c = c.lerp(fog, far)
			cs[k] = c.lightened(rng.randf_range(0.0, 0.035))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in nz + 1:
		for i in nx + 1:
			var k := j * (nx + 1) + i
			var hl := hs[k - 1] if i > 0 else hs[k]
			var hr := hs[k + 1] if i < nx else hs[k]
			var hu := hs[k - nx - 1] if j > 0 else hs[k]
			var hd := hs[k + nx + 1] if j < nz else hs[k]
			st.set_normal(Vector3(hl - hr, 2.0 * step, hu - hd).normalized())
			st.set_color(cs[k])
			st.set_uv(Vector2(ds[k], 0))
			st.add_vertex(Vector3(X0 + i * step, hs[k], Z0 + j * step))
	for j in nz:
		for i in nx:
			var a := j * (nx + 1) + i
			var b := a + 1
			var c := a + nx + 1
			var d := c + 1
			if (i + j) % 2 == 0:
				for q in [a, b, c, b, d, c]: st.add_index(q)
			else:
				for q in [a, b, d, a, d, c]: st.add_index(q)
	return st.commit()


func free_spot(p: Vector2, rad: float, clear: float) -> float:
	## Returns the ground height, or NAN when the spot is not usable.
	if p.x < X0 + 3 or p.x > X1 - 3 or p.y < Z0 + 2 or p.y > Z1 - 2:
		return NAN
	if (absf(p.y) < 7.5 and p.x < -13.5 and p.x > -20.0) or (absf(p.y) < 17.0 and p.x < -19.0 and p.x > -30.0):
		return NAN
	var d := road(p)
	if d < clear:
		return NAN
	for rt in routes:
		for q in rt.plots:
			if q.distance_to(p) < rad + 1.3:
				return NAN
		for q in rt.slots:		# fighters stand here
			if q.distance_to(p) < rad + 0.75:
				return NAN
	for t: Array in taken:
		if (t[0] as Vector2).distance_to(p) < rad + float(t[1]):
			return NAN
	var h := height(p, d)
	return NAN if kit == "coast" and h < -0.9 else h


func scatter(f: Forge, kinds: Array, count: int, clear: float, rad: float, far_only: bool = false) -> void:
	var tries := 0
	var made := 0
	while made < count and tries < count * 12:
		tries += 1
		var p := Vector2(rng.randf_range(X0 + 3, X1 - 3), rng.randf_range(Z0 + 2, Z1 - 2))
		if far_only and road(p) < 7.0:
			continue
		var h := free_spot(p, rad, clear)
		if is_nan(h):
			continue
		var k: String = kinds[rng.randi() % kinds.size()]
		var s := rng.randf_range(0.8, 1.25)
		f.at(Vector3(p.x, h - 0.05, p.y), Vector3(0, rng.randf_range(0, 360), 0), s)
		prop(f, k)
		f.pop()
		if rad > 0.3:
			taken.append([p, rad * s])
		made += 1


func near_road(f: Forge, kinds: Array, count: int) -> void:
	for i in count * 3:
		if count <= 0:
			break
		var rt: Route = routes[rng.randi() % routes.size()]
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var p := rt.at(rng.randf_range(1.0, rt.length - 9.0), side * rng.randf_range(1.95, 3.0))
		var h := free_spot(p, 0.15, 1.7)
		if is_nan(h):
			continue
		count -= 1
		f.at(Vector3(p.x, h, p.y), Vector3(0, rng.randf_range(0, 360), 0), rng.randf_range(0.7, 1.15))
		prop(f, kinds[rng.randi() % kinds.size()])
		f.pop()


func fol(i: int = -1) -> Color:
	return Color(r.foliage[i if i >= 0 else rng.randi() % 3])


func acc(i: int = -1) -> Color:
	return Color(r.accent[i if i >= 0 else rng.randi() % 3])


const KITS := {
	"meadow": {"big": ["round", "round", "blossom", "bushes", "rock"], "mid": ["bush", "rock", "log", "fence", "flowers"], "small": ["grass", "grass", "flowers", "pebbles"], "mark": ["windmill", "stones", "pond"]},
	"wood": {"big": ["pine", "pine", "oldtree", "round"], "mid": ["mushroom", "bush", "log", "rock", "lantern"], "small": ["grass", "fern", "mushlet", "fern"], "mark": ["facetree", "stones", "shrine"]},
	"coast": {"big": ["palm", "palm", "bushes", "searock"], "mid": ["shell", "rock", "boat", "bush"], "small": ["grass", "pebbles", "shellet", "flowers"], "mark": ["seaarch", "lighthouse", "boat"]},
	"highlands": {"big": ["snowpine", "snowpine", "snowrock", "snowpine"], "mid": ["crystals", "snowrock", "cairn"], "small": ["snowtuft", "pebbles", "snowtuft", "icebit"], "mark": ["icepond", "cairnbig", "icespire"]},
	"emberfen": {"big": ["dead", "autumn", "autumn", "basalt"], "mid": ["firepool", "reeds", "basalt", "bush"], "small": ["grass", "reeds", "emberlet", "pebbles"], "mark": ["firelake", "firelake", "facetree"]},
	"cloudstep": {"big": ["blossom", "blossom", "round", "cloud"], "mid": ["column", "bush", "cloud", "flowers"], "small": ["flowers", "grass", "flowers", "pebbles"], "mark": ["isle", "pavilion", "isle"]},
	"rootworks": {"big": ["oldtree", "round", "ruin", "rootarch"], "mid": ["gearrock", "bush", "column", "log"], "small": ["grass", "fern", "mushlet", "pebbles"], "mark": ["bigroots", "bigroots", "shrine"]},
	"starfall": {"big": ["starrock", "round", "spire", "starrock"], "mid": ["shard", "bush", "crystals", "shard"], "small": ["starlet", "grass", "pebbles", "starlet"], "mark": ["crater", "bigshard", "crater"]},
	"archive": {"big": ["shelf", "ruin", "round", "shelf"], "mid": ["books", "column", "lantern", "books"], "small": ["page", "grass", "pebbles", "page"], "mark": ["rotunda", "bookarch", "rotunda"]},
	"quiet": {"big": ["blossom", "ruin", "floatrock", "blossom"], "mid": ["column", "crystals", "bush", "floatrock"], "small": ["starlet", "flowers", "grass", "starlet"], "mark": ["ringgate", "isle", "ringgate"]},
}


## Layer 0 is always shown; 1 and 2 are added by the foliage density setting.
func props() -> Array[ArrayMesh]:
	var k: Dictionary = KITS[kit] if KITS.has(kit) else EnvPacks.KITS[kit]
	var out: Array[ArrayMesh] = []
	var f := Forge.new(rng.randi())
	f.jitter = 0.03
	f.shadow_cell = 0.13
	for p in landmarks(): taken.append([p, 2.0])
	var spots := [Vector2(17, -8.6), Vector2(6, 17.5), Vector2(-3, -18.5), Vector2(26, 9.5), Vector2(12, 6.6), Vector2(-9, 14.5)]
	var m := 0
	for s: Vector2 in spots:
		if m < k.mark.size():
			var h := free_spot(s, 1.6, 2.6)
			if not is_nan(h):
				f.at(Vector3(s.x, h - 0.05, s.y), Vector3(0, rng.randf_range(-25, 25), 0))
				prop(f, k.mark[m])
				f.pop()
				taken.append([s, 2.6])
				m += 1
	scatter(f, k.big, 92, 4.4, 1.25)
	scatter(f, k.big, 60, 9.0, 1.1, true)
	scatter(f, k.mid, 46, 3.0, 0.7)
	near_road(f, k.small, 90)
	out.append(f.tiles(-30, 40, 4, -24, 24, 2))
	for layer in 2:
		f = Forge.new(rng.randi())
		f.shadow_cell = 0.0
		near_road(f, k.small, 130)
		scatter(f, k.small, 260, 1.9, 0.15)
		scatter(f, k.mid, 18, 3.0, 0.7)
		out.append(f.tiles(-30, 40, 4, -24, 24, 2))
	return out


## What people built here, in three steps: always, once the road is safe, and once the realm prospers.
func life() -> Array[ArrayMesh]:
	var kit_set: Dictionary = Scenery.SETS[r.get("life", kit)]
	var out: Array[ArrayMesh] = []
	for step in 3:
		var f := Forge.new(rng.randi())
		f.jitter = 0.03
		f.shadow_cell = 0.13
		var want: int = [9, 10, 12][step]
		var n := 0
		for tries in 260:
			if n >= want: break
			var rt: Route = routes[(n + tries) % routes.size()]
			var side := 1.0 if (n + tries) % 2 == 0 else -1.0
			var s := rng.randf_range(4.0, rt.length - 9.0)
			var p := rt.at(s, side * rng.randf_range(2.5, 2.9))
			var h := free_spot(p, 0.75, 2.35)
			if is_nan(h): continue
			var to := rt.at(s) - p
			f.at(Vector3(p.x, h - 0.02, p.y), Vector3(0, rad_to_deg(atan2(to.x, to.y)) + rng.randf_range(-9, 9), 0), 0.95)
			Scenery.piece(f, kit_set.road[(n + step * 3) % kit_set.road.size()], self)
			f.pop()
			taken.append([p, 0.95])
			n += 1
		want = [1, 3, 4][step]
		n = 0
		for tries in 900:
			if n >= want: break
			var p := Vector2(rng.randf_range(-13, 26), rng.randf_range(-17, 17))
			var d := road(p)
			if d > 6.5: continue
			var h := free_spot(p, 1.5, 3.4)
			if is_nan(h): continue
			var to := _nearest(p) - p
			f.at(Vector3(p.x, h - 0.03, p.y), Vector3(0, rad_to_deg(atan2(to.x, to.y)) + rng.randf_range(-14, 14), 0), 1.0)
			Scenery.piece(f, kit_set.site[([0, 1, 4][step] + n) % kit_set.site.size()], self)
			f.pop()
			taken.append([p, 1.8])
			n += 1
		out.append(f.tiles(-30, 40, 4, -24, 24, 2))
	return out


func _nearest(p: Vector2) -> Vector2:
	var best := Vector2.ZERO
	var bd := 1e9
	for s in samples:
		if s.distance_squared_to(p) < bd:
			bd = s.distance_squared_to(p)
			best = s
	return best


func _trunk(f: Forge, h: float, w: float, k: Variant = "#8a6a4a") -> void:
	f.on(P.BODY).c(k)
	f.lathe([Vector2(w * 1.7, 0), Vector2(w, h * 0.18), Vector2(w * 0.7, h)], 6)


func _crown(f: Forge, y: float, s: float, k: Color, n: int = 3) -> void:
	f.on(P.SWAY, Vector3(0, 0, 0)).c(k)
	f.ball(Vector3(0, y, 0), Vector3(s, s * 0.82, s), 8, 6)
	for i in n:
		var a := TAU * i / n + rng.randf()
		f.c(k.lightened(rng.randf_range(0.0, 0.1)))
		f.ball(Vector3(sin(a) * s * 0.62, y + rng.randf_range(-0.2, 0.32) * s, cos(a) * s * 0.62), Vector3(s, s * 0.85, s) * rng.randf_range(0.52, 0.7), 7, 5)
	for i in 9:
		var a := TAU * i / 9.0
		var up := rng.randf_range(-0.35, 0.6)
		f.c(k.lightened(rng.randf_range(-0.04, 0.14))).at(Vector3(sin(a) * s * 0.88 * cos(up), y + s * 0.82 * sin(up), cos(a) * s * 0.88 * cos(up)), Vector3(0, rad_to_deg(a), 0)).at(Vector3.ZERO, Vector3(62 - rad_to_deg(up), 0, 0)).leaf(s * 0.42, s * 0.3, 0.3, 2).pop().pop()
	f.on(P.BODY)


func prop(f: Forge, k: String) -> void:
	f.on(P.BODY)
	if EnvPacks.KITS.has(kit) and EnvPacks.prop(f, k, self): return
	match k:
		"round":
			_trunk(f, 1.5, 0.17)
			_crown(f, 2.2, 1.0, fol())
		"oldtree":
			_trunk(f, 2.3, 0.3, "#75603f")
			for i in 4:
				var a := TAU * i / 4.0
				f.tube([Vector3(sin(a) * 0.2, 0.3, cos(a) * 0.2), Vector3(sin(a) * 0.7, 0.08, cos(a) * 0.7)], 0.13, 0.05, 5)
			_crown(f, 3.0, 1.45, fol(), 4)
		"blossom":
			_trunk(f, 1.4, 0.14, "#8f6f5c")
			_crown(f, 2.0, 0.95, acc(0 if rng.randf() < 0.7 else 2), 4)
		"autumn":
			_trunk(f, 1.5, 0.16, "#6e523e")
			_crown(f, 2.1, 0.95, fol(rng.randi() % 2), 3)
		"pine", "snowpine":
			_trunk(f, 0.9, 0.15, "#7a5f45")
			f.on(P.SWAY)
			var c := fol()
			for i in 3:
				var w := 1.0 - i * 0.24
				f.c(c.lightened(i * 0.05)).lathe([Vector2(0, 0.75 + i * 0.72), Vector2(w, 0.7 + i * 0.72), Vector2(w * 0.35, 1.35 + i * 0.72), Vector2(0, 1.75 + i * 0.72)], 8, false)
				if k == "snowpine":
					f.c("#f6fafb").lathe([Vector2(w * 0.66, 1.06 + i * 0.72), Vector2(w * 0.38, 1.4 + i * 0.72), Vector2(0, 1.8 + i * 0.72)], 8, false)
		"palm":
			f.c("#a98256").tube([Vector3(0, 0, 0), Vector3(0.12, 0.9, 0), Vector3(0.4, 1.8, 0), Vector3(0.8, 2.5, 0)], 0.17, 0.1, 6)
			f.on(P.SWAY, Vector3(0.8, 2.5, 0))
			for i in 7:
				f.c(fol()).at(Vector3(0.8, 2.5, 0), Vector3(0, 360.0 * i / 7, 0)).at(Vector3.ZERO, Vector3(68, 0, 0)).leaf(1.5, 0.5, 0.5, 4).pop().pop()
			f.c("#8a5d3b").ball(Vector3(0.9, 2.36, 0.12), 0.13, 6, 4).ball(Vector3(0.7, 2.34, -0.1), 0.12, 6, 4)
		"dead":
			f.c("#5a4a42").tube([Vector3(0, 0, 0), Vector3(0.1, 0.9, 0), Vector3(-0.05, 1.7, 0.05), Vector3(0.15, 2.4, 0)], 0.2, 0.06, 6)
			f.tube([Vector3(0.05, 1.1, 0), Vector3(0.55, 1.6, 0.1), Vector3(0.7, 2.1, 0.05)], 0.09, 0.03, 5).tube([Vector3(0, 1.5, 0), Vector3(-0.5, 1.9, -0.15), Vector3(-0.6, 2.3, -0.1)], 0.08, 0.03, 5)
		"bush", "bushes":
			for i in 1 if k == "bush" else 3:
				var o := Vector3(rng.randf_range(-0.8, 0.8), 0, rng.randf_range(-0.8, 0.8)) * (0.0 if k == "bush" else 1.0)
				var c := fol()
				f.on(P.SWAY, o).c(c).ball(o + Vector3(0, 0.3, 0), Vector3(0.52, 0.42, 0.5), 8, 5).c(c.lightened(0.07)).ball(o + Vector3(0.3, 0.32, 0.18), Vector3(0.32, 0.3, 0.32), 7, 4)
				if rng.randf() < 0.5:
					f.c(acc())
					for j in 5: f.ball(o + Vector3(0.42 * sin(j * 2.2), 0.5 + 0.1 * (j % 2), 0.4 * cos(j * 2.2)), 0.07, 5, 3)
		"rock", "searock", "snowrock", "basalt":
			var c := Color(r.rock) if k != "basalt" else Color("#5a4e4e")
			f.c(c).rock(Vector3(0, 0.25, 0), Vector3(0.6, 0.48, 0.52), 0.16, 7).rock(Vector3(0.55, 0.12, 0.2), Vector3(0.32, 0.26, 0.3), 0.16, 6)
			if k == "snowrock": f.c("#f6fafb").ball(Vector3(0, 0.5, 0), Vector3(0.5, 0.28, 0.44), 8, 4, 0.1)
			elif k == "rock" and rng.randf() < 0.6: f.c(fol()).ball(Vector3(-0.05, 0.6, 0), Vector3(0.36, 0.12, 0.32), 7, 4, 0.0)
		"log":
			f.c("#8a6a4a").at(Vector3(0, 0.2, 0), Vector3(0, 0, 90)).lathe([Vector2(0.2, -0.7), Vector2(0.2, 0.7)], 7).c("#dcc08e").lathe([Vector2(0, -0.71), Vector2(0.2, -0.7)], 7).lathe([Vector2(0.2, 0.7), Vector2(0, 0.71)], 7).pop()
			f.c(fol()).at(Vector3(0.2, 0.38, 0), Vector3(0, 0, -20)).leaf(0.36, 0.2, 0.2, 3).pop()
		"fence":
			f.c("#a98a62")
			for i in 4: f.box(Vector3(-0.9 + 0.6 * i, 0.32, 0), Vector3(0.11, 0.64, 0.11), 0.8)
			f.box(Vector3(0, 0.24, 0), Vector3(1.95, 0.07, 0.05)).box(Vector3(0, 0.46, 0), Vector3(1.95, 0.07, 0.05))
		"flowers":
			for i in 4:
				var o := Vector3(rng.randf_range(-0.35, 0.35), 0, rng.randf_range(-0.35, 0.35))
				var hh := rng.randf_range(0.18, 0.34)
				f.on(P.SWAY, o).c(fol()).rod(o, o + Vector3(0, hh, 0), 0.014, 0.012, 3)
				f.c(acc()).lathe([Vector2(0, hh), Vector2(0.1, hh + 0.05), Vector2(0, hh + 0.03)], 5, false, o)
		"grass", "fern", "snowtuft":
			var c := fol() if k != "snowtuft" else Color("#c9d9dc")
			f.on(P.SWAY).c(c.lerp(Color(r.ground2), 0.35))
			for i in 4 if k != "fern" else 6:
				var a := TAU * i / 5.0 + rng.randf()
				var o := Vector3(sin(a), 0, cos(a)) * 0.1
				var tip := Vector3(sin(a) * 0.24, rng.randf_range(0.24, 0.42), cos(a) * 0.24)
				var w := Vector3(cos(a), 0, -sin(a)) * (0.05 if k != "fern" else 0.085)
				f.tri(o - w, o + w, tip); f.tri(o + w, o - w, tip)
		"reeds":
			for i in 5:
				var o := Vector3(rng.randf_range(-0.25, 0.25), 0, rng.randf_range(-0.25, 0.25))
				f.on(P.SWAY, o).c("#a89a5a").rod(o, o + Vector3(0.05, 0.75, 0), 0.02, 0.012, 3).c("#7a4a34").rod(o + Vector3(0.04, 0.6, 0), o + Vector3(0.05, 0.82, 0), 0.045, 0.045, 5)
		"pebbles":
			f.c(Color(r.rock).lightened(0.06))
			for i in 3: f.rock(Vector3(rng.randf_range(-0.3, 0.3), 0.03, rng.randf_range(-0.3, 0.3)), Vector3(0.12, 0.08, 0.11), 0.15, 5)
		"mushroom", "mushlet":
			for i in 3 if k == "mushroom" else 2:
				var o := Vector3(0.36 * sin(i * 2.1), 0, 0.36 * cos(i * 2.1)) * (1.0 if k == "mushroom" else 0.3)
				var s := (0.75 - 0.17 * i) * (1.0 if k == "mushroom" else 0.32)
				f.c("#f0e6d0").lathe([Vector2(0.13 * s, 0), Vector2(0.1 * s, 0.6 * s)], 6, true, o)
				f.c(["#c9604e", "#d9a24a", "#8f7fb8"][rng.randi() % 3]).ball(o + Vector3(0, 0.58 * s, 0), Vector3(0.46, 0.4, 0.46) * s, 8, 4, 0.0)
				if k == "mushroom": f.c("#fff6e2").ball(o + Vector3(0.16 * s, 0.9 * s, 0.12 * s), 0.06 * s, 5, 3)
		"lantern":
			f.c("#6b5240").rod(Vector3.ZERO, Vector3(0, 1.5, 0), 0.06, 0.045, 5).rod(Vector3(0, 1.45, 0), Vector3(0.35, 1.5, 0), 0.035, 0.03, 4)
			f.c("#ffdc8a", 0.95).ball(Vector3(0.35, 1.25, 0), Vector3(0.13, 0.16, 0.13), 7, 5)
			f.c("#4a3a30").lathe([Vector2(0.17, 1.4), Vector2(0, 1.5)], 6, false, Vector3(0.35, 0, 0))
		"crystals", "icebit":
			var n := 4 if k == "crystals" else 1
			f.c(acc(0), 0.3)
			for i in n: f.crystal(Vector3(0.24 * sin(i * 2.4), 0, 0.24 * cos(i * 2.4)), (1.0 - 0.17 * i) * (1.0 if n > 1 else 0.35), 0.17 if n > 1 else 0.08, Vector3(18 * cos(i * 2.4), 0, -18 * sin(i * 2.4)))
		"cairn", "cairnbig":
			var s := 1.0 if k == "cairn" else 2.0
			for i in 4: f.c(Color(r.rock).lightened(0.05 * i)).rock(Vector3(0.04 * i, (0.14 + 0.24 * i) * s, 0), Vector3(0.42 - 0.08 * i, 0.16, 0.38 - 0.07 * i) * s, 0.1, 7)
		"icespire":
			f.c(acc(0), 0.25)
			for i in 6: f.crystal(Vector3(0.7 * sin(i * 1.7), 0, 0.7 * cos(i * 1.7)), 3.6 - 0.45 * i, 0.5 - 0.04 * i, Vector3(12 * cos(i * 1.7), 0, -12 * sin(i * 1.7)), 6)
		"icepond", "pond", "firepool", "firelake":
			var fire := k.begins_with("fire")
			var s := 1.0 if k == "firepool" else 2.4
			f.c("#ff9a4a" if fire else ("#cfeaf4" if k == "icepond" else "#7fc4c8"), 0.75 if fire else 0.15).lathe([Vector2(s * 0.9, 0.09), Vector2(0, 0.1)], 12, false)
			for i in 9 if s > 1.5 else 6:
				var a := TAU * i / (9.0 if s > 1.5 else 6.0)
				f.c(Color("#5a4a46") if fire else Color(r.rock)).rock(Vector3(sin(a) * s * 0.95, 0.05, cos(a) * s * 0.95), Vector3(0.36, 0.2, 0.3), 0.15, 6)
			if k == "pond":
				for i in 3: f.c("#7fae5a").lathe([Vector2(0.26, 0.12), Vector2(0, 0.14)], 7, false, Vector3(1.1 * sin(i * 2.2), 0, 1.1 * cos(i * 2.2)))
		"emberlet":
			f.c("#5a4e4e").rock(Vector3(0, 0.05, 0), Vector3(0.17, 0.12, 0.15), 0.15, 5).c("#ffae5a", 0.9).ball(Vector3(0, 0.14, 0), 0.06, 5, 3)
		"shell", "shellet":
			var s := 0.55 if k == "shell" else 0.2
			f.c(acc()).at(Vector3(0, 0.1 * s, 0), Vector3(-60, 0, 0))
			for i in 5: f.at(Vector3.ZERO, Vector3(0, 0, -40 + 20 * i)).leaf(s, s * 0.32, 0.15, 3).pop()
			f.pop()
		"boat":
			f.c("#8a5d3b").at(Vector3(0, 0.3, 0), Vector3(8, 0, 12))
			f.lathe([Vector2(0.12, -0.3), Vector2(0.42, 0.0), Vector2(0.5, 0.3)], 8, false, Vector3.ZERO, 2.2).c("#c9a070").ring(Vector3(0, 0.3, 0), 0.01, 0.01, 3, 3).box(Vector3(0, 0.16, 0.2), Vector3(0.8, 0.06, 0.2)).box(Vector3(0, 0.16, -0.4), Vector3(0.7, 0.06, 0.2)).pop()
		"seaarch", "bookarch", "ruin":
			var s := 1.35 if k == "seaarch" else 0.9
			for i in 8:
				if k == "ruin" and i in [2, 3]: continue
				var a := PI * i / 7.0
				var c := Color(r.rock).lightened(rng.randf_range(0.0, 0.12)) if k != "bookarch" else Color(["#a34f4a", "#5a6f9a", "#7a8a4a", "#c08a4a"][i % 4])
				f.c(c).at(Vector3(cos(a) * 1.15 * s, (0.6 + sin(a) * 1.6) * s, 0), Vector3(0, 0, rad_to_deg(a))).box(Vector3.ZERO, Vector3(0.62, 0.66, 0.62) * s).pop()
			for q in [-1, 1]: f.c(r.rock).box(Vector3(1.15 * s * q, 0.3 * s, 0), Vector3(0.8, 0.6, 0.8) * s)
		"lighthouse":
			f.c("#f3ead6").lathe([Vector2(0.9, 0), Vector2(0.62, 1.4)], 10).c("#d9735a").lathe([Vector2(0.63, 1.4), Vector2(0.52, 2.4)], 10).c("#f3ead6").lathe([Vector2(0.52, 2.4), Vector2(0.44, 3.4), Vector2(0.62, 3.45), Vector2(0.62, 3.6), Vector2(0, 3.6)], 10)
			f.c("#ffe08a", 0.95).lathe([Vector2(0.34, 3.6), Vector2(0.34, 4.1)], 8).c("#d9735a").lathe([Vector2(0.55, 4.1), Vector2(0, 4.7)], 9, false)
		"windmill":
			f.c("#efe0c0").lathe([Vector2(1.0, 0), Vector2(0.66, 2.4)], 9, false).c("#c4694a").lathe([Vector2(0.86, 2.36), Vector2(0.4, 3.0), Vector2(0, 3.3)], 9, false)
			f.c("#6b4c35").box(Vector3(0, 0.5, 0.92), Vector3(0.5, 0.95, 0.12))
			f.on(P.SPIN_Z, Vector3(0, 2.5, 0.95)).c("#8a6a4a").ball(Vector3(0, 2.5, 0.95), 0.13, 7, 5)
			for i in 4:
				f.at(Vector3(0, 2.5, 0.98), Vector3(0, 0, 90 * i + 20)).c("#8a6a4a").box(Vector3(0, 0.95, 0), Vector3(0.07, 1.9, 0.05)).c("#fbf3df").box(Vector3(0.22, 1.1, 0), Vector3(0.4, 1.4, 0.03)).pop()
		"stones", "shrine":
			for i in 7:
				var a := TAU * i / 7.0
				f.c(Color(r.rock).lightened(0.04)).at(Vector3(sin(a) * 1.6, 0, cos(a) * 1.6), Vector3(0, rad_to_deg(a), rng.randf_range(-6, 6))).box(Vector3(0, 0.6, 0), Vector3(0.5, 1.2 + 0.3 * (i % 3), 0.32), 0.8).pop()
			if k == "shrine":
				f.c(r.rock).lathe([Vector2(0.7, 0), Vector2(0.5, 0.5), Vector2(0, 0.52)], 8, false).c("#ffe3a0", 0.9).ball(Vector3(0, 0.85, 0), 0.26, 8, 6)
			else:
				f.c("#d9b26a").lathe([Vector2(0.36, 0.6), Vector2(0.24, 0.95), Vector2(0, 1.15)], 9).c("#7a5c3e").rod(Vector3(-0.55, 0, 0), Vector3(-0.55, 1.4, 0), 0.07).rod(Vector3(0.55, 0, 0), Vector3(0.55, 1.4, 0), 0.07).rod(Vector3(-0.7, 1.4, 0), Vector3(0.7, 1.4, 0), 0.08)
		"facetree":
			_trunk(f, 3.0, 0.75, "#6f5a42")
			f.c("#3a2c24").ball(Vector3(-0.24, 1.3, 0.66), Vector3(0.13, 0.18, 0.09), 7, 5).ball(Vector3(0.24, 1.3, 0.66), Vector3(0.13, 0.18, 0.09), 7, 5).ball(Vector3(0, 0.85, 0.72), Vector3(0.27, 0.11, 0.09), 8, 4)
			f.c("#84694c").ball(Vector3(0, 1.08, 0.78), Vector3(0.1, 0.16, 0.12), 6, 4)
			_crown(f, 3.9, 1.9, fol(), 5)
		"cloud":
			f.on(P.FLOAT).c("#ffffff", 0.12)
			for i in 4: f.ball(Vector3(-0.7 + 0.46 * i, 0.32 + 0.12 * (i % 2), 0.1 * sin(i * 2.0)), Vector3(0.52, 0.36, 0.45) * (1.0 if i in [1, 2] else 0.75), 8, 5)
		"column":
			var h := rng.randf_range(0.7, 2.0)
			f.c(Color(r.rock).lightened(0.12)).box(Vector3(0, 0.1, 0), Vector3(0.62, 0.2, 0.62)).lathe([Vector2(0.24, 0.2), Vector2(0.2, h), Vector2(0, h + 0.05)], 8, false)
			if h > 1.4: f.box(Vector3(0, h + 0.08, 0), Vector3(0.6, 0.16, 0.6))
			f.c(fol()).at(Vector3(0.18, h * 0.5, 0.16), Vector3(30, 0, 60)).leaf(0.36, 0.22, 0.2, 3).pop()
		"pavilion", "rotunda":
			f.c(Color(r.rock).lightened(0.12)).lathe([Vector2(1.9, 0), Vector2(1.8, 0.25), Vector2(0, 0.27)], 12, false)
			for i in 6:
				if k == "rotunda" and i == 2: continue
				var a := TAU * i / 6.0
				f.lathe([Vector2(0.17, 0.25), Vector2(0.14, 2.2), Vector2(0.24, 2.3)], 7, true, Vector3(sin(a) * 1.45, 0, cos(a) * 1.45))
			f.ring(Vector3(0, 2.35, 0), 1.5, 0.17, 16, 4)
			if k == "pavilion": f.c("#7fa8c0").lathe([Vector2(1.8, 2.45), Vector2(1.1, 3.2), Vector2(0, 3.6)], 12, false)
			else:
				for i in 5: f.c(["#a34f4a", "#5a6f9a", "#7a8a4a"][i % 3]).box(Vector3(0, 0.36 + 0.17 * i, 0), Vector3(0.7 - 0.05 * i, 0.16, 0.5))
		"isle":
			f.on(P.FLOAT).c(r.rock).lathe([Vector2(0, 0.6), Vector2(0.5, 1.2), Vector2(1.3, 1.9), Vector2(1.5, 2.2)], 9, false).c(r.ground).lathe([Vector2(1.5, 2.2), Vector2(1.35, 2.36), Vector2(0, 2.4)], 9, false)
			f.c("#8f6f5c").rod(Vector3(0.2, 2.3, 0), Vector3(0.25, 3.3, 0), 0.12, 0.07).c(acc(0)).ball(Vector3(0.25, 3.7, 0), Vector3(0.75, 0.6, 0.7), 9, 6).c(fol()).ball(Vector3(-0.7, 2.5, 0.3), Vector3(0.4, 0.3, 0.4), 7, 4)
		"rootarch", "bigroots":
			var s := 1.0 if k == "rootarch" else 1.75
			for i in 3 if s > 1.2 else 2:
				var z := (i - 1) * 0.7 * s
				f.c(Color("#75603f").lightened(0.05 * i)).tube([Vector3(-1.4, -0.1, z) * s, Vector3(-0.95, 1.0, z * 0.7) * s, Vector3(0, 1.55 + 0.2 * i, 0) * s, Vector3(0.95, 0.95, -z * 0.6) * s, Vector3(1.5, -0.1, -z) * s], 0.26 * s, 0.16 * s, 7)
			f.c(fol()).ball(Vector3(0, 1.75 * s, 0), Vector3(0.62, 0.2, 0.42) * s, 8, 4)
		"gearrock":
			f.c(r.rock).rock(Vector3(0, 0.2, 0), Vector3(0.62, 0.4, 0.5), 0.15, 7)
			f.c("#c9924a").at(Vector3(0.1, 0.6, 0.1), Vector3(-20, 30, 0))
			CastFighters._gear(f, 0.5, 9, 0.14)
			f.pop()
		"starrock", "crater":
			var s := 1.0 if k == "starrock" else 2.1
			for i in 7: f.c(r.rock).rock(Vector3(sin(TAU * i / 7.0) * 0.85 * s, 0.1, cos(TAU * i / 7.0) * 0.85 * s), Vector3(0.36, 0.3, 0.32) * s, 0.16, 6)
			f.c("#ffe9a8", 0.85).at(Vector3(0, 0.45 * s, 0), Vector3(20, 0, 14)).plate(CastFighters.star(0.52 * s, 0.24 * s), 0.24 * s).pop()
		"shard", "bigshard", "spire":
			var s: float = {"shard": 0.7, "spire": 1.5, "bigshard": 2.2}[k]
			f.c(acc(1) if k != "shard" else acc(0), 0.4).crystal(Vector3.ZERO, 1.5 * s, 0.32 * s, Vector3(9, 0, 7), 5).crystal(Vector3(0.36 * s, 0, 0.1), 0.85 * s, 0.2 * s, Vector3(6, 0, -24), 5)
		"starlet":
			f.on(P.FLOAT, Vector3(rng.randf() * 6.0, 0, 0)).c("#ffefb8", 0.95).at(Vector3(0, 0.32, 0), Vector3(0, rng.randf_range(0, 90), 0)).plate(CastFighters.star(0.09, 0.036), 0.03).pop()
		"shelf":
			f.c("#7a5a3e").box(Vector3(0, 0.95, 0.2), Vector3(1.5, 1.9, 0.05)).box(Vector3(-0.72, 0.95, 0.2), Vector3(0.1, 1.9, 0.42)).box(Vector3(0.72, 0.95, 0.2), Vector3(0.1, 1.9, 0.42))
			for i in 4:
				f.c("#7a5a3e").box(Vector3(0, 0.1 + 0.6 * i, 0.2), Vector3(1.5, 0.08, 0.42))
				if i < 3:
					var x := -0.6
					while x < 0.56:
						var w := rng.randf_range(0.09, 0.17)
						if rng.randf() < 0.84: f.c(["#a34f4a", "#5a6f9a", "#7a8a4a", "#c08a4a", "#7a5a8a", "#e0cfa8"][rng.randi() % 6]).box(Vector3(x + w * 0.5, 0.36 + 0.6 * i, 0.2), Vector3(w * 0.9, rng.randf_range(0.34, 0.46), 0.36))
						x += w
		"books":
			for i in 4: f.c(["#a34f4a", "#5a6f9a", "#7a8a4a", "#c08a4a"][i]).at(Vector3(0, 0.08 + 0.15 * i, 0), Vector3(0, 25 * i, 0)).box(Vector3.ZERO, Vector3(0.62 - 0.06 * i, 0.14, 0.46 - 0.04 * i)).pop()
		"page":
			f.c("#fbf3df").at(Vector3(0, 0.05, 0), Vector3(8, 0, 6)).box(Vector3.ZERO, Vector3(0.24, 0.015, 0.32)).pop()
		"floatrock":
			f.on(P.FLOAT, Vector3(rng.randf() * 6.0, 0, 0)).c(r.rock).rock(Vector3(0, 1.1, 0), Vector3(0.55, 0.42, 0.5), 0.18, 7).rock(Vector3(0.6, 0.7, 0.2), Vector3(0.22, 0.17, 0.2), 0.18, 6).c(fol()).ball(Vector3(0, 1.42, 0), Vector3(0.42, 0.14, 0.38), 7, 4, 0.0)
		"ringgate":
			f.c(Color(r.rock).lightened(0.1)).lathe([Vector2(1.5, 0), Vector2(1.3, 0.3), Vector2(0, 0.32)], 10, false)
			f.on(P.SPIN_Z, Vector3(0, 1.9, 0)).at(Vector3(0, 1.9, 0), Vector3(90, 0, 0)).c("#f6dfa3", 0.6).ring(Vector3.ZERO, 1.45, 0.1, 22, 5)
			for i in 6: f.at(Vector3(sin(TAU * i / 6.0) * 1.45, 0, cos(TAU * i / 6.0) * 1.45)).crystal(Vector3(0, -0.2, 0), 0.4, 0.13).pop()
			f.pop()
