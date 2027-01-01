class_name CastEnemies
extends RefCounted
## The 20 enemy species. Heights are near 1.2 units before the per-type scale. Bodies are smooth lofts and sweeps.

const P := Forge.P
const DARK := "#2b2226"


static func ids() -> Array:
	return Content.enemies.keys()


static func build(id: String) -> Forge:
	var f := Forge.new(hash(id))
	f.jitter = 0.012
	match id:
		"ENM-001": _mossling(f)
		"ENM-002": _runner(f)
		"ENM-003": _brute(f)
		"ENM-004": _guard(f)
		"ENM-005": _lantern(f)
		"ENM-006": _briar(f)
		"ENM-007": _wing(f, "#9ad4dc", "#e6f8f6", "#6fa6c4", false)
		"ENM-008": _splitter(f)
		"ENM-009": _mirror(f)
		"ENM-010": _bog(f)
		"ENM-011": _burrower(f)
		"ENM-012": _emberling(f)
		"ENM-013": _sentinel(f)
		"ENM-014": _harrier(f)
		"ENM-015": _gravelhorn(f)
		"ENM-016": _matron(f)
		"ENM-017": _ashcoil(f)
		"ENM-018": _hailmaw(f)
		"ENM-019": _wing(f, "#f0c944", "#fff2b8", "#4c5488", true)
		"ENM-020": _stalker(f)
		_: CastFar.build(f, id)
	return f.ground_shade(0.7, 0.22)


# --- shared anatomy -------------------------------------------------------------------------------------------------

## A pair of real eyes: ball, iris, pupil, glint, upper lid and brow. `skin` colours the lid.
static func eyes(f: Forge, p: Vector3, gap: float, r: float, iris: Variant = "#6a4a2a", skin: Variant = null, angry: float = 0.0, yaw: float = 16.0) -> void:
	var j := f.jitter
	f.jitter = 0.0
	for s: int in [-1, 1]:
		f.at(p + Vector3(gap * s, 0, 0), Vector3(0, yaw * s, 0), r)
		f.c("#fbf6ea").ball(Vector3.ZERO, Vector3(1.0, 1.12, 0.62), 10, 7)
		f.c(iris, 0.12).ball(Vector3(-0.1 * s, -0.04, 0.34), Vector3(0.66, 0.78, 0.36), 9, 6)
		f.c("#171014").ball(Vector3(-0.1 * s, -0.04, 0.5), Vector3(0.36, 0.5, 0.25), 7, 5)
		f.c("#ffffff", 0.9).ball(Vector3(-0.1 * s + 0.2, 0.28, 0.66), Vector3(0.17, 0.2, 0.1), 5, 4)
		if skin != null:
			f.c(Color(skin).darkened(0.1)).at(Vector3(0, 0.1, -0.02), Vector3(-14 + 6 * angry, 0, 20 * angry * s)).ball(Vector3.ZERO, Vector3(1.16, 1.24, 0.8), 10, 5, 0.42 - 0.26 * minf(1.0, angry)).pop()
		if angry > 0.0:
			f.c(Color(skin).darkened(0.45) if skin != null else Color(DARK)).sweep([Vector3(-1.0 * s, 0.85, 0.55), Vector3(0.1 * s, 1.2, 0.6), Vector3(1.2 * s, 1.3 + 0.5 * angry, 0.3)], [0.24, 0.26, 0.08], 5, 0.8, 2)
		f.pop()
	f.jitter = j


## Glowing eyes for masks, spirits and constructs.
static func glow_eyes(f: Forge, p: Vector3, gap: float, r: float, k: Variant, slant: float = 0.0) -> void:
	for s: int in [-1, 1]:
		f.c(k, 1.0).at(p + Vector3(gap * s, 0, 0), Vector3(0, 14 * s, slant * s)).ball(Vector3.ZERO, Vector3(r * 1.3, r * (1.0 if slant == 0.0 else 0.62), r * 0.5), 8, 5).pop()


## A foot with toes; claws when `claw` is a colour.
static func paw(f: Forge, p: Vector3, r: float, k: Variant, claw: Variant = null, toes: int = 3) -> void:
	f.c(k).ball(p + Vector3(0, r * 0.62, r * 0.25), Vector3(r * 1.05, r * 0.66, r * 1.25), 10, 6, -0.75)
	for i in toes:
		var a := (float(i) - (toes - 1) * 0.5) * 0.62
		var q := p + Vector3(sin(a) * r * 1.05, r * 0.36, r * (0.3 + cos(a) * 1.0))
		f.c(k).ball(q, Vector3(r * 0.4, r * 0.38, r * 0.46), 7, 5)
		if claw != null: f.c(claw).sweep([q + Vector3(0, r * 0.08, r * 0.3), q + Vector3(sin(a) * r * 0.2, -r * 0.24, r * 0.8)], [r * 0.17, r * 0.02], 5)


static func legs(f: Forge, x: float, y: float, r: float, k: Variant, z: float = 0.0, claw: Variant = null) -> void:
	for s: int in [-1, 1]:
		f.on(P.LEG_L if s < 0 else P.LEG_R, Vector3(x * s, y, z))
		f.c(k).sweep([Vector3(x * s, y + r * 0.6, z), Vector3(x * 1.06 * s, y * 0.55 + r * 0.3, z + r * 0.1), Vector3(x * 1.06 * s, r * 0.6, z)], [r * 1.12, r * 0.95, r * 0.72, r * 0.7], 9, 1.0, 2)
		paw(f, Vector3(x * 1.06 * s, 0, z), r, k, claw)
	f.on(P.BODY)


static func quadlegs(f: Forge, x: float, z: float, y: float, r: float, k: Variant, claw: Variant = null, hoof: bool = false) -> void:
	for s: int in [-1, 1]:
		for t: int in [-1, 1]:
			f.on(P.LEG_L if s * t > 0 else P.LEG_R, Vector3(x * s, y, z * t))
			var knee := Vector3(x * 1.1 * s, y * 0.5, z * t + (r * 0.35 if t > 0 else -r * 0.5))
			f.c(k).sweep([Vector3(x * 0.92 * s, y + r * 0.7, z * t), Vector3(x * 1.06 * s, y * 0.78, z * t), knee, Vector3(x * 1.08 * s, r * 0.5, z * t)], [r * 1.35, r * 1.2, r * 0.82, r * 0.72], 9, 1.0, 2)
			if hoof: f.c(claw if claw != null else DARK).loft([[0.0, r * 0.95, r * 1.05, x * 1.08 * s, z * t + r * 0.12], [r * 0.7, r * 0.72, r * 0.76, x * 1.08 * s, z * t]], 9)
			else: paw(f, Vector3(x * 1.08 * s, 0, z * t), r * 0.92, k, claw)
	f.on(P.BODY)


## Arm with a rounded elbow and a mitten hand with fingers and thumb.
static func arm(f: Forge, s: int, a: Vector3, h: Vector3, r: float, k: Variant, hand: Variant = null, fingers: int = 3) -> void:
	var m := Vector3(s, 1, 1)
	f.on(P.SWING if s > 0 else P.ARM_L, a * m)
	var e := a.lerp(h, 0.5) + Vector3(0.05, -0.04, -0.05)
	f.c(k).sweep([a * m, e * m, h * m], [r * 1.12, r * 1.05, r * 0.82, r * 0.86], 9, 1.0, 3)
	if hand == null: return
	f.c(hand).ball(h * m, Vector3(r * 1.05, r * 1.02, r * 1.0), 9, 6)
	for i in fingers: f.ball(h * m + Vector3((i - (fingers - 1) * 0.5) * r * 0.62, -r * 0.35, r * 0.75), Vector3(r * 0.34, r * 0.42, r * 0.44), 6, 4)
	f.ball(h * m + Vector3(-r * 0.95 * s, 0, r * 0.4), Vector3(r * 0.34, r * 0.4, r * 0.36), 6, 4)


static func teeth(f: Forge, a: Vector3, b: Vector3, bulge: float, n: int, size: float, down: bool = true) -> void:
	f.c("#fff8e4")
	for i in n:
		var u := (i + 0.5) / n
		var p := a.lerp(b, u) + Vector3(0, 0, sin(u * PI) * bulge)
		f.at(p, Vector3(180 if down else 0, 0, 0)).lathe([Vector2(size * 0.42, -size * 0.1), Vector2(size * 0.3, size * 0.5), Vector2(0, size * (1.0 if i % 2 == 0 else 0.76))], 5).pop()


static func mouth(f: Forge, p: Vector3, w: float, curve: float, r: float = 0.011) -> void:
	f.c("#4a2a2c").sweep([p + Vector3(-w, curve, -absf(w) * 0.28), p, p + Vector3(w, curve, -absf(w) * 0.28)], [r * 0.5, r, r * 0.5], 5, 1.0, 3)


## Overlapping plates down a body, as {y, radius}.
static func _robe(f: Forge, robe: Variant, hem: Variant, folds: int = 9, wide: float = 1.0) -> void:
	f.on(P.BODY)
	f.c(robe)
	f.fade = Color(robe).darkened(0.24)
	f.loft([[0.02, 0.42 * wide, 0.38 * wide], [0.2, 0.36 * wide, 0.33 * wide], [0.48, 0.255, 0.225], [0.68, 0.225, 0.19], [0.8, 0.16, 0.14], [0.84, 0.08, 0.08]], 22, 2.0, 0.0, 0.0, folds, 0.05)
	f.fade = null
	f.c(hem).loft([[0.0, 0.43 * wide, 0.39 * wide], [0.03, 0.445 * wide, 0.405 * wide], [0.1, 0.42 * wide, 0.38 * wide]], 22, 2.0, 0.0, 0.0, folds, 0.05)


# --- the species ------------------------------------------------------------------------------------------------------

