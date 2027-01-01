class_name Forge
extends RefCounted
## Tiny low-poly modelling kit. Every vertex carries a colour plus, in CUSTOM0, the animated part it belongs to and
## that part's pivot, so one shader can animate every character without a skeleton.

static var quality := 1.0		# scales segment counts; the bake tool uses 0.62 for low-detail models

enum P { BODY, HEAD, ARM_L, SWING, LEG_L, LEG_R, SWAY, WING_L, WING_R, FLOAT, TAIL, SPIN_Y, AIM, SPIN_Z, JAW, CLOTH }

var pos: PackedVector3Array = []
var nor: PackedVector3Array = []
var col: PackedColorArray = []
var cus: PackedFloat32Array = []

var part := 0
var pivot := Vector3.ZERO
var tint := Color.WHITE
var xf := Transform3D.IDENTITY
var jitter := 0.025			# per-face colour variation
var glow := 0.0				# stored in vertex alpha: 1 = lit, 0 = fully emissive
var rng := RandomNumberGenerator.new()

var fade: Variant = null		# second colour that `surface` blends towards along its rows (hair tips, hems)

var shadow_cell := 0.075			# grid of the simplified twin that only casts the shadow; 0 = none
var _stack: Array = []


func _init(seed_value: int = 1) -> void:
	rng.seed = seed_value


func on(p: int, pv: Vector3 = Vector3.ZERO) -> Forge:
	part = p
	pivot = xf * pv
	return self


func c(v: Variant, g: float = 0.0) -> Forge:
	tint = v if v is Color else Color(str(v))
	glow = g
	return self


func push(t: Transform3D) -> Forge:
	_stack.append(xf)
	xf = xf * t
	return self


func at(p: Vector3, rot_deg: Vector3 = Vector3.ZERO, s: Variant = 1.0) -> Forge:
	var b := Basis.from_euler(rot_deg * PI / 180.0)
	b = b.scaled_local(s if s is Vector3 else Vector3.ONE * float(s))
	return push(Transform3D(b, p))


func pop() -> Forge:
	xf = _stack.pop_back()
	return self


func _v(p: Vector3, n: Vector3, k: Color) -> void:
	pos.append(xf * p)
	nor.append((xf.basis.inverse().transposed() * n).normalized())
	col.append(k)
	cus.append_array([float(part), pivot.x, pivot.y, pivot.z])


func _shade() -> Color:
	var d := rng.randf_range(-jitter, jitter)
	var k := Color(clampf(tint.r + d, 0, 1), clampf(tint.g + d, 0, 1), clampf(tint.b + d, 0, 1))
	k.a = 1.0 - glow
	return k


## Counter-clockwise when seen from outside.
func tri(a: Vector3, b: Vector3, d: Vector3, n: Variant = null) -> Forge:
	var nn: Vector3 = n if n is Vector3 else (b - a).cross(d - a).normalized()
	var k := _shade()
	# Godot's front faces wind clockwise.
	_v(a, nn, k); _v(d, nn, k); _v(b, nn, k)
	return self


func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3) -> Forge:
	var n := (b - a).cross(e - a)
	if n.length_squared() < 1e-9:
		n = (d - b).cross(e - b)
	n = n.normalized()
	var k := _shade()
	_v(a, n, k); _v(d, n, k); _v(b, n, k)
	_v(a, n, k); _v(e, n, k); _v(d, n, k)
	return self


## Box with optional top scale (taper) and chamfered look through a slightly smaller top.
func box(center: Vector3, size: Vector3, top: float = 1.0) -> Forge:
	var h := size * 0.5
	var p: Array[Vector3] = []
	for y in 2:
		var k := top if y == 1 else 1.0
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			p.append(center + Vector3(q.x * h.x * k, (y * 2 - 1) * h.y, q.y * h.z * k))
	quad(p[0], p[1], p[2], p[3])
	quad(p[7], p[6], p[5], p[4])
	for i in 4:
		var j := (i + 1) % 4
		quad(p[j], p[i], p[4 + i], p[4 + j])
	return self


