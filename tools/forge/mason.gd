class_name Mason
extends RefCounted
## Building parts: cut stone, shingles, timber, windows, tools and greenery. Everything stands on y = 0 and faces +Z.

const P := Forge.P
const WOOD := "#a87c4c"
const WOOD_D := "#77563a"
const STONE := "#b3aa98"
const STONE_D := "#8d8577"
const ROOF := "#c4694a"
const GOLD := "#e2b14a"
const IRON := "#878f96"
const GREEN := "#7aa050"
const GLOW := "#ffdf98"


static func vary(f: Forge, k: Variant, by: float = 0.09) -> Color:
	var kk: Color = k if k is Color else Color(str(k))
	var d := f.rng.randf_range(-by, by)
	return kk.lightened(d) if d > 0.0 else kk.darkened(-d)


static func ringp(i: float, n: float, r: float, y: float = 0.0, turn: float = 0.0) -> Vector3:
	var a := TAU * (i + turn) / n
	return Vector3(sin(a) * r, y, cos(a) * r)


static func yaw(i: float, n: float, turn: float = 0.0) -> Vector3:
	return Vector3(0, 360.0 * (i + turn) / n, 0)


## Courses of cut blocks around a round or many-sided body.
static func stones(f: Forge, r0: float, r1: float, y0: float, y1: float, rows: int, n: int, k: Variant, depth: float = 0.16) -> void:
	var h := (y1 - y0) / rows
	f.c(Color(k).darkened(0.32)).lathe([Vector2(r0 - 0.03, y0), Vector2(r1 - 0.03, y1), Vector2(0, y1)], n, false)
	for j in rows:
		var t := (j + 0.5) / rows
		var r := lerpf(r0, r1, t)
		for i in n:
			f.c(vary(f, k)).at(ringp(i, n, r - depth * 0.35, y0 + h * (j + 0.5), 0.5 * (j % 2)), yaw(i, n, 0.5 * (j % 2)) + Vector3(-rad_to_deg(atan2(r0 - r1, y1 - y0)), 0, f.rng.randf_range(-1.5, 1.5)))
			f.box(Vector3.ZERO, Vector3(TAU * r / n * 0.955, h * 0.93, depth), 0.96).pop()


## Low round terrace of big stones with a paved top and some growth around it.
static func plinth(f: Forge, r: float, k: Variant = STONE, grass: bool = true) -> void:
	f.on(P.BODY)
	var n := 11
	for i in n:
		f.c(vary(f, k, 0.12)).at(ringp(i, n, r * 0.9, 0.1), yaw(i, n) + Vector3(-9, 0, f.rng.randf_range(-3, 3))).box(Vector3.ZERO, Vector3(TAU * r / n * 0.98, 0.24 + f.rng.randf_range(-0.02, 0.03), r * 0.34), 0.9).pop()
	f.c(Color(k).lightened(0.08)).lathe([Vector2(r * 0.86, 0.1), Vector2(r * 0.82, 0.225), Vector2(0, 0.235)], n, false)
	for i in 6: f.c(vary(f, k, 0.07)).at(ringp(i, 6, r * 0.5, 0.238, 0.3), Vector3(0, i * 71, 0)).box(Vector3.ZERO, Vector3(r * 0.42, 0.03, r * 0.34)).pop()
	if grass:
		for i in 6: tuft(f, ringp(i, 6, r * 1.04, 0.0, 0.37 * (i % 3)), 0.22 + 0.05 * (i % 2))
		for i in 3: f.c(vary(f, k, 0.12)).rock(ringp(i, 3, r * 1.1, 0.04, 0.16), Vector3(0.11, 0.08, 0.1), 0.15, 5)


static func tuft(f: Forge, p: Vector3, h: float = 0.24, k: Variant = GREEN) -> void:
	for i in 4: f.c(vary(f, k, 0.1)).at(p, Vector3(0, 90 * i + f.rng.randf_range(-25, 25), 0)).at(Vector3.ZERO, Vector3(24, 0, 0)).leaf(h * f.rng.randf_range(0.75, 1.1), h * 0.26, 0.25, 2).pop().pop()


static func blooms(f: Forge, p: Vector3, k: Variant, n: int = 3, spread: float = 0.12) -> void:
	for i in n:
		var q := p + Vector3(f.rng.randf_range(-spread, spread), 0.1 + 0.05 * (i % 2), f.rng.randf_range(-spread, spread))
		f.c(GREEN).rod(Vector3(q.x, p.y, q.z), q, 0.012, 0.01, 4).flower(q, 0.075, 5, k, GOLD, 58)