static func _mossling(f: Forge) -> void:
	legs(f, 0.17, 0.18, 0.095, "#6b5a42")
	f.c("#8fae62")
	f.fade = Color("#64803f")
	f.loft([[0.13, 0.2, 0.19], [0.2, 0.36, 0.33], [0.42, 0.43, 0.4], [0.64, 0.4, 0.37], [0.82, 0.27, 0.25], [0.9, 0.1, 0.1]], 18)
	f.fade = null
	f.c("#c9dba0").ball(Vector3(0, 0.36, 0.17), Vector3(0.27, 0.22, 0.225), 12, 7)
	# a shaggy cap of moss tufts
	for r in 3:
		for i in 9 - 2 * r:
			var a := 40.0 * i + 17 * r if r == 0 else 360.0 / (9 - 2 * r) * i
			if r == 0 and (a < 42 or a > 318): continue
			f.c(["#a4c766", "#93b85a", "#b4d47a"][(i + r) % 3]).at(Vector3(0, 0.66 + 0.09 * r, 0), Vector3(0, a, 0)).at(Vector3(0, 0, 0.31 - 0.1 * r), Vector3(118 - 26 * r, 0, 0)).leaf(0.25, 0.23, -0.3, 3).pop().pop()
	f.on(P.SWAY, Vector3(0, 0.9, 0)).c("#5f8a48").sweep([Vector3(0, 0.86, 0), Vector3(0.01, 1.03, 0)], [0.025, 0.018], 6)
	for i in 3: f.c(["#7fae58", "#93c265", "#7fae58"][i]).at(Vector3(0.01, 1.02, 0), Vector3(-10, 0, -58 + 58 * i)).leaf(0.33, 0.18, 0.3, 4).pop()
	f.on(P.BODY)
	eyes(f, Vector3(0, 0.53, 0.355), 0.135, 0.07, "#7a5a2c", "#8fae62")
	f.c("#7a9a50").ball(Vector3(0, 0.46, 0.4), Vector3(0.035, 0.025, 0.025), 7, 4)
	mouth(f, Vector3(0, 0.385, 0.396), 0.055, 0.02)
	f.c("#e89a86").ball(Vector3(-0.245, 0.43, 0.3), Vector3(0.05, 0.03, 0.025), 7, 4).ball(Vector3(0.245, 0.43, 0.3), Vector3(0.05, 0.03, 0.025), 7, 4)
	for s: int in [-1, 1]:
		f.on(P.SWING if s > 0 else P.ARM_L, Vector3(0.38 * s, 0.5, 0.05)).c("#8fae62").sweep([Vector3(0.37 * s, 0.5, 0.05), Vector3(0.48 * s, 0.38, 0.14)], [0.07, 0.06], 8).ball(Vector3(0.49 * s, 0.36, 0.16), 0.065, 8, 5)


static func _runner(f: Forge) -> void:
	legs(f, 0.15, 0.32, 0.075, "#7a5f48", 0.0, "#f0e2c4")
	f.c("#8d9b58").sweep([Vector3(0, 0.6, -0.36), Vector3(0, 0.62, -0.1), Vector3(0, 0.6, 0.2), Vector3(0, 0.57, 0.42)], [0.1, 0.3, 0.28, 0.13], 14, 1.0, 3)
	f.c("#d5cf96").ball(Vector3(0, 0.49, 0.1), Vector3(0.2, 0.18, 0.28), 11, 6)
	f.c("#b8bd78").sweep([Vector3(0, 0.55, 0.36), Vector3(0, 0.53, 0.56)], [0.13, 0.065], 10, 0.85)
	f.c("#4a332c").ball(Vector3(0, 0.56, 0.585), Vector3(0.05, 0.04, 0.035), 8, 5)
	mouth(f, Vector3(0, 0.475, 0.53), 0.05, 0.018)
	# quills in three rows that lie back over the spine
	f.on(P.SWAY, Vector3(0, 0.78, -0.1))
	for r in 4:
		for i in 7:
			var a := -72.0 + 24.0 * i + 10 * (r % 2)
			f.c(["#b8709c", "#9c5484", "#cf8fb4"][(i + r) % 3]).at(Vector3(0, 0.6, 0.16 - 0.15 * r), Vector3(0, 0, -a)).at(Vector3(0, 0.24 - 0.02 * r, 0), Vector3(-46 - 9 * r, 0, 0)).lathe([Vector2(0.042, 0), Vector2(0.028, 0.14), Vector2(0, 0.34 - 0.02 * absf(i - 3))], 5).pop().pop()
	f.on(P.BODY)
	eyes(f, Vector3(0, 0.665, 0.375), 0.115, 0.06, "#a8542c", "#8d9b58", 0.7, 20)
	for s: int in [-1, 1]:
		f.c("#8d9b58").at(Vector3(0.18 * s, 0.76, 0.2), Vector3(10, 24 * s, -34 * s)).leaf(0.2, 0.15, 0.3, 4).pop().c("#d98f9c").at(Vector3(0.18 * s, 0.76, 0.215), Vector3(10, 24 * s, -34 * s)).leaf(0.14, 0.09, 0.3, 3).pop()
		f.on(P.SWING if s > 0 else P.ARM_L, Vector3(0.2 * s, 0.5, 0.22)).c("#7a5f48").sweep([Vector3(0.2 * s, 0.5, 0.2), Vector3(0.25 * s, 0.38, 0.32), Vector3(0.2 * s, 0.33, 0.43)], [0.055, 0.04, 0.035], 7, 1.0, 2)
		paw(f, Vector3(0.2 * s, 0.3, 0.42), 0.042, "#7a5f48", "#f0e2c4")


static func _brute(f: Forge) -> void:
	legs(f, 0.25, 0.26, 0.15, "#857a6a", 0.0, "#5f574b")
	f.c("#b3a48c")
	f.fade = Color("#8a7d69")
	f.loft([[0.2, 0.3, 0.26], [0.32, 0.44, 0.37, 0, 0.03], [0.6, 0.48, 0.41, 0, 0.05], [0.86, 0.4, 0.33, 0, 0.03], [1.0, 0.22, 0.2]], 18, 2.2)
	f.fade = null
	f.c("#cdbfa6").ball(Vector3(0, 0.44, 0.23), Vector3(0.31, 0.25, 0.24), 12, 7)
	# shell of overlapping boulders
	for q: Array in [[0, 1.0, -0.16, 0.44, 0.27, 0.36], [-0.34, 0.9, -0.12, 0.27, 0.25, 0.3], [0.34, 0.9, -0.12, 0.27, 0.25, 0.3], [0, 0.68, -0.36, 0.38, 0.33, 0.21], [-0.29, 0.56, -0.3, 0.23, 0.23, 0.2], [0.29, 0.56, -0.3, 0.23, 0.23, 0.2]]:
		f.c(Color("#8f897d").lightened(0.07 * absf(q[0]))).rock(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[5]), 0.09, 10)
	for q: Array in [[0.1, 1.255, -0.13, 0.26, 0.055, 0.22], [-0.33, 1.13, -0.1, 0.17, 0.05, 0.17], [0.4, 1.12, -0.13, 0.12, 0.045, 0.14]]: f.c("#93b45c").ball(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[5]), 11, 5)
	f.on(P.SWAY, Vector3(0.1, 1.28, -0.1))
	for i in 5: f.c(["#a8c96c", "#86ab52"][i % 2]).at(Vector3(0.1, 1.27, -0.12), Vector3(0, 72 * i, 0)).at(Vector3.ZERO, Vector3(28, 0, 0)).leaf(0.2, 0.07, 0.3, 3).pop().pop()
	f.on(P.BODY)
	for s: int in [-1, 1]:
		arm(f, s, Vector3(0.45, 0.82, 0.05), Vector3(0.6, 0.32, 0.2), 0.135, "#b3a48c", "#a5967e", 4)
		f.c("#8f897d").rock(Vector3(0.56 * s, 0.52, 0.12), Vector3(0.165, 0.15, 0.165), 0.09, 8).ball(Vector3(0.6 * s, 0.37, 0.33), Vector3(0.13, 0.05, 0.05), 8, 4)
	f.on(P.HEAD, Vector3(0, 0.86, 0.2)).c("#bfb098").ball(Vector3(0, 0.84, 0.35), Vector3(0.245, 0.215, 0.2), 14, 9)
	f.c("#a5967e").sweep([Vector3(-0.2, 0.93, 0.44), Vector3(0, 0.955, 0.54), Vector3(0.2, 0.93, 0.44)], [0.04, 0.055, 0.04], 7, 1.0, 3)
	eyes(f, Vector3(0, 0.875, 0.505), 0.1, 0.045, "#c08a2c", "#a5967e", 0.4)
	f.c("#cdbfa6").ball(Vector3(0, 0.775, 0.51), Vector3(0.14, 0.09, 0.085), 11, 6).c("#7d7261").ball(Vector3(-0.04, 0.805, 0.588), Vector3(0.016, 0.02, 0.012), 6, 4).ball(Vector3(0.04, 0.805, 0.588), Vector3(0.016, 0.02, 0.012), 6, 4)
	mouth(f, Vector3(0, 0.735, 0.588), 0.075, -0.018, 0.013)
	for s: int in [-1, 1]: f.c("#fff8e4").sweep([Vector3(0.075 * s, 0.725, 0.565), Vector3(0.085 * s, 0.81, 0.585)], [0.02, 0.003], 6)