## Smooth-shaded ellipsoid. `cut` keeps only the part above that height (-1..1), for caps and hair.
func ball(center: Vector3, r: Variant, seg: int = 10, rings: int = 7, cut: float = -1.0, squash: float = 0.0) -> Forge:
	var rr: Vector3 = r if r is Vector3 else Vector3.ONE * float(r)
	seg = maxi(4, roundi(seg * quality))
	rings = maxi(3, roundi(rings * quality))
	var a0 := asin(clampf(cut, -1.0, 1.0))
	var pts: Array = []
	for i in rings + 1:
		var lat := lerpf(a0, PI * 0.5, float(i) / rings)
		var row: Array = []
		for j in seg:
			var lon := TAU * j / seg
			var d := Vector3(cos(lat) * sin(lon), sin(lat), cos(lat) * cos(lon))
			if squash > 0.0:
				d.y = d.y * (1.0 - squash * (1.0 if d.y < 0.0 else 0.0))
			row.append(d)
		pts.append(row)
	for i in rings:
		for j in seg:
			var k := _shade()
			var a: Vector3 = pts[i][j]
			var b: Vector3 = pts[i][(j + 1) % seg]
			var d: Vector3 = pts[i + 1][(j + 1) % seg]
			var e: Vector3 = pts[i + 1][j]
			var inv := Vector3(1.0 / rr.x, 1.0 / rr.y, 1.0 / rr.z)
			_v(center + a * rr, a * inv, k); _v(center + d * rr, d * inv, k); _v(center + b * rr, b * inv, k)
			if i < rings - 1:
				_v(center + a * rr, a * inv, k); _v(center + e * rr, e * inv, k); _v(center + d * rr, d * inv, k)
	if cut > -0.99:
		var k := _shade()
		var y: float = center.y + pts[0][0].y * rr.y
		for j in seg:
			var a: Vector3 = center + pts[0][j] * rr
			var b: Vector3 = center + pts[0][(j + 1) % seg] * rr
			_v(Vector3(center.x, y, center.z), Vector3.DOWN, k); _v(a, Vector3.DOWN, k); _v(b, Vector3.DOWN, k)
	return self


## Solid of revolution around Y. Points are (radius, height), bottom to top.
func lathe(points: Array, seg: int = 10, smooth: bool = true, offset: Vector3 = Vector3.ZERO, flat_z: float = 1.0) -> Forge:
	if quality < 1.0 and seg > 6:
		seg = maxi(5, roundi(seg * quality))
	for i in points.size() - 1:
		var p: Vector2 = points[i]
		var q: Vector2 = points[i + 1]
		var slope := Vector2(q.y - p.y, p.x - q.x).normalized()
		for j in seg:
			var a0 := TAU * j / seg
			var a1 := TAU * (j + 1) / seg
			var d0 := Vector3(sin(a0), 0, cos(a0) * flat_z)
			var d1 := Vector3(sin(a1), 0, cos(a1) * flat_z)
			var k := _shade()
			var n0 := Vector3(d0.x * slope.x, slope.y, d0.z * slope.x).normalized()
			var n1 := Vector3(d1.x * slope.x, slope.y, d1.z * slope.x).normalized()
			if not smooth:
				n0 = (n0 + n1).normalized()
				n1 = n0
			var a := offset + d0 * p.x + Vector3.UP * p.y
			var b := offset + d1 * p.x + Vector3.UP * p.y
			var d := offset + d1 * q.x + Vector3.UP * q.y
			var e := offset + d0 * q.x + Vector3.UP * q.y
			if q.x > 0.0001:
				_v(a, n0, k); _v(e, n0, k); _v(d, n1, k)
			if p.x > 0.0001:
				_v(a, n0, k); _v(d, n1, k); _v(b, n1, k)
	return self


## Tapered cylinder between two points, with caps.
func rod(a: Vector3, b: Vector3, ra: float, rb: float = -1.0, seg: int = 6, smooth: bool = true) -> Forge:
	if rb < 0.0:
		rb = ra
	var d := b - a
	var l := d.length()
	if l < 0.0001:
		return self
	var y := d / l
	var x := y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	push(Transform3D(Basis(x, y, x.cross(y)), a))
	lathe([Vector2(0, 0), Vector2(ra, 0), Vector2(rb, l), Vector2(0, l)], seg, smooth)
	return pop()