## Cone roof of overlapping shingles.
static func cone(f: Forge, y: float, r: float, h: float, k: Variant, rows: int = 4, n: int = 13, top: Variant = GOLD) -> void:
	var dark := Color(k).darkened(0.35)
	f.c(dark).lathe([Vector2(0, y + 0.02), Vector2(r * 0.96, y - 0.02), Vector2(0, y + h * 0.97)], n, false)
	var lean := rad_to_deg(atan2(r, h))
	var l := sqrt(r * r + h * h) / rows * 1.34
	for j in rows:
		var t := (j + 0.5) / rows
		var m := maxi(5, roundi(n * (1.0 - 0.8 * float(j) / rows)))
		var rr := r * (1.0 - t) + 0.02
		for i in m:
			f.c(vary(f, k, 0.1)).at(ringp(i, m, rr, y + h * t, 0.5 * (j % 2)), yaw(i, m, 0.5 * (j % 2))).at(Vector3.ZERO, Vector3(-lean + 5.0, 0, 0))
			f.box(Vector3.ZERO, Vector3(TAU * r * (1.0 - float(j) / rows) / m * 1.02, l, 0.045), 0.72).pop().pop()
	if top != null: f.c(top).ball(Vector3(0, y + h + 0.03, 0), 0.075, 8, 5).rod(Vector3(0, y + h, 0), Vector3(0, y + h + 0.24, 0), 0.022, 0.008, 5)


## Gable roof, ridge along Z, of overlapping shingles.
static func gable(f: Forge, w: float, d: float, y: float, h: float, k: Variant, wall: Variant, rows: int = 4, n: int = 5) -> void:
	f.c(wall).plate([Vector2(-w * 0.44, y), Vector2(w * 0.44, y), Vector2(0, y + h * 0.9)], d * 0.86)
	var al := rad_to_deg(atan2(h, w * 0.5))
	var sl := sqrt(h * h + w * w * 0.25)
	for s: int in [-1, 1]:
		f.c(Color(k).darkened(0.35)).at(Vector3(s * w * 0.25, y + h * 0.5 - 0.02, 0), Vector3(0, 0, -s * al)).box(Vector3.ZERO, Vector3(sl, 0.04, d * 0.97)).pop()
		for j in rows:
			var t := (j + 0.42) / rows
			for i in n + j % 2:
				var m := n + j % 2
				var z := (i + 0.5) / m * d - d * 0.5
				f.c(vary(f, k, 0.1)).at(Vector3(s * w * 0.5 * (1.0 - t), y + h * t + 0.02, z), Vector3(0, 0, -s * (al - 5.0))).box(Vector3.ZERO, Vector3(sl / rows * 1.28, 0.05, d / m * 0.96)).pop()
	f.c(Color(k).darkened(0.18)).box(Vector3(0, y + h + 0.02, 0), Vector3(0.16, 0.1, d * 1.02), 0.6)
	for z: float in [-d * 0.5, d * 0.5]:
		for s: int in [-1, 1]: f.c(WOOD_D).rod(Vector3(s * w * 0.51, y - 0.03, z), Vector3(0, y + h, z), 0.035, 0.035, 5)


static func window(f: Forge, p: Vector3, turn: float = 0.0, w: float = 0.26, h: float = 0.32, shutter: Variant = null, flowers: Variant = null) -> void:
	f.at(p, Vector3(0, turn, 0))
	f.c(GLOW, 0.75).box(Vector3(0, 0, 0.0), Vector3(w, h, 0.04))
	f.c(WOOD_D).box(Vector3(0, h * 0.5 + 0.02, 0.02), Vector3(w + 0.1, 0.05, 0.07)).box(Vector3(0, -h * 0.5 - 0.02, 0.04), Vector3(w + 0.12, 0.05, 0.12))
	for s: int in [-1, 1]: f.box(Vector3(s * (w * 0.5 + 0.015), 0, 0.02), Vector3(0.045, h, 0.07))
	f.box(Vector3(0, 0, 0.025), Vector3(0.025, h, 0.03)).box(Vector3(0, 0.02, 0.025), Vector3(w, 0.025, 0.03))
	if shutter != null:
		for s: int in [-1, 1]:
			f.c(shutter).at(Vector3(s * (w * 0.5 + 0.1), 0, 0.03), Vector3(0, s * -14, 0)).box(Vector3.ZERO, Vector3(0.13, h * 1.02, 0.035))
			f.c(Color(shutter).darkened(0.2))
			for q in 3: f.box(Vector3(0, -h * 0.3 + h * 0.3 * q, 0.02), Vector3(0.1, 0.02, 0.02))
			f.pop()
	if flowers != null:
		f.c(WOOD).box(Vector3(0, -h * 0.5 - 0.09, 0.09), Vector3(w + 0.08, 0.09, 0.11))
		for i in 4: f.c(GREEN).ball(Vector3((i - 1.5) * w * 0.3, -h * 0.5 - 0.03, 0.1), 0.045, 6, 4).c([flowers, Color("#fff3dc")][i % 2]).ball(Vector3((i - 1.5) * w * 0.3, -h * 0.5 + 0.02, 0.12), 0.032, 6, 4)
	f.pop()