static func _guard(f: Forge) -> void:
	legs(f, 0.15, 0.3, 0.09, "#8a5a3a")
	f.c("#d08a54")
	f.fade = Color("#a3633a")
	f.loft([[0.3, 0.27, 0.23], [0.36, 0.3, 0.255], [0.6, 0.34, 0.28], [0.8, 0.29, 0.24], [0.9, 0.16, 0.15]], 18, 2.3)
	f.fade = null
	for i in 3: f.c(["#e0a066", "#c67f4b", "#b8713f"][i]).loft([[0.23 - 0.05 * i, 0.345 - 0.005 * i, 0.3 - 0.005 * i], [0.33 - 0.04 * i, 0.32, 0.275]], 18, 2.2, 0.0, 0.0, 8, 0.02)
	f.c("#6a4530").loft([[0.38, 0.315, 0.27], [0.44, 0.32, 0.275]], 18, 2.2).c("#f0c27a").box(Vector3(0, 0.41, 0.28), Vector3(0.1, 0.09, 0.03), 0.9)
	f.c("#e8b47c").loft([[0.5, 0.2, 0.06, 0, 0.255], [0.62, 0.25, 0.08, 0, 0.255], [0.78, 0.19, 0.06, 0, 0.225]], 12, 2.4)
	f.c("#8a5a3a").at(Vector3(0, 0.65, 0.335)).plate(Figure.star(0.075, 0.035, 5), 0.02).pop()
	f.on(P.HEAD, Vector3(0, 0.88, 0)).c("#c67f4b").loft([[0.86, 0.17, 0.16], [0.92, 0.255, 0.24], [1.06, 0.285, 0.27], [1.2, 0.235, 0.225], [1.3, 0.11, 0.105], [1.33, 0.0001, 0.0001]], 18)
	f.c("#e8b47c").loft([[0.98, 0.29, 0.275], [1.0, 0.3, 0.285], [1.02, 0.29, 0.275]], 18).sweep([Vector3(0, 0.95, 0.28), Vector3(0, 1.16, 0.27), Vector3(0, 1.32, 0.06), Vector3(0, 1.27, -0.18)], [0.018, 0.026, 0.026, 0.015], 6, 1.0, 3)
	f.c("#2f2422").loft([[1.035, 0.17, 0.05, 0, 0.232], [1.105, 0.17, 0.05, 0, 0.227]], 12, 3.0)
	glow_eyes(f, Vector3(0, 1.07, 0.278), 0.09, 0.03, "#ffd070", 12)
	f.on(P.SWAY, Vector3(0, 1.32, -0.02))
	for i in 4: f.c(["#93b95e", "#7ba34c"][i % 2]).at(Vector3(0, 1.31, 0.02 - 0.05 * i), Vector3(-14 - 24 * i, 0, 0)).leaf(0.38 - 0.03 * i, 0.15, 0.25, 4).pop()
	for s: int in [-1, 1]:
		f.on(P.SWING if s > 0 else P.ARM_L, Vector3(0.33 * s, 0.78, 0))
		f.c("#e0a066").ball(Vector3(0.345 * s, 0.8, 0), Vector3(0.115, 0.1, 0.125), 11, 6).c("#8a5a3a").ring(Vector3(0.345 * s, 0.77, 0), 0.112, 0.012, 14, 4)
	arm(f, -1, Vector3(0.33, 0.74, 0), Vector3(0.38, 0.5, 0.24), 0.07, "#8a5a3a", "#6a4530")
	f.at(Vector3(-0.35, 0.56, 0.37), Vector3(0, -10, 0))
	var out := [Vector2(0, -0.38), Vector2(0.17, -0.22), Vector2(0.25, 0.0), Vector2(0.25, 0.25), Vector2(0.1, 0.31), Vector2(0, 0.35), Vector2(-0.1, 0.31), Vector2(-0.25, 0.25), Vector2(-0.25, 0.0), Vector2(-0.17, -0.22)]
	f.c("#8a5a3a").plate(out, 0.05).c("#d08a54").at(Vector3(0, 0, 0.018)).plate(out.map(func(v: Vector2) -> Vector2: return v * 0.84), 0.05).pop().c("#f0c27a").ball(Vector3(0, 0.03, 0.05), Vector3(0.075, 0.075, 0.035), 11, 6)
	for i in 4: f.ball(Vector3([-0.15, 0.15, -0.12, 0.12][i], [0.2, 0.2, -0.13, -0.13][i], 0.045), 0.02, 6, 4)
	f.pop()
	arm(f, 1, Vector3(0.33, 0.74, 0), Vector3(0.42, 0.5, 0.22), 0.07, "#8a5a3a", "#6a4530")
	f.c("#7a5a42").rod(Vector3(0.42, 0.04, 0.27), Vector3(0.42, 1.14, 0.27), 0.024, 0.022, 7).c("#f0c27a").ring(Vector3(0.42, 1.12, 0.27), 0.032, 0.012, 9, 4)
	f.c("#dfe5e8").at(Vector3(0.42, 1.12, 0.27)).plate([Vector2(0, 0.32), Vector2(-0.065, 0.1), Vector2(-0.02, 0), Vector2(0.02, 0), Vector2(0.065, 0.1)], 0.03).pop().c("#b8453a")
	for i in 4: f.sweep([Vector3(0.42, 1.1, 0.27), Vector3(0.42 + 0.05 * sin(i * 1.6), 1.02, 0.27 + 0.05 * cos(i * 1.6)), Vector3(0.42 + 0.04 * sin(i * 1.6), 0.9, 0.27 + 0.04 * cos(i * 1.6))], [0.014, 0.02, 0.003], 5)


static func _lantern(f: Forge) -> void:
	_robe(f, "#d9c890", "#8f7f5a", 10)
	f.c("#a9885a").sweep([Vector3(-0.2, 0.7, 0.13), Vector3(0, 0.6, 0.23), Vector3(0.2, 0.7, 0.13)], [0.025, 0.03, 0.025], 6, 1.0, 3).c("#8f7f5a").loft([[0.72, 0.29, 0.24], [0.8, 0.23, 0.2], [0.86, 0.12, 0.12]], 18, 2.0, 0.0, 0.0, 8, 0.05)
	f.on(P.HEAD, Vector3(0, 0.78, 0))
	f.c("#5f4a36").loft([[0.8, 0.0001, 0.0001], [0.8, 0.22, 0.22], [0.84, 0.25, 0.25], [0.87, 0.23, 0.23], [0.87, 0.0001, 0.0001]], 14)
	f.c("#ffd76a", 0.95).loft([[0.87, 0.18, 0.18], [0.98, 0.225, 0.225], [1.1, 0.215, 0.215], [1.2, 0.16, 0.16]], 14)
	f.c("#5f4a36").loft([[1.18, 0.29, 0.29], [1.21, 0.3, 0.3], [1.3, 0.17, 0.17], [1.36, 0.07, 0.07], [1.4, 0.05, 0.05], [1.41, 0.0001, 0.0001]], 14)
	for i in 6:
		var a := TAU * (i + 0.5) / 6.0
		f.sweep([Vector3(sin(a) * 0.235, 0.86, cos(a) * 0.235), Vector3(sin(a) * 0.262, 1.02, cos(a) * 0.262), Vector3(sin(a) * 0.245, 1.19, cos(a) * 0.245)], [0.015, 0.013, 0.015], 5, 1.0, 2)
	f.c("#d9a94a").at(Vector3(0, 1.45, 0), Vector3(90, 0, 0)).ring(Vector3.ZERO, 0.055, 0.014, 12, 5).pop()
	for s: int in [-1, 1]: f.c("#6a3f22").ball(Vector3(0.08 * s, 1.05, 0.212), Vector3(0.026, 0.04, 0.012), 8, 5).c("#ffffff", 1.0).ball(Vector3(0.08 * s + 0.009, 1.065, 0.224), 0.009, 5, 3)
	f.c("#6a3f22").sweep([Vector3(-0.045, 0.975, 0.216), Vector3(0, 0.958, 0.222), Vector3(0.045, 0.975, 0.216)], [0.004, 0.008, 0.004], 4, 1.0, 2)
	for s: int in [-1, 1]:
		var a := Vector3(0.23 * s, 0.72, 0)
		var h := Vector3(0.42 * s, 0.6, 0.24)
		f.on(P.SWING if s > 0 else P.ARM_L, a).c("#d9c890").sweep([a, a.lerp(h, 0.5) + Vector3(0.03 * s, -0.05, 0), h], [0.075, 0.08, 0.11], 11, 1.0, 2).c("#8f7f5a").sweep([h - Vector3(0.02 * s, 0, 0.025), h], [0.108, 0.118], 11).c("#5f4a36").ball(h + Vector3(0.01 * s, 0.01, 0.03), 0.055, 8, 5)
	f.c("#fff2b8", 1.0).ball(Vector3(0.44, 0.76, 0.28), 0.06, 9, 6).c("#ffe08a", 0.7).at(Vector3(0.44, 0.76, 0.28)).plate(Figure.star(0.14, 0.035, 4), 0.012).pop()


static func _briar(f: Forge) -> void:
	_robe(f, "#75495c", "#4a2f40", 8)
	for i in 8: f.c("#5f8a4a" if i % 2 == 0 else "#4c7340").at(Vector3(0, 0.78, 0), Vector3(0, 45 * i, 0)).at(Vector3(0, 0, 0.13), Vector3(128, 0, 0)).leaf(0.3, 0.17, -0.2, 4).pop().pop()
	f.c("#5a4634").sweep([Vector3(0.24, 0.14, 0.32), Vector3(-0.05, 0.3, 0.32), Vector3(-0.27, 0.46, 0.12)], [0.014, 0.016, 0.01], 5, 1.0, 3)
	for i in 4: f.lathe([Vector2(0.012, 0), Vector2(0, 0.06)], 4, true, Vector3(0.16 - 0.12 * i, 0.2 + 0.07 * i, 0.33 - 0.03 * i))
	f.on(P.HEAD, Vector3(0, 0.82, 0)).c("#a5c27a").loft([[0.8, 0.1, 0.1, 0, 0.04], [0.86, 0.2, 0.19, 0, 0.03], [0.99, 0.265, 0.25], [1.12, 0.24, 0.23], [1.22, 0.12, 0.12], [1.24, 0.0001, 0.0001]], 18)
	eyes(f, Vector3(0, 1.0, 0.232), 0.105, 0.06, "#b8385a", "#a5c27a", 0.8)
	f.c("#8aa862").ball(Vector3(0, 0.94, 0.256), Vector3(0.024, 0.03, 0.024), 7, 5)
	mouth(f, Vector3(0, 0.875, 0.232), 0.06, 0.02)
	f.c("#7a4458")
	for i in 11:
		var a := TAU * i / 11.0
		f.c(["#7a4458", "#935872"][i % 2]).at(Vector3(sin(a) * 0.19, 1.12, cos(a) * 0.17 - 0.02), Vector3(cos(a) * 52, 0, -sin(a) * 52)).at(Vector3.ZERO, Vector3(-8, 0, 0)).lathe([Vector2(0.045, -0.03), Vector2(0.03, 0.12), Vector2(0, 0.33)], 6).pop().pop()
	f.flower(Vector3(0, 1.22, 0.03), 0.2, 8, "#d9557a", "#f4cf62", 40).flower(Vector3(0, 1.25, 0.03), 0.12, 6, "#ee86a2", "#f4cf62", 62)
	arm(f, 1, Vector3(0.22, 0.73, 0), Vector3(0.43, 0.64, 0.25), 0.065, "#75495c", "#a5c27a")
	f.c("#5a4634").sweep([Vector3(0.45, 0.02, 0.27), Vector3(0.42, 0.5, 0.29), Vector3(0.45, 1.0, 0.29), Vector3(0.4, 1.3, 0.29), Vector3(0.56, 1.44, 0.29), Vector3(0.68, 1.3, 0.29), Vector3(0.6, 1.2, 0.29)], [0.03, 0.028, 0.03, 0.024, 0.02, 0.01], 8, 1.0, 3)
	f.c("#e0607c", 0.5).ball(Vector3(0.56, 1.26, 0.29), 0.05, 9, 6)
	for i in 4: f.c("#6f9a4c").at(Vector3(0.44, 0.4 + 0.22 * i, 0.3), Vector3(20, 0, 60 if i % 2 == 0 else -60)).leaf(0.14, 0.08, 0.2, 3).pop()
	arm(f, -1, Vector3(0.22, 0.73, 0), Vector3(0.42, 0.52, 0.24), 0.065, "#75495c", "#a5c27a")


