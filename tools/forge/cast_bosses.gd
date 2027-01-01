class_name CastBosses
extends RefCounted
## Twelve bosses, modelled near 1.6 units tall and scaled up in play.

const P := Forge.P
const DARK := "#2b2226"
const GOLD := "#e2b14a"


static func ids() -> Array:
	return Content.bosses.keys()


static func build(id: String) -> Forge:
	var f := Forge.new(hash(id))
	f.jitter = 0.012
	match id:
		"BOS-001": _colossus(f)
		"BOS-002": _ember(f)
		"BOS-003": _bell(f)
		"BOS-004": _wyrm(f)
		"BOS-005": _devourer(f)
		"BOS-006": _titan(f)
		"BOS-007": _briar_queen(f)
		"BOS-008": _clockwork(f)
		"BOS-009": _archivist(f)
		"BOS-010": _stag(f)
		"BOS-011": _shepherd(f)
		"BOS-012": _eternal(f)
		_: CastFar.build(f, id)
	return f.ground_shade(0.8, 0.22)


## A slender hand with separate fingers. `fist` closes them.
static func _hand(f: Forge, h: Vector3, s: int, r: float, k: Variant, fist: bool = false, claw: Variant = null) -> void:
	f.c(k).ball(h, Vector3(r, r * 0.95, r * 0.95), 10, 7)
	for i in 4:
		var x := (i - 1.5) * r * 0.5
		if fist: f.sweep([h + Vector3(x, r * 0.2, r * 0.7), h + Vector3(x, -r * 0.25, r * 1.05), h + Vector3(x, -r * 0.7, r * 0.6)], [r * 0.28, r * 0.28, r * 0.24], 6, 1.0, 2)
		else:
			var tip := h + Vector3(x * 1.7, r * 0.1, r * 2.0)
			f.sweep([h + Vector3(x, 0, r * 0.6), h + Vector3(x * 1.35, r * 0.15, r * 1.35), tip], [r * 0.25, r * 0.22, r * 0.14], 6, 1.0, 2)
			if claw != null: f.c(claw).sweep([tip, tip + Vector3(0, -r * 0.2, r * 0.5)], [r * 0.14, r * 0.02], 5).c(k)
	f.sweep([h + Vector3(-r * 0.8 * s, 0, r * 0.2), h + Vector3(-r * 1.2 * s, r * 0.15, r * 0.8), h + Vector3(-r * 0.8 * s, r * 0.1, r * 1.2)], [r * 0.28, r * 0.24, r * 0.15], 6, 1.0, 2)


static func _arm(f: Forge, s: int, a: Vector3, h: Vector3, radii: Array, k: Variant) -> void:
	var m := Vector3(s, 1, 1)
	f.on(P.SWING if s > 0 else P.ARM_L, a * m)
	f.c(k).sweep([a * m, (a.lerp(h, 0.5) + Vector3(0.08, -0.03, -0.05)) * m, h * m], radii, 11, 1.0, 4)


static func _colossus(f: Forge) -> void:
	CastEnemies.legs(f, 0.29, 0.38, 0.19, "#7d7466", 0.0, "#5f584c")
	f.c("#948c7d").loft([[0.34, 0.33, 0.27], [0.5, 0.44, 0.35], [0.85, 0.56, 0.41], [1.1, 0.5, 0.37], [1.24, 0.24, 0.22]], 18, 2.4, 0.0, 0.0, 9, 0.04)
	for q: Array in [[0.24, 1.0, 0.27, 0.25, 0.19, 0.15], [-0.24, 1.0, 0.27, 0.25, 0.19, 0.15], [0.0, 0.62, 0.3, 0.2, 0.13, 0.11], [0.32, 0.68, 0.2, 0.17, 0.15, 0.15], [-0.32, 0.68, 0.2, 0.17, 0.15, 0.15], [0, 0.95, -0.3, 0.4, 0.33, 0.19]]:
		f.c(Color("#a39a8a").darkened(0.08 * absf(q[0]))).rock(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[5]), 0.07, 11)
	f.c("#ffd98a", 0.9).ball(Vector3(0, 0.84, 0.4), Vector3(0.105, 0.12, 0.05), 12, 7).c("#fff4d0", 1.0).ball(Vector3(0, 0.84, 0.435), Vector3(0.05, 0.06, 0.03), 9, 5)
	f.c("#ffcf70", 0.8).sweep([Vector3(0.08, 0.9, 0.42), Vector3(0.18, 0.98, 0.42), Vector3(0.22, 1.1, 0.36)], [0.012, 0.01, 0.003], 5, 1.0, 2).sweep([Vector3(-0.08, 0.78, 0.42), Vector3(-0.17, 0.7, 0.38), Vector3(-0.18, 0.58, 0.33)], [0.012, 0.01, 0.003], 5, 1.0, 2)
	# a mantle of moss, grass and hanging vines
	f.c("#86a854").loft([[1.02, 0.6, 0.45], [1.12, 0.56, 0.43], [1.25, 0.35, 0.3], [1.3, 0.12, 0.12]], 22, 2.0, 0.0, 0.0, 11, 0.09)
	for i in 14:
		var a := TAU * i / 14.0
		f.c(["#9dbf66", "#76994a"][i % 2]).sweep([Vector3(sin(a) * 0.57, 1.06, cos(a) * 0.43), Vector3(sin(a) * 0.6, 0.92, cos(a) * 0.46), Vector3(sin(a) * 0.57, 0.78 + 0.07 * (i % 3), cos(a) * 0.44)], [0.055, 0.04, 0.005], 6, 0.6, 2)
	for i in 5: f.flower(Vector3(0.46 * sin(i * 1.4), 1.2, 0.3 * cos(i * 1.4)), 0.09, 6, ["#f2d2dc", "#f7e3a0"][i % 2], "#e8a83c", 50)
	for s: int in [-1, 1]:
		_arm(f, s, Vector3(0.56, 1.04, 0), Vector3(0.82, 0.4, 0.22), [0.18, 0.14, 0.15, 0.2], "#9b9384")
		var m := Vector3(s, 1, 1)
		f.c("#aaa191").rock(Vector3(0.61, 1.08, 0) * m, Vector3(0.24, 0.2, 0.24), 0.08, 10).rock(Vector3(0.79, 0.58, 0.14) * m, Vector3(0.21, 0.17, 0.21), 0.08, 9)
		f.c("#86a854").ball(Vector3(0.61, 1.24, 0) * m, Vector3(0.19, 0.06, 0.19), 12, 5).ball(Vector3(0.79, 0.73, 0.13) * m, Vector3(0.14, 0.045, 0.14), 11, 5)
		_hand(f, Vector3(0.83, 0.3, 0.24) * m, s, 0.175, "#857d6f", true)
	f.on(P.HEAD, Vector3(0, 1.22, 0.08)).c("#aaa191").loft([[1.2, 0.2, 0.19, 0, 0.12], [1.28, 0.27, 0.25, 0, 0.12], [1.46, 0.27, 0.24, 0, 0.1], [1.6, 0.19, 0.18, 0, 0.07], [1.64, 0.0001, 0.0001, 0, 0.07]], 14, 2.8)
	f.c("#8f8778").rock(Vector3(0, 1.485, 0.3), Vector3(0.24, 0.05, 0.09), 0.06, 10).rock(Vector3(0, 1.39, 0.36), Vector3(0.06, 0.08, 0.07), 0.05, 8).rock(Vector3(0, 1.25, 0.3), Vector3(0.18, 0.07, 0.1), 0.06, 10)
	CastEnemies.glow_eyes(f, Vector3(0, 1.415, 0.335), 0.115, 0.04, "#ffe08a", 14)
	f.c("#86a854").loft([[1.55, 0.25, 0.23, 0, 0.07], [1.62, 0.21, 0.2, 0, 0.06], [1.68, 0.0001, 0.0001, 0, 0.06]], 16, 2.0, 0.0, 0.0, 8, 0.1)
	for i in 6: f.c("#76994a").sweep([Vector3(-0.12 + 0.048 * i, 1.24, 0.38), Vector3(-0.13 + 0.052 * i, 1.12, 0.43), Vector3(-0.1 + 0.04 * i, 0.98 + 0.03 * absf(i - 2.5), 0.45)], [0.03, 0.028, 0.003], 6, 1.0, 2)
	# the young tree on its back
	f.on(P.SWAY, Vector3(-0.2, 1.2, -0.24)).c("#7a5c3e").sweep([Vector3(-0.16, 1.1, -0.24), Vector3(-0.24, 1.45, -0.28), Vector3(-0.2, 1.78, -0.26)], [0.085, 0.055, 0.04], 9, 1.0, 3).sweep([Vector3(-0.23, 1.5, -0.28), Vector3(-0.42, 1.72, -0.3)], [0.03, 0.014], 7).sweep([Vector3(-0.21, 1.62, -0.27), Vector3(-0.02, 1.84, -0.24)], [0.028, 0.012], 7)
	for q: Array in [[-0.2, 2.0, -0.26, 0.3, 0.24], [-0.44, 1.86, -0.3, 0.2, 0.16], [0.02, 1.92, -0.22, 0.2, 0.17], [-0.16, 2.16, -0.2, 0.2, 0.15]]:
		f.c(Color("#7fa850").lightened(0.1 * (q[1] - 1.86) * 3)).rock(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[3]), 0.1, 12)
	for i in 8: f.c("#a8cc6a").at(Vector3(-0.2 + 0.27 * sin(i * 0.8), 2.0 + 0.12 * cos(i * 2.1), -0.26 + 0.27 * cos(i * 0.8)), Vector3(40, 45 * i, 0)).leaf(0.15, 0.09, 0.2, 3).pop()


