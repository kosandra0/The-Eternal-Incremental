class_name Flora
extends RefCounted
## Trees, bushes and undergrowth that look grown: trunks fork and have roots, crowns are many tufts of leaves that are dark below and
## bright on top, and single leaves stand out of the edge. Plants far from the road get fewer leaves.

const P := Forge.P
const BARK := {"round": "#7d6246", "oldtree": "#6b563c", "birch": "#e9e4d6", "poplar": "#85694b", "blossom": "#7f6152", "autumn": "#664b39", "facetree": "#6f5a42"}


static func _dark(k: Color) -> Color: return k.darkened(0.36).lerp(Color("#1f4a46"), 0.16)
static func _light(k: Color) -> Color: return k.lightened(0.13).lerp(Color("#ffe98a"), 0.13)


## One tuft of a crown. `mid` and `size` describe the whole crown, so that light and shade run over all tufts together.
static func tuft(f: Forge, c: Vector3, r: float, mid: Vector3, size: float, k: Color, leaves: int, flat: float = 0.84) -> void:
	var g := f.rng
	var seg := 7
	var rings := 4
	var dark := _dark(k)
	var light := _light(k)
	var turn := g.randf() * TAU
	var pts: Array = []
	for i in rings + 1:
		var lat := lerpf(-PI * 0.42, PI * 0.5, float(i) / rings)
		var row := PackedVector3Array()
		for j in seg:
			var a := turn + TAU * (j + 0.5 * (i % 2)) / seg
			var d := Vector3(cos(lat) * sin(a), sin(lat) * flat, cos(lat) * cos(a))
			row.append(c + d * r * (g.randf_range(0.84, 1.14) if i < rings else 1.0))
		pts.append(row)
	var shade := func(p: Vector3, j: float) -> Color:
		var t := clampf(0.5 + 0.62 * (p.y - mid.y) / size + 0.16 * (p.y - c.y) / r + j, 0.0, 1.0)
		var q := dark.lerp(k, t * 2.0) if t < 0.5 else k.lerp(light, t * 2.0 - 1.0)
		q.a = 1.0
		return q
	var corner := func(p: Vector3, j: float) -> void: f._v(p, ((p - c).normalized() * 0.65 + (p - mid).normalized() * 0.5 + Vector3(0, 0.12, 0)).normalized(), shade.call(p, j))
	for i in rings:
		for j in seg:
			var a: Vector3 = pts[i][j]
			var b: Vector3 = pts[i][(j + 1) % seg]
			var d: Vector3 = pts[i + 1][(j + 1) % seg]
			var e: Vector3 = pts[i + 1][j]
			var w := g.randf_range(-0.07, 0.07)
			for q: Vector3 in ([a, d, b, a, e, d] if i < rings - 1 else [a, d, b]): corner.call(q, w)
	for i in leaves:
		var y := g.randf_range(-0.45, 0.95)
		var a := g.randf() * TAU
		var d := Vector3(sqrt(1.0 - y * y) * sin(a), y * flat, sqrt(1.0 - y * y) * cos(a))
		var side := d.cross(Vector3(g.randf_range(-1, 1), g.randf_range(-1, 1), g.randf_range(-1, 1))).normalized()
		var s := r * g.randf_range(0.34, 0.52)
		var o := c + d * r * 0.9
		var tip := o + (d * 0.75 + d.cross(side) * 0.55 + Vector3(0, -0.22, 0)).normalized() * s
		var k2: Color = shade.call(o, g.randf_range(0.02, 0.26))
		for q: Vector3 in [o - side * s * 0.34, tip, o + side * s * 0.34, o + side * s * 0.34, tip, o - side * s * 0.34]: f._v(q, (d + Vector3(0, 0.3, 0)).normalized(), k2)


## A crown of tufts inside an egg of the given half-sizes.
static func crown(f: Forge, mid: Vector3, size: Vector3, k: Color, tufts: int, leaves: int, big: float = 0.52) -> void:
	var g := f.rng
	var r := (size.x + size.z) * 0.5
	tuft(f, mid + Vector3(0, size.y * 0.22, 0), r * 0.68, mid, size.y, k, leaves)
	for i in tufts:
		var t := (i + 0.5) / tufts
		var y := lerpf(-0.48, 0.78, fposmod(i * 0.618, 1.0))
		var a := TAU * t + g.randf_range(-0.3, 0.3)
		var out := sqrt(maxf(0.0, 1.0 - y * y)) * g.randf_range(0.58, 0.78)
		tuft(f, mid + Vector3(sin(a) * out * size.x, y * size.y * 0.8, cos(a) * out * size.z), r * big * g.randf_range(0.8, 1.12), mid, size.y, k.lerp(Color(k.g, k.g, k.b * 0.7), g.randf_range(0.0, 0.14)), leaves)