static func _wing(f: Forge, body: String, light: String, wing: String, elite: bool) -> void:
	var y := 1.3
	f.on(P.FLOAT)
	f.c(body, 0.12).sweep([Vector3(0, y - 0.02, -0.72), Vector3(0, y - 0.12, -0.5), Vector3(0, y - 0.05, -0.22), Vector3(0, y, 0.02)], [0.02, 0.06, 0.12, 0.2], 12, 1.0, 3)
	for i in 4: f.c(wing if i % 2 == 0 else light, 0.1).at(Vector3(0, y - 0.07 - 0.012 * i, -0.24 - 0.09 * i), Vector3(78, 0, 0)).ring(Vector3.ZERO, 0.122 - 0.022 * i, 0.016, 13, 4).pop()
	f.c(body, 0.12).ball(Vector3(0, y + 0.02, 0.1), Vector3(0.245, 0.23, 0.23), 15, 10)
	f.c(light, 0.2).ball(Vector3(0, y - 0.045, 0.17), Vector3(0.18, 0.145, 0.175), 12, 7)
	for i in 9:	# neck ruff
		var a := TAU * i / 9.0
		f.c(light, 0.2).at(Vector3(sin(a) * 0.13, y - 0.03 + cos(a) * 0.12, -0.08), Vector3(-70, 0, 0)).at(Vector3.ZERO, Vector3(cos(a) * 30, 0, -sin(a) * 40)).leaf(0.17, 0.11, 0.1, 3).pop().pop()
	eyes(f, Vector3(0, y + 0.045, 0.285), 0.115, 0.075, "#3a6a8a" if not elite else "#a8641c", body, 0.0 if not elite else 0.5)
	mouth(f, Vector3(0, y - 0.075, 0.338), 0.04, 0.016)
	for s: int in [-1, 1]:
		f.c(wing).sweep([Vector3(0.08 * s, y + 0.2, 0.14), Vector3(0.13 * s, y + 0.38, 0.2), Vector3(0.24 * s, y + 0.46, 0.3)], [0.014, 0.012, 0.01], 6, 1.0, 3)
		for i in 4: f.at(Vector3((0.11 + 0.03 * i) * s, y + 0.31 + 0.045 * i, 0.17 + 0.03 * i), Vector3(20, 0, -80 * s)).leaf(0.09, 0.03, 0, 2).pop()
		f.c(light, 0.5).ball(Vector3(0.24 * s, y + 0.46, 0.3), 0.036, 8, 5)
		f.c(wing).sweep([Vector3(0.1 * s, y - 0.16, 0.12), Vector3(0.14 * s, y - 0.27, 0.16), Vector3(0.1 * s, y - 0.33, 0.22)], [0.02, 0.016, 0.01], 5, 1.0, 2)
		f.on(P.WING_R if s > 0 else P.WING_L, Vector3(0.15 * s, y + 0.08, 0))
		# two pairs of wings: coloured edge, pale panes and veins
		for q: Array in [[70.0, -66.0, 0.92, 0.5, 0.05], [106.0, -100.0, 0.64, 0.4, -0.07]]:
			f.at(Vector3(0.14 * s, y + 0.08, q[4]), Vector3(q[0], 0, q[1] * s))
			f.c(wing, 0.1).leaf(q[2], q[3], 0.05, 6).at(Vector3(0, 0.05, 0.012)).c(light, 0.45).leaf(q[2] * 0.84, q[3] * 0.72, 0.05, 6).pop().at(Vector3(0, 0.05, -0.012)).leaf(q[2] * 0.84, q[3] * 0.72, 0.05, 6).pop()
			f.c(wing).rod(Vector3.ZERO, Vector3(0, q[2] * 0.86, 0.02), 0.012, 0.004, 5)
			for v: int in [-1, 1]: f.rod(Vector3(0, q[2] * 0.3, 0.02), Vector3(q[3] * 0.32 * v, q[2] * 0.62, 0.02), 0.007, 0.003, 4)
			f.pop()
		if elite: f.c("#fff7c8", 1.0).at(Vector3(0.66 * s, y + 0.24, 0.06), Vector3(0, 0, -30 * s)).plate([Vector2(0.04, 0.2), Vector2(-0.06, 0.02), Vector2(0.0, 0.02), Vector2(-0.04, -0.2), Vector2(0.07, 0.0), Vector2(0.01, 0.0)], 0.03).pop()
		f.on(P.FLOAT)


static func _splitter(f: Forge) -> void:
	legs(f, 0.18, 0.26, 0.11, "#6e5539")
	for i in 5: f.c("#6e5539").sweep([Vector3(0.24 * sin(i * 1.257 + 0.6), 0.32, 0.22 * cos(i * 1.257 + 0.6)), Vector3(0.38 * sin(i * 1.257 + 0.6), 0.2, 0.34 * cos(i * 1.257 + 0.6)), Vector3(0.46 * sin(i * 1.257 + 0.9), 0.1, 0.4 * cos(i * 1.257 + 0.9))], [0.06, 0.04, 0.008], 6, 1.0, 2)
	f.c("#a3825a")
	f.fade = Color("#74593a")
	f.loft([[0.2, 0.26, 0.24], [0.28, 0.36, 0.33], [0.55, 0.35, 0.325], [0.85, 0.31, 0.29], [1.05, 0.33, 0.31], [1.13, 0.31, 0.29]], 20, 2.0, 0.0, 0.0, 11, 0.045)
	f.fade = null
	f.c("#ecd2a0").loft([[1.13, 0.31, 0.29], [1.145, 0.28, 0.26], [1.147, 0.0001, 0.0001]], 20)
	for r: float in [0.2, 0.125, 0.055]: f.c("#c79c66").ring(Vector3(0, 1.146, 0), r, 0.009, 18, 4)
	# the split
	f.c("#3f2e22").at(Vector3(0.0, 0.0, 0.0)).plate([Vector2(-0.05, 1.16), Vector2(0.045, 1.16), Vector2(0.02, 1.02), Vector2(0.05, 0.93), Vector2(0.0, 0.8), Vector2(-0.025, 0.92), Vector2(-0.005, 1.02)], 0.66).pop()
	eyes(f, Vector3(0, 0.66, 0.325), 0.135, 0.068, "#5f8a3a", "#8c6d48", 0.6)
	f.c("#8c6d48").sweep([Vector3(0, 0.63, 0.33), Vector3(0.0, 0.57, 0.43)], [0.05, 0.035], 8)
	f.c("#3f2e22").ball(Vector3(0, 0.46, 0.33), Vector3(0.13, 0.045, 0.03), 12, 5)
	teeth(f, Vector3(-0.1, 0.49, 0.345), Vector3(0.1, 0.49, 0.345), 0.02, 4, 0.05)
	f.c("#93b45c").ball(Vector3(-0.3, 0.42, 0.12), Vector3(0.09, 0.06, 0.12), 9, 5).ball(Vector3(0.28, 0.82, -0.12), Vector3(0.08, 0.06, 0.12), 9, 5)
	f.c("#8c6d48").sweep([Vector3(-0.26, 1.0, 0), Vector3(-0.42, 1.18, 0.02), Vector3(-0.38, 1.36, 0.0)], [0.055, 0.035, 0.014], 7, 1.0, 2)
	f.on(P.SWAY, Vector3(-0.38, 1.3, 0))
	for i in 3: f.c(["#86ad55", "#a4c96c", "#86ad55"][i]).at(Vector3(-0.38, 1.34, 0), Vector3(0, 0, 60 - 55 * i)).leaf(0.28, 0.17, 0.25, 4).pop()
	for s: int in [-1, 1]:
		f.on(P.SWING if s > 0 else P.ARM_L, Vector3(0.33 * s, 0.76, 0)).c("#7e6242").sweep([Vector3(0.31 * s, 0.77, 0), Vector3(0.52 * s, 0.66, 0.06), Vector3(0.56 * s, 0.44, 0.24)], [0.085, 0.06, 0.055, 0.075], 9, 1.0, 3)
		for i in 4: f.sweep([Vector3(0.56 * s, 0.42, 0.25), Vector3((0.48 + 0.055 * i) * s, 0.33, 0.35), Vector3((0.47 + 0.065 * i) * s, 0.23, 0.38)], [0.034, 0.026, 0.006], 6, 1.0, 2)