static func _ember(f: Forge) -> void:
	f.c("#6b3a34")
	f.fade = Color("#3a2126")
	f.loft([[0.03, 0.6, 0.56], [0.3, 0.47, 0.44], [0.62, 0.29, 0.26], [0.8, 0.21, 0.185]], 26, 2.0, 0.0, 0.0, 10, 0.07)
	f.fade = null
	f.c("#ff8a34", 0.85).loft([[0.0, 0.615, 0.575], [0.035, 0.63, 0.59], [0.1, 0.585, 0.545]], 26, 2.0, 0.0, 0.0, 10, 0.07)
	for r in 3:	# feathered skirt that glows at the tips
		for i in 10:
			f.c(["#b5452f", "#d9603a", "#8f3530"][(i + r) % 3], 0.12)
			f.fade = Color("#ffb24a")
			f.at(Vector3(0, 0.76 - 0.15 * r, 0), Vector3(0, 36 * i + 18 * (r % 2), 0)).at(Vector3(0, 0, 0.235 + 0.075 * r), Vector3(154, 0, 0)).leaf(0.34, 0.2, 0.1, 5).pop().pop()
			f.fade = null
	f.c("#7f3a34").loft([[0.76, 0.21, 0.18], [0.86, 0.225, 0.19], [1.0, 0.27, 0.2], [1.1, 0.19, 0.15], [1.16, 0.085, 0.08]], 18)
	f.c(GOLD).loft([[0.76, 0.222, 0.192], [0.81, 0.225, 0.196]], 18).at(Vector3(0, 0.99, 0.2), Vector3(-10, 0, 0)).plate(Figure.star(0.11, 0.055, 8), 0.03).c("#ffcf5a", 1.0).ball(Vector3(0, 0, 0.02), Vector3(0.045, 0.045, 0.02), 9, 5).pop()
	for i in 11:	# high collar of flame feathers
		var a := deg_to_rad(110 + 14 * i)
		f.c(["#d9603a", "#ffa040"][i % 2], 0.35).at(Vector3(sin(a) * 0.17, 1.08, cos(a) * 0.14), Vector3(cos(a) * 32, 0, -sin(a) * 32)).leaf(0.42, 0.13, 0.12, 4).pop()
	for s: int in [-1, 1]:
		var m := Vector3(s, 1, 1)
		_arm(f, s, Vector3(0.25, 1.02, 0), Vector3(0.62, 0.86, 0.26), [0.085, 0.07, 0.06, 0.05], "#d99a78")
		f.c("#7f3a34").sweep([Vector3(0.24, 1.03, 0) * m, Vector3(0.42, 0.93, 0.05) * m], [0.095, 0.1], 11)
		for i in 5: f.c(["#d9603a", "#ff9a3a"][i % 2], 0.25).at(Vector3(0.36 + 0.05 * i, 0.94 - 0.012 * i, 0.03 + 0.05 * i) * m, Vector3(-160, 0, 12 * s)).leaf(0.38 - 0.04 * i, 0.12, 0.1, 4).pop()
		f.c(GOLD).at(Vector3(0.575, 0.875, 0.225) * m, Vector3(20, 0, 70 * s)).ring(Vector3.ZERO, 0.056, 0.014, 12, 5).pop()
		_hand(f, Vector3(0.64, 0.86, 0.29) * m, s, 0.056, "#d99a78", false, "#5a2a22")
		for i in 4: f.c(["#ff9a3a", "#ffd268"][i % 2], 1.0).sweep([Vector3(0.64, 0.95, 0.34) * m, Vector3(0.64 + 0.07 * sin(i * 1.6), 1.05, 0.34 + 0.07 * cos(i * 1.6)) * m, Vector3(0.64 + 0.03 * sin(i * 1.6 + 1), 1.26 - 0.04 * i, 0.34) * m], [0.04, 0.07, 0.003], 8, 1.0, 3)
	f.on(P.HEAD, Vector3(0, 1.14, 0)).c("#d99a78").sweep([Vector3(0, 1.08, 0), Vector3(0, 1.2, 0.01)], [0.07, 0.065], 10).loft([[1.14, 0.06, 0.07, 0, 0.06], [1.19, 0.15, 0.15, 0, 0.04], [1.32, 0.215, 0.21, 0, 0.015], [1.46, 0.2, 0.2], [1.55, 0.1, 0.1], [1.57, 0.0001, 0.0001]], 20)
	CastEnemies.eyes(f, Vector3(0, 1.33, 0.2), 0.088, 0.045, "#ff7a1c", "#c07f60", 0.7, 20)
	f.c("#c9836a").ball(Vector3(0, 1.275, 0.225), Vector3(0.018, 0.028, 0.02), 7, 5).c("#a83a34").sweep([Vector3(-0.045, 1.215, 0.19), Vector3(0, 1.207, 0.21), Vector3(0.045, 1.215, 0.19)], [0.004, 0.013, 0.004], 6, 1.0, 2)
	for i in 3: f.c("#8a2a24").at(Vector3(0, 1.4 + 0.02 * i, 0.2 - 0.008 * i)).ball(Vector3((i - 1) * 0.045, 0, 0), Vector3(0.01, 0.02, 0.008), 5, 4).pop()
	f.on(P.SWAY, Vector3(0, 1.45, 0))
	for r in 2:	# hair of living flame
		for i in 13:
			var a := deg_to_rad(-102 + 17 * i)
			var h := (0.52 if r == 0 else 0.34) * (1.0 - 0.0035 * absf(rad_to_deg(a)))
			f.c([["#e8622c", "#ff8a34"], ["#ffb040", "#ffd878"]][r][i % 2], 0.85)
			f.sweep([Vector3(sin(a) * 0.17, 1.38 + cos(a) * 0.13, -0.05 + 0.08 * r), Vector3(sin(a) * (0.17 + h * 0.5), 1.38 + cos(a) * (0.13 + h * 0.5), -0.08 + 0.05 * r), Vector3(sin(a + 0.12) * (0.17 + h), 1.42 + cos(a + 0.12) * (0.13 + h), -0.12)], [0.075, 0.065, 0.003], 7, 1.0, 3)
	f.on(P.HEAD, Vector3(0, 1.14, 0)).c(GOLD)
	for i in 5: f.at(Vector3(0.075 * (i - 2), 1.51 - 0.015 * absf(i - 2) * absf(i - 2), 0.14 - 0.02 * absf(i - 2)), Vector3(12, 0, -14 * (i - 2))).lathe([Vector2(0.03, -0.02), Vector2(0.02, 0.05), Vector2(0, 0.15 - 0.02 * absf(i - 2))], 6).pop()


static func _bell(f: Forge) -> void:
	f.c("#5f606c")
	f.fade = Color("#363844")
	f.loft([[0.02, 0.5, 0.46], [0.3, 0.42, 0.38], [0.66, 0.32, 0.29], [0.8, 0.28, 0.25]], 24, 2.0, 0.0, 0.0, 11, 0.07)
	f.fade = null
	f.c("#8a8c9a").loft([[0.0, 0.51, 0.47], [0.03, 0.53, 0.49], [0.09, 0.49, 0.45]], 24, 2.0, 0.0, 0.0, 11, 0.07)
	f.c("#7a5c3e").sweep([Vector3(-0.32, 0.6, 0.15), Vector3(0, 0.52, 0.33), Vector3(0.32, 0.6, 0.15)], [0.022, 0.022], 6, 1.0, 4)
	f.on(P.SWAY, Vector3(0, 0.52, 0.33))
	for i in 3: f.c(GOLD).at(Vector3(-0.14 + 0.14 * i, 0.44 - 0.03 * (1 - absi(i - 1)), 0.33)).lathe([Vector2(0.055, -0.07), Vector2(0.046, -0.03), Vector2(0.03, 0.02), Vector2(0, 0.045)], 11).ball(Vector3(0, -0.075, 0), 0.016, 6, 4).pop()
	f.on(P.HEAD, Vector3(0, 1.56, 0))
	f.c("#b88f48")
	f.fade = Color("#dcb566")
	f.lathe([Vector2(0.6, 0.62), Vector2(0.615, 0.66), Vector2(0.57, 0.73), Vector2(0.475, 0.88), Vector2(0.42, 1.08), Vector2(0.395, 1.26), Vector2(0.32, 1.41), Vector2(0.18, 1.5), Vector2(0, 1.52)], 30)
	f.fade = null
	f.c("#1f1a22").lathe([Vector2(0, 0.8), Vector2(0.44, 0.78), Vector2(0.585, 0.625)], 26).c("#7a6540").rod(Vector3(0, 0.8, 0), Vector3(0, 0.6, 0), 0.03).ball(Vector3(0, 0.56, 0), 0.075, 10, 7)
	f.c("#e6c47a").ring(Vector3(0, 0.665, 0), 0.6, 0.032, 32, 6).ring(Vector3(0, 0.8, 0), 0.53, 0.014, 30, 5).ring(Vector3(0, 1.25, 0), 0.4, 0.022, 26, 5).ring(Vector3(0, 1.3, 0), 0.385, 0.012, 26, 4)
	for i in 12:	# cast ornament around the skirt
		var a := TAU * (i + 0.5) / 12.0
		f.at(Vector3(sin(a) * 0.553, 0.755, cos(a) * 0.553), Vector3(0, rad_to_deg(a), 0)).at(Vector3.ZERO, Vector3(-34, 0, 0)).c("#e6c47a").plate([Vector2(0, 0.04), Vector2(-0.03, 0), Vector2(0, -0.04), Vector2(0.03, 0)], 0.02).pop().pop()
	f.c("#6a4f2a").sweep([Vector3(-0.3, 1.36, 0.17), Vector3(-0.2, 1.22, 0.345), Vector3(-0.24, 1.1, 0.345), Vector3(-0.16, 0.98, 0.42)], [0.01, 0.012, 0.012, 0.002], 4)
	for i in 3: f.c(GOLD).at(Vector3(0, 1.6 if i == 1 else 1.56, 0), Vector3(90, 0, [-38, 0, 38][i])).ring(Vector3([-0.09, 0, 0.09][i], 0, 0), 0.08, 0.026, 14, 6).pop()
	# the hollow face
	f.c("#201a24").loft([[0.92, 0.17, 0.06, 0, 0.4], [1.0, 0.24, 0.07, 0, 0.385], [1.1, 0.23, 0.07, 0, 0.365], [1.16, 0.15, 0.06, 0, 0.36]], 16, 2.4)
	CastEnemies.glow_eyes(f, Vector3(0, 1.06, 0.442), 0.1, 0.044, "#a4eef6", 10)
	f.c("#e6c47a").sweep([Vector3(-0.25, 1.15, 0.33), Vector3(-0.1, 1.17, 0.415), Vector3(0, 1.13, 0.435), Vector3(0.1, 1.17, 0.415), Vector3(0.25, 1.15, 0.33)], [0.012, 0.024, 0.018, 0.024, 0.012], 6, 1.0, 3)
	for i in 5: f.c("#a4eef6", 0.6).box(Vector3(-0.08 + 0.04 * i, 0.965, 0.452), Vector3(0.014, 0.05, 0.01))
	for s: int in [-1, 1]:
		var m := Vector3(s, 1, 1)
		_arm(f, s, Vector3(0.4, 0.78, 0.02), Vector3(0.7, 0.5, 0.26), [0.1, 0.1, 0.105, 0.12], "#4f505c")
		f.c("#8a8c9a").sweep([Vector3(0.665, 0.53, 0.23) * m, Vector3(0.7, 0.5, 0.26) * m], [0.12, 0.13], 13)
		_hand(f, Vector3(0.74, 0.47, 0.3) * m, s, 0.09, "#9a9ca8", true)
		if s > 0:
			f.c("#7a5c3e").rod(Vector3(0.74, 0.02, 0.34), Vector3(0.74, 1.3, 0.36), 0.032, 0.028, 9)
			for i in 3: f.c(GOLD).ring(Vector3(0.74, 0.2 + 0.45 * i, 0.343), 0.036, 0.014, 11, 5)
			f.at(Vector3(0.74, 1.3, 0.36), Vector3(0, 0, 90)).c("#6a6c7a").lathe([Vector2(0, -0.28), Vector2(0.13, -0.28), Vector2(0.15, -0.25), Vector2(0.15, -0.15), Vector2(0.11, -0.11), Vector2(0.11, 0.11), Vector2(0.15, 0.15), Vector2(0.15, 0.25), Vector2(0.13, 0.28), Vector2(0, 0.28)], 14).c(GOLD).ring(Vector3(0, 0.2, 0), 0.152, 0.014, 18, 5).ring(Vector3(0, -0.2, 0), 0.152, 0.014, 18, 5).pop()
			f.c("#a4eef6", 0.8).at(Vector3(0.74, 1.3, 0.475)).plate(Figure.star(0.075, 0.03, 4), 0.02).pop()