## Trunk with roots, a bend and forks that reach into the crown. Returns the top.
static func trunk(f: Forge, h: float, w: float, bark: Variant, forks: int, spread: float, roots: int = 4) -> Vector3:
	var g := f.rng
	var k := Color(bark) if bark is String else bark as Color
	var bend := Vector3(g.randf_range(-0.14, 0.14), 0, g.randf_range(-0.14, 0.14)) * h * 0.5
	var fork := Vector3(bend.x * 0.7, h * 0.62, bend.z * 0.7)
	var top := Vector3(bend.x, h, bend.z)
	f.on(P.BODY).c(k).sweep([Vector3(0, -0.06, 0), Vector3(bend.x * 0.1, h * 0.16, bend.z * 0.1), fork, top], [w * 1.75, w * 1.05, w * 0.78, w * 0.5], 7)
	for i in roots:
		var a := TAU * i / roots + g.randf_range(-0.4, 0.4)
		var d := Vector3(sin(a), 0, cos(a))
		f.c(k.darkened(0.07)).sweep([d * w * 0.6 + Vector3(0, h * 0.13, 0), d * w * 1.9 + Vector3(0, 0.05, 0), d * w * g.randf_range(2.8, 3.6) + Vector3(0, -0.05, 0)], [w * 0.55, w * 0.4, w * 0.12], 4)
	for i in forks:
		var a := TAU * i / forks + g.randf_range(-0.5, 0.5)
		var d := Vector3(sin(a), 0, cos(a)) * spread
		f.c(k.lightened(0.05)).sweep([fork - Vector3(0, h * 0.1 * (i % 2), 0), fork + d * 0.5 + Vector3(0, h * 0.2, 0), fork + d + Vector3(0, h * 0.5, 0)], [w * 0.55, w * 0.38, w * 0.16], 5)
	return top


## `k`: colour of the leaves. `far`: nobody will see it from near.
static func tree(f: Forge, kind: String, k: Color, far: bool = false) -> void:
	var g := f.rng
	var tufts := 5 if far else 8
	var leaves := 5 if far else 13
	var bark: String = BARK.get(kind, BARK.round)
	match kind:
		"round", "autumn":
			var h := g.randf_range(1.25, 1.75)
			var top := trunk(f, h, 0.15, bark, 2 if far else 3, 0.55, 0 if far else 4)
			f.on(P.SWAY)
			crown(f, top + Vector3(0, 0.62, 0), Vector3(1.12, 0.92, 1.08) * g.randf_range(0.9, 1.1), k, tufts, leaves)
		"oldtree":
			var top := trunk(f, 2.1, 0.3, bark, 3 if far else 5, 1.0, 3 if far else 6)
			f.on(P.BODY).c("#7f9a4e").ball(Vector3(0.16, 0.5, 0.2), Vector3(0.2, 0.3, 0.16), 6, 4)
			f.on(P.SWAY)
			crown(f, top + Vector3(0, 0.7, 0), Vector3(1.75, 1.05, 1.7), k, tufts + 4, leaves, 0.42)
			if not far:
				for i in 7:		# moss that hangs from the crown
					var a := TAU * i / 7.0
					var p := top + Vector3(sin(a) * 1.35, g.randf_range(0.0, 0.3), cos(a) * 1.35)
					f.c(_dark(k).lightened(0.12)).at(p, Vector3(180 + g.randf_range(-8, 8), rad_to_deg(a), 0)).leaf(g.randf_range(0.5, 0.95), 0.13, 0.05, 2).pop()
		"blossom":
			var top := trunk(f, 1.25, 0.14, bark, 2 if far else 4, 0.7, 0 if far else 4)
			f.on(P.SWAY)
			crown(f, top + Vector3(0, 0.6, 0), Vector3(1.2, 0.8, 1.15), k, tufts, leaves + 2, 0.48)
			if not far:
				f.c(k.lightened(0.2))
				for i in 9: f.at(Vector3(g.randf_range(-1.3, 1.3), 0.07, g.randf_range(-1.3, 1.3)), Vector3(80, g.randf_range(0, 360), 0)).leaf(0.12, 0.1, 0.1, 1).pop()
		"birch":
			var h := g.randf_range(2.0, 2.5)
			var top := trunk(f, h, 0.085, bark, 0 if far else 2, 0.35, 0)
			if not far:
				f.on(P.BODY).c("#4a4440")
				for i in 7: f.box(Vector3(0.07 * sin(i * 2.3) + top.x * 0.14 * i * 0.6, 0.22 + 0.26 * i, 0.07 * cos(i * 2.3) + top.z * 0.14 * i * 0.6), Vector3(0.09, 0.03, 0.09))
			f.on(P.SWAY)
			crown(f, top + Vector3(0, 0.1, 0), Vector3(0.62, 1.05, 0.6), k.lerp(Color("#d8dc6a"), 0.25), tufts - 1, leaves, 0.62)
		"poplar":
			var top := trunk(f, 0.9, 0.12, bark, 0, 0.0, 0 if far else 3)
			f.on(P.SWAY)
			for i in 5:
				var t := i / 4.0
				tuft(f, top + Vector3(g.randf_range(-0.08, 0.08), 0.25 + 0.58 * i, g.randf_range(-0.08, 0.08)), 0.5 * sin(PI * (0.3 + 0.6 * t)) + 0.1, top + Vector3(0, 1.3, 0), 1.5, k.darkened(0.06), leaves, 1.25)
		"pine", "snowpine": pine(f, k, kind == "snowpine", far)