static func _mirror(f: Forge) -> void:
	f.on(P.FLOAT)
	f.c("#e3d9f4", 0.2)
	f.fade = Color("#a594cf")
	f.loft([[0.2, 0.16, 0.14], [0.36, 0.24, 0.2], [0.6, 0.28, 0.2], [0.85, 0.3, 0.17], [1.08, 0.22, 0.17], [1.24, 0.12, 0.12], [1.28, 0.0001, 0.0001]], 18, 2.0, 0.0, 0.0, 8, 0.07)
	f.fade = null
	f.c("#a594cf", 0.2)
	for i in 5: f.sweep([Vector3(0.14 * sin(i * 1.257), 0.26, 0.12 * cos(i * 1.257)), Vector3(0.2 * sin(i * 1.257 + 0.4), 0.12, 0.18 * cos(i * 1.257 + 0.4)), Vector3(0.12 * sin(i * 1.257 + 1.0), 0.0, 0.1 * cos(i * 1.257 + 1.0))], [0.06, 0.036, 0.003], 7, 1.0, 2)
	f.at(Vector3(0, 0.84, 0.19), Vector3(90, 0, 0))
	f.c("#e8bd62").ring(Vector3.ZERO, 0.285, 0.036, 24, 7).ring(Vector3(0, 0.02, 0), 0.245, 0.012, 22, 4)
	f.c("#d6f0f6", 0.35).lathe([Vector2(0.25, 0.015), Vector2(0.15, 0.035), Vector2(0, 0.042)], 20)
	f.pop()
	for i in 8:
		var a := TAU * i / 8.0
		f.at(Vector3(sin(a) * 0.33, 0.84 + cos(a) * 0.33, 0.19), Vector3(0, 0, -rad_to_deg(a))).c("#e8bd62").lathe([Vector2(0.034, -0.02), Vector2(0.026, 0.05), Vector2(0, 0.13 if i % 2 == 0 else 0.08)], 6).pop()
	f.c("#a86ad0", 0.6).ball(Vector3(0, 1.18, 0.21), Vector3(0.04, 0.05, 0.03), 8, 5)
	eyes(f, Vector3(0, 0.87, 0.232), 0.1, 0.055, "#8a5fc8", null, 0.0, 4)
	mouth(f, Vector3(0, 0.745, 0.236), 0.045, -0.014)
	f.c("#ffffff", 0.8).sweep([Vector3(-0.17, 0.93, 0.232), Vector3(-0.12, 1.02, 0.222)], [0.008, 0.004], 4)
	for s: int in [-1, 1]:
		f.on(P.SWING if s > 0 else P.ARM_L, Vector3(0.28 * s, 0.86, 0)).c("#c5b6e4", 0.2).sweep([Vector3(0.27 * s, 0.87, 0), Vector3(0.46 * s, 0.74, 0.06), Vector3(0.5 * s, 0.56, 0.2)], [0.07, 0.055, 0.02], 8, 1.0, 3)
	f.on(P.SPIN_Y, Vector3(0, 0.8, 0))
	for i in 6:
		var a := TAU * i / 6.0
		f.c("#e8bd62" if i % 2 == 0 else "#cdeaf4", 0.5).at(Vector3(sin(a) * 0.58, 0.72 + 0.16 * (i % 3), cos(a) * 0.58), Vector3(0, rad_to_deg(a), 20)).plate([Vector2(0, 0.13), Vector2(-0.055, 0.02), Vector2(-0.02, -0.12), Vector2(0.06, -0.02)], 0.024).pop()


static func _bog(f: Forge) -> void:
	for s: int in [-1, 1]:
		f.on(P.LEG_L if s < 0 else P.LEG_R, Vector3(0.36 * s, 0.24, -0.08)).c("#6d7a48").sweep([Vector3(0.32 * s, 0.26, -0.16), Vector3(0.52 * s, 0.3, -0.02), Vector3(0.5 * s, 0.06, 0.1)], [0.14, 0.12, 0.07], 10, 1.0, 3)
		paw(f, Vector3(0.5 * s, 0, 0.12), 0.09, "#5f6b3f", null, 4)
		f.on(P.SWING if s > 0 else P.ARM_L, Vector3(0.28 * s, 0.34, 0.24)).c("#6d7a48").sweep([Vector3(0.28 * s, 0.34, 0.24), Vector3(0.36 * s, 0.2, 0.34), Vector3(0.32 * s, 0.04, 0.42)], [0.08, 0.06, 0.05], 8, 1.0, 2)
		paw(f, Vector3(0.32 * s, 0, 0.42), 0.07, "#5f6b3f", null, 4)
	f.on(P.BODY).c("#84925a")
	f.fade = Color("#5f6d3e")
	f.loft([[0.06, 0.3, 0.27], [0.18, 0.44, 0.39], [0.42, 0.47, 0.42], [0.62, 0.4, 0.37, 0, 0.03], [0.76, 0.27, 0.26, 0, 0.05], [0.8, 0.0001, 0.0001, 0, 0.05]], 20)
	f.fade = null
	f.c("#cfd69c").ball(Vector3(0, 0.3, 0.16), Vector3(0.35, 0.23, 0.29), 14, 8)
	f.on(P.JAW, Vector3(0, 0.5, 0.05)).c("#b9c484").loft([[0.34, 0.27, 0.12, 0, 0.29], [0.42, 0.35, 0.15, 0, 0.27], [0.485, 0.36, 0.16, 0, 0.26]], 16)
	f.on(P.BODY).c("#4a3b34").sweep([Vector3(-0.35, 0.53, 0.22), Vector3(-0.15, 0.495, 0.4), Vector3(0.15, 0.495, 0.4), Vector3(0.35, 0.53, 0.22)], [0.012, 0.015, 0.015, 0.012], 5, 1.0, 3)
	for s: int in [-1, 1]:
		f.c("#84925a").ball(Vector3(0.2 * s, 0.76, 0.17), Vector3(0.145, 0.145, 0.14), 12, 7)
		f.c("#4f5b34").ball(Vector3(0.045 * s, 0.6, 0.415), Vector3(0.014, 0.012, 0.01), 5, 4)
	eyes(f, Vector3(0, 0.79, 0.265), 0.2, 0.088, "#d98a2c", "#84925a", 0.0, 8)
	for q: Array in [[-0.3, 0.6, -0.12, 0.07], [0.26, 0.66, -0.16, 0.085], [0.02, 0.76, -0.14, 0.06], [-0.4, 0.4, 0.02, 0.05], [0.41, 0.42, -0.04, 0.06], [-0.12, 0.72, -0.2, 0.05]]: f.c("#66743f").ball(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[3] * 0.75, q[3]), 8, 5)
	f.c("#7fae58").at(Vector3(0.05, 0.8, -0.05), Vector3(8, 0, -6)).lathe([Vector2(0, -0.01), Vector2(0.2, 0.0), Vector2(0.21, 0.02), Vector2(0, 0.012)], 12, false).pop().flower(Vector3(0.05, 0.815, -0.05), 0.1, 7, "#e9b6d4", "#f4cf62", 50)
	f.on(P.FLOAT, Vector3(1, 0, 0))
	for q: Array in [[0.3, 1.2, -0.1, 0.085], [-0.22, 1.28, -0.16, 0.06], [0.06, 1.44, -0.05, 0.045], [-0.36, 1.08, 0.06, 0.035]]: f.c("#b58ac0", 0.45).ball(Vector3(q[0], q[1], q[2]), q[3], 10, 7).c("#f3dcf8", 0.8).ball(Vector3(q[0] + q[3] * 0.4, q[1] + q[3] * 0.4, q[2] + q[3] * 0.72), q[3] * 0.2, 5, 3)


static func _burrower(f: Forge) -> void:
	quadlegs(f, 0.25, 0.2, 0.22, 0.082, "#7f95a5", "#eef6fa")
	f.c("#b9ccd8")
	f.sweep([Vector3(0, 0.34, -0.48), Vector3(0, 0.44, -0.24), Vector3(0, 0.45, 0.06), Vector3(0, 0.43, 0.3)], [0.12, 0.31, 0.33, 0.22], 16, 1.0, 3)
	f.c("#e4eef4").ball(Vector3(0, 0.31, 0.02), Vector3(0.24, 0.19, 0.38), 12, 7)
	f.c("#a4bac8")
	for i in 12: f.at(Vector3(0.27 * sin(i * 0.9), 0.52 + 0.1 * cos(i * 1.7), -0.4 + 0.055 * i), Vector3(-80, 0, -50 * sin(i * 0.9))).leaf(0.17, 0.1, 0.1, 3).pop()
	f.on(P.HEAD, Vector3(0, 0.45, 0.28)).c("#cfdee6").ball(Vector3(0, 0.46, 0.4), Vector3(0.235, 0.215, 0.22), 15, 9)
	f.c("#e9f2f6").sweep([Vector3(0, 0.42, 0.5), Vector3(0, 0.39, 0.69)], [0.125, 0.065], 11, 0.88)
	f.c("#e79a94").ball(Vector3(0, 0.41, 0.715), Vector3(0.06, 0.045, 0.04), 9, 6)
	for i in 6: f.c("#e79a94").at(Vector3(0, 0.41, 0.71), Vector3(0, 0, 60 * i + 30)).ball(Vector3(0, 0.055, 0.01), Vector3(0.014, 0.034, 0.014), 5, 4).pop()
	mouth(f, Vector3(0, 0.33, 0.655), 0.045, 0.014)
	eyes(f, Vector3(0, 0.525, 0.565), 0.112, 0.045, "#3f7aa8", "#cfdee6")
	for s: int in [-1, 1]:
		f.c("#b9ccd8").ball(Vector3(0.19 * s, 0.6, 0.33), Vector3(0.05, 0.06, 0.03), 8, 5).c("#e9b3ac").ball(Vector3(0.19 * s, 0.6, 0.35), Vector3(0.03, 0.04, 0.02), 7, 4)
		for i in 3: f.c("#8fa6b6").sweep([Vector3(0.05 * s, 0.38, 0.67), Vector3(0.2 * s, 0.42 - 0.04 * i, 0.68)], [0.004, 0.001], 3)
	f.on(P.BODY)
	for i in 7: f.c("#a9dcef" if i % 2 == 0 else "#d4f1fb", 0.35).crystal(Vector3(0.1 * sin(i * 2.4), 0.66 - 0.012 * i * i * 0.3, 0.16 - i * 0.09), 0.38 - 0.035 * absf(i - 2), 0.07, Vector3(-30, 0, -34 * sin(i * 2.4)), 6)
	for s: int in [-1, 1]:
		f.on(P.SWING if s > 0 else P.ARM_L, Vector3(0.24 * s, 0.36, 0.26)).c("#7f95a5").sweep([Vector3(0.24 * s, 0.38, 0.24), Vector3(0.36 * s, 0.26, 0.38), Vector3(0.33 * s, 0.14, 0.5)], [0.08, 0.075, 0.075], 9, 1.0, 2).ball(Vector3(0.33 * s, 0.12, 0.52), Vector3(0.105, 0.05, 0.1), 9, 5)
		for i in 4: f.c("#eef6fa").sweep([Vector3((0.255 + 0.05 * i) * s, 0.12, 0.58), Vector3((0.25 + 0.056 * i) * s, 0.11, 0.7), Vector3((0.25 + 0.058 * i) * s, 0.04, 0.77)], [0.026, 0.02, 0.002], 6, 1.0, 2)