static func _wyrm(f: Forge) -> void:
	var pts := [Vector3(0.2, 0.05, -1.25), Vector3(-0.3, 0.13, -1.1), Vector3(-0.5, 0.2, -0.65), Vector3(-0.1, 0.26, -0.3), Vector3(0.42, 0.28, -0.2), Vector3(0.44, 0.36, 0.2), Vector3(0.08, 0.66, 0.36), Vector3(0.0, 1.1, 0.14), Vector3(0, 1.42, 0.18)]
	f.c("#8fb6c8").sweep(pts, [0.02, 0.12, 0.2, 0.25, 0.27, 0.27, 0.25, 0.21, 0.19], 18, 1.0, 4)
	f.c("#dcebf0").sweep([Vector3(0.38, 0.24, 0.36), Vector3(0.09, 0.58, 0.51), Vector3(0.01, 1.04, 0.29), Vector3(0, 1.36, 0.3)], [0.13, 0.16, 0.135, 0.12], 12, 0.7, 4)
	for i in 8: f.c("#b6d2de").sweep([Vector3(-0.14 + 0.05 * sin(i), 0.55 + 0.1 * i, 0.55 - 0.065 * i + 0.0045 * i * i), Vector3(0.05, 0.53 + 0.1 * i, 0.625 - 0.065 * i + 0.0045 * i * i), Vector3(0.17, 0.55 + 0.1 * i, 0.53 - 0.065 * i + 0.0045 * i * i)], [0.004, 0.012, 0.004], 5, 1.0, 2)
	var line := Forge.smooth_path(pts, 4)
	for i in range(3, line.size() - 1, 2):	# roots and ice along the spine
		var q: Vector3 = line[i]
		var up := i > 22
		var o := Vector3(0, 0.05, -0.17) if up else Vector3(0, 0.2 * minf(1.0, i / 10.0), 0)
		if i % 4 == 1: f.c("#c9ecf7", 0.4).crystal(q + o, 0.32, 0.065, Vector3(-62 if up else -20, 0, 14 * sin(i)), 6)
		else: f.c("#5f7d5c").sweep([q + o, q + o + (Vector3(0.05, 0.1, -0.12) if up else Vector3(0.06, 0.16, -0.05)), q + o + (Vector3(-0.02, 0.24, -0.14) if up else Vector3(0.0, 0.28, 0.03))], [0.045, 0.03, 0.003], 7, 1.0, 2)
	for i in 4: f.c("#5f7d5c").sweep([line[7 + 3 * i] + Vector3(-0.24, 0.02, 0), line[7 + 3 * i] + Vector3(0.0, 0.28, 0.03), line[7 + 3 * i] + Vector3(0.26, 0.05, 0.03)], [0.02, 0.026, 0.012], 6, 1.0, 3)
	f.on(P.HEAD, Vector3(0, 1.38, 0.18)).c("#a3c8d8").loft([[1.42, 0.17, 0.27, 0, 0.36], [1.48, 0.235, 0.37, 0, 0.42], [1.57, 0.25, 0.34, 0, 0.38], [1.66, 0.19, 0.24, 0, 0.3], [1.71, 0.0001, 0.0001, 0, 0.26]], 20)
	f.c("#b9dae6").sweep([Vector3(0, 1.62, 0.44), Vector3(0, 1.55, 0.68), Vector3(0, 1.49, 0.85)], [0.095, 0.1, 0.06], 12, 0.7, 2).c("#2c4456").ball(Vector3(-0.05, 1.545, 0.83), Vector3(0.022, 0.016, 0.02), 7, 4).ball(Vector3(0.05, 1.545, 0.83), Vector3(0.022, 0.016, 0.02), 7, 4)
	CastEnemies.teeth(f, Vector3(-0.17, 1.44, 0.58), Vector3(0.17, 1.44, 0.58), 0.24, 6, 0.1)
	CastEnemies.eyes(f, Vector3(0, 1.605, 0.545), 0.17, 0.055, "#f4c030", "#8fb6c8", 1.0, 38)
	f.on(P.JAW, Vector3(0, 1.42, 0.22)).c("#8fb6c8").loft([[1.27, 0.09, 0.22, 0, 0.42], [1.33, 0.17, 0.32, 0, 0.45], [1.375, 0.17, 0.32, 0, 0.45]], 16).c("#d06a80").sweep([Vector3(0, 1.38, 0.35), Vector3(0, 1.39, 0.62), Vector3(0, 1.4, 0.78)], [0.06, 0.055, 0.02], 8, 0.5, 2)
	f.c("#7fa890")
	for i in 5: f.sweep([Vector3(-0.09 + 0.045 * i, 1.31, 0.66 - 0.02 * absf(i - 2)), Vector3(-0.1 + 0.05 * i, 1.18, 0.66), Vector3(-0.07 + 0.035 * i, 1.04 + 0.03 * absf(i - 2), 0.6)], [0.026, 0.02, 0.003], 6, 1.0, 2)
	f.on(P.HEAD, Vector3(0, 1.38, 0.18))
	for s: int in [-1, 1]:	# antlers grown from root wood
		f.c("#7a6650").sweep([Vector3(0.13 * s, 1.64, 0.24), Vector3(0.32 * s, 1.84, 0.06), Vector3(0.42 * s, 2.1, 0.02), Vector3(0.34 * s, 2.36, 0.06)], [0.062, 0.048, 0.035, 0.006], 9, 1.0, 4)
		f.sweep([Vector3(0.33 * s, 1.86, 0.06), Vector3(0.52 * s, 1.93, 0.14), Vector3(0.62 * s, 2.08, 0.16)], [0.036, 0.026, 0.004], 7, 1.0, 3).sweep([Vector3(0.41 * s, 2.06, 0.02), Vector3(0.58 * s, 2.2, 0.0), Vector3(0.6 * s, 2.36, 0.04)], [0.03, 0.022, 0.004], 7, 1.0, 3).sweep([Vector3(0.24 * s, 1.76, 0.12), Vector3(0.25 * s, 1.92, 0.24)], [0.028, 0.004], 7)
		f.c("#dff3fb", 0.4).crystal(Vector3(0.61 * s, 2.06, 0.16), 0.12, 0.03).crystal(Vector3(0.34 * s, 2.33, 0.06), 0.12, 0.03)
		f.c("#7fa8bc").at(Vector3(0.2 * s, 1.58, 0.2), Vector3(-34, 0, -72 * s)).leaf(0.34, 0.2, 0.15, 5).pop().c("#b6d2de").at(Vector3(0.2 * s, 1.5, 0.18), Vector3(-34, 0, -100 * s)).leaf(0.26, 0.15, 0.15, 4).pop()


static func _devourer(f: Forge) -> void:
	CastEnemies.legs(f, 0.32, 0.22, 0.155, "#8a5f30", 0.0, "#f4e4b8")
	f.c("#c9913f")
	f.fade = Color("#8f6226")
	f.loft([[0.16, 0.38, 0.33], [0.3, 0.58, 0.5], [0.6, 0.65, 0.56], [0.9, 0.56, 0.48], [1.12, 0.38, 0.33], [1.24, 0.16, 0.15]], 26)
	f.fade = null
	f.c("#f2d593").ball(Vector3(0, 0.46, 0.18), Vector3(0.46, 0.32, 0.4), 18, 10)
	for i in 4: f.c("#dcb96c").sweep([Vector3(-0.3 + 0.03 * i, 0.34 + 0.07 * i, 0.46 - 0.02 * i), Vector3(0, 0.29 + 0.07 * i, 0.575 + 0.004 * i), Vector3(0.3 - 0.03 * i, 0.34 + 0.07 * i, 0.46 - 0.02 * i)], [0.006, 0.013, 0.006], 5, 1.0, 3)
	for i in 16:	# coins pressed into the hide
		var a := TAU * i / 16.0 + 0.2
		if cos(a) > 0.55: continue
		var y := 0.55 + 0.17 * (i % 4)
		var r := 0.645 - 0.3 * pow(maxf(0.0, y - 0.62), 1.4) * 1.6
		f.at(Vector3(sin(a) * r, y, cos(a) * r * 0.86), Vector3(0, rad_to_deg(a), 0)).at(Vector3.ZERO, Vector3(70, 0, 0)).c("#f0c24a").lathe([Vector2(0, -0.015), Vector2(0.07, -0.015), Vector2(0.076, 0.0), Vector2(0.07, 0.016), Vector2(0.055, 0.016), Vector2(0.05, 0.008), Vector2(0, 0.008)], 13, false).pop().pop()
	# the mouth: lips, gums, two rows of teeth and a hoard inside
	f.on(P.JAW, Vector3(0, 0.95, 0.1)).c("#3a1c1e").loft([[0.62, 0.24, 0.1, 0, 0.47], [0.72, 0.37, 0.12, 0, 0.45], [0.84, 0.36, 0.12, 0, 0.43], [0.91, 0.24, 0.1, 0, 0.42]], 18)
	f.c("#a8752c").sweep([Vector3(-0.4, 0.78, 0.4), Vector3(-0.26, 0.9, 0.5), Vector3(0, 0.95, 0.545), Vector3(0.26, 0.9, 0.5), Vector3(0.4, 0.78, 0.4)], [0.035, 0.045], 8, 1.0, 4).sweep([Vector3(-0.4, 0.78, 0.4), Vector3(-0.27, 0.64, 0.53), Vector3(0, 0.59, 0.6), Vector3(0.27, 0.64, 0.53), Vector3(0.4, 0.78, 0.4)], [0.035, 0.045], 8, 1.0, 4)
	CastEnemies.teeth(f, Vector3(-0.3, 0.885, 0.5), Vector3(0.3, 0.885, 0.5), 0.085, 8, 0.105)
	CastEnemies.teeth(f, Vector3(-0.28, 0.65, 0.54), Vector3(0.28, 0.65, 0.54), 0.085, 7, 0.095, false)
	for i in 6: f.c("#ffd860", 0.3).at(Vector3(-0.15 + 0.06 * i, 0.715 + 0.02 * (i % 2), 0.555), Vector3(70, 25 * i, 0)).lathe([Vector2(0, -0.014), Vector2(0.056, -0.014), Vector2(0.056, 0.014), Vector2(0, 0.014)], 10, false).pop()
	f.on(P.HEAD, Vector3(0, 1.0, 0))
	CastEnemies.eyes(f, Vector3(0, 1.06, 0.41), 0.17, 0.08, "#b0381c", "#b07c30", 0.9, 18)
	f.c("#b07c30").ball(Vector3(-0.045, 0.99, 0.485), Vector3(0.03, 0.022, 0.03), 7, 5).ball(Vector3(0.045, 0.99, 0.485), Vector3(0.03, 0.022, 0.03), 7, 5)
	for s: int in [-1, 1]: f.c("#c9913f").at(Vector3(0.4 * s, 1.08, 0.08), Vector3(0, 0, -64 * s)).leaf(0.3, 0.2, 0.35, 5).pop().c("#e8a58c").at(Vector3(0.41 * s, 1.08, 0.1), Vector3(0, 0, -64 * s)).leaf(0.21, 0.12, 0.35, 4).pop()
	f.c(GOLD, 0.12).lathe([Vector2(0.25, 1.17), Vector2(0.29, 1.17), Vector2(0.31, 1.2), Vector2(0.3, 1.22), Vector2(0.325, 1.34), Vector2(0.3, 1.34), Vector2(0.27, 1.2)], 26)
	f.ring(Vector3(0, 1.19, 0), 0.3, 0.02, 26, 5)
	for i in 8:
		var a := TAU * i / 8.0
		f.c(GOLD, 0.12).at(Vector3(sin(a) * 0.315, 1.32, cos(a) * 0.315), Vector3(cos(a) * 8, rad_to_deg(a), 0)).plate([Vector2(0, 0.24), Vector2(-0.055, 0.1), Vector2(-0.1, 0), Vector2(0.1, 0), Vector2(0.055, 0.1)], 0.03).pop().ball(Vector3(sin(a) * 0.35, 1.57, cos(a) * 0.35), 0.03, 8, 5)
		f.c(["#d9445f", "#4fb8b0", "#9a6ad8"][i % 3], 0.35).ball(Vector3(sin(a + 0.39) * 0.325, 1.27, cos(a + 0.39) * 0.325), Vector3(0.034, 0.042, 0.034), 8, 5)
	for s: int in [-1, 1]:
		var m := Vector3(s, 1, 1)
		_arm(f, s, Vector3(0.56, 0.86, 0), Vector3(0.82, 0.42, 0.24), [0.17, 0.13, 0.11, 0.13], "#c9913f")
		f.c(GOLD).at(Vector3(0.8, 0.46, 0.215) * m, Vector3(32, 0, 34 * s)).ring(Vector3.ZERO, 0.125, 0.03, 16, 6).pop()
		_hand(f, Vector3(0.84, 0.38, 0.26) * m, s, 0.13, "#dcaa52", false, "#fff3dc")
		for i in 3: f.c([GOLD, "#d9445f", "#4fb8b0"][i], 0.2).ball(Vector3(0.79 + 0.055 * i, 0.44, 0.4) * m, 0.03, 7, 5)