## Rounded limb: a rod with ball ends.
func limb(a: Vector3, b: Vector3, ra: float, rb: float = -1.0, seg: int = 7) -> Forge:
	rod(a, b, ra, rb, seg)
	ball(b, rb if rb > 0.0 else ra, seg, 4)
	return self


func tube(points: Array, r0: float, r1: float, seg: int = 6) -> Forge:
	for i in points.size() - 1:
		var t0 := float(i) / (points.size() - 1)
		var t1 := float(i + 1) / (points.size() - 1)
		rod(points[i], points[i + 1], lerpf(r0, r1, t0), lerpf(r0, r1, t1), seg)
		if i > 0:
			ball(points[i], lerpf(r0, r1, t0), seg, 4)
	return self


## Two-sided leaf or petal from the base along +Y of the current transform, cupped by `curl`.
func leaf(length: float, width: float, curl: float = 0.2, seg: int = 4) -> Forge:
	var prev_l := Vector3.ZERO
	var prev_r := Vector3.ZERO
	var prev_m := Vector3.ZERO
	for i in range(1, seg + 1):
		var t := float(i) / seg
		var w := width * 0.5 * sin(PI * pow(t, 0.75)) if i < seg else 0.0
		var z := curl * t * t * length
		var m := Vector3(0, length * t, z)
		var l := Vector3(-w, length * t, z + w * 0.35)
		var r := Vector3(w, length * t, z + w * 0.35)
		for side in 2:
			if side == 0:
				quad(prev_l, prev_m, m, l); quad(prev_m, prev_r, r, m)
			else:
				quad(prev_m, prev_l, l, m); quad(prev_r, prev_m, m, r)
		prev_l = l
		prev_r = r
		prev_m = m
	return self


func flower(center: Vector3, r: float, petals: int, petal_col: Variant, heart: Variant, tilt: float = 60.0) -> Forge:
	c(petal_col)
	for i in petals:
		at(center, Vector3(0, 360.0 * i / petals, 0))
		at(Vector3.ZERO, Vector3(tilt, 0, 0))
		leaf(r, r * 0.8, 0.1, 3)
		pop(); pop()
	c(heart)
	ball(center + Vector3(0, r * 0.08, 0), r * 0.28, 7, 4)
	return self


## Flat ring in the XZ plane.
func ring(center: Vector3, r: float, thick: float, seg: int = 14, sides: int = 5) -> Forge:
	for i in seg:
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		for j in sides:
			var b0 := TAU * j / sides
			var b1 := TAU * (j + 1) / sides
			var k := _shade()
			var pts: Array = []
			for q: Vector2 in [Vector2(a0, b0), Vector2(a1, b0), Vector2(a1, b1), Vector2(a0, b1)]:
				var dir := Vector3(sin(q.x), 0, cos(q.x))
				var n := dir * cos(q.y) + Vector3.UP * sin(q.y)
				pts.append([center + dir * r + n * thick, n])
			_v(pts[0][0], pts[0][1], k); _v(pts[2][0], pts[2][1], k); _v(pts[1][0], pts[1][1], k)
			_v(pts[0][0], pts[0][1], k); _v(pts[3][0], pts[3][1], k); _v(pts[2][0], pts[2][1], k)
	return self


## Extrudes a convex or star-shaped outline (XY, counter-clockwise) along Z.
func plate(outline: Array, depth: float) -> Forge:
	var poly := PackedVector2Array(outline)
	var idx := Geometry2D.triangulate_polygon(poly)
	var h := depth * 0.5
	for i in range(0, idx.size(), 3):
		var a := poly[idx[i]]
		var b := poly[idx[i + 1]]
		var d := poly[idx[i + 2]]
		if (b - a).cross(d - a) < 0.0:
			var t := b
			b = d
			d = t
		tri(Vector3(a.x, a.y, h), Vector3(b.x, b.y, h), Vector3(d.x, d.y, h))
		tri(Vector3(a.x, a.y, -h), Vector3(d.x, d.y, -h), Vector3(b.x, b.y, -h))
	var ccw := not Geometry2D.is_polygon_clockwise(poly)
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		if not ccw:
			var t := a
			a = b
			b = t
		quad(Vector3(a.x, a.y, -h), Vector3(b.x, b.y, -h), Vector3(b.x, b.y, h), Vector3(a.x, a.y, h))
	return self