static func _emberling(f: Forge) -> void:
	legs(f, 0.13, 0.17, 0.078, "#4f3430", 0.0, "#2f2222")
	f.c("#e86f34", 0.22)
	f.fade = Color("#b5431f")
	f.loft([[0.12, 0.16, 0.15], [0.2, 0.29, 0.27], [0.42, 0.335, 0.31], [0.6, 0.28, 0.265], [0.72, 0.17, 0.16], [0.78, 0.0001, 0.0001]], 18)
	f.fade = null
	f.c("#ffd070", 0.7).ball(Vector3(0, 0.32, 0.12), Vector3(0.215, 0.17, 0.205), 13, 8)
	for i in 5: f.c("#6b3226").ball(Vector3(0.3 * sin(1.2 + i * 1.0), 0.5 + 0.06 * (i % 2), 0.27 * cos(1.2 + i * 1.0)), Vector3(0.05, 0.035, 0.05), 7, 4)
	f.on(P.SWAY, Vector3(0, 0.68, 0))
	for i in 7:
		var a := TAU * i / 6.0
		var r := 0.13 if i < 6 else 0.0
		var h := 0.3 + 0.07 * (i % 2) if i < 6 else 0.56
		f.c("#ff8a34" if i < 6 else "#ffc24e", 0.9).sweep([Vector3(sin(a) * r, 0.62, cos(a) * r), Vector3(sin(a) * r * 1.35, 0.62 + h * 0.45, cos(a) * r * 1.35), Vector3(sin(a + 0.5) * r * 0.7, 0.62 + h, cos(a + 0.5) * r * 0.7)], [0.075, 0.085, 0.004], 8, 1.0, 3)
	f.on(P.BODY)
	eyes(f, Vector3(0, 0.505, 0.275), 0.115, 0.064, "#8a2a14", "#e86f34", 0.7)
	f.c("#4a1f1a").ball(Vector3(0, 0.375, 0.3), Vector3(0.085, 0.045, 0.03), 11, 6).c("#ffb03c", 0.9).ball(Vector3(0, 0.36, 0.312), Vector3(0.05, 0.02, 0.02), 8, 4)
	teeth(f, Vector3(-0.06, 0.405, 0.318), Vector3(0.06, 0.405, 0.318), 0.008, 3, 0.04)
	for s: int in [-1, 1]:
		arm(f, s, Vector3(0.29, 0.44, 0.03), Vector3(0.42, 0.33, 0.16), 0.05, "#d9602c", "#4f3430")
	f.on(P.TAIL, Vector3(0, 0.3, -0.25)).c("#e86f34", 0.3).sweep([Vector3(0, 0.3, -0.24), Vector3(0.04, 0.26, -0.42), Vector3(0.02, 0.4, -0.52)], [0.07, 0.05, 0.03], 8, 1.0, 2).c("#ffc24e", 1.0).sweep([Vector3(0.02, 0.38, -0.51), Vector3(0.0, 0.47, -0.54), Vector3(0.03, 0.6, -0.5)], [0.03, 0.062, 0.003], 8, 1.0, 3)


static func _sentinel(f: Forge) -> void:
	legs(f, 0.2, 0.28, 0.125, "#6e5a3f")
	f.c("#947b54")
	f.fade = Color("#6b5638")
	f.loft([[0.22, 0.26, 0.24], [0.32, 0.35, 0.31], [0.62, 0.41, 0.35], [0.9, 0.36, 0.3], [1.02, 0.2, 0.19], [1.05, 0.0001, 0.0001]], 20, 2.1, 0.0, 0.0, 10, 0.04)
	f.fade = null
	for s: int in [-1, 1]:
		f.c("#8bab56").ball(Vector3(0.36 * s, 0.94, -0.02), Vector3(0.165, 0.085, 0.17), 12, 6)
		for i in 4: f.c(["#a4c96c", "#7fa850"][i % 2]).at(Vector3(0.36 * s, 0.98, 0), Vector3(0, 90 * i + 40, 0)).at(Vector3.ZERO, Vector3(58, 0, 0)).leaf(0.24, 0.13, 0.2, 3).pop().pop()
	f.on(P.HEAD, Vector3(0, 1.0, 0)).c("#ab9068").loft([[0.98, 0.14, 0.13], [1.04, 0.21, 0.2], [1.16, 0.23, 0.22], [1.28, 0.17, 0.165], [1.33, 0.0001, 0.0001]], 16, 2.0, 0.0, 0.0, 9, 0.05)
	f.c("#7d6544").sweep([Vector3(-0.19, 1.2, 0.13), Vector3(0, 1.225, 0.24), Vector3(0.19, 1.2, 0.13)], [0.03, 0.045, 0.03], 7, 1.0, 3).sweep([Vector3(0, 1.2, 0.21), Vector3(0, 1.1, 0.27)], [0.035, 0.03], 7)
	glow_eyes(f, Vector3(0, 1.155, 0.212), 0.085, 0.036, "#dff08a", 14)
	mouth(f, Vector3(0, 1.055, 0.208), 0.07, -0.016, 0.013)
	f.on(P.SWAY, Vector3(0, 1.3, 0))
	for i in 7: f.c(["#86ad55", "#a4c96c"][i % 2]).at(Vector3(0, 1.29, 0), Vector3(0, 51.4 * i, 0)).at(Vector3.ZERO, Vector3(46 if i % 2 == 0 else 24, 0, 0)).leaf(0.33, 0.18, 0.3, 4).pop().pop()
	arm(f, -1, Vector3(0.38, 0.84, 0), Vector3(0.26, 0.6, 0.36), 0.095, "#7d6544", "#6e5a3f")
	# a shield cut from a great tree, with its rings and a living rim
	f.at(Vector3(-0.1, 0.62, 0.47), Vector3(90, 0, 0)).c("#74593a").lathe([Vector2(0, -0.03), Vector2(0.45, -0.03), Vector2(0.475, 0.01), Vector2(0.44, 0.045), Vector2(0.4, 0.045)], 22).c("#d9ba84").lathe([Vector2(0.41, 0.045), Vector2(0.25, 0.07), Vector2(0, 0.085)], 22)
	for r: float in [0.34, 0.24, 0.13]: f.c("#b08a56").ring(Vector3(0, 0.075 - 0.07 * (r - 0.13), 0), r, 0.012, 22, 4)
	f.c("#8bab56").ball(Vector3(0, 0.085, 0), Vector3(0.065, 0.03, 0.065), 10, 5)
	for i in 6: f.c("#8bab56").at(Vector3(sin(i * 0.5 + 2.6) * 0.45, 0.02, cos(i * 0.5 + 2.6) * 0.45), Vector3(-90, 0, 0)).at(Vector3.ZERO, Vector3(20, 0, 60 - 24 * i)).leaf(0.15, 0.09, 0.2, 3).pop().pop()
	f.pop()
	arm(f, 1, Vector3(0.38, 0.84, 0), Vector3(0.52, 0.42, 0.18), 0.1, "#7d6544", "#6e5a3f", 4)


static func _harrier(f: Forge) -> void:
	for s: int in [-1, 1]:
		f.on(P.LEG_L if s < 0 else P.LEG_R, Vector3(0.13 * s, 0.52, 0))
		f.c("#5f8890").sweep([Vector3(0.12 * s, 0.56, -0.02), Vector3(0.14 * s, 0.42, 0.0)], [0.12, 0.06], 9)
		f.c("#dfa648").sweep([Vector3(0.14 * s, 0.44, 0), Vector3(0.145 * s, 0.24, -0.05), Vector3(0.15 * s, 0.04, 0.02)], [0.034, 0.03, 0.028], 7, 1.0, 2)
		for i in 3:
			f.c("#dfa648").sweep([Vector3(0.15 * s, 0.04, 0.02), Vector3((0.15 + 0.07 * (i - 1)) * s, 0.035, 0.13), Vector3((0.15 + 0.1 * (i - 1)) * s, 0.02, 0.2)], [0.028, 0.024, 0.018], 6, 1.0, 2)
			f.c(DARK).sweep([Vector3((0.15 + 0.1 * (i - 1)) * s, 0.025, 0.2), Vector3((0.15 + 0.12 * (i - 1)) * s, 0.0, 0.26)], [0.016, 0.002], 5)
	f.on(P.BODY).c("#7fa8b0").sweep([Vector3(0, 0.62, -0.42), Vector3(0, 0.68, -0.16), Vector3(0, 0.74, 0.1), Vector3(0, 0.94, 0.2)], [0.07, 0.27, 0.27, 0.15], 15, 1.0, 3)
	for r in 3:
		for i in 5: f.c("#eef3ea" if (i + r) % 2 == 0 else "#d5e2df").at(Vector3(0.075 * (i - 2), 0.86 - 0.11 * r, 0.31 - 0.02 * absf(i - 2) - 0.035 * r), Vector3(168, 0, 10 * (i - 2))).leaf(0.2, 0.12, 0.1, 3).pop()
	f.on(P.HEAD, Vector3(0, 0.92, 0.18)).c("#8ab4bc").ball(Vector3(0, 1.08, 0.22), Vector3(0.2, 0.195, 0.2), 15, 9)
	f.c("#eef3ea").ball(Vector3(0, 1.02, 0.31), Vector3(0.14, 0.1, 0.12), 11, 6)
	f.c("#eba43a").sweep([Vector3(0, 1.07, 0.38), Vector3(0, 1.07, 0.52), Vector3(0, 0.97, 0.62)], [0.07, 0.05, 0.004], 9, 1.0, 3).c("#c97f24").sweep([Vector3(0, 1.0, 0.39), Vector3(0, 0.985, 0.52)], [0.045, 0.006], 7)
	eyes(f, Vector3(0, 1.13, 0.37), 0.105, 0.05, "#e0b02c", "#6f9aa4", 1.0, 26)
	f.on(P.SWAY, Vector3(0, 1.22, 0.14))
	for i in 5: f.c(["#d4604f", "#ee8a68"][i % 2]).at(Vector3(0, 1.24 - 0.02 * i, 0.22 - i * 0.05), Vector3(-22 - 20 * i, 0, 0)).leaf(0.36 - 0.03 * i, 0.12, 0.2, 4).pop()
	for s: int in [-1, 1]:
		f.on(P.ARM_L if s < 0 else P.SWING, Vector3(0.24 * s, 0.86, 0.04)).c("#6f9aa4").sweep([Vector3(0.22 * s, 0.86, 0.08), Vector3(0.34 * s, 0.82, -0.04), Vector3(0.36 * s, 0.76, -0.26)], [0.075, 0.075, 0.03], 9, 0.6, 2)
		for i in 7: f.c(["#5f8890", "#7fa8b0", "#4c7480"][i % 3]).at(Vector3(0.33 * s, 0.86 - 0.025 * i, 0.02 - 0.035 * i), Vector3(-104 - 9 * i, 0, -20 * s)).leaf(0.72 - 0.06 * i, 0.15, 0.12, 4).pop()
	f.on(P.TAIL, Vector3(0, 0.64, -0.38))
	for i in 5: f.c(["#4c7480", "#7fa8b0"][i % 2]).at(Vector3(0, 0.64, -0.4), Vector3(-74, 0, -36 + 18 * i)).leaf(0.56 - 0.04 * absf(i - 2), 0.14, 0.15, 4).pop()