static func door(f: Forge, p: Vector3, turn: float = 0.0, w: float = 0.38, h: float = 0.68, k: Variant = "#7a5a3a") -> void:
	f.at(p, Vector3(0, turn, 0))
	for i in 4: f.c(vary(f, k, 0.1)).box(Vector3((i - 1.5) * w * 0.25, h * 0.5, 0.0), Vector3(w * 0.235, h, 0.05))
	f.c(STONE)
	for s: int in [-1, 1]:
		for j in 3: f.c(vary(f, STONE)).box(Vector3(s * (w * 0.5 + 0.045), h * (j + 0.5) / 3.0, 0.02), Vector3(0.09, h / 3.0 * 0.94, 0.1))
	for i in 5:
		var a := PI * (i + 0.5) / 5.0
		f.c(vary(f, STONE)).at(Vector3(cos(a) * (w * 0.5 + 0.045), h + sin(a) * 0.1, 0.02), Vector3(0, 0, rad_to_deg(a) - 90.0)).box(Vector3.ZERO, Vector3(0.15, 0.1, 0.1)).pop()
	f.c(IRON).box(Vector3(0, h * 0.25, 0.03), Vector3(w * 0.9, 0.035, 0.02)).box(Vector3(0, h * 0.75, 0.03), Vector3(w * 0.9, 0.035, 0.02)).c(GOLD).ball(Vector3(w * 0.3, h * 0.48, 0.05), 0.03, 7, 4)
	f.c(STONE_D).box(Vector3(0, -0.03, 0.14), Vector3(w + 0.22, 0.07, 0.24))
	f.pop()


## A timber-framed house on a stone foundation. Returns the height of the eaves.
static func cottage(f: Forge, w: float, h: float, d: float, wall: Variant, roof: Variant, rh: float = 0.75, shutter: Variant = "#5f7f8a", base: float = 0.22) -> float:
	f.on(P.BODY)
	for s: int in [-1, 1]:
		for i in 5:
			f.c(vary(f, STONE)).box(Vector3((i - 2) * (w + 0.12) / 5.0, base * 0.5, s * d * 0.5), Vector3((w + 0.12) / 5.0 * 0.95, base, 0.16))
			if i < 4: f.c(vary(f, STONE)).box(Vector3(s * w * 0.5, base * 0.5, (i - 1.5) * d / 4.0), Vector3(0.16, base, d / 4.0 * 0.95))
	var y := base + h
	f.c(wall).box(Vector3(0, base + h * 0.5, 0), Vector3(w, h, d))
	for x: int in [-1, 1]:
		for z: int in [-1, 1]: f.c(vary(f, WOOD_D, 0.05)).box(Vector3(x * w * 0.5, base + h * 0.5, z * d * 0.5), Vector3(0.11, h, 0.11))
	for z: int in [-1, 1]:
		f.c(WOOD_D).box(Vector3(0, y - 0.04, z * d * 0.5), Vector3(w + 0.1, 0.09, 0.1)).box(Vector3(0, base + 0.04, z * d * 0.5), Vector3(w + 0.1, 0.08, 0.1))
		for x: int in [-1, 1]: f.rod(Vector3(x * w * 0.47, base + 0.06, z * (d * 0.5 + 0.01)), Vector3(x * w * 0.24, y - 0.05, z * (d * 0.5 + 0.01)), 0.032, 0.032, 4)
	for x: int in [-1, 1]:
		f.box(Vector3(x * w * 0.5, y - 0.04, 0), Vector3(0.1, 0.09, d)).box(Vector3(x * w * 0.5, base + h * 0.5, 0), Vector3(0.09, h, 0.08))
		window(f, Vector3(x * (w * 0.5 + 0.02), base + h * 0.56, d * 0.25), 90.0 * x, 0.2, 0.26, shutter)
	gable(f, w + 0.42, d + 0.36, y - 0.02, rh, roof, wall)
	f.c(GLOW, 0.7).at(Vector3(0, y + rh * 0.36, (d + 0.36) * 0.43 + 0.01), Vector3(90, 0, 0)).lathe([Vector2(0.1, 0), Vector2(0, 0.02)], 9, false).pop().c(WOOD_D).at(Vector3(0, y + rh * 0.36, (d + 0.36) * 0.43 + 0.015), Vector3(90, 0, 0)).ring(Vector3.ZERO, 0.11, 0.022, 10, 4).pop()
	return y