## A fir with ragged, hanging branches.
static func pine(f: Forge, k: Color, snow: bool, far: bool) -> void:
	var g := f.rng
	var h := g.randf_range(2.7, 3.7)
	var wide := g.randf_range(0.95, 1.15)
	f.on(P.BODY).c("#6d543d").sweep([Vector3(0, -0.05, 0), Vector3(0, h * 0.5, 0), Vector3(0, h * 0.95, 0)], [0.17, 0.1, 0.03], 6)
	f.on(P.SWAY)
	var rows := 5 if far else 7
	var tips := 8 if far else 11
	var dark := _dark(k)
	for i in rows:
		var t := float(i) / rows
		var y := lerpf(0.42, h * 0.9, t)
		var w := wide * pow(1.0 - t * 0.86, 0.9)
		var drop := 0.26 * (1.0 - t * 0.5)
		var turn := g.randf() * TAU
		var peak := Vector3(0, y + h / rows * 1.25, 0)
		var c0 := dark.lerp(k, 0.25 + 0.45 * t)
		var edge: Array[Vector3] = []
		for j in tips * 2:
			var a := turn + TAU * j / (tips * 2.0)
			var out := w * (g.randf_range(0.92, 1.12) if j % 2 == 0 else 0.62)
			edge.append(Vector3(sin(a) * out, y - (drop if j % 2 == 0 else -0.02), cos(a) * out))
		for j in tips * 2:
			var a := edge[j]
			var b := edge[(j + 1) % (tips * 2)]
			var n := ((a + b) * 0.5 - Vector3(0, y - 0.55 * w, 0)).normalized()
			var lit := g.randf_range(-0.05, 0.05)
			var tip := _light(k).lerp(k, 0.35)
			if snow: tip = Color("#f4f9fb")
			var ka := (tip if j % 2 == 0 else c0).lightened(maxf(0.0, lit))
			var kb := (tip if j % 2 == 1 else c0).lightened(maxf(0.0, lit))
			var kp := c0 if not snow else c0.lerp(Color("#f4f9fb"), 0.3)
			ka.a = 1.0; kb.a = 1.0; kp.a = 1.0
			f._v(a, n, ka); f._v(peak, n, kp); f._v(b, n, kb)
			if not far or i == 0:		# the underside, in the shade
				f._v(a, Vector3(0, -0.5, 0) + n * 0.5, dark); f._v(b, Vector3(0, -0.5, 0) + n * 0.5, dark); f._v(Vector3(0, y + 0.12, 0), Vector3(0, -1, 0), dark)
	f.c(k if not snow else Color("#f4f9fb")).lathe([Vector2(0.09, h * 0.94), Vector2(0, h * 1.1)], 5, false)


static func bush(f: Forge, o: Vector3, s: float, k: Color, far: bool, dots: Variant = null) -> void:
	var g := f.rng
	f.on(P.SWAY, o)
	var mid := o + Vector3(0, 0.3 * s, 0)
	tuft(f, mid, 0.44 * s, mid, 0.5 * s, k, 5 if far else 12, 0.8)
	for i in 2 if far else 3:
		var a := TAU * i / 3.0 + g.randf()
		tuft(f, o + Vector3(sin(a) * 0.36 * s, 0.2 * s, cos(a) * 0.36 * s), g.randf_range(0.26, 0.34) * s, mid, 0.5 * s, k.lightened(g.randf_range(0.0, 0.06)), 4 if far else 9, 0.85)
	if dots != null and not far:
		f.c(dots)
		for i in 9:
			var a := g.randf() * TAU
			var y := g.randf_range(0.1, 0.9)
			f.ball(mid + Vector3(sin(a) * sqrt(1.0 - y * y) * 0.5, y * 0.38, cos(a) * sqrt(1.0 - y * y) * 0.5) * s, 0.045 * s, 4, 3)