static func _gravelhorn(f: Forge) -> void:
	quadlegs(f, 0.26, 0.28, 0.38, 0.115, "#7a7063", "#4a433b", true)
	f.c("#988e7d").sweep([Vector3(0, 0.62, -0.56), Vector3(0, 0.66, -0.3), Vector3(0, 0.68, 0.06), Vector3(0, 0.72, 0.36)], [0.2, 0.36, 0.4, 0.27], 17, 1.0, 3)
	f.c("#b3a893").ball(Vector3(0, 0.47, -0.05), Vector3(0.28, 0.2, 0.42), 13, 7)
	for q: Array in [[0, 1.0, 0.14, 0.3, 0.17, 0.24], [0, 1.02, -0.16, 0.33, 0.17, 0.24], [0, 0.92, -0.46, 0.27, 0.15, 0.2], [0.29, 0.86, 0.0, 0.15, 0.14, 0.25], [-0.29, 0.86, 0.0, 0.15, 0.14, 0.25], [0.26, 0.8, -0.36, 0.13, 0.12, 0.19], [-0.26, 0.8, -0.36, 0.13, 0.12, 0.19]]:
		f.c(Color("#aca28f").darkened(0.12 * absf(q[2]))).rock(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[5]), 0.1, 9)
	f.c("#93b45c").ball(Vector3(0.05, 1.17, -0.14), Vector3(0.17, 0.035, 0.13), 10, 4)
	f.on(P.HEAD, Vector3(0, 0.72, 0.4)).c("#988e7d").sweep([Vector3(0, 0.74, 0.36), Vector3(0, 0.72, 0.6), Vector3(0, 0.6, 0.84)], [0.24, 0.235, 0.15], 14, 1.0, 3)
	f.c("#c4b8a2").ball(Vector3(0, 0.575, 0.85), Vector3(0.165, 0.125, 0.11), 13, 7).c("#4a3b38").ball(Vector3(-0.06, 0.61, 0.95), Vector3(0.026, 0.022, 0.015), 7, 4).ball(Vector3(0.06, 0.61, 0.95), Vector3(0.026, 0.022, 0.015), 7, 4)
	mouth(f, Vector3(0, 0.515, 0.945), 0.08, -0.012, 0.013)
	f.c("#d9a94a").at(Vector3(0, 0.55, 0.965), Vector3(75, 0, 0)).ring(Vector3.ZERO, 0.05, 0.012, 13, 5).pop()
	f.c("#aca28f").rock(Vector3(0, 0.9, 0.58), Vector3(0.19, 0.09, 0.19), 0.1, 8)
	for s: int in [-1, 1]:
		f.c("#efe5cc")
		f.fade = Color("#b59f78")
		f.sweep([Vector3(0.15 * s, 0.86, 0.55), Vector3(0.42 * s, 0.9, 0.55), Vector3(0.6 * s, 1.0, 0.72), Vector3(0.52 * s, 1.14, 0.98)], [0.095, 0.085, 0.06, 0.006], 10, 1.0, 3)
		f.fade = null
		f.c("#7a7063").at(Vector3(0.21 * s, 0.76, 0.45), Vector3(0, 0, -98 * s)).leaf(0.2, 0.12, 0.35, 4).pop()
	eyes(f, Vector3(0, 0.77, 0.755), 0.125, 0.045, "#e07a24", "#857b6b", 1.0, 30)
	f.on(P.TAIL, Vector3(0, 0.7, -0.6)).c("#7a7063").sweep([Vector3(0, 0.72, -0.62), Vector3(0.03, 0.6, -0.8), Vector3(0.0, 0.36, -0.86)], [0.05, 0.035, 0.028], 8, 1.0, 2).c("#5a5046")
	for i in 4: f.sweep([Vector3(0, 0.38, -0.86), Vector3(0.05 * sin(i * 1.6), 0.28, -0.86 + 0.05 * cos(i * 1.6)), Vector3(0.02 * sin(i * 1.6), 0.14, -0.88)], [0.03, 0.036, 0.003], 6, 1.0, 2)


static func _matron(f: Forge) -> void:
	_robe(f, "#8fb36a", "#6b8f4f", 10, 0.96)
	f.on(P.SWAY, Vector3(0, 0.6, 0))
	for r in 2:
		for i in 9: f.c([["#f2b8c4", "#eaa0b2"], ["#f8d2d8", "#f2b8c4"]][r][i % 2]).at(Vector3(0, 0.5 + 0.1 * r, 0), Vector3(0, 40.0 * i + 20 * r, 0)).at(Vector3(0, 0, 0.16), Vector3(142 - 10 * r, 0, 0)).leaf(0.5 - 0.1 * r, 0.3, -0.25, 5).pop().pop()
	f.on(P.BODY).c("#6b8f4f").loft([[0.6, 0.245, 0.21], [0.66, 0.25, 0.215]], 18)
	f.on(P.HEAD, Vector3(0, 0.82, 0)).c("#e2ebbc").loft([[0.8, 0.09, 0.09, 0, 0.03], [0.86, 0.19, 0.18, 0, 0.03], [0.99, 0.255, 0.24], [1.12, 0.23, 0.22], [1.2, 0.12, 0.12], [1.22, 0.0001, 0.0001]], 18)
	for r in 2:
		for i in 9: f.c([["#e58aa0", "#d97490"], ["#f4aebc", "#ea96aa"]][r][i % 2]).at(Vector3(0, 1.06 + 0.06 * r, -0.03), Vector3(0, 40.0 * i + 20 * r, 0)).at(Vector3(0, 0, 0.12 - 0.05 * r), Vector3(50 - 18 * r, 0, 0)).leaf(0.46 - 0.08 * r, 0.27, 0.3, 5).pop().pop()
	f.c("#f5cf6a", 0.3).ball(Vector3(0, 1.22, -0.02), Vector3(0.12, 0.08, 0.12), 11, 6)
	for i in 7: f.c("#ffe9a0", 0.5).ball(Vector3(sin(i * 0.9) * 0.085, 1.29, cos(i * 0.9) * 0.085 - 0.02), 0.022, 6, 4)
	eyes(f, Vector3(0, 0.985, 0.222), 0.1, 0.062, "#7a9a2c", "#c9d99a")
	f.c("#c9d38e").ball(Vector3(0, 0.93, 0.25), Vector3(0.022, 0.024, 0.02), 7, 4).c("#ec9aa4").ball(Vector3(-0.16, 0.92, 0.192), Vector3(0.036, 0.022, 0.02), 7, 4).ball(Vector3(0.16, 0.92, 0.192), Vector3(0.036, 0.022, 0.02), 7, 4)
	mouth(f, Vector3(0, 0.875, 0.228), 0.045, 0.02)
	for s: int in [-1, 1]:
		arm(f, s, Vector3(0.21, 0.74, 0), Vector3(0.43, 0.62, 0.24), 0.058, "#8fb36a", "#e2ebbc")
		f.c("#6b8f4f").at(Vector3(0.24 * s, 0.77, 0), Vector3(0, 0, -112 * s)).leaf(0.26, 0.17, -0.2, 4).pop()
	f.flower(Vector3(0.45, 0.72, 0.27), 0.12, 6, "#fbe3e8", "#f5cf6a", 40)