## Faceted stone: a jittered low-resolution ball.
func rock(center: Vector3, r: Vector3, rough: float = 0.18, seg: int = 7) -> Forge:
	var rings := 4
	var pts: Array = []
	for i in rings + 1:
		var lat := lerpf(-PI * 0.5, PI * 0.5, float(i) / rings)
		var row: Array = []
		var one := i == 0 or i == rings
		var shared := Vector3.ZERO
		for j in seg:
			var lon := TAU * (j + 0.5 * (i % 2)) / seg
			var d := Vector3(cos(lat) * sin(lon), sin(lat), cos(lat) * cos(lon)) * (1.0 + rng.randf_range(-rough, rough))
			if one:
				if j == 0: shared = d
				d = shared
			row.append(center + d * r)
		pts.append(row)
	for i in rings:
		for j in seg:
			var a: Vector3 = pts[i][j]
			var b: Vector3 = pts[i][(j + 1) % seg]
			var d: Vector3 = pts[i + 1][(j + 1) % seg]
			var e: Vector3 = pts[i + 1][j]
			if i > 0: tri(a, b, d if i < rings - 1 else e)
			if i < rings - 1: tri(a, d, e)
	return self


func crystal(base: Vector3, h: float, r: float, tilt: Vector3 = Vector3.ZERO, seg: int = 5) -> Forge:
	at(base, tilt)
	lathe([Vector2(0, 0), Vector2(r * 0.7, 0), Vector2(r, h * 0.55), Vector2(0, h)], seg, false)
	return pop()


## Smooth surface over rows of points. Rows run "up", columns run counter-clockwise seen from outside, so the
## outside is column step x row step. `closed` joins the last column to the first; `both` also shows the inside.
func surface(rows: Array, closed: bool = true, both: bool = false) -> Forge:
	var nr := rows.size()
	var nc: int = rows[0].size()
	var nn: Array = []
	for i in nr:
		var r := PackedVector3Array()
		r.resize(nc)
		nn.append(r)
	var last := nc if closed else nc - 1
	for i in nr - 1:
		for j in last:
			var k := (j + 1) % nc
			var a: Vector3 = rows[i][j]
			var b: Vector3 = rows[i][k]
			var d: Vector3 = rows[i + 1][k]
			var e: Vector3 = rows[i + 1][j]
			var n := (d - a).cross(e - b)
			nn[i][j] += n; nn[i][k] += n; nn[i + 1][k] += n; nn[i + 1][j] += n
	for i in nr - 1:
		var t0 := float(i) / (nr - 1)
		for j in last:
			var k := (j + 1) % nc
			var a: Vector3 = rows[i][j]
			var b: Vector3 = rows[i][k]
			var d: Vector3 = rows[i + 1][k]
			var e: Vector3 = rows[i + 1][j]
			var s := _shade()
			var s1 := s
			if fade != null:
				s1 = s.lerp(Color(fade, s.a), 1.0 - float(i + 1) / (nr - 1))
				s = s.lerp(Color(fade, s.a), 1.0 - t0)
			var low := a.distance_squared_to(b) > 1e-8
			var high := e.distance_squared_to(d) > 1e-8
			if low:
				_v(a, nn[i][j], s); _v(d, nn[i + 1][k], s1); _v(b, nn[i][k], s)
			if high:
				_v(a, nn[i][j], s); _v(e, nn[i + 1][j], s1); _v(d, nn[i + 1][k], s1)
			if both:
				var q := Color(s.r * 0.72, s.g * 0.72, s.b * 0.72, s.a)
				if low:
					_v(a, -nn[i][j], q); _v(b, -nn[i][k], q); _v(d, -nn[i + 1][k], q)
				if high:
					_v(a, -nn[i][j], q); _v(d, -nn[i + 1][k], q); _v(e, -nn[i + 1][j], q)
	return self