static func _titan(f: Forge) -> void:
	for s: int in [-1, 1]:
		f.on(P.LEG_L if s < 0 else P.LEG_R, Vector3(0.24 * s, 0.52, 0))
		f.c("#4f6078").loft([[0.1, 0.15, 0.15, 0.27 * s, 0], [0.3, 0.17, 0.17, 0.27 * s, 0], [0.54, 0.16, 0.16, 0.24 * s, 0]], 9, 3.0).c("#6a7f9c").loft([[0.0, 0.2, 0.25, 0.28 * s, 0.05], [0.1, 0.19, 0.23, 0.28 * s, 0.04], [0.17, 0.15, 0.16, 0.28 * s, 0]], 10, 3.2).c("#a9dcf0", 0.5).crystal(Vector3(0.28 * s, 0.32, 0.15), 0.24, 0.07, Vector3(12, 0, 0), 6)
	f.on(P.BODY).c("#6a7f9c")
	f.fade = Color("#4d5f7c")
	f.loft([[0.42, 0.27, 0.23], [0.56, 0.3, 0.25], [0.74, 0.36, 0.28], [1.04, 0.56, 0.36], [1.18, 0.5, 0.33], [1.28, 0.2, 0.18]], 14, 3.0)
	f.fade = null
	f.c("#8aa0be")
	for s: int in [-1, 1]: f.at(Vector3(0.23 * s, 0.98, 0.33), Vector3(-10, 14 * s, 0)).plate([Vector2(-0.19, -0.12), Vector2(0.17, -0.17), Vector2(0.21, 0.05), Vector2(0.14, 0.16), Vector2(-0.19, 0.14)], 0.07).pop()
	for i in 3: f.at(Vector3(0, 0.76 - 0.1 * i, 0.3 - 0.015 * i)).plate([Vector2(-0.16 + 0.015 * i, -0.035), Vector2(0.16 - 0.015 * i, -0.035), Vector2(0.18 - 0.015 * i, 0.04), Vector2(-0.18 + 0.015 * i, 0.04)], 0.05).pop()
	f.c("#d4f4ff", 0.9).at(Vector3(0, 0.98, 0.38), Vector3(90, 0, 0)).lathe([Vector2(0.1, -0.02), Vector2(0.1, 0.03), Vector2(0.05, 0.07), Vector2(0, 0.08)], 6, false).c("#3f506c").ring(Vector3.ZERO, 0.115, 0.024, 6, 5).pop()
	# lightning veins that run from the heart
	for q: Array in [[[0.1, 1.0, 0.41], [0.22, 1.07, 0.4], [0.27, 1.02, 0.39], [0.42, 1.12, 0.31]], [[-0.1, 1.0, 0.41], [-0.2, 0.94, 0.4], [-0.28, 1.05, 0.39], [-0.42, 1.1, 0.31]], [[0, 0.88, 0.41], [0.05, 0.78, 0.36], [-0.04, 0.68, 0.34], [0.02, 0.55, 0.29]]]:
		f.c("#fff2b0", 1.0).sweep(q.map(func(v: Array) -> Vector3: return Vector3(v[0], v[1], v[2])), [0.014, 0.012, 0.01, 0.003], 4)
	for s: int in [-1, 1]:
		var m := Vector3(s, 1, 1)
		_arm(f, s, Vector3(0.57, 1.12, 0), Vector3(0.84, 0.52, 0.2), [0.14, 0.115, 0.13, 0.17], "#5a6c88")
		f.c("#6a7f9c").loft([[0.5, 0.17, 0.17, 0.835 * s, 0.19], [0.6, 0.19, 0.19, 0.82 * s, 0.17], [0.76, 0.14, 0.14, 0.76 * s, 0.11]], 8, 3.0)
		_hand(f, Vector3(0.86, 0.4, 0.22) * m, s, 0.15, "#7f94b0", true)
		for i in 4: f.c(["#9fd4ea", "#d4f1fb"][i % 2], 0.45).crystal(Vector3(0.75 + 0.05 * i, 0.62, 0.05 + 0.04 * i) * m, 0.27 - 0.03 * i, 0.055, Vector3(-14, 0, -(34 + 12 * i) * s), 6)
		f.c("#8aa0be").ball(Vector3(0.58, 1.17, 0) * m, Vector3(0.21, 0.15, 0.21), 10, 6, -0.2)
		for i in 5: f.c(["#bfe6f5", "#8fd0ec"][i % 2], 0.45).crystal(Vector3(0.44 + 0.075 * i, 1.24, -0.1 + 0.05 * (i % 3)) * m, 0.54 - 0.075 * i, 0.085, Vector3(-10 + 8 * (i % 3), 0, -(6 + 15 * i) * s), 6)
	f.on(P.HEAD, Vector3(0, 1.26, 0)).c("#7f94b0").loft([[1.22, 0.14, 0.14, 0, 0.02], [1.3, 0.21, 0.2, 0, 0.03], [1.46, 0.23, 0.22, 0, 0.03], [1.6, 0.17, 0.17, 0, 0.02], [1.65, 0.0001, 0.0001, 0, 0.02]], 10, 3.0)
	f.c("#222b3a").loft([[1.4, 0.18, 0.05, 0, 0.215], [1.48, 0.18, 0.05, 0, 0.215]], 12, 3.0).c("#a6b8d0").loft([[1.48, 0.235, 0.09, 0, 0.17], [1.54, 0.24, 0.1, 0, 0.17], [1.58, 0.18, 0.06, 0, 0.16]], 12, 3.0).loft([[1.24, 0.14, 0.06, 0, 0.18], [1.32, 0.17, 0.07, 0, 0.19], [1.37, 0.16, 0.05, 0, 0.19]], 12, 3.0)
	CastEnemies.glow_eyes(f, Vector3(0, 1.44, 0.268), 0.082, 0.034, "#e6faff", 12)
	for i in 5: f.c("#bfe6f5", 0.45).crystal(Vector3(0.075 * (i - 2), 1.58, -0.02), 0.36 - 0.075 * absf(i - 2), 0.05, Vector3(-8, 0, -15 * (i - 2)), 6)
	f.on(P.SPIN_Y, Vector3(0, 1.6, 0)).c("#fff2b8", 1.0)
	for i in 6:
		var a := TAU * i / 6.0
		f.at(Vector3(sin(a) * 0.62, 1.78 + 0.08 * (i % 2), cos(a) * 0.62), Vector3(0, rad_to_deg(a), 0)).plate([Vector2(0.05, 0.22), Vector2(-0.07, 0.02), Vector2(0.0, 0.02), Vector2(-0.05, -0.22), Vector2(0.08, 0.0), Vector2(0.01, 0.0)], 0.03).pop()