static func chimney(f: Forge, p: Vector3, h: float, smoke: Variant = null) -> void:
	for j in int(h / 0.16):
		for q in 4: f.c(vary(f, "#a5887a", 0.1)).at(p + Vector3(0, 0.16 * j + 0.08, 0), Vector3(0, 90 * q + 45 * 0, 0)).box(Vector3(0.0, 0, 0.1), Vector3(0.24 if (q + j) % 2 == 0 else 0.17, 0.148, 0.1)).pop()
	f.c(STONE_D).box(p + Vector3(0, h + 0.02, 0), Vector3(0.36, 0.08, 0.36))
	if smoke != null: f.c(smoke, 0.9).ball(p + Vector3(0, h + 0.08, 0), Vector3(0.1, 0.05, 0.1), 8, 4)


static func barrel(f: Forge, p: Vector3, s: float = 1.0, k: Variant = WOOD) -> void:
	f.at(p, Vector3(0, f.rng.randf() * 90, 0), s)
	f.c(k).lathe([Vector2(0.13, 0), Vector2(0.17, 0.12), Vector2(0.175, 0.2), Vector2(0.17, 0.28), Vector2(0.13, 0.4), Vector2(0.11, 0.385), Vector2(0, 0.385)], 10, false)
	f.c(IRON).ring(Vector3(0, 0.09, 0), 0.158, 0.016, 10, 4).ring(Vector3(0, 0.31, 0), 0.158, 0.016, 10, 4).pop()


static func crate(f: Forge, p: Vector3, s: float = 0.32, turn: float = 0.0, k: Variant = WOOD) -> void:
	f.at(p + Vector3(0, s * 0.5, 0), Vector3(0, turn, 0))
	f.c(vary(f, k)).box(Vector3.ZERO, Vector3.ONE * s * 0.92).c(WOOD_D)
	for a: int in [-1, 1]:
		for b: int in [-1, 1]:
			f.box(Vector3(a * s * 0.45, 0, b * s * 0.45), Vector3(s * 0.14, s, s * 0.14)).box(Vector3(0, a * s * 0.45, b * s * 0.45), Vector3(s, s * 0.13, s * 0.12)).box(Vector3(a * s * 0.45, b * s * 0.45, 0), Vector3(s * 0.12, s * 0.13, s))
	f.pop()


static func sack(f: Forge, p: Vector3, s: float = 1.0, k: Variant = "#d9c394") -> void:
	f.c(vary(f, k)).ball(p + Vector3(0, 0.13 * s, 0), Vector3(0.15, 0.15, 0.13) * s, 9, 6).ball(p + Vector3(0, 0.3 * s, 0), Vector3(0.06, 0.05, 0.06) * s, 7, 4).c(WOOD_D).ring(p + Vector3(0, 0.26 * s, 0), 0.05 * s, 0.014, 8, 4)


static func lamp(f: Forge, p: Vector3, k: Variant = GLOW) -> void:
	f.c(IRON).box(p + Vector3(0, 0.1, 0), Vector3(0.13, 0.03, 0.13), 0.5).box(p + Vector3(0, -0.09, 0), Vector3(0.11, 0.025, 0.11)).c(k, 0.95).box(p, Vector3(0.085, 0.15, 0.085)).c(IRON)
	for a: int in [-1, 1]:
		for b: int in [-1, 1]: f.rod(p + Vector3(a * 0.05, -0.08, b * 0.05), p + Vector3(a * 0.05, 0.09, b * 0.05), 0.009, 0.009, 4)