## Stacked cross-sections [y, rx, rz, cx, cz], bottom to top. `sq` 2 is an ellipse, higher is boxier.
## `folds` gives cloth folds that fade out towards the top. `open` leaves that many degrees free in front.
func loft(secs: Array, seg: int = 14, sq: float = 2.0, off: float = 0.0, open: float = 0.0, folds: int = 0, depth: float = 0.0, both: bool = false) -> Forge:
	seg = maxi(6, roundi(seg * quality))
	var rows: Array = []
	var o := deg_to_rad(open) * 0.5
	var closed := open <= 0.0
	var cols := seg if closed else seg + 1
	for i in secs.size():
		var s: Array = secs[i]
		var row := PackedVector3Array()
		var v := 1.0 - float(i) / maxi(1, secs.size() - 1)
		for j in cols:
			var a := TAU * j / seg if closed else o + (TAU - 2.0 * o) * j / seg
			var x := sin(a)
			var z := cos(a)
			if sq != 2.0:
				x = signf(x) * pow(absf(x), 2.0 / sq)
				z = signf(z) * pow(absf(z), 2.0 / sq)
			var k := 1.0 + (depth * v * cos(a * folds) if folds > 0 else 0.0)
			row.append(Vector3((float(s[1]) + off) * x * k + (float(s[3]) if s.size() > 3 else 0.0), s[0], (float(s[2]) + off) * z * k + (float(s[4]) if s.size() > 4 else 0.0)))
		rows.append(row)
	return surface(rows, closed, both)


static func smooth_path(pts: Array, sub: int) -> Array:
	if sub <= 1 or pts.size() < 3: return pts
	var o: Array = []
	for i in pts.size() - 1:
		var a: Vector3 = pts[maxi(0, i - 1)]
		var d: Vector3 = pts[mini(pts.size() - 1, i + 2)]
		for k in sub: o.append((pts[i] as Vector3).cubic_interpolate(pts[i + 1], a, d, float(k) / sub))
	o.append(pts[-1])
	return o


## Tube along a path. `radii` are spread over its length; `flat` < 1 flattens it across `face`. Ends are closed.
func sweep(points: Array, radii: Array, seg: int = 7, flat: float = 1.0, sub: int = 1, face: Vector3 = Vector3.BACK) -> Forge:
	seg = maxi(4, roundi(seg * quality))
	if quality < 1.0: sub = maxi(1, sub - 1)
	var pts := smooth_path(points, sub)
	var n := pts.size()
	var rows: Array = []
	var x := Vector3.ZERO
	for i in n:
		var t: Vector3 = ((pts[mini(n - 1, i + 1)] as Vector3) - (pts[maxi(0, i - 1)] as Vector3)).normalized()
		if x == Vector3.ZERO:
			x = t.cross(face)
			if x.length_squared() < 1e-4: x = t.cross(Vector3.RIGHT)
		x = (x - t * x.dot(t)).normalized()
		var z := x.cross(t)
		var u := float(i) / (n - 1) * (radii.size() - 1)
		var r := lerpf(radii[int(u)], radii[mini(radii.size() - 1, int(u) + 1)], u - int(u))
		var row := PackedVector3Array()
		for j in seg:
			var a := TAU * j / seg
			row.append(pts[i] + x * sin(a) * r + z * cos(a) * r * flat)
		if i == 0:
			var cap := PackedVector3Array()
			for j in seg: cap.append(pts[0] - t * r * 0.35)
			rows.append(cap)
		rows.append(row)
		if i == n - 1:
			var cap := PackedVector3Array()
			for j in seg: cap.append(pts[i] + t * r * 0.35)
			rows.append(cap)
	return surface(rows)