static func _briar_queen(f: Forge) -> void:
	f.c("#567348")
	f.fade = Color("#33492f")
	f.loft([[0.03, 0.62, 0.58], [0.3, 0.46, 0.43], [0.6, 0.27, 0.24], [0.78, 0.165, 0.145]], 24, 2.0, 0.0, 0.0, 10, 0.08)
	f.fade = null
	for r in 3:	# rose petals as the overskirt
		for i in 9: f.c(["#c0485f", "#a8384f", "#d96a7e"][(i + r) % 3]).at(Vector3(0, 0.74 - 0.13 * r, 0), Vector3(0, 40 * i + 20 * r, 0)).at(Vector3(0, 0, 0.13 + 0.09 * r), Vector3(148 - 3 * r, 0, 0)).leaf(0.42, 0.32, -0.3, 5).pop().pop()
	f.c("#6b4a3a")
	for i in 8:
		var a := TAU * i / 8.0
		var q := [Vector3(sin(a) * 0.44, 0.1, cos(a) * 0.42), Vector3(sin(a + 0.35) * 0.72, 0.3, cos(a + 0.35) * 0.68), Vector3(sin(a + 0.75) * 0.86, 0.1, cos(a + 0.75) * 0.82), Vector3(sin(a + 1.0) * 0.96, 0.22, cos(a + 1.0) * 0.92)]
		f.c("#6b4a3a").sweep(q, [0.045, 0.038, 0.028, 0.004], 7, 1.0, 4)
		for t in 3: f.c("#8f6a50").at((q[0] as Vector3).lerp(q[1], 0.35 + 0.3 * t), Vector3(-30, rad_to_deg(a), 30 * (t - 1))).lathe([Vector2(0.018, 0), Vector2(0, 0.09)], 5).pop()
	f.c("#7a2f45").loft([[0.76, 0.17, 0.15], [0.84, 0.165, 0.145], [0.96, 0.215, 0.18], [1.03, 0.19, 0.15], [1.09, 0.09, 0.08]], 18)
	for s: int in [-1, 1]: f.c("#d96a7e").at(Vector3(0.08 * s, 0.8, 0.13), Vector3(-18, 0, -18 * s)).leaf(0.27, 0.15, 0.3, 4).pop()
	f.c(GOLD).sweep([Vector3(-0.17, 0.79, 0.06), Vector3(0, 0.765, 0.165), Vector3(0.17, 0.79, 0.06)], [0.013, 0.02, 0.013], 6, 1.0, 3)
	for i in 9:	# thorn collar
		var a := deg_to_rad(100 + 20 * i)
		f.c(["#5f8a4a", "#4c7340"][i % 2]).at(Vector3(sin(a) * 0.15, 1.05, cos(a) * 0.12), Vector3(cos(a) * 36, 0, -sin(a) * 36)).leaf(0.36, 0.14, 0.15, 4).pop()
	for s: int in [-1, 1]:
		var m := Vector3(s, 1, 1)
		_arm(f, s, Vector3(0.205, 1.0, 0), Vector3(0.58, 0.84, 0.24), [0.065, 0.052, 0.045, 0.04], "#cfdca4")
		f.c("#7a2f45").sweep([Vector3(0.2, 1.01, 0) * m, Vector3(0.3, 0.955, 0.01) * m, Vector3(0.37, 0.92, 0.04) * m], [0.075, 0.1, 0.06], 11, 1.0, 2)
		f.c("#6b4a3a").sweep([Vector3(0.44, 0.93, 0.09) * m, Vector3(0.49, 0.83, 0.17) * m, Vector3(0.54, 0.91, 0.2) * m], [0.01, 0.01], 5, 1.0, 3)
		_hand(f, Vector3(0.6, 0.835, 0.265) * m, s, 0.05, "#dbe6b4", s > 0, "#7a2f45")
	f.c("#6b4a3a").sweep([Vector3(0.62, 0.06, 0.3), Vector3(0.58, 0.5, 0.31), Vector3(0.63, 0.9, 0.31), Vector3(0.6, 1.36, 0.33)], [0.028, 0.026, 0.026, 0.02], 8, 1.0, 4)
	for i in 5: f.c("#5f8a4a").at(Vector3(0.61, 0.25 + 0.22 * i, 0.31), Vector3(10, 0, 62 if i % 2 == 0 else -62)).leaf(0.16, 0.09, 0.2, 3).pop()
	for r in 3: f.flower(Vector3(0.6, 1.38 + 0.03 * r, 0.33), 0.24 - 0.05 * r, 8 - r, ["#a8384f", "#d9536f", "#ee8a9e"][r], GOLD, 20 + 22 * r)
	f.on(P.HEAD, Vector3(0, 1.08, 0)).c("#dbe6b4").sweep([Vector3(0, 1.03, 0), Vector3(0, 1.16, 0.01)], [0.055, 0.05], 10).loft([[1.1, 0.05, 0.06, 0, 0.06], [1.15, 0.14, 0.14, 0, 0.04], [1.27, 0.205, 0.2, 0, 0.015], [1.42, 0.2, 0.2], [1.5, 0.1, 0.1]], 20)
	f.c("#8f3450").loft([[1.3, 0.222, 0.2, 0, -0.045], [1.4, 0.232, 0.215, 0, -0.03], [1.5, 0.165, 0.17, 0, -0.02], [1.55, 0.0001, 0.0001, 0, -0.02]], 20)
	for i in 11:	# long hair in locks, down the back and beside the face
		var a := deg_to_rad(62 + 23.6 * i)
		var side := i == 0 or i == 10
		f.c(["#7a2f45", "#9a3f58"][i % 2])
		f.fade = Color("#c96a80")
		f.sweep([Vector3(sin(a) * 0.17, 1.42, cos(a) * 0.16 - 0.02), Vector3(sin(a) * 0.245, 1.22, cos(a) * 0.23), Vector3(sin(a) * 0.25, 0.94, cos(a) * 0.27), Vector3(sin(a) * 0.3, 0.74 if not side else 0.86, cos(a) * 0.32)], [0.05, 0.062, 0.055, 0.004], 7, 0.7, 4)
		f.fade = null
	for i in 6: f.c("#9a3f58").sweep([Vector3(0.02 * (i - 2.5), 1.5, 0.11), Vector3(0.05 * (i - 2.5), 1.45, 0.2), Vector3(0.082 * (i - 2.5), 1.37 - 0.02 * absf(i - 2.5), 0.2 - 0.012 * absf(i - 2.5))], [0.03, 0.036, 0.004], 6, 0.6, 3)
	CastEnemies.eyes(f, Vector3(0, 1.275, 0.193), 0.085, 0.047, "#d0304f", "#b9c890", 0.8, 20)
	f.c("#c9d69c").ball(Vector3(0, 1.22, 0.215), Vector3(0.014, 0.024, 0.016), 7, 5).c("#a82a44").sweep([Vector3(-0.04, 1.165, 0.18), Vector3(0, 1.157, 0.2), Vector3(0.04, 1.165, 0.18)], [0.004, 0.013, 0.004], 6, 1.0, 2)
	for i in 9:
		var u := absf(i - 4)
		f.c("#5a4030").sweep([Vector3(0.052 * (i - 4), 1.5 - 0.012 * u * u * 0.5, 0.1 - 0.018 * u), Vector3(0.072 * (i - 4), 1.66 - 0.02 * u, 0.09 - 0.02 * u), Vector3(0.066 * (i - 4), 1.86 - 0.055 * u, 0.06 - 0.02 * u)], [0.024, 0.018, 0.002], 6, 1.0, 2)
	f.flower(Vector3(0, 1.55, 0.14), 0.12, 8, "#d9536f", GOLD, 32).flower(Vector3(0, 1.565, 0.155), 0.075, 6, "#ee8a9e", GOLD, 58).flower(Vector3(-0.15, 1.5, 0.1), 0.075, 6, "#ee8a9e", GOLD, 45).flower(Vector3(0.15, 1.5, 0.1), 0.075, 6, "#ee8a9e", GOLD, 45)


static func _clockwork(f: Forge) -> void:
	for s: int in [-1, 1]:
		f.on(P.LEG_L if s < 0 else P.LEG_R, Vector3(0.27 * s, 0.44, 0))
		f.c("#6a5a50").sweep([Vector3(0.27 * s, 0.46, 0), Vector3(0.29 * s, 0.24, 0.03), Vector3(0.29 * s, 0.12, 0)], [0.1, 0.085, 0.09], 11, 1.0, 2).c("#c9924a").ball(Vector3(0.29 * s, 0.26, 0.05), Vector3(0.105, 0.105, 0.1), 12, 7).c("#4a3d38").loft([[0.0, 0.2, 0.26, 0.29 * s, 0.05], [0.09, 0.19, 0.24, 0.29 * s, 0.04], [0.16, 0.12, 0.13, 0.29 * s, 0.0]], 14, 3.0).c("#c9924a").loft([[0.03, 0.205, 0.265, 0.29 * s, 0.05], [0.06, 0.205, 0.265, 0.29 * s, 0.05]], 14, 3.0)
	f.on(P.BODY).c("#8a7464")
	f.fade = Color("#5f4f45")
	f.loft([[0.34, 0.28, 0.24], [0.44, 0.45, 0.4], [0.72, 0.56, 0.5], [1.0, 0.55, 0.48], [1.2, 0.4, 0.35], [1.28, 0.2, 0.19]], 26, 2.3)
	f.fade = null
	for y: float in [0.5, 1.13]:
		f.c("#c9924a").loft([[y, 0.5 if y < 0.8 else 0.475, 0.445 if y < 0.8 else 0.415], [y + 0.05, 0.525 if y < 0.8 else 0.45, 0.47 if y < 0.8 else 0.395]], 26, 2.3)
		for i in 14: f.c("#ecc27a").ball(Vector3(sin(TAU * i / 14.0) * (0.52 if y < 0.8 else 0.465), y + 0.025, cos(TAU * i / 14.0) * (0.465 if y < 0.8 else 0.41)), 0.02, 6, 4)
	# the great dial
	f.at(Vector3(0, 0.82, 0.49), Vector3(90, 0, 0)).c("#f7ecd0", 0.2).lathe([Vector2(0.31, 0.0), Vector2(0.3, 0.03), Vector2(0, 0.045)], 26).c("#d9a24e").ring(Vector3(0, 0.01, 0), 0.325, 0.04, 28, 7).c("#9a6a30").ring(Vector3(0, 0.045, 0), 0.2, 0.007, 24, 4).pop()
	for i in 12: f.c(DARK).at(Vector3(sin(TAU * i / 12.0) * 0.25, 0.82 + cos(TAU * i / 12.0) * 0.25, 0.535), Vector3(0, 0, -30 * i)).box(Vector3.ZERO, Vector3(0.024 if i % 3 == 0 else 0.013, 0.07 if i % 3 == 0 else 0.04, 0.012)).pop()
	f.on(P.SPIN_Z, Vector3(0, 0.82, 0.55)).c("#3a2c28").at(Vector3(0, 0.82, 0.555)).plate([Vector2(0, 0.26), Vector2(-0.028, 0.18), Vector2(-0.012, -0.05), Vector2(0.012, -0.05), Vector2(0.028, 0.18)], 0.015).pop().c("#c9924a").ball(Vector3(0, 0.82, 0.565), Vector3(0.035, 0.035, 0.015), 9, 5)
	f.on(P.BODY).c("#ff8a34", 0.9)
	for i in 5: f.box(Vector3(-0.12 + 0.06 * i, 0.41, 0.36 - 0.012 * absf(i - 2)), Vector3(0.03, 0.09, 0.03))
	for s: int in [-1, 1]:	# shoulder gears, meshing with a smaller pair
		var q := Vector3(0.5 * s, 1.36, -0.16)
		f.on(P.SPIN_Z, q).at(q).c("#c9924a").plate(Figure.gear(0.31, 12), 0.09).c("#8a5f30").at(Vector3(0, 0, 0.05), Vector3(90, 0, 0)).ring(Vector3.ZERO, 0.17, 0.022, 20, 5).pop()
		for i in 5: f.c("#8a5f30").at(Vector3.ZERO, Vector3(0, 0, 72 * i)).box(Vector3(0, 0.1, 0.05), Vector3(0.035, 0.16, 0.03)).pop()
		f.c("#ecc27a").ball(Vector3(0, 0, 0.05), Vector3(0.055, 0.055, 0.03), 11, 5).pop()
		var m := Vector3(s, 1, 1)
		_arm(f, s, Vector3(0.6, 1.06, 0), Vector3(0.86, 0.54, 0.22), [0.095, 0.08, 0.075, 0.08], "#6a5a50")
		f.c("#8a7464").ball(Vector3(0.6, 1.08, 0) * m, Vector3(0.18, 0.17, 0.18), 14, 8).c("#c9924a").ring(Vector3(0.6, 1.0, 0) * m, 0.145, 0.018, 18, 5).ball(Vector3(0.78, 0.8, 0.06) * m, 0.105, 12, 7)
		f.c("#ecc27a").rod(Vector3(0.68, 0.94, 0.1) * m, Vector3(0.84, 0.66, 0.24) * m, 0.022, 0.022, 7)
		f.c("#4a3d38").loft([[0.34, 0.15, 0.15, 0.88 * s, 0.24], [0.4, 0.2, 0.2, 0.88 * s, 0.24], [0.56, 0.18, 0.18, 0.87 * s, 0.23], [0.62, 0.1, 0.1, 0.86 * s, 0.22]], 16, 2.6).c("#c9924a").loft([[0.44, 0.205, 0.205, 0.88 * s, 0.24], [0.49, 0.203, 0.203, 0.88 * s, 0.24]], 16, 2.6)
		for i in 3: f.c("#8a7464").sweep([Vector3((0.79 + 0.09 * i) * s, 0.36, 0.36), Vector3((0.79 + 0.09 * i) * s, 0.24, 0.42), Vector3((0.81 + 0.07 * i) * s, 0.16, 0.34)], [0.045, 0.04, 0.02], 8, 1.0, 2)
	f.on(P.HEAD, Vector3(0, 1.26, 0)).c("#8f7a6a").loft([[1.24, 0.17, 0.16], [1.3, 0.245, 0.225], [1.48, 0.255, 0.235], [1.58, 0.2, 0.185], [1.63, 0.08, 0.08], [1.64, 0.0001, 0.0001]], 20, 2.4).c("#c9924a").loft([[1.52, 0.26, 0.24], [1.56, 0.245, 0.225]], 20, 2.4).loft([[1.26, 0.22, 0.2], [1.3, 0.255, 0.235]], 20, 2.4)
	for s: int in [-1, 1]:
		f.at(Vector3(0.1 * s, 1.45, 0.225), Vector3(90, 0, 0)).c("#c9924a").ring(Vector3.ZERO, 0.067, 0.018, 16, 6).c("#ff8a2c", 1.0).lathe([Vector2(0.06, 0.0), Vector2(0.03, 0.025), Vector2(0, 0.03)], 13).pop()
		f.c("#5a4a42").sweep([Vector3(0.02 * s, 1.52, 0.25), Vector3(0.11 * s, 1.55, 0.25), Vector3(0.21 * s, 1.545, 0.18)], [0.02, 0.026, 0.015], 6, 1.0, 2)
		f.c("#c9924a").at(Vector3(0.26 * s, 1.44, 0), Vector3(0, 90, 0)).plate(Figure.gear(0.085, 8), 0.05).pop()
	f.c("#2f2624").box(Vector3(0, 1.345, 0.215), Vector3(0.2, 0.055, 0.03))
	for i in 5: f.c("#ecc27a").box(Vector3(-0.08 + 0.04 * i, 1.345, 0.232), Vector3(0.022, 0.05, 0.02))
	for q: Array in [[0.13, 1.9, 0.055], [-0.1, 1.8, 0.045]]: f.c("#4a3d38").lathe([Vector2(q[2], 1.55), Vector2(q[2], q[1] - 0.06), Vector2(q[2] * 1.4, q[1] - 0.03), Vector2(q[2] * 1.4, q[1]), Vector2(q[2] * 0.8, q[1]), Vector2(q[2] * 0.8, q[1] - 0.05), Vector2(0, q[1] - 0.05)], 12, true, Vector3(q[0], 0, -0.08))
	f.on(P.FLOAT, Vector3(1, 0, 0))
	for q: Array in [[0.15, 2.05, 0.1], [0.23, 2.21, 0.075], [0.13, 2.33, 0.05], [-0.1, 1.94, 0.07], [-0.16, 2.06, 0.05]]: f.c("#bdb2a8").rock(Vector3(q[0], q[1], -0.09), Vector3(q[2], q[2] * 0.85, q[2]), 0.09, 9)