static func _ashcoil(f: Forge) -> void:
	var pts := [Vector3(0.12, 0.08, -0.95), Vector3(0.42, 0.13, -0.66), Vector3(0.22, 0.17, -0.3), Vector3(-0.26, 0.2, -0.16), Vector3(-0.3, 0.24, 0.16), Vector3(0.0, 0.42, 0.3), Vector3(0.02, 0.72, 0.18), Vector3(0.0, 0.98, 0.2)]
	f.c("#64514e").sweep(pts, [0.02, 0.1, 0.16, 0.18, 0.19, 0.18, 0.165, 0.16], 15, 1.0, 3)
	f.c("#c78c6a").sweep([Vector3(-0.08, 0.4, 0.42), Vector3(0.01, 0.7, 0.31), Vector3(0, 0.94, 0.31)], [0.09, 0.095, 0.09], 10, 0.6, 3)
	var line := Forge.smooth_path(pts, 3)
	for i in range(3, line.size() - 3, 2):	# embers burning along the back
		var q: Vector3 = line[i]
		f.c("#ff8f3a" if i % 4 == 1 else "#ffc45a", 0.9).at(q + Vector3(0, 0.13, -0.06 if i > 14 else 0.0), Vector3(-34 if i > 14 else 0, 0, 14 * sin(i))).lathe([Vector2(0.05, 0), Vector2(0.035, 0.07), Vector2(0, 0.17)], 6).pop()
	f.on(P.HEAD, Vector3(0, 0.96, 0.2)).c("#745f5a").loft([[1.0, 0.15, 0.2, 0, 0.3], [1.07, 0.25, 0.32, 0, 0.35], [1.16, 0.235, 0.3, 0, 0.33], [1.24, 0.13, 0.19, 0, 0.27], [1.26, 0.0001, 0.0001, 0, 0.25]], 18)
	f.c("#2f2424").ball(Vector3(-0.05, 1.13, 0.655), Vector3(0.018, 0.014, 0.012), 6, 4).ball(Vector3(0.05, 1.13, 0.655), Vector3(0.018, 0.014, 0.012), 6, 4)
	f.on(P.JAW, Vector3(0, 1.0, 0.18)).c("#a87866").loft([[0.9, 0.12, 0.2, 0, 0.32], [0.96, 0.2, 0.28, 0, 0.34], [0.985, 0.2, 0.28, 0, 0.34]], 16).c("#ff7a34", 0.9).loft([[0.986, 0.17, 0.25, 0, 0.34], [0.99, 0.0001, 0.0001, 0, 0.34]], 14)
	f.c("#e0506a").sweep([Vector3(0, 0.99, 0.5), Vector3(0, 0.99, 0.72), Vector3(0.04, 0.93, 0.8)], [0.025, 0.018, 0.003], 6, 0.5, 2)
	f.on(P.HEAD, Vector3(0, 0.96, 0.2))
	teeth(f, Vector3(-0.15, 1.04, 0.56), Vector3(0.15, 1.04, 0.56), 0.07, 4, 0.085)
	eyes(f, Vector3(0, 1.175, 0.5), 0.15, 0.052, "#ffb02c", "#64514e", 1.0, 34)
	for s: int in [-1, 1]:
		f.c("#4f3f3c").sweep([Vector3(0.13 * s, 1.22, 0.2), Vector3(0.21 * s, 1.36, 0.06), Vector3(0.18 * s, 1.52, -0.06)], [0.055, 0.04, 0.004], 8, 1.0, 3)
		f.c("#ff8f3a", 0.7).at(Vector3(0.21 * s, 1.08, 0.18), Vector3(-30, 0, -78 * s)).leaf(0.24, 0.2, 0.1, 4).pop()


static func _hailmaw(f: Forge) -> void:
	quadlegs(f, 0.28, 0.25, 0.32, 0.12, "#7f9fb8", "#f2fafd")
	f.c("#a9c9dc").sweep([Vector3(0, 0.5, -0.56), Vector3(0, 0.62, -0.34), Vector3(0, 0.66, 0.0), Vector3(0, 0.7, 0.24)], [0.18, 0.37, 0.4, 0.3], 17, 1.0, 3)
	f.c("#dcebf3").ball(Vector3(0, 0.44, 0.0), Vector3(0.29, 0.2, 0.38), 13, 7)
	f.c("#c3dbe8")
	for i in 14: f.at(Vector3(0.33 * sin(i * 1.35), 0.76 + 0.06 * cos(i), 0.22 - 0.05 * i), Vector3(-74, 0, -44 * sin(i * 1.35))).leaf(0.22, 0.14, 0.1, 3).pop()
	f.on(P.HEAD, Vector3(0, 0.7, 0.2)).c("#c3dbe8").loft([[0.74, 0.35, 0.3, 0, 0.42], [0.84, 0.365, 0.3, 0, 0.4], [0.96, 0.29, 0.25, 0, 0.36], [1.04, 0.15, 0.15, 0, 0.32], [1.055, 0.0001, 0.0001, 0, 0.32]], 20, 2.2)
	f.c("#dcebf3").ball(Vector3(0, 0.83, 0.66), Vector3(0.19, 0.09, 0.09), 12, 6).c("#3f5a74").ball(Vector3(0, 0.89, 0.735), Vector3(0.055, 0.035, 0.03), 8, 5)
	f.c("#3b4d66").loft([[0.6, 0.3, 0.26, 0, 0.42], [0.745, 0.325, 0.28, 0, 0.42]], 18, 2.2)
	teeth(f, Vector3(-0.29, 0.75, 0.5), Vector3(0.29, 0.75, 0.5), 0.2, 7, 0.13)
	f.on(P.JAW, Vector3(0, 0.62, 0.15)).c("#a9c9dc").loft([[0.44, 0.2, 0.18, 0, 0.4], [0.5, 0.33, 0.29, 0, 0.42], [0.61, 0.345, 0.3, 0, 0.42]], 20, 2.2).c("#d9788c").ball(Vector3(0, 0.61, 0.46), Vector3(0.18, 0.04, 0.18), 11, 5)
	teeth(f, Vector3(-0.28, 0.6, 0.5), Vector3(0.28, 0.6, 0.5), 0.205, 6, 0.11, false)
	f.on(P.HEAD, Vector3(0, 0.7, 0.2))
	eyes(f, Vector3(0, 0.95, 0.605), 0.165, 0.055, "#2c86b8", "#a9c9dc", 1.0, 22)
	for s: int in [-1, 1]: f.c("#a9c9dc").at(Vector3(0.24 * s, 0.98, 0.24), Vector3(-20, 0, -40 * s)).leaf(0.24, 0.17, 0.3, 4).pop().c("#7fd0ee", 0.4).crystal(Vector3(0.12 * s, 1.0, 0.28), 0.34, 0.06, Vector3(-24, 0, -22 * s), 6)
	f.on(P.BODY)
	for i in 9: f.c("#dff3fb" if i % 2 == 0 else "#a4dcf2", 0.35).crystal(Vector3(0.19 * sin(i * 2.2), 0.95 - 0.012 * i, 0.1 - i * 0.075), 0.44 - 0.026 * i, 0.08, Vector3(-26, 0, -26 * sin(i * 2.2)), 6)
	f.on(P.TAIL, Vector3(0, 0.55, -0.55)).c("#a9c9dc").sweep([Vector3(0, 0.55, -0.56), Vector3(0.03, 0.5, -0.76), Vector3(0, 0.62, -0.92)], [0.1, 0.07, 0.03], 9, 1.0, 2).c("#a4dcf2", 0.4).crystal(Vector3(0, 0.6, -0.9), 0.24, 0.06, Vector3(-40, 0, 0), 6)


static func _stalker(f: Forge) -> void:
	f.on(P.BODY).c("#5f7360").sweep([Vector3(0, 0.78, -0.62), Vector3(0, 0.84, -0.42), Vector3(0, 0.78, -0.12), Vector3(0, 0.74, 0.12)], [0.05, 0.27, 0.21, 0.13], 16, 1.0, 3)
	for i in 4: f.c("#c9e070", 0.35).ball(Vector3(0, 1.08 - 0.02 * i * i, -0.48 + 0.12 * i), Vector3(0.07 - 0.01 * i, 0.03, 0.045), 9, 4)
	for s: int in [-1, 1]:
		for i in 4:
			var z := 0.18 - 0.16 * i
			var k := Vector3(0.5 * s, 1.06 - 0.04 * i, z * 2.0 + 0.06)
			var e := Vector3(0.7 * s, 0.46, z * 2.8 + 0.06)
			f.on(P.LEG_L if (i + (s + 1) / 2) % 2 == 0 else P.LEG_R, Vector3(0.13 * s, 0.74, z * 0.7))
			f.c("#46564a").sweep([Vector3(0.13 * s, 0.74, z * 0.7), k], [0.045, 0.052], 8).ball(k, 0.055, 8, 5).sweep([k, e], [0.045, 0.034], 8).c("#8fa67c").ball(e, 0.042, 7, 5).sweep([e, Vector3(0.72 * s, 0.02, z * 3.1 + 0.08)], [0.032, 0.006], 7)
			f.c("#5f7360")
			for q in 3: f.sweep([k.lerp(e, 0.2 + 0.25 * q), k.lerp(e, 0.2 + 0.25 * q) + Vector3(0.07 * s, 0.04, 0)], [0.012, 0.001], 4)
	f.on(P.HEAD, Vector3(0, 0.76, 0.12)).c("#748a6c").ball(Vector3(0, 0.8, 0.3), Vector3(0.21, 0.18, 0.2), 15, 9)
	for q: Array in [[0.075, 0.83, 0.465, 0.052], [0.155, 0.87, 0.395, 0.036], [0.06, 0.93, 0.42, 0.03]]:
		for s: int in [-1, 1]: f.c("#e4f27a", 0.75).ball(Vector3(q[0] * s, q[1], q[2]), q[3], 9, 6).c("#26301f").ball(Vector3(q[0] * s, q[1], q[2] + q[3] * 0.72), Vector3(q[3] * 0.3, q[3] * 0.6, q[3] * 0.4), 6, 4)
	for s: int in [-1, 1]:
		f.c("#46564a").sweep([Vector3(0.07 * s, 0.7, 0.42), Vector3(0.12 * s, 0.62, 0.52), Vector3(0.05 * s, 0.52, 0.56)], [0.045, 0.035, 0.003], 8, 1.0, 3)
		f.on(P.SWING if s > 0 else P.ARM_L, Vector3(0.14 * s, 0.74, 0.24)).c("#8fa67c").sweep([Vector3(0.14 * s, 0.74, 0.24), Vector3(0.4 * s, 0.98, 0.52), Vector3(0.38 * s, 0.8, 0.76)], [0.05, 0.045, 0.05], 9, 1.0, 3)
		f.c("#dbe8b4").sweep([Vector3(0.38 * s, 0.82, 0.74), Vector3(0.36 * s, 0.62, 0.94), Vector3(0.24 * s, 0.4, 1.02)], [0.055, 0.045, 0.002], 8, 0.45, 3)
		f.on(P.HEAD, Vector3(0, 0.76, 0.12))
	f.on(P.SWAY, Vector3(0, 1.02, -0.4))
	for i in 9: f.c(["#8bab56", "#6f9048", "#a8c46c"][i % 3]).at(Vector3(0.12 * sin(i * 2.3), 1.0, -0.62 + 0.07 * i), Vector3(-46, 0, -44 * sin(i * 2.3))).leaf(0.36, 0.12, 0.25, 4).pop()
	f.c("#c98ab0").ball(Vector3(0.09, 1.12, -0.36), Vector3(0.05, 0.036, 0.05), 8, 5).ball(Vector3(-0.1, 1.09, -0.52), Vector3(0.036, 0.028, 0.036), 8, 5)