## Soft contact shading: faces that look down get darker, so arms, hats and hems separate from what is below them.
func soft_shade(amount: float = 0.2) -> Forge:
	for i in pos.size():
		if col[i].a > 0.5:
			var k := 1.0 - amount * maxf(0.0, -nor[i].y) + 0.04 * maxf(0.0, nor[i].y)
			col[i] = Color(minf(1.0, col[i].r * k), minf(1.0, col[i].g * k), minf(1.0, col[i].b * k), col[i].a)
	return self


## Darkens lower vertices so models sit on the ground. Call before baking.
func ground_shade(height: float, amount: float = 0.22) -> Forge:
	for i in pos.size():
		if col[i].a > 0.5:
			var k := 1.0 - amount * clampf(1.0 - pos[i].y / height, 0.0, 1.0)
			col[i] = Color(col[i].r * k, col[i].g * k, col[i].b * k, col[i].a)
	return self


func tris() -> int:
	return pos.size() / 3


## The same model cut into map tiles, so what the camera does not see is not drawn. The first tile carries the others.
func tiles(x0: float, x1: float, nx: int, z0: float, z1: float, nz: int) -> ArrayMesh:
	var cut: Array[Forge] = []
	for i in nx * nz:
		cut.append(Forge.new(1))
		cut[i].shadow_cell = shadow_cell
	for t in range(0, pos.size(), 3):
		var m := (pos[t] + pos[t + 1] + pos[t + 2]) / 3.0
		var f := cut[clampi(int((m.x - x0) / (x1 - x0) * nx), 0, nx - 1) + nx * clampi(int((m.z - z0) / (z1 - z0) * nz), 0, nz - 1)]
		for k in 3:
			f.pos.append(pos[t + k])
			f.nor.append(nor[t + k])
			f.col.append(col[t + k])
			for q in 4: f.cus.append(cus[(t + k) * 4 + q])
	var out := cut.filter(func(f: Forge) -> bool: return not f.pos.is_empty()).map(func(f: Forge) -> ArrayMesh: return f.mesh())
	var first: ArrayMesh = out[0]
	first.set_meta("tiles", out.slice(1))
	return first


func mesh(with_parts: bool = true) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if with_parts:
		st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_HALF)
	for i in pos.size():
		st.set_normal(nor[i])
		st.set_color(col[i])
		if with_parts:
			st.set_custom(0, Color(cus[i * 4], cus[i * 4 + 1], cus[i * 4 + 2], cus[i * 4 + 3]))
		st.add_vertex(pos[i])
	st.index()
	var m := st.commit()
	if with_parts and shadow_cell > 0.0 and pos.size() > 900: m.set_meta("shadow", _shadow())
	return m


## The same shape with its points gathered on a grid as fine as a shadow pixel: about a fifth of the triangles.
func _shadow() -> ArrayMesh:
	var at_cell := {}
	var ps := PackedVector3Array()
	var cs := PackedColorArray()
	var idx := PackedInt32Array()
	idx.resize(pos.size())
	for i in pos.size():
		var g := (pos[i] / shadow_cell).round()
		var part_id := cus[i * 4]
		var key := Vector4(g.x, g.y, g.z, part_id * 64.0 + roundf((cus[i * 4 + 1] + cus[i * 4 + 2] * 3.0 + cus[i * 4 + 3] * 7.0) * 4.0))
		var at_i: int = at_cell.get(key, -1)
		if at_i < 0:
			at_i = ps.size()
			at_cell[key] = at_i
			ps.append(pos[i])
			cs.append(Color(part_id, cus[i * 4 + 1], cus[i * 4 + 2], cus[i * 4 + 3]))
		idx[i] = at_i
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_HALF)
	for i in ps.size():
		st.set_custom(0, cs[i])
		st.add_vertex(ps[i])
	var seen := {}
	for t in range(0, idx.size(), 3):
		var a := idx[t]
		var b := idx[t + 1]
		var d := idx[t + 2]
		if a == b or b == d or a == d: continue
		var key := Vector3i(a, b, d)
		if seen.has(key): continue
		seen[key] = true
		for q: int in [a, b, d]: st.add_index(q)
	return st.commit()