static func _archivist(f: Forge) -> void:
	f.on(P.SWAY, Vector3(0, 0.9, 0)).c("#54868d")
	f.fade = Color("#28474f")
	f.loft([[0.1, 0.4, 0.37], [0.2, 0.44, 0.41], [0.5, 0.38, 0.35], [0.86, 0.31, 0.27]], 24, 2.0, 0.0, 0.0, 11, 0.08)
	f.fade = null
	for i in 9:	# tentacles beneath the robe
		var a := TAU * i / 9.0
		f.c(["#7fae9f", "#6a9a8c"][i % 2]).sweep([Vector3(sin(a) * 0.28, 0.22, cos(a) * 0.26), Vector3(sin(a) * 0.5, 0.07, cos(a) * 0.46), Vector3(sin(a + 0.3) * 0.66, 0.05, cos(a + 0.3) * 0.62), Vector3(sin(a + 0.55) * 0.68, 0.15, cos(a + 0.55) * 0.64)], [0.07, 0.055, 0.035, 0.008], 8, 1.0, 4)
	f.on(P.BODY).c("#5f939a").loft([[0.78, 0.3, 0.26], [0.95, 0.35, 0.27], [1.08, 0.28, 0.22], [1.16, 0.12, 0.11]], 20)
	f.c("#ecdfbc").sweep([Vector3(-0.28, 1.07, 0.08), Vector3(-0.15, 0.9, 0.27), Vector3(-0.12, 0.5, 0.36), Vector3(-0.14, 0.3, 0.41)], [0.055, 0.055], 6, 0.3, 4).sweep([Vector3(0.28, 1.07, 0.08), Vector3(0.15, 0.9, 0.27), Vector3(0.12, 0.5, 0.36), Vector3(0.14, 0.3, 0.41)], [0.055, 0.055], 6, 0.3, 4)
	for s: int in [-1, 1]: f.at(Vector3(0.135 * s, 0.4, 0.405), Vector3(-10, 0, 0)).c("#54868d").plate(Figure.star(0.045, 0.02, 6), 0.012).pop()
	f.c(GOLD).sweep([Vector3(-0.2, 1.04, 0.19), Vector3(0, 0.84, 0.31), Vector3(0.2, 1.04, 0.19)], [0.01, 0.01], 5, 1.0, 4).at(Vector3(0, 0.82, 0.32), Vector3(90, 0, 0)).ring(Vector3.ZERO, 0.045, 0.013, 14, 5).c("#8ff0dc", 0.7).lathe([Vector2(0.036, 0), Vector2(0, 0.018)], 10).pop()
	f.on(P.HEAD, Vector3(0, 1.14, 0)).c("#a9c9c0").loft([[1.13, 0.11, 0.11, 0, 0.03], [1.2, 0.22, 0.21, 0, 0.03], [1.34, 0.265, 0.25, 0, 0.01], [1.5, 0.265, 0.255, 0, -0.03], [1.62, 0.17, 0.17, 0, -0.05], [1.65, 0.0001, 0.0001, 0, -0.05]], 22)
	for i in 6: f.c("#8fb5aa").ball(Vector3(0.2 * sin(i * 1.3 + 2), 1.5 + 0.05 * cos(i * 2.0), -0.2 * absf(cos(i * 1.3))), Vector3(0.035, 0.028, 0.035), 7, 4)
	CastEnemies.eyes(f, Vector3(0, 1.375, 0.232), 0.105, 0.066, "#2f7a78", "#a9c9c0", 0.0, 14)
	for s: int in [-1, 1]:
		f.at(Vector3(0.105 * s, 1.375, 0.272), Vector3(90, 0, 0)).c(GOLD).ring(Vector3.ZERO, 0.09, 0.012, 20, 5).pop().c(GOLD).sweep([Vector3(0.19 * s, 1.385, 0.26), Vector3(0.262 * s, 1.4, 0.05)], [0.007, 0.007], 4)
		f.c("#8fb5aa").at(Vector3(0.25 * s, 1.36, -0.02), Vector3(0, 0, -74 * s)).leaf(0.24, 0.17, 0.2, 5).pop()
	f.c(GOLD).sweep([Vector3(-0.02, 1.385, 0.28), Vector3(0.02, 1.385, 0.28)], [0.008, 0.008], 4)
	f.on(P.SWAY, Vector3(0, 1.28, 0.1))
	for i in 9:	# a beard of tentacles
		var x := 0.045 * (i - 4)
		f.c(["#7fae9f", "#93bfb0"][i % 2]).sweep([Vector3(x * 0.8, 1.27, 0.21), Vector3(x * 1.3, 1.12, 0.31), Vector3(x * 1.5, 0.96, 0.33), Vector3(x * 1.9 + 0.03 * sin(i * 2.0), 0.86 + 0.012 * absf(i - 4), 0.37)], [0.04, 0.036, 0.026, 0.005], 7, 1.0, 4)
	f.on(P.HEAD, Vector3(0, 1.14, 0)).c("#3f6066").loft([[1.52, 0.275, 0.265, 0, -0.03], [1.6, 0.26, 0.25, 0, -0.03]], 20).at(Vector3(0, 1.63, -0.03), Vector3(0, 45, 0)).box(Vector3.ZERO, Vector3(0.58, 0.035, 0.58)).c(GOLD).ball(Vector3(0, 0.03, 0), Vector3(0.03, 0.02, 0.03), 8, 5).pop()
	f.on(P.SWAY, Vector3(0, 1.65, -0.03)).c(GOLD).sweep([Vector3(0, 1.655, -0.03), Vector3(0.2, 1.655, 0.12), Vector3(0.3, 1.6, 0.18), Vector3(0.31, 1.44, 0.18)], [0.009, 0.009], 5, 1.0, 3).sweep([Vector3(0.31, 1.45, 0.18), Vector3(0.31, 1.3, 0.18)], [0.02, 0.034], 8)
	for s: int in [-1, 1]:
		var m := Vector3(s, 1, 1)
		_arm(f, s, Vector3(0.32, 1.0, 0), Vector3(0.6, 0.76, 0.26), [0.09, 0.085, 0.1, 0.125], "#5f939a")
		f.c("#ecdfbc").sweep([Vector3(0.57, 0.785, 0.23) * m, Vector3(0.605, 0.755, 0.265) * m], [0.124, 0.137], 13).c("#1f353c").ball(Vector3(0.6, 0.76, 0.26) * m, 0.108, 10, 6)
		_hand(f, Vector3(0.65, 0.735, 0.31) * m, s, 0.06, "#a9c9c0")
	f.on(P.SPIN_Y, Vector3(0, 0.95, 0))
	for i in 6:	# a ring of drifting books, some open
		var a := TAU * i / 6.0
		f.at(Vector3(sin(a) * 0.98, 0.98 + 0.16 * (i % 2), cos(a) * 0.98), Vector3(20, rad_to_deg(a), 14 * (i % 3 - 1)))
		var k: String = ["#a34f4a", "#5a6f9a", "#7a8a4a", "#c08a4a", "#7a5a8a", "#4a8a86"][i]
		if i % 2 == 0:
			f.c("#fbf3df").box(Vector3(0.012, 0, 0), Vector3(0.23, 0.3, 0.06)).c(k).box(Vector3(0, 0, 0.038), Vector3(0.25, 0.33, 0.016)).box(Vector3(0, 0, -0.038), Vector3(0.25, 0.33, 0.016)).box(Vector3(-0.125, 0, 0), Vector3(0.016, 0.33, 0.09)).c(GOLD).at(Vector3(0, 0.02, 0.05)).plate(Figure.star(0.06, 0.026, 4), 0.012).pop()
		else:
			for s: int in [-1, 1]: f.at(Vector3.ZERO, Vector3(0, -26 * s, 0)).c(k).box(Vector3(0.12 * s, 0, -0.012), Vector3(0.24, 0.32, 0.016)).c("#fbf3df", 0.1).box(Vector3(0.112 * s, 0, 0.008), Vector3(0.215, 0.285, 0.026)).c("#8a9a9a").box(Vector3(0.11 * s, 0.07, 0.023), Vector3(0.14, 0.012, 0.004)).box(Vector3(0.11 * s, 0.02, 0.023), Vector3(0.14, 0.012, 0.004)).box(Vector3(0.11 * s, -0.03, 0.023), Vector3(0.14, 0.012, 0.004)).pop()
		f.pop()