static func lamp_post(f: Forge, p: Vector3, h: float = 0.95, turn: float = 0.0) -> void:
	f.at(p, Vector3(0, turn, 0)).c(WOOD_D).rod(Vector3.ZERO, Vector3(0, h, 0), 0.04, 0.03, 6).rod(Vector3(0, h - 0.04, 0), Vector3(0, h, 0.2), 0.022, 0.018, 5)
	lamp(f, Vector3(0, h - 0.16, 0.2))
	f.pop()


## Flag on a pole. The cloth is cut into strips from the pole to the tip, so that the wind can ripple it.
static func pennant(f: Forge, p: Vector3, h: float, k: Variant, size: float = 0.42, turn: float = 0.0) -> void:
	f.at(p, Vector3(0, turn, 0)).c(WOOD_D).rod(Vector3.ZERO, Vector3(0, h, 0), 0.026, 0.02, 5).c(GOLD).ball(Vector3(0, h + 0.03, 0), 0.04, 7, 4)
	var was := f.part
	f.on(P.CLOTH, Vector3(0, h, 0)).c(k)
	var cuts := [0.02 / size, 0.12, 0.21, 0.32, 0.43, 0.55, 0.65, 0.75, 0.86]
	var top := func(x: float) -> float: return h - 0.02 - 0.02 * x
	var low := func(x: float) -> float: return h - size * (0.62 - 0.12 * x / 0.55 if x < 0.55 else 0.5 + 0.12 * (x - 0.55) / 0.45)
	for i in cuts.size() - 1:
		var a: float = cuts[i]
		var b: float = cuts[i + 1]
		f.plate([Vector2(a * size, top.call(a)), Vector2(a * size, low.call(a)), Vector2(b * size, low.call(b)), Vector2(b * size, top.call(b))], 0.02)
	var notch := Vector2(size * 0.86, h - size * 0.3)
	f.plate([Vector2(notch.x, top.call(0.86)), notch, Vector2(size, h - 0.04)], 0.02)
	f.plate([notch, Vector2(notch.x, low.call(0.86)), Vector2(size, h - size * 0.62)], 0.02)
	f.c(GOLD)
	for x: float in [0.265, 0.375]: f.box(Vector3(size * x, h - size * 0.3, 0), Vector3(size * 0.11, size * 0.22, 0.032))
	f.on(was).pop()


static func ladder(f: Forge, a: Vector3, b: Vector3, w: float = 0.26, k: Variant = WOOD) -> void:
	var side := (b - a).cross(Vector3.UP).normalized() * w * 0.5
	f.c(k).rod(a - side, b - side, 0.024, 0.024, 5).rod(a + side, b + side, 0.024, 0.024, 5)
	var n := int(a.distance_to(b) / 0.17)
	for i in range(1, n): f.rod(a.lerp(b, float(i) / n) - side, a.lerp(b, float(i) / n) + side, 0.017, 0.017, 4)


static func deck(f: Forge, y: float, r: float, k: Variant = WOOD) -> void:
	var n := 7
	for i in n:
		var x := (i + 0.5) / n * 2.0 - 1.0
		f.c(vary(f, k)).box(Vector3(x * r, y, 0), Vector3(2.0 * r / n * 0.95, 0.06, 2.0 * r * sqrt(maxf(0.08, 1.0 - x * x))))
	f.c(WOOD_D).ring(Vector3(0, y - 0.04, 0), r * 0.97, 0.045, 14, 4)


static func rail(f: Forge, y: float, r: float, n: int = 8, h: float = 0.3, tall: float = 0.0) -> void:
	for i in n:
		var p := ringp(i, n, r, y, 0.5)
		f.c(WOOD_D).rod(p, p + Vector3(0, tall if tall > 0.0 and i % 2 == 0 else h, 0), 0.035, 0.032, 5)
		f.c(WOOD).rod(p + Vector3(0, h * 0.9, 0), ringp(i + 1, n, r, y + h * 0.9, 0.5), 0.024, 0.024, 4).rod(p + Vector3(0, h * 0.45, 0), ringp(i + 1, n, r, y + h * 0.45, 0.5), 0.018, 0.018, 4)


## Battlements around a platform.
static func merlons(f: Forge, y: float, r: float, n: int, k: Variant, h: float = 0.24) -> void:
	for i in n: f.c(vary(f, k)).at(ringp(i, n, r, y + h * 0.5), yaw(i, n)).box(Vector3.ZERO, Vector3(TAU * r / n * 0.58, h, 0.17), 0.9).pop()