static func fern(f: Forge, o: Vector3, s: float, k: Color) -> void:
	var g := f.rng
	f.on(P.SWAY, o)
	var n := 7
	for i in n:
		var a := TAU * i / n + g.randf_range(-0.25, 0.25)
		var d := Vector3(sin(a), 0, cos(a))
		var w := Vector3(cos(a), 0, -sin(a))
		var l := s * g.randf_range(0.42, 0.6)
		var p0 := o
		var p1 := o + d * l * 0.45 + Vector3(0, l * 0.62, 0)
		var p2 := o + d * l * 1.05 + Vector3(0, l * 0.5, 0)
		var up := (Vector3.UP + d * 0.3).normalized()
		var k0 := _dark(k)
		var k1 := k.lightened(g.randf_range(0.0, 0.1))
		k0.a = 1.0; k1.a = 1.0
		var q := w * l * 0.2
		for t: Array in [[p0, p1 - q, p1 + q], [p1 - q, p2, p1 + q]]:
			for e: Vector3 in [t[0], t[1], t[2], t[2], t[1], t[0]]: f._v(e, up, k0 if e == p0 else k1)


static func grass(f: Forge, k: Color, blades: int = 8) -> void:
	var g := f.rng
	f.on(P.SWAY)
	var k0 := k.darkened(0.12)
	for i in blades:
		var a := TAU * i / blades + g.randf()
		var o := Vector3(sin(a), 0, cos(a)) * g.randf_range(0.03, 0.17)
		var lean := Vector3(sin(a), 0, cos(a)) * g.randf_range(0.05, 0.2)
		var tip := o + lean + Vector3(0, g.randf_range(0.2, 0.46), 0)
		var w := Vector3(cos(a), 0, -sin(a)) * 0.035
		var k1 := k.lightened(g.randf_range(0.04, 0.2))
		k0.a = 1.0; k1.a = 1.0
		for e: Vector3 in [o - w, tip, o + w, o + w, tip, o - w]: f._v(e, Vector3(0, 0.95, 0) + lean, k1 if e == tip else k0)


static func stump(f: Forge, moss: Color) -> void:
	f.on(P.BODY).c("#6d543d").lathe([Vector2(0.36, 0), Vector2(0.25, 0.14), Vector2(0.24, 0.4)], 8)
	f.c("#d9bd8b").lathe([Vector2(0.24, 0.4), Vector2(0.13, 0.415)], 8, false).c("#b8955f").lathe([Vector2(0.13, 0.415), Vector2(0, 0.42)], 8, false)
	for i in 4: f.c("#61492f").sweep([Vector3(sin(i * 1.7) * 0.2, 0.14, cos(i * 1.7) * 0.2), Vector3(sin(i * 1.7) * 0.55, -0.03, cos(i * 1.7) * 0.55)], [0.09, 0.03], 5)
	f.c(moss).ball(Vector3(-0.14, 0.36, 0.1), Vector3(0.16, 0.08, 0.14), 6, 4)
	for i in 3: f.c("#f0e6d0").rod(Vector3(0.28, 0.12 + 0.09 * i, 0.05 * i), Vector3(0.33, 0.15 + 0.09 * i, 0.05 * i), 0.02).c("#d98a4a").ball(Vector3(0.33, 0.16 + 0.09 * i, 0.05 * i), Vector3(0.08, 0.03, 0.08), 6, 3)


## What grows under trees: bushes, ferns, saplings.
static func thicket(f: Forge, k: Color, k2: Color, far: bool, dots: Variant) -> void:
	var g := f.rng
	bush(f, Vector3(-0.35, 0, 0.1), 1.1, k, far, dots)
	bush(f, Vector3(0.5, 0, -0.25), 0.8, k2, far)
	if far: return
	for i in 3: fern(f, Vector3(g.randf_range(-0.9, 0.9), 0, g.randf_range(0.3, 0.9)), 1.0, k2)
	f.on(P.SWAY).c("#7d6246").rod(Vector3(0.1, 0, -0.6), Vector3(0.16, 0.95, -0.62), 0.035, 0.02, 4)
	tuft(f, Vector3(0.16, 1.05, -0.62), 0.28, Vector3(0.16, 1.05, -0.62), 0.3, k, 10)