static func _stag(f: Forge) -> void:
	CastEnemies.quadlegs(f, 0.15, 0.33, 0.74, 0.062, "#8f9fd0", "#4a4f7a", true)
	f.c("#aab6e0").sweep([Vector3(0, 0.92, -0.54), Vector3(0, 0.95, -0.32), Vector3(0, 0.9, 0.02), Vector3(0, 0.96, 0.32), Vector3(0, 1.16, 0.5), Vector3(0, 1.42, 0.62)], [0.16, 0.27, 0.25, 0.27, 0.17, 0.115], 20, 1.0, 5)
	f.c("#e9eefc").ball(Vector3(0, 0.78, -0.02), Vector3(0.18, 0.15, 0.42), 14, 8)
	for r in 3:	# chest ruff
		for i in 5: f.c(["#f4f7ff", "#d6def6"][(i + r) % 2]).at(Vector3(0.062 * (i - 2), 1.17 - 0.12 * r, 0.6 - 0.045 * r - 0.02 * absf(i - 2)), Vector3(164, 0, 9 * (i - 2))).leaf(0.25, 0.12, 0.15, 4).pop()
	f.on(P.HEAD, Vector3(0, 1.38, 0.6)).c("#aab6e0").sweep([Vector3(0, 1.45, 0.58), Vector3(0, 1.5, 0.7), Vector3(0, 1.45, 0.88), Vector3(0, 1.41, 1.02)], [0.13, 0.155, 0.1, 0.065], 15, 1.0, 4)
	f.c("#e9eefc").sweep([Vector3(0, 1.4, 0.8), Vector3(0, 1.375, 1.0)], [0.07, 0.055], 10).c("#3f3a5a").ball(Vector3(0, 1.425, 1.075), Vector3(0.042, 0.03, 0.025), 9, 6)
	CastEnemies.mouth(f, Vector3(0, 1.36, 1.05), 0.035, 0.01, 0.007)
	CastEnemies.eyes(f, Vector3(0, 1.525, 0.79), 0.115, 0.045, "#6a78d8", "#aab6e0", 0.0, 46)
	f.c("#fff6d8", 1.0).at(Vector3(0, 1.6, 0.81), Vector3(-52, 0, 0)).plate(Figure.star(0.07, 0.025, 4), 0.02).pop()
	for s: int in [-1, 1]:
		f.c("#aab6e0").at(Vector3(0.11 * s, 1.57, 0.6), Vector3(-10, 0, -76 * s)).leaf(0.27, 0.14, 0.35, 5).pop().c("#f0c8d8").at(Vector3(0.115 * s, 1.57, 0.615), Vector3(-10, 0, -76 * s)).leaf(0.2, 0.08, 0.35, 4).pop()
		f.c("#ffe9a8", 0.5)
		f.sweep([Vector3(0.06 * s, 1.62, 0.63), Vector3(0.22 * s, 1.82, 0.52), Vector3(0.46 * s, 2.02, 0.48), Vector3(0.5 * s, 2.36, 0.56)], [0.04, 0.034, 0.027, 0.006], 9, 1.0, 5)
		for q: Array in [[0.13, 1.72, 0.57, 0.12, 1.9, 0.8], [0.24, 1.84, 0.515, 0.28, 2.1, 0.62], [0.38, 1.94, 0.49, 0.66, 2.0, 0.6], [0.47, 2.06, 0.485, 0.74, 2.22, 0.56], [0.5, 2.2, 0.51, 0.38, 2.42, 0.62]]:
			var a := Vector3(q[0] * s, q[1], q[2])
			var b := Vector3(q[3] * s, q[4], q[5])
			f.c("#ffe9a8", 0.5).sweep([a, a.lerp(b, 0.5) + Vector3(0.02 * s, -0.03, 0.02), b], [0.026, 0.02, 0.005], 7, 1.0, 3).c("#fff6d8", 1.0).at(b + Vector3(0, 0.03, 0)).plate(Figure.star(0.06, 0.02, 4), 0.03).pop()
		f.c("#fff6d8", 1.0).at(Vector3(0.5 * s, 2.4, 0.56)).plate(Figure.star(0.075, 0.025, 4), 0.03).pop()
	f.on(P.SWAY, Vector3(0, 1.3, 0.45))
	for i in 12:	# mane of night sky
		var u := i / 11.0
		f.c(["#5f6ab8", "#7a88d4", "#4a5298"][i % 3])
		f.fade = Color("#c8b8f4")
		var b := Vector3(0.03 * sin(i * 2.0), lerpf(1.62, 1.08, u), lerpf(0.54, 0.06, u) - 0.05)
		f.sweep([b, b + Vector3(0.07 * sin(i * 1.7), 0.02, -0.17), b + Vector3(0.12 * sin(i * 1.7), -0.12, -0.3), b + Vector3(0.09 * sin(i * 1.7), -0.17, -0.44)], [0.055, 0.062, 0.045, 0.003], 7, 0.7, 3)
		f.fade = null
	f.on(P.BODY).c("#fff6d8", 0.9)
	var stars: Array = []
	for i in 12:
		var q := Vector3(0.262 * (i % 2 * 2 - 1), 0.96 + 0.085 * sin(i * 1.7), 0.3 - 0.075 * i)
		stars.append(q)
		f.at(q, Vector3(0, 90, 0)).plate(Figure.star(0.042 + 0.018 * (i % 3), 0.017, 4), 0.02).pop()
	f.on(P.TAIL, Vector3(0, 1.0, -0.56))
	for i in 7:
		f.c(["#7a88d4", "#f4f7ff"][i % 2])
		f.fade = Color("#ffe9a8")
		f.sweep([Vector3(0, 1.0, -0.58), Vector3(0.03 * (i - 3), 1.06, -0.74), Vector3(0.055 * (i - 3), 0.92, -0.9), Vector3(0.05 * (i - 3), 0.68 + 0.02 * absf(i - 3), -0.92)], [0.05, 0.05, 0.04, 0.003], 7, 0.8, 3)
		f.fade = null


static func _shepherd(f: Forge) -> void:
	f.c("#5a4d78")
	f.fade = Color("#2a2240")
	f.loft([[0.03, 0.52, 0.48], [0.3, 0.43, 0.4], [0.7, 0.33, 0.29], [1.0, 0.31, 0.24], [1.1, 0.2, 0.17]], 26, 2.0, 0.0, 0.0, 11, 0.08)
	f.fade = null
	f.c("#a889e0", 0.3).loft([[0.0, 0.53, 0.49], [0.03, 0.545, 0.505], [0.08, 0.51, 0.47]], 26, 2.0, 0.0, 0.0, 11, 0.08)
	for i in 7: f.c("#c9a8ff", 0.8).at(Vector3(sin(i * 0.5 - 1.5) * 0.44, 0.3 + 0.05 * (i % 2), cos(i * 0.5 - 1.5) * 0.43), Vector3(-18, rad_to_deg(i * 0.5 - 1.5), 0)).plate(Figure.star(0.045, 0.015, 4), 0.012).pop()
	f.c("#8a6a48").sweep([Vector3(-0.33, 0.72, 0.1), Vector3(0, 0.66, 0.34), Vector3(0.33, 0.72, 0.1)], [0.022, 0.022], 6, 1.0, 4)
	f.on(P.TAIL, Vector3(0.12, 0.66, 0.32)).c("#d9c9a8").sweep([Vector3(0.12, 0.66, 0.33), Vector3(0.14, 0.5, 0.37), Vector3(0.12, 0.34, 0.41)], [0.018, 0.018], 6, 1.0, 2).ball(Vector3(0.12, 0.33, 0.41), 0.035, 8, 5)
	f.on(P.BODY)
	for r in 3:	# fleece collar of tight curls
		for i in 13 - 2 * r:
			var a := TAU * i / (13.0 - 2 * r) + 0.2 * r
			f.c(["#f0e8f4", "#ddd0e8"][(i + r) % 2]).rock(Vector3(sin(a) * (0.38 - 0.075 * r), 1.0 + 0.08 * r, cos(a) * (0.32 - 0.065 * r)), Vector3(0.105, 0.09, 0.1), 0.08, 8)
	f.on(P.HEAD, Vector3(0, 1.16, 0)).c("#443a60").loft([[1.14, 0.25, 0.23, 0, -0.03], [1.26, 0.315, 0.3, 0, -0.03], [1.45, 0.315, 0.31, 0, -0.04], [1.6, 0.22, 0.24, 0, -0.07], [1.7, 0.08, 0.1, 0, -0.14], [1.72, 0.0001, 0.0001, 0, -0.16]], 22, 2.0, 0.0, 86.0, 9, 0.02, true)
	f.c("#a889e0", 0.2).sweep([Vector3(-0.17, 1.15, 0.16), Vector3(-0.235, 1.33, 0.2), Vector3(-0.17, 1.53, 0.17), Vector3(0, 1.61, 0.15), Vector3(0.17, 1.53, 0.17), Vector3(0.235, 1.33, 0.2), Vector3(0.17, 1.15, 0.16)], [0.024, 0.026], 7, 1.0, 4)
	f.c("#141020").ball(Vector3(0, 1.36, 0.03), Vector3(0.235, 0.25, 0.17), 16, 10)
	CastEnemies.glow_eyes(f, Vector3(0, 1.37, 0.185), 0.085, 0.044, "#dcbcff", 12)
	for i in 5: f.c("#a889e0", 0.7).ball(Vector3(0.05 * (i - 2), 1.255 - 0.006 * absf(i - 2), 0.175), 0.008, 5, 3)
	for s: int in [-1, 1]:	# ridged ram horns
		var h: Array = []
		for i in 9:
			var a := deg_to_rad(110 - 44 * i)
			h.append(Vector3((0.27 + 0.025 * i + 0.02 * absf(i - 4)) * s, 1.42 + sin(a) * (0.17 - 0.011 * i), -0.04 + cos(a) * (0.17 - 0.011 * i)))
		f.c("#d9caa8")
		f.fade = Color("#8f7f66")
		f.sweep(h, [0.085, 0.08, 0.075, 0.07, 0.06, 0.05, 0.04, 0.03, 0.008], 11, 1.0, 3)
		f.fade = null
		for i in 6: f.c("#a8977a").at(h[i], Vector3(110 - 44 * i, 0, 0)).ring(Vector3.ZERO, 0.082 - 0.008 * i, 0.008, 12, 4).pop()
		var m := Vector3(s, 1, 1)
		_arm(f, s, Vector3(0.32, 0.97, 0), Vector3(0.62, 0.72, 0.24), [0.1, 0.09, 0.105, 0.13], "#5a4d78")
		f.c("#a889e0", 0.3).sweep([Vector3(0.59, 0.745, 0.21) * m, Vector3(0.625, 0.715, 0.245) * m], [0.13, 0.142], 13).c("#141020").ball(Vector3(0.62, 0.72, 0.24) * m, 0.112, 10, 6)
		_hand(f, Vector3(0.67, 0.695, 0.29) * m, s, 0.062, "#8f7fb0", s > 0)
	f.c("#8a6a48").sweep([Vector3(0.69, 0.02, 0.35), Vector3(0.67, 0.5, 0.35), Vector3(0.7, 1.0, 0.35), Vector3(0.68, 1.62, 0.35), Vector3(0.74, 1.86, 0.35), Vector3(0.92, 1.93, 0.35), Vector3(1.05, 1.78, 0.35), Vector3(0.96, 1.62, 0.35)], [0.034, 0.03, 0.032, 0.032, 0.03, 0.028, 0.024, 0.012], 9, 1.0, 4)
	for i in 3: f.c(GOLD).ring(Vector3(0.685, 0.9 + 0.28 * i, 0.35), 0.036, 0.013, 12, 5)
	f.c("#c49aff", 0.8).ball(Vector3(0.87, 1.73, 0.35), 0.095, 14, 9).c("#f0e0ff", 1.0).ball(Vector3(0.85, 1.76, 0.43), 0.022, 6, 4)
	for i in 3:	# lost stars that follow like lambs
		f.on(P.FLOAT, Vector3(0.6 + 0.2 * i, 0, 0))
		var q := Vector3(-0.78 + 0.1 * i, 0.42 + 0.4 * i, -0.1 - 0.22 * i)
		for j in 7: f.c("#cdb4f4", 0.45).rock(q + Vector3(0.09 * sin(j * 0.9), 0.045 * cos(j * 2.0), 0.1 * cos(j * 0.9)), Vector3(0.075, 0.07, 0.075), 0.08, 7)
		f.c("#4a3f66").ball(q + Vector3(0, 0.01, 0.17), Vector3(0.055, 0.06, 0.05), 9, 6)
		CastEnemies.glow_eyes(f, q + Vector3(0, 0.02, 0.215), 0.022, 0.01, "#fff0ff")
		for s: int in [-1, 1]: f.c("#4a3f66").at(q + Vector3(0.045 * s, 0.04, 0.15), Vector3(0, 0, -100 * s)).leaf(0.08, 0.04, 0.1, 2).pop()