static func ivy(f: Forge, a: Vector3, b: Vector3, n: int = 8, size: float = 0.13, k: Variant = GREEN) -> void:
	for i in n:
		var p := a.lerp(b, float(i) / n) + Vector3(sin(i * 2.3) * 0.07, 0, 0.0)
		f.c(vary(f, k, 0.12)).at(p, Vector3(55, rad_to_deg(atan2(a.x, a.z)), 60 * (i % 2 * 2 - 1))).leaf(size, size * 0.8, 0.1, 2).pop()


static func gear(f: Forge, r: float, teeth: int, w: float, k: Variant = "#c9924a") -> void:
	f.c(k).at(Vector3.ZERO, Vector3(90, 0, 0)).lathe([Vector2(r * 0.3, -w * 0.5), Vector2(r * 0.82, -w * 0.5), Vector2(r * 0.82, w * 0.5), Vector2(r * 0.3, w * 0.5), Vector2(r * 0.3, -w * 0.5)], teeth * 2, false).pop()
	for i in teeth: f.at(Vector3.ZERO, Vector3(0, 0, 360.0 * i / teeth)).box(Vector3(0, r * 0.9, 0), Vector3(r * 0.24, r * 0.26, w), 0.8).pop()
	for i in 4: f.at(Vector3.ZERO, Vector3(0, 0, 90 * i)).box(Vector3(0, r * 0.5, 0), Vector3(r * 0.13, r * 0.8, w * 0.6)).pop()
	f.c(IRON).at(Vector3.ZERO, Vector3(90, 0, 0)).lathe([Vector2(r * 0.2, -w), Vector2(r * 0.2, w), Vector2(0, w)], 8, false).pop()


static func wheel(f: Forge, p: Vector3, r: float, turn: float = 90.0, k: Variant = WOOD_D) -> void:
	f.at(p, Vector3(0, turn, 0)).at(Vector3.ZERO, Vector3(90, 0, 0)).c(k).ring(Vector3.ZERO, r, r * 0.13, 14, 5).c(IRON).ring(Vector3.ZERO, r * 1.1, r * 0.05, 14, 4).c(k)
	for i in 6: f.rod(Vector3.ZERO, ringp(i, 6, r * 0.95), r * 0.07, r * 0.06, 4)
	f.c(GOLD).ball(Vector3.ZERO, Vector3(r * 0.2, r * 0.17, r * 0.2), 8, 5).pop().pop()


static func logs(f: Forge, p: Vector3, turn: float = 0.0, rows: int = 3, l: float = 0.62, r: float = 0.095) -> void:
	f.at(p, Vector3(0, turn, 0))
	for j in rows:
		for i in rows - j:
			var c := Vector3(0, r + j * r * 1.72, (i - (rows - j - 1) * 0.5) * r * 2.02)
			f.at(c, Vector3(0, 0, 90)).c(vary(f, "#7d5c3e")).lathe([Vector2(r, -l * 0.5), Vector2(r, l * 0.5)], 8).c("#dcb984").lathe([Vector2(r, l * 0.5), Vector2(0, l * 0.5 + 0.005)], 8, false).lathe([Vector2(0, -l * 0.5 - 0.005), Vector2(r, -l * 0.5)], 8, false).pop()
	f.pop()


## Things that come with higher levels: stage 1 brings light and flowers, stage 2 flags and gilding.
static func growth(f: Forge, stage: int, r: float, k: Variant, tall: float = 1.5) -> void:
	f.on(P.BODY)
	if stage >= 1:
		lamp_post(f, ringp(1, 8, r * 1.02, 0.1), 0.85, 45)
		lamp_post(f, ringp(-1, 8, r * 1.02, 0.1), 0.85, -45)
		for i in 5: blooms(f, ringp(i, 5, r * 1.1, 0.0, 0.5), [k, "#f3b7b0", "#fff3dc"][i % 3], 3, 0.1)
		f.c(GOLD).ring(Vector3(0, 0.25, 0), r * 0.84, 0.025, 20, 4)
	if stage >= 2:
		for s: int in [-1, 1]: pennant(f, ringp(s * 2.6, 8, r * 0.95, 0.15), tall, k, 0.44, 0.0)
		for i in 4:
			var p := ringp(i, 4, r * 1.0, 0.18, 0.5)
			f.c(GOLD).box(p, Vector3(0.17, 0.12, 0.17), 0.7).c(Color(k).lightened(0.45), 0.7).crystal(p + Vector3(0, 0.05, 0), 0.3, 0.07)