static func _eternal(f: Forge) -> void:
	f.on(P.BODY).c("#f4ecda")
	f.fade = Color("#c9bfe4")
	f.loft([[0.03, 0.54, 0.5], [0.3, 0.42, 0.39], [0.66, 0.29, 0.25], [0.9, 0.225, 0.19]], 28, 2.0, 0.0, 0.0, 12, 0.08)
	f.fade = null
	f.c(GOLD, 0.2).loft([[0.0, 0.55, 0.51], [0.035, 0.565, 0.525], [0.1, 0.525, 0.485]], 28, 2.0, 0.0, 0.0, 12, 0.08)
	f.c("#7a6fb0").sweep([Vector3(0, 0.88, 0.19), Vector3(0, 0.5, 0.34), Vector3(0, 0.16, 0.475)], [0.07, 0.085, 0.1], 7, 0.22, 4)
	for i in 4: f.c("#fff0b8", 0.8).at(Vector3(0, 0.74 - 0.17 * i, 0.27 + 0.066 * i), Vector3(-20, 0, 0)).plate(Figure.star(0.05 + 0.006 * i, 0.02, 4), 0.014).pop()
	f.c("#fbf5e8").loft([[0.86, 0.225, 0.19], [0.96, 0.25, 0.2], [1.12, 0.36, 0.24], [1.22, 0.3, 0.2], [1.3, 0.1, 0.095]], 20, 2.2)
	f.c(GOLD, 0.2).loft([[0.86, 0.236, 0.2], [0.92, 0.24, 0.202]], 20).sweep([Vector3(-0.3, 1.2, 0.12), Vector3(-0.17, 1.07, 0.235), Vector3(0, 0.98, 0.255), Vector3(0.17, 1.07, 0.235), Vector3(0.3, 1.2, 0.12)], [0.014, 0.022, 0.026, 0.022, 0.014], 7, 1.0, 4)
	f.c("#ffe9b0", 1.0).ball(Vector3(0, 1.12, 0.235), Vector3(0.075, 0.09, 0.05), 13, 8).c(GOLD, 0.2)
	for i in 8: f.at(Vector3(0, 1.12, 0.23), Vector3(0, 0, 45 * i)).lathe([Vector2(0.016, 0.1), Vector2(0, 0.17 if i % 2 == 0 else 0.14)], 5).pop()
	f.on(P.SWAY, Vector3(0, 1.24, -0.2))
	for i in 9:	# cape of long feathers, dusk to dawn
		f.c(["#7a6fb0", "#968cc8", "#6a5fa0"][i % 3])
		f.fade = Color("#ffd9a0")
		f.at(Vector3(0.075 * (i - 4), 1.24, -0.2 - 0.02 * (4 - absf(i - 4)) * 0.5), Vector3(-166, 0, 7 * (i - 4))).leaf(1.2 - 0.03 * absf(i - 4), 0.24, 0.12, 6).pop()
		f.fade = null
	for s: int in [-1, 1]:
		var m := Vector3(s, 1, 1)
		_arm(f, s, Vector3(0.36, 1.17, 0), Vector3(0.8, 0.88, 0.28), [0.095, 0.085, 0.1, 0.13], "#f4ecda")
		f.c(GOLD, 0.2).sweep([Vector3(0.765, 0.9, 0.255) * m, Vector3(0.805, 0.875, 0.285) * m], [0.13, 0.143], 14).c("#7a6fb0").ball(Vector3(0.8, 0.88, 0.28) * m, 0.112, 11, 6)
		for i in 5: f.c([GOLD, "#fff0c4"][i % 2], 0.25).at(Vector3(0.38 + 0.025 * i, 1.22, -0.02) * m, Vector3(-22 - 6 * i, 0, (-24 - 15 * i) * s)).leaf(0.42 - 0.045 * i, 0.12, 0.12, 4).pop()
		_hand(f, Vector3(0.86, 0.855, 0.33) * m, s, 0.062, "#f0d9a0")
		var o := Vector3(0.88, 1.07, 0.4) * m
		f.c(["#fff4d0", "#b9a8ff"][0 if s > 0 else 1], 1.0).ball(o, 0.085, 14, 9).c(GOLD, 0.4).at(o, Vector3(24 * s, 0, 30)).ring(Vector3.ZERO, 0.135, 0.009, 22, 4).pop()
	f.on(P.HEAD, Vector3(0, 1.32, 0)).c("#fbf5e8").sweep([Vector3(0, 1.26, 0), Vector3(0, 1.4, 0.01)], [0.065, 0.06], 11).loft([[1.33, 0.06, 0.07, 0, 0.05], [1.39, 0.15, 0.15, 0, 0.035], [1.52, 0.21, 0.2, 0, 0.012], [1.68, 0.205, 0.205], [1.78, 0.11, 0.11], [1.8, 0.0001, 0.0001]], 22)
	f.c(GOLD, 0.2).sweep([Vector3(-0.215, 1.6, 0.03), Vector3(-0.12, 1.63, 0.19), Vector3(0, 1.6, 0.225), Vector3(0.12, 1.63, 0.19), Vector3(0.215, 1.6, 0.03)], [0.012, 0.018, 0.022, 0.018, 0.012], 6, 1.0, 4).sweep([Vector3(0, 1.6, 0.225), Vector3(0, 1.5, 0.235), Vector3(0, 1.44, 0.215)], [0.018, 0.016, 0.004], 6, 1.0, 2)
	for s: int in [-1, 1]:
		f.c("#e8a020", 1.0).at(Vector3(0.088 * s, 1.53, 0.195), Vector3(0, 18 * s, 10 * s)).ball(Vector3.ZERO, Vector3(0.05, 0.022, 0.018), 10, 6).pop()
		f.c("#d9a83c").sweep([Vector3(0.09 * s, 1.49, 0.2), Vector3(0.1 * s, 1.42, 0.175)], [0.007, 0.002], 4)
	f.c("#d9b48a").sweep([Vector3(-0.035, 1.42, 0.185), Vector3(0, 1.415, 0.198), Vector3(0.035, 1.42, 0.185)], [0.004, 0.01, 0.004], 5, 1.0, 2)
	for i in 11:	# hair of light swept back
		var a := deg_to_rad(-100 + 20 * i)
		f.c(["#ffe9b0", "#fff6dc"][i % 2], 0.4).sweep([Vector3(sin(a) * 0.17, 1.64 + cos(a) * 0.12, 0.02), Vector3(sin(a) * 0.24, 1.62 + cos(a) * 0.14, -0.18), Vector3(sin(a) * 0.3, 1.46 + cos(a) * 0.1, -0.36), Vector3(sin(a) * 0.28, 1.2, -0.42)], [0.05, 0.065, 0.05, 0.004], 7, 0.8, 4)
	for i in 9:
		var u := absf(i - 4)
		f.c(GOLD, 0.3).at(Vector3(0, 1.62, 0.02), Vector3(0, 0, -23 * (i - 4))).lathe([Vector2(0.03, 0.17), Vector2(0.024, 0.24), Vector2(0, 0.56 - 0.045 * u if i % 2 == 0 else 0.4 - 0.03 * u)], 6).pop()
	for q in 2:
		f.on(P.SPIN_Z, Vector3(0, 1.5, -0.42))
		f.at(Vector3(0, 1.5, -0.42), Vector3(90, 0, 0)).c("#f6dfa3", 0.6).ring(Vector3.ZERO, 0.7 + 0.22 * q, 0.02, 40, 5)
		var n := 8 + 4 * q
		for i in n:
			var a := TAU * i / n
			f.at(Vector3(sin(a) * (0.7 + 0.22 * q), 0, cos(a) * (0.7 + 0.22 * q)), Vector3(0, rad_to_deg(a), 0)).at(Vector3.ZERO, Vector3(-90, 0, 0)).c(["#fff2c8", "#c9b8ff"][i % 2], 0.7).plate(Figure.star(0.085 if i % 2 == 0 else 0.05, 0.026, 4) if q == 0 else [Vector2(0, 0.12), Vector2(-0.035, 0), Vector2(0, -0.06), Vector2(0.035, 0)], 0.03).pop().pop()
		f.pop()
