class_name CastFar
extends RefCounted
## Enemies and bosses of the long road (ENM-021 to 034, BOS-013 to 018). Same scale and anatomy as the first ones.

const P := Forge.P
const DARK := "#2b2226"
const GOLD := "#e2b14a"


static func build(f: Forge, id: String) -> void:
	match id:
		"ENM-021": _piper(f)
		"ENM-022": _husk(f)
		"ENM-023": _kettle(f)
		"ENM-024": _snail(f)
		"ENM-025": _magpie(f)
		"ENM-026": _frostbell(f)
		"ENM-027": _idol(f)
		"ENM-028": _moth(f)
		"ENM-029": _gardener(f)
		"ENM-030": _rustmite(f)
		"ENM-031": _hourglass(f)
		"ENM-032": _moonhowl(f)
		"ENM-033": _tortoise(f)
		"ENM-034": _choir(f)
		"BOS-013": _tidewarden(f)
		"BOS-014": _orchard(f)
		"BOS-015": _regent(f)
		"BOS-016": _locomotive(f)
		"BOS-017": _paper(f)
		"BOS-018": _leviathan(f)


## A disc that faces the viewer: a lathe turned towards +Z.
static func _face_on(f: Forge, p: Vector3, tilt: float = 0.0, yaw: float = 0.0) -> Forge:
	return f.at(p, Vector3(90 + tilt, yaw, 0))


# --- ordinary enemies -------------------------------------------------------------------------------------------------

## A heron-like piper in a short cape, blowing a set of reeds.
static func _piper(f: Forge) -> void:
	for s: int in [-1, 1]:
		f.on(P.LEG_L if s < 0 else P.LEG_R, Vector3(0.11 * s, 0.46, 0))
		f.c("#c98f4a").sweep([Vector3(0.1 * s, 0.48, 0), Vector3(0.12 * s, 0.26, -0.04), Vector3(0.12 * s, 0.03, 0.02)], [0.036, 0.028, 0.026], 7, 1.0, 2)
		for i in 3: f.sweep([Vector3(0.12 * s, 0.03, 0.02), Vector3((0.12 + 0.08 * (i - 1)) * s, 0.015, 0.19)], [0.026, 0.008], 6)
	f.on(P.BODY).c("#7f9f96")
	f.fade = Color("#5c7a74")
	f.loft([[0.4, 0.1, 0.12], [0.5, 0.23, 0.25], [0.68, 0.27, 0.27], [0.86, 0.17, 0.17, 0, 0.03], [0.94, 0.09, 0.09, 0, 0.05]], 16)
	f.fade = null
	f.c("#b5533f")
	f.fade = Color("#8d3b32")
	f.loft([[0.52, 0.33, 0.33, 0, -0.04], [0.7, 0.29, 0.29, 0, -0.02], [0.88, 0.17, 0.17, 0, 0.02], [0.95, 0.1, 0.1, 0, 0.04]], 20, 2.0, 0.0, 0.0, 9, 0.06)
	f.fade = null
	f.c("#e9c46c").ring(Vector3(0, 0.93, 0.04), 0.105, 0.022, 14, 5).ball(Vector3(0, 0.89, 0.16), 0.035, 8, 5)
	for i in 5: f.c(["#6f928a", "#8fb0a6"][i % 2]).at(Vector3((i - 2) * 0.05, 0.5, -0.24), Vector3(-125, 0, (i - 2) * 9)).leaf(0.36, 0.1, 0.1, 4).pop()
	f.on(P.HEAD, Vector3(0, 0.94, 0.05)).c("#7f9f96").sweep([Vector3(0, 0.92, 0.04), Vector3(0, 1.04, 0.09), Vector3(0, 1.14, 0.08)], [0.075, 0.07, 0.09], 10, 1.0, 3)
	f.c("#93b3a9").ball(Vector3(0, 1.2, 0.1), Vector3(0.145, 0.135, 0.15), 14, 9)
	f.c("#d9a24e").sweep([Vector3(0, 1.17, 0.22), Vector3(0, 1.135, 0.36), Vector3(0, 1.09, 0.45)], [0.05, 0.032, 0.006], 8, 0.8, 2)
	CastEnemies.eyes(f, Vector3(0, 1.225, 0.195), 0.078, 0.04, "#b8641c", "#93b3a9", 0.3, 24)
	f.on(P.SWAY, Vector3(0, 1.3, 0.04))
	for i in 3: f.c(["#b5533f", "#e9c46c", "#b5533f"][i]).at(Vector3(0, 1.31, 0.05 - 0.03 * i), Vector3(-34 - 20 * i, 0, 0)).leaf(0.32 - 0.04 * i, 0.08, 0.15, 4).pop()
	for s: int in [-1, 1]:		# wings hold the pipes in front of the beak
		f.on(P.SWING if s > 0 else P.ARM_L, Vector3(0.22 * s, 0.8, 0.04)).c("#6f928a").sweep([Vector3(0.22 * s, 0.8, 0.02), Vector3(0.36 * s, 0.76, 0.16), Vector3(0.17 * s, 0.9, 0.38)], [0.07, 0.065, 0.045], 9, 1.0, 3)
		for i in 3: f.c(["#5c7a74", "#8fb0a6", "#5c7a74"][i]).at(Vector3((0.34 - 0.05 * i) * s, 0.74 + 0.03 * i, 0.14 + 0.08 * i), Vector3(200, 0, 18 * s)).leaf(0.24 - 0.03 * i, 0.09, 0.1, 3).pop()
	f.on(P.HEAD, Vector3(0, 0.94, 0.05))
	for i in 6:
		var x := (i - 2.5) * 0.052
		var h := 0.17 + 0.026 * i
		f.c("#d8c07c" if i % 2 == 0 else "#c4a65e").rod(Vector3(x, 1.06, 0.47), Vector3(x, 1.06 - h, 0.5), 0.024, 0.021, 8).c(DARK).ball(Vector3(x, 1.062, 0.47), Vector3(0.017, 0.008, 0.017), 6, 3)
	f.c("#b5533f").box(Vector3(0, 0.99, 0.485), Vector3(0.33, 0.035, 0.06)).box(Vector3(0, 0.93, 0.49), Vector3(0.33, 0.022, 0.056))


## An empty coat with a hat and nobody inside.
static func _husk(f: Forge) -> void:
	f.on(P.FLOAT)
	f.c("#57506a")
	f.fade = Color("#383349")
	f.loft([[0.06, 0.38, 0.33], [0.3, 0.31, 0.27], [0.62, 0.25, 0.2], [0.86, 0.3, 0.2], [0.97, 0.19, 0.15]], 22, 2.0, 0.0, 0.0, 9, 0.08)
	f.fade = null
	for i in 9:		# torn hem
		var a := TAU * i / 9.0
		f.c(["#383349", "#474059"][i % 2]).at(Vector3(sin(a) * 0.36, 0.12, cos(a) * 0.31), Vector3(0, rad_to_deg(a), 0)).at(Vector3.ZERO, Vector3(170, 0, 14 * sin(i * 2.0))).leaf(0.2 + 0.05 * (i % 3), 0.17, 0.1, 3).pop().pop()
	f.c("#1b1722").loft([[0.97, 0.175, 0.14], [0.94, 0.12, 0.1], [0.9, 0.0001, 0.0001]], 16)
	f.c("#756c8c").sweep([Vector3(0.0, 0.95, 0.17), Vector3(0.03, 0.7, 0.215), Vector3(0.0, 0.35, 0.285), Vector3(0.0, 0.1, 0.34)], [0.022, 0.02, 0.02, 0.016], 6, 0.7, 3)
	for i in 4: f.c("#c7a45a").ball(Vector3(0.055, 0.82 - 0.15 * i, 0.222 + 0.028 * i), Vector3(0.026, 0.026, 0.014), 8, 5)
	for s: int in [-1, 1]:		# collar and patches
		f.c("#6a6180").at(Vector3(0.1 * s, 0.95, 0.12), Vector3(20, 28 * s, -28 * s)).plate([Vector2(-0.07, 0.0), Vector2(0.07, 0.0), Vector2(0.09, 0.17), Vector2(-0.04, 0.12)], 0.03).pop()
	f.c("#7d5a52").at(Vector3(-0.17, 0.44, 0.235), Vector3(-9, -30, 8)).plate([Vector2(-0.06, -0.06), Vector2(0.06, -0.05), Vector2(0.055, 0.07), Vector2(-0.055, 0.06)], 0.02).pop()
	f.c("#1b1722").ball(Vector3(0, 1.1, 0.0), Vector3(0.135, 0.15, 0.125), 14, 9)
	for i in 5: f.c("#9ce0c8", 0.7).sweep([Vector3(0.06 * (i - 2), 0.97, 0.09), Vector3(0.075 * (i - 2), 1.02 + 0.02 * (i % 2), 0.135), Vector3(0.05 * (i - 2), 1.075 + 0.03 * (i % 2), 0.13)], [0.026, 0.018, 0.002], 6, 1.0, 2)
	CastEnemies.glow_eyes(f, Vector3(0, 1.135, 0.115), 0.058, 0.036, "#c9fff0", 12)
	f.on(P.HEAD, Vector3(0, 1.2, 0)).c("#3a3347").at(Vector3(0, 1.24, 0), Vector3(-6, 0, 5)).lathe([Vector2(0.0, -0.01), Vector2(0.29, -0.03), Vector2(0.31, -0.012), Vector2(0.17, 0.02), Vector2(0.15, 0.14), Vector2(0.1, 0.24), Vector2(0.0, 0.25)], 20).c("#8a3f4a").lathe([Vector2(0.176, 0.02), Vector2(0.168, 0.07)], 20).pop()
	f.c("#c7a45a").at(Vector3(0.16, 1.33, 0.05), Vector3(0, 0, -30)).leaf(0.26, 0.07, 0.2, 4).pop()
	for s: int in [-1, 1]:
		var top := Vector3(0.27 * s, 0.87, 0.02)
		var hand := Vector3((0.44 if s > 0 else 0.4) * s, 0.55 if s > 0 else 0.66, 0.27)
		f.on(P.SWING if s > 0 else P.ARM_L, top).c("#57506a").sweep([top, top.lerp(hand, 0.55) + Vector3(0.05 * s, -0.03, -0.02), hand], [0.085, 0.09, 0.115], 12, 1.0, 3).c("#756c8c").sweep([hand - Vector3(0.012 * s, -0.02, 0.018), hand], [0.112, 0.124], 12).c("#1b1722").ball(hand, Vector3(0.1, 0.1, 0.08), 9, 5)
		for i in 3: f.c("#9ce0c8", 0.8).sweep([hand + Vector3((i - 1) * 0.04, -0.03, 0.07), hand + Vector3((i - 1) * 0.055, -0.08, 0.15), hand + Vector3((i - 1) * 0.05, -0.16, 0.17)], [0.02, 0.017, 0.002], 6, 1.0, 2)


## A kettle on legs that lobs stones from its spout.
static func _kettle(f: Forge) -> void:
	for s: int in [-1, 1]:
		for t: int in [-1, 1]:
			f.on(P.LEG_L if s * t > 0 else P.LEG_R, Vector3(0.22 * s, 0.3, 0.17 * t)).c("#6b4a3c").sweep([Vector3(0.21 * s, 0.34, 0.16 * t), Vector3(0.33 * s, 0.24, 0.24 * t), Vector3(0.31 * s, 0.05, 0.25 * t)], [0.05, 0.042, 0.036], 8, 1.0, 2).c("#4a342c").ball(Vector3(0.31 * s, 0.035, 0.27 * t), Vector3(0.065, 0.04, 0.075), 9, 5)
	f.on(P.BODY).c("#b9693e")
	f.fade = Color("#d98f58")
	f.lathe([Vector2(0, 0.24), Vector2(0.24, 0.25), Vector2(0.38, 0.36), Vector2(0.43, 0.54), Vector2(0.38, 0.72), Vector2(0.25, 0.83), Vector2(0.2, 0.84)], 26)
	f.fade = null
	f.c("#7a4630").ring(Vector3(0, 0.39, 0), 0.405, 0.016, 28, 5).ring(Vector3(0, 0.7, 0), 0.4, 0.016, 28, 5)
	for i in 12: f.c("#f0c27a").ball(Vector3(sin(TAU * i / 12.0) * 0.41, 0.7, cos(TAU * i / 12.0) * 0.41), 0.017, 6, 4)
	f.on(P.HEAD, Vector3(0, 0.84, -0.1)).c("#cf8450").lathe([Vector2(0.245, 0.835), Vector2(0.23, 0.87), Vector2(0.13, 0.93), Vector2(0, 0.95)], 22).c("#4a342c").lathe([Vector2(0.03, 0.94), Vector2(0.025, 0.98), Vector2(0.05, 1.02), Vector2(0, 1.05)], 10)
	f.on(P.BODY).c("#4a342c").sweep([Vector3(-0.3, 0.75, -0.02), Vector3(-0.27, 1.06, -0.03), Vector3(0, 1.2, -0.03), Vector3(0.27, 1.06, -0.03), Vector3(0.3, 0.75, -0.02)], [0.024, 0.026, 0.03, 0.026, 0.024], 8, 1.0, 4).c("#d8b483").sweep([Vector3(-0.13, 1.155, -0.03), Vector3(0, 1.185, -0.03), Vector3(0.13, 1.155, -0.03)], [0.04, 0.046, 0.04], 9, 1.0, 3)
	# the spout, with a hot stone in it
	f.c("#b9693e").sweep([Vector3(0.0, 0.5, 0.36), Vector3(0.0, 0.58, 0.56), Vector3(0.0, 0.8, 0.66), Vector3(0.0, 0.96, 0.72)], [0.13, 0.1, 0.085, 0.1], 13, 1.0, 4).c("#7a4630").at(Vector3(0, 0.965, 0.722), Vector3(20, 0, 0)).ring(Vector3.ZERO, 0.1, 0.018, 16, 5).pop()
	f.c("#ff9a4a", 1.0).rock(Vector3(0, 0.98, 0.727), Vector3(0.082, 0.07, 0.082), 0.12, 8)
	CastEnemies.eyes(f, Vector3(0, 0.63, 0.385), 0.2, 0.068, "#a8541c", "#b9693e", 0.7, 26)
	f.c("#3a2420").at(Vector3(0, 0.42, 0.395), Vector3(-24, 0, 0)).box(Vector3(0, -0.02, 0.0), Vector3(0.22, 0.075, 0.03)).c("#ffb45a", 0.9)
	for i in 4: f.box(Vector3(-0.075 + 0.05 * i, -0.02, 0.012), Vector3(0.022, 0.055, 0.02))
	f.pop()
	f.on(P.FLOAT, Vector3(1, 0, 0))
	for q: Array in [[0.05, 1.16, 0.74, 0.06], [-0.04, 1.29, 0.7, 0.045], [0.05, 1.4, 0.74, 0.03]]: f.c("#f3ece0", 0.4).ball(Vector3(q[0], q[1], q[2]), q[3], 9, 6)
	for s: int in [-1, 1]:
		CastEnemies.arm(f, s, Vector3(0.4, 0.56, 0.05), Vector3(0.53, 0.4, 0.26), 0.045, "#6b4a3c", "#4a342c")


## A snail whose shell is cut like a jewel.
static func _snail(f: Forge) -> void:
	f.on(P.BODY).c("#cbbfe0")
	f.fade = Color("#a596c8")
	f.sweep([Vector3(0, 0.05, -0.66), Vector3(0, 0.1, -0.4), Vector3(0, 0.13, 0.0), Vector3(0, 0.13, 0.32), Vector3(0, 0.24, 0.53), Vector3(0, 0.44, 0.59)], [0.02, 0.13, 0.2, 0.15, 0.11, 0.105], 14, 1.0, 4)
	f.fade = null
	f.c("#e8e0f2").ball(Vector3(0, 0.035, 0.0), Vector3(0.27, 0.04, 0.5), 16, 4)
	f.on(P.HEAD, Vector3(0, 0.34, 0.5)).c("#d8cdea").ball(Vector3(0, 0.5, 0.6), Vector3(0.155, 0.14, 0.15), 14, 9)
	CastEnemies.mouth(f, Vector3(0, 0.45, 0.742), 0.05, 0.018)
	f.c("#eaa6b4").ball(Vector3(-0.1, 0.475, 0.69), Vector3(0.032, 0.02, 0.018), 7, 4).ball(Vector3(0.1, 0.475, 0.69), Vector3(0.032, 0.02, 0.018), 7, 4)
	for s: int in [-1, 1]:
		f.c("#d8cdea").sweep([Vector3(0.07 * s, 0.6, 0.6), Vector3(0.11 * s, 0.74, 0.62), Vector3(0.14 * s, 0.84, 0.66)], [0.035, 0.026, 0.03], 8, 1.0, 3)
		f.at(Vector3(0.0, 0.0, 0.0)).pop()
		CastEnemies.eyes(f, Vector3(0.145 * s, 0.87, 0.675), 0.0, 0.054, "#7a4fb0", "#d8cdea")
		f.c("#d8cdea").sweep([Vector3(0.05 * s, 0.52, 0.73), Vector3(0.09 * s, 0.5, 0.81)], [0.02, 0.008], 6)
	# the shell: rings of facets around a tilted axis
	f.on(P.SWAY, Vector3(0, 0.2, -0.08))
	f.at(Vector3(0, 0.55, -0.12), Vector3(0, 0, 90))
	var k := ["#f7d6e6", "#d6e6fb", "#e4d2f8", "#fdf0cf", "#cfeee6"]
	for r in 5:
		var y0 := -0.24 + 0.1 * r
		var out: Array = [0.26, 0.4, 0.45, 0.41, 0.28]
		f.c(k[r], 0.28).lathe([Vector2(out[r] - 0.06, y0 - 0.01), Vector2(out[r], y0 + 0.045), Vector2(out[r] - 0.05, y0 + 0.105)], 8 + 2 * (r % 2), false)
	f.pop()
	for s: int in [-1, 1]:
		f.at(Vector3(0.2 * s, 0.55, -0.12), Vector3(0, 90 * s, 0))
		f.c("#e9b94e").sweep(range(15).map(func(i: int) -> Vector3: return Vector3(cos(i * 0.62) * (0.25 - 0.016 * i), sin(i * 0.62) * (0.25 - 0.016 * i), 0.055 + 0.004 * i)), [0.018, 0.02, 0.018, 0.012], 6, 1.0, 1)
		f.c("#fff7dd", 0.8).ball(Vector3(0, 0, 0.1), Vector3(0.05, 0.05, 0.03), 9, 5).pop()
	for i in 6: f.c(k[i % 5], 0.6).crystal(Vector3(0.14 * sin(i * 2.4), 0.93 - 0.02 * i, -0.02 - 0.1 * (i % 4)), 0.17 + 0.03 * (i % 3), 0.045, Vector3(-18 + 9 * i, 0, -30 * sin(i * 2.4)), 5)


## A magpie with a satchel of stolen things.
static func _magpie(f: Forge) -> void:
	var y := 1.12
	f.on(P.FLOAT).c("#2d3145").sweep([Vector3(0, y - 0.06, -0.36), Vector3(0, y - 0.04, -0.12), Vector3(0, y, 0.12), Vector3(0, y + 0.1, 0.28)], [0.08, 0.215, 0.23, 0.13], 15, 1.0, 3)
	f.c("#f6f3ea").ball(Vector3(0, y - 0.055, 0.13), Vector3(0.2, 0.185, 0.235), 14, 9)
	for i in 5: f.c(["#2c6f78", "#3d4a86", "#2c6f78"][i % 3], 0.1).at(Vector3((i - 2) * 0.03, y - 0.05, -0.32), Vector3(-96, 0, (i - 2) * 8)).leaf(0.62 - 0.06 * absf(i - 2), 0.12, 0.08, 5).pop()
	f.on(P.HEAD, Vector3(0, y + 0.08, 0.24)).c("#2d3145").ball(Vector3(0, y + 0.2, 0.3), Vector3(0.17, 0.16, 0.17), 15, 10)
	f.c("#4b4f5e").sweep([Vector3(0, y + 0.19, 0.44), Vector3(0, y + 0.185, 0.56), Vector3(0, y + 0.13, 0.65)], [0.055, 0.036, 0.005], 9, 0.85, 2)
	CastEnemies.eyes(f, Vector3(0, y + 0.235, 0.41), 0.095, 0.046, "#d9a62c", "#2d3145", 0.5, 26)
	f.c("#ffd968", 0.55).at(Vector3(0.02, y + 0.13, 0.62), Vector3(0, 20, 12)).lathe([Vector2(0, -0.01), Vector2(0.055, -0.01), Vector2(0.055, 0.01), Vector2(0, 0.01)], 14).pop()
	f.on(P.BODY)
	f.on(P.FLOAT).c("#8a5a3a").sweep([Vector3(0.18, y + 0.1, 0.12), Vector3(0.02, y - 0.02, 0.32), Vector3(-0.16, y - 0.2, 0.2)], [0.018, 0.02, 0.018], 6, 0.6, 3)
	f.c("#a36c44").loft([[y - 0.47, 0.08, 0.06, -0.12, 0.14], [y - 0.42, 0.15, 0.11, -0.12, 0.14], [y - 0.29, 0.15, 0.115, -0.12, 0.14], [y - 0.22, 0.12, 0.09, -0.12, 0.14]], 14).c("#8a5a3a").at(Vector3(-0.12, y - 0.27, 0.25), Vector3(-8, 0, 0)).plate([Vector2(-0.13, 0.05), Vector2(-0.1, -0.06), Vector2(0, -0.1), Vector2(0.1, -0.06), Vector2(0.13, 0.05)], 0.025).pop()
	for i in 6: f.c("#ffd55a", 0.4).at(Vector3(-0.12 + 0.045 * (i - 2.5), y - 0.2 + 0.014 * (i % 3), 0.15 + 0.03 * (i % 2)), Vector3(60 + 20 * i, 30 * i, 0)).lathe([Vector2(0, -0.008), Vector2(0.045, -0.008), Vector2(0.045, 0.008), Vector2(0, 0.008)], 12).pop()
	f.c("#d9e2e6").rod(Vector3(-0.05, y - 0.2, 0.16), Vector3(0.05, y - 0.02, 0.24), 0.01, 0.012, 6).ball(Vector3(0.065, y + 0.015, 0.256), Vector3(0.034, 0.05, 0.014), 9, 5)
	for s: int in [-1, 1]:
		f.c("#4b4f5e").sweep([Vector3(0.07 * s, y - 0.2, 0.0), Vector3(0.09 * s, y - 0.32, 0.03), Vector3(0.09 * s, y - 0.37, 0.12)], [0.018, 0.014, 0.006], 6, 1.0, 2)
		f.on(P.WING_R if s > 0 else P.WING_L, Vector3(0.17 * s, y + 0.06, 0.05))
		f.c("#2d3145").sweep([Vector3(0.15 * s, y + 0.06, 0.08), Vector3(0.38 * s, y + 0.15, 0.08), Vector3(0.62 * s, y + 0.12, 0.02)], [0.07, 0.05, 0.03], 9, 0.7, 3)
		for i in 9:
			var x := 0.2 + 0.055 * i
			var out := i > 4
			f.c("#f6f3ea" if i in [2, 3, 4] else ("#2c6f78" if i % 2 == 0 else "#2d3145"), 0.06).at(Vector3(x * s, y + 0.1 + 0.02 * sin(i * 0.5), 0.04), Vector3(-92, 0, (-10 - (9.0 * (i - 4) if out else 0.0)) * -s)).leaf(0.3 + 0.03 * i, 0.12, 0.06, 4).pop()
		f.on(P.FLOAT)


## A jelly of ice that rings.
static func _frostbell(f: Forge) -> void:
	var y := 1.15
	f.on(P.FLOAT).c("#bfe6f4", 0.25)
	f.fade = Color("#8cc3e4")
	f.lathe([Vector2(0, y + 0.36), Vector2(0.17, y + 0.33), Vector2(0.3, y + 0.2), Vector2(0.35, y + 0.02), Vector2(0.41, y - 0.12), Vector2(0.37, y - 0.13), Vector2(0.28, y - 0.02), Vector2(0, y + 0.04)], 24)
	f.fade = null
	f.c("#e9f8fd", 0.45).ring(Vector3(0, y - 0.12, 0), 0.395, 0.026, 26, 6)
	for i in 8:
		var a := TAU * i / 8.0
		f.c("#e9f8fd", 0.4).sweep([Vector3(sin(a) * 0.4, y - 0.12, cos(a) * 0.4), Vector3(sin(a) * 0.32, y + 0.12, cos(a) * 0.32), Vector3(sin(a) * 0.12, y + 0.35, cos(a) * 0.12)], [0.016, 0.014, 0.006], 5, 1.0, 3)
		f.c("#d2effa", 0.5).crystal(Vector3(sin(a) * 0.4, y - 0.12, cos(a) * 0.4), -0.16 - 0.05 * (i % 2), 0.03, Vector3.ZERO, 5)
	CastEnemies.eyes(f, Vector3(0, y + 0.06, 0.335), 0.12, 0.062, "#3a78b0", "#a9d8ee")
	CastEnemies.mouth(f, Vector3(0, y - 0.03, 0.375), 0.04, 0.014)
	f.c("#f2b8c6").ball(Vector3(-0.2, y, 0.32), Vector3(0.036, 0.02, 0.018), 7, 4).ball(Vector3(0.2, y, 0.32), Vector3(0.036, 0.02, 0.018), 7, 4)
	f.c("#cfeaf6", 0.5)
	for i in 5: f.crystal(Vector3(0.09 * sin(i * 1.257), y + 0.32, 0.09 * cos(i * 1.257)), 0.2 + (0.1 if i == 0 else 0.0), 0.04, Vector3(22 * cos(i * 1.257), 0, -22 * sin(i * 1.257)), 6)
	f.on(P.SWAY, Vector3(0, y, 0)).c("#e2b86a").rod(Vector3(0, y, 0), Vector3(0, y - 0.24, 0), 0.014).ball(Vector3(0, y - 0.28, 0), 0.07, 11, 8)
	for i in 6:
		var a := TAU * (i + 0.5) / 6.0
		f.c(["#a6d6ee", "#cfeefa"][i % 2], 0.4).sweep([Vector3(sin(a) * 0.2, y - 0.05, cos(a) * 0.2), Vector3(sin(a + 0.4) * 0.27, y - 0.34, cos(a + 0.4) * 0.27), Vector3(sin(a - 0.1) * 0.2, y - 0.62, cos(a - 0.1) * 0.2), Vector3(sin(a + 0.5) * 0.25, y - 0.9 + 0.06 * (i % 3), cos(a + 0.5) * 0.25)], [0.04, 0.034, 0.024, 0.003], 7, 0.7, 4)


## A stone idol with floating blades drawn to it.
static func _idol(f: Forge) -> void:
	f.on(P.BODY).c("#59606e").loft([[0.0, 0.4, 0.36], [0.08, 0.42, 0.38], [0.14, 0.34, 0.3]], 8, 3.0)
	f.c("#717a8a")
	f.fade = Color("#4d5462")
	f.loft([[0.13, 0.29, 0.26], [0.3, 0.33, 0.29], [0.62, 0.36, 0.3], [0.72, 0.28, 0.25]], 16, 3.2)
	f.fade = null
	f.c("#8f99aa").loft([[0.7, 0.3, 0.27], [0.8, 0.37, 0.32], [1.12, 0.36, 0.31], [1.26, 0.28, 0.24], [1.3, 0.0001, 0.0001]], 16, 3.0)
	f.c("#59606e").box(Vector3(0, 1.08, 0.3), Vector3(0.6, 0.075, 0.12), 0.9).box(Vector3(0, 0.95, 0.34), Vector3(0.11, 0.22, 0.12), 0.7).box(Vector3(0, 0.79, 0.31), Vector3(0.26, 0.05, 0.07))
	CastEnemies.glow_eyes(f, Vector3(0, 1.0, 0.315), 0.15, 0.048, "#8fe4ff", -10)
	for s: int in [-1, 1]:
		f.c("#8f99aa").box(Vector3(0.39 * s, 0.98, 0), Vector3(0.08, 0.32, 0.2), 0.8)
		f.c("#b8453a").at(Vector3(0.43 * s, 0.98, 0), Vector3(0, 90 * s, 0))
		f.sweep([Vector3(-0.09, -0.1, 0.02), Vector3(-0.1, 0.06, 0.02), Vector3(0, 0.13, 0.02), Vector3(0.1, 0.06, 0.02), Vector3(0.09, -0.1, 0.02)], [0.035, 0.035, 0.035, 0.035, 0.035], 7, 1.0, 3).c("#e8eef2").box(Vector3(-0.09, -0.12, 0.02), Vector3(0.075, 0.06, 0.075)).box(Vector3(0.09, -0.12, 0.02), Vector3(0.075, 0.06, 0.075)).pop()
		f.on(P.SWING if s > 0 else P.ARM_L, Vector3(0.36 * s, 0.6, 0.02)).c("#717a8a").loft([[0.5, 0.1, 0.12, 0.4 * s, 0.02], [0.62, 0.12, 0.13, 0.38 * s, 0.02], [0.68, 0.07, 0.08, 0.36 * s, 0.02]], 10, 3.0).sweep([Vector3(0.41 * s, 0.54, 0.04), Vector3(0.4 * s, 0.4, 0.17), Vector3(0.2 * s, 0.4, 0.34)], [0.09, 0.085, 0.08], 10, 1.0, 3).on(P.BODY)
	f.c("#8fe4ff", 1.0).ball(Vector3(0, 0.44, 0.36), Vector3(0.1, 0.1, 0.07), 12, 8)
	_face_on(f, Vector3(0, 0.44, 0.34)).c(GOLD).ring(Vector3.ZERO, 0.13, 0.022, 20, 6).pop()
	for i in 5: f.c("#8fe4ff", 0.9).sweep([Vector3(-0.2 + 0.1 * i, 1.2 + 0.02 * (i % 2), 0.245), Vector3(-0.17 + 0.1 * i, 1.26, 0.2)], [0.012, 0.012], 5)
	f.c("#7fa850").ball(Vector3(0.2, 1.285, -0.05), Vector3(0.16, 0.035, 0.13), 11, 5).ball(Vector3(-0.3, 0.13, 0.2), Vector3(0.11, 0.035, 0.09), 10, 5)
	f.on(P.SPIN_Y, Vector3(0, 0.8, 0))
	for i in 6:		# weapons caught in its pull
		var a := TAU * i / 6.0
		f.at(Vector3(sin(a) * 0.72, 0.72 + 0.16 * (i % 3), cos(a) * 0.72), Vector3(0, rad_to_deg(a) + 90, 70 + 25 * (i % 2)))
		match i % 3:
			0: f.c("#dde5ea").plate([Vector2(-0.03, 0), Vector2(0.03, 0), Vector2(0.03, 0.27), Vector2(0, 0.34), Vector2(-0.03, 0.27)], 0.018).c("#7a5a42").rod(Vector3(0, -0.12, 0), Vector3.ZERO, 0.018).c(GOLD).box(Vector3(0, 0, 0), Vector3(0.15, 0.03, 0.035))
			1: f.c("#7a5a42").rod(Vector3(0, -0.2, 0), Vector3(0, 0.14, 0), 0.014).c("#c9d2d8").plate([Vector2(-0.045, 0.13), Vector2(0.045, 0.13), Vector2(0, 0.27)], 0.018)
			2: f.c("#aeb8c0").lathe([Vector2(0, 0), Vector2(0.12, 0.01), Vector2(0.13, 0.03), Vector2(0, 0.06)], 14)
		f.pop()


## A night moth with pages for wings.
static func _moth(f: Forge) -> void:
	var y := 1.2
	f.on(P.FLOAT).c("#4a4262").sweep([Vector3(0, y - 0.2, -0.4), Vector3(0, y - 0.14, -0.2), Vector3(0, y - 0.03, 0.02), Vector3(0, y + 0.02, 0.16)], [0.03, 0.12, 0.18, 0.15], 13, 1.0, 3)
	for i in 4: f.c("#e6dcc4" if i % 2 == 0 else "#6a5f8a").at(Vector3(0, y - 0.1 - 0.02 * i, -0.1 - 0.07 * i), Vector3(72, 0, 0)).ring(Vector3.ZERO, 0.155 - 0.026 * i, 0.02, 14, 5).pop()
	for i in 13:	# a deep fur collar
		var a := TAU * i / 13.0
		f.c(["#e6dcc4", "#cbbf9f"][i % 2]).at(Vector3(sin(a) * 0.12, y + 0.0 + cos(a) * 0.12, 0.14), Vector3(-40, 0, 0)).at(Vector3.ZERO, Vector3(cos(a) * 34, 0, -sin(a) * 60)).leaf(0.17, 0.09, 0.1, 3).pop().pop()
	f.on(P.HEAD, Vector3(0, y + 0.04, 0.16)).c("#5a5178").ball(Vector3(0, y + 0.08, 0.25), Vector3(0.16, 0.145, 0.14), 14, 9)
	CastEnemies.eyes(f, Vector3(0, y + 0.1, 0.345), 0.085, 0.062, "#8a5fd0", "#5a5178", 0.2, 22)
	f.c("#2b2438").sweep([Vector3(0, y + 0.02, 0.37), Vector3(0, y - 0.07, 0.42), Vector3(0.03, y - 0.09, 0.36)], [0.014, 0.012, 0.003], 6, 1.0, 3)
	f.c("#1f1a2c").ball(Vector3(0.02, y - 0.13, 0.38), Vector3(0.022, 0.032, 0.022), 7, 5)
	for s: int in [-1, 1]:
		f.c("#e6dcc4").sweep([Vector3(0.06 * s, y + 0.2, 0.26), Vector3(0.16 * s, y + 0.34, 0.28), Vector3(0.3 * s, y + 0.38, 0.3)], [0.014, 0.012, 0.004], 6, 1.0, 3)
		for i in 5: f.at(Vector3((0.1 + 0.04 * i) * s, y + 0.27 + 0.026 * i, 0.275), Vector3(0, 0, -20 * s)).leaf(0.11, 0.03, 0, 2).pop().at(Vector3((0.1 + 0.04 * i) * s, y + 0.27 + 0.026 * i, 0.275), Vector3(0, 0, -150 * s)).leaf(0.09, 0.03, 0, 2).pop()
		f.on(P.WING_R if s > 0 else P.WING_L, Vector3(0.12 * s, y + 0.04, 0.02))
		for q: Array in [[24.0, -58.0, 0.8, 0.62, 0.0], [12.0, -112.0, 0.58, 0.48, -0.04]]:
			f.at(Vector3(0.1 * s, y + 0.04, q[4]), Vector3(q[0], 0, q[1] * s))
			f.c("#4a4262").leaf(q[2], q[3], 0.05, 6).at(Vector3(0, 0.04, 0.012)).c("#efe6cf").leaf(q[2] * 0.86, q[3] * 0.8, 0.05, 6).pop().at(Vector3(0, 0.04, -0.012)).leaf(q[2] * 0.86, q[3] * 0.8, 0.05, 6).pop()
			for v in 5: f.c("#3a3352").rod(Vector3(-q[3] * 0.2, q[2] * (0.26 + 0.1 * v), 0.045), Vector3(q[3] * (0.2 if v % 2 == 0 else 0.1), q[2] * (0.26 + 0.1 * v), 0.045), 0.007, 0.006, 4)
			f.c("#8a5fd0", 0.5).ball(Vector3(0, q[2] * 0.78, 0.04), Vector3(0.05, 0.05, 0.012), 10, 4).pop()
		f.on(P.FLOAT)


## An old gardener of the wrong garden.
static func _gardener(f: Forge) -> void:
	CastEnemies._robe(f, "#5f6b4a", "#3d4632", 9, 1.05)
	f.c("#8a7a56").loft([[0.24, 0.24, 0.05, 0, 0.27], [0.5, 0.2, 0.05, 0, 0.2], [0.7, 0.13, 0.04, 0, 0.175]], 12, 2.6).c("#6b5c3e").box(Vector3(0, 0.42, 0.29), Vector3(0.2, 0.12, 0.03))
	for i in 3: f.c(["#e6b8d0", "#f2e2a0", "#c9d9f2"][i]).flower(Vector3(-0.055 + 0.055 * i, 0.5, 0.3), 0.045, 5, ["#e6b8d0", "#f2e2a0", "#c9d9f2"][i], "#d9943c", 50)
	f.on(P.HEAD, Vector3(0, 0.82, 0.02)).c("#e4dcc4").loft([[0.84, 0.08, 0.08, 0, 0.08], [0.88, 0.13, 0.13, 0, 0.08], [1.0, 0.19, 0.18, 0, 0.05], [1.12, 0.17, 0.17, 0, 0.03], [1.19, 0.0001, 0.0001, 0, 0.02]], 16)
	f.c("#2a241f").ball(Vector3(-0.078, 1.0, 0.2), Vector3(0.05, 0.056, 0.035), 10, 6).ball(Vector3(0.078, 1.0, 0.2), Vector3(0.05, 0.056, 0.035), 10, 6).ball(Vector3(0, 0.935, 0.215), Vector3(0.018, 0.026, 0.02), 6, 4)
	CastEnemies.glow_eyes(f, Vector3(0, 1.0, 0.225), 0.078, 0.02, "#b8f07a")
	f.c("#8d866f")
	for i in 5: f.rod(Vector3(-0.05 + 0.025 * i, 0.9, 0.2 - 0.004 * absf(i - 2)), Vector3(-0.05 + 0.025 * i, 0.862, 0.195), 0.004, 0.004, 4)
	f.at(Vector3(0, 1.1, 0.02), Vector3(-9, 0, 0)).c("#d2b26c").lathe([Vector2(0, 0.0), Vector2(0.38, -0.05), Vector2(0.4, -0.035), Vector2(0.2, 0.04), Vector2(0.17, 0.14), Vector2(0, 0.17)], 22).c("#6f8a4a").lathe([Vector2(0.21, 0.035), Vector2(0.195, 0.08)], 22).pop()
	for i in 5: f.flower(Vector3(0.21 * sin(-0.9 + 0.45 * i), 1.18, 0.02 + 0.21 * cos(-0.9 + 0.45 * i)), 0.055, 6, ["#c96a8a", "#efe2b0"][i % 2], "#e8a83c", 40)
	f.on(P.SWAY, Vector3(-0.1, 0.86, -0.18))
	for i in 5: f.c(["#6f8a4a", "#8aa862"][i % 2]).at(Vector3(-0.1 + 0.05 * i, 0.8, -0.18), Vector3(-26, 0, 30 - 15 * i)).leaf(0.44, 0.12, -0.2, 4).pop()
	CastEnemies.arm(f, 1, Vector3(0.22, 0.72, 0), Vector3(0.43, 0.6, 0.24), 0.062, "#5f6b4a", "#e4dcc4")
	f.c("#7a5c3e").rod(Vector3(0.45, 0.02, 0.28), Vector3(0.41, 1.12, 0.25), 0.022, 0.02, 8).c("#7a5c3e").rod(Vector3(0.33, 1.13, 0.25), Vector3(0.49, 1.12, 0.25), 0.02, 0.02, 7)
	f.c("#9aa4a8").at(Vector3(0.452, 0.09, 0.28)).plate([Vector2(-0.085, 0.1), Vector2(-0.085, -0.03), Vector2(0, -0.1), Vector2(0.085, -0.03), Vector2(0.085, 0.1)], 0.025).pop()
	CastEnemies.arm(f, -1, Vector3(0.22, 0.72, 0), Vector3(0.38, 0.52, 0.27), 0.062, "#5f6b4a", "#e4dcc4")
	f.c("#c9704a").lathe([Vector2(0, 0.42), Vector2(0.075, 0.42), Vector2(0.1, 0.56), Vector2(0.115, 0.56), Vector2(0.115, 0.6), Vector2(0, 0.59)], 14, true, Vector3(-0.38, -0.02, 0.36))
	f.c("#e4dcc4").sweep([Vector3(-0.38, 0.57, 0.36), Vector3(-0.38, 0.7, 0.36)], [0.022, 0.028], 7)		# a hand grows in the pot
	for i in 4: f.sweep([Vector3(-0.38 + 0.02 * (i - 1.5), 0.7, 0.36), Vector3(-0.38 + 0.036 * (i - 1.5), 0.79, 0.37), Vector3(-0.38 + 0.04 * (i - 1.5), 0.83, 0.4)], [0.013, 0.012, 0.007], 5, 1.0, 2)


## A small round beetle of rust and cogs.
static func _rustmite(f: Forge) -> void:
	for s: int in [-1, 1]:
		for i in 3:
			f.on(P.LEG_L if (i + (0 if s > 0 else 1)) % 2 == 0 else P.LEG_R, Vector3(0.2 * s, 0.26, 0.2 - 0.2 * i))
			f.c("#4f4a4c").sweep([Vector3(0.2 * s, 0.26, 0.2 - 0.2 * i), Vector3(0.43 * s, 0.38, 0.25 - 0.25 * i), Vector3(0.5 * s, 0.02, 0.3 - 0.3 * i)], [0.045, 0.036, 0.012], 7, 1.0, 2).c("#c9873f").ball(Vector3(0.43 * s, 0.37, 0.25 - 0.25 * i), 0.045, 8, 5)
	f.on(P.BODY).c("#6b5a52").ball(Vector3(0, 0.3, -0.04), Vector3(0.3, 0.17, 0.36), 16, 8)
	for s: int in [-1, 1]:
		f.c("#b5562f")
		f.fade = Color("#d9874a")
		f.at(Vector3(0.012 * s, 0.33, -0.06), Vector3(0, 0, -5 * s)).loft([[0.0, 0.16, 0.38, 0.165 * s, 0], [0.12, 0.155, 0.36, 0.155 * s, 0], [0.24, 0.115, 0.26, 0.115 * s, 0], [0.3, 0.03, 0.08, 0.04 * s, 0], [0.305, 0.0001, 0.0001, 0.04 * s, 0]], 16).pop()
		f.fade = null
		for q: Array in [[0.2, 0.55, 0.08, 0.045], [0.25, 0.5, -0.16, 0.055], [0.14, 0.6, -0.12, 0.035]]: f.c("#7a3a24").ball(Vector3(q[0] * s, q[1], q[2]), Vector3(q[3], q[3] * 0.5, q[3]), 9, 5)
	f.on(P.SPIN_Y, Vector3(0, 0.66, -0.06)).c("#e0a64e").at(Vector3(0, 0.665, -0.06), Vector3(90, 0, 0)).plate(Figure.gear(0.13, 9), 0.04).c("#6b5a52").ball(Vector3.ZERO, Vector3(0.04, 0.04, 0.035), 8, 5).pop()
	f.on(P.HEAD, Vector3(0, 0.32, 0.28)).c("#7d6a60").ball(Vector3(0, 0.34, 0.38), Vector3(0.2, 0.165, 0.15), 14, 8)
	CastEnemies.eyes(f, Vector3(0, 0.39, 0.49), 0.1, 0.055, "#c9541c", "#7d6a60", 0.6, 20)
	for s: int in [-1, 1]:
		f.c("#4f4a4c").sweep([Vector3(0.09 * s, 0.27, 0.48), Vector3(0.15 * s, 0.22, 0.62), Vector3(0.03 * s, 0.2, 0.71)], [0.036, 0.032, 0.004], 7, 1.0, 3)
		f.c("#c9873f").sweep([Vector3(0.08 * s, 0.48, 0.42), Vector3(0.14 * s, 0.63, 0.47), Vector3(0.23 * s, 0.68, 0.55)], [0.012, 0.01, 0.008], 5, 1.0, 3).ball(Vector3(0.23 * s, 0.68, 0.55), 0.028, 7, 5)


# --- elites ---------------------------------------------------------------------------------------------------------

## A knight whose body is an hourglass.
static func _hourglass(f: Forge) -> void:
	CastEnemies.legs(f, 0.16, 0.3, 0.095, "#6a5a86", 0.0)
	f.on(P.BODY).c("#d9b35a").loft([[0.28, 0.27, 0.25], [0.34, 0.31, 0.29], [0.38, 0.27, 0.25]], 18)
	f.c("#cfe6f2", 0.3).lathe([Vector2(0.24, 0.38), Vector2(0.25, 0.46), Vector2(0.16, 0.56), Vector2(0.05, 0.63), Vector2(0.16, 0.71), Vector2(0.25, 0.81), Vector2(0.24, 0.89)], 20)
	f.c("#ffcf6a", 0.7).lathe([Vector2(0.0, 0.53), Vector2(0.1, 0.49), Vector2(0.245, 0.42), Vector2(0.245, 0.385)], 18).lathe([Vector2(0.02, 0.64), Vector2(0.12, 0.7), Vector2(0.18, 0.735), Vector2(0, 0.74)], 16).rod(Vector3(0, 0.5, 0), Vector3(0, 0.68, 0), 0.014)
	f.c("#d9b35a").loft([[0.88, 0.27, 0.25], [0.92, 0.33, 0.29], [0.98, 0.24, 0.22], [1.0, 0.12, 0.12]], 18)
	for i in 4: f.c("#b58c3c").sweep([Vector3(sin(TAU * (i + 0.5) / 4) * 0.28, 0.35, cos(TAU * (i + 0.5) / 4) * 0.26), Vector3(sin(TAU * (i + 0.5) / 4) * 0.25, 0.63, cos(TAU * (i + 0.5) / 4) * 0.23), Vector3(sin(TAU * (i + 0.5) / 4) * 0.28, 0.92, cos(TAU * (i + 0.5) / 4) * 0.26)], [0.03, 0.02, 0.03], 8, 1.0, 3)
	f.on(P.HEAD, Vector3(0, 1.0, 0)).c("#7a68a0").loft([[0.99, 0.15, 0.14], [1.04, 0.2, 0.19], [1.18, 0.215, 0.205], [1.3, 0.16, 0.155], [1.37, 0.0001, 0.0001]], 18)
	f.c("#d9b35a").loft([[1.11, 0.22, 0.21], [1.13, 0.23, 0.22], [1.15, 0.22, 0.21]], 18).c("#231c30").loft([[1.1, 0.12, 0.05, 0, 0.17], [1.16, 0.12, 0.05, 0, 0.17]], 12, 3.0)
	CastEnemies.glow_eyes(f, Vector3(0, 1.13, 0.222), 0.062, 0.026, "#ffd98a", 10)
	_face_on(f, Vector3(0, 1.28, 0.17), -28).c("#f6eed8").lathe([Vector2(0.06, 0.0), Vector2(0.055, 0.02), Vector2(0, 0.022)], 16).c("#231c30").rod(Vector3(0, 0.026, 0), Vector3(0, 0.026, -0.042), 0.006).rod(Vector3(0, 0.026, 0), Vector3(0.028, 0.026, 0.01), 0.006).pop()
	f.on(P.SWAY, Vector3(0, 1.35, 0))
	for i in 4: f.c(["#a894d0", "#7a68a0"][i % 2]).at(Vector3(0, 1.34, -0.02 - 0.03 * i), Vector3(-30 - 18 * i, 0, 0)).leaf(0.36, 0.13, 0.25, 4).pop()
	f.c("#6a5a86")
	f.fade = Color("#4a3e64")
	f.surface(range(6).map(func(r: int) -> Array: return range(9).map(func(i: int) -> Vector3: return Vector3((i - 4) * (0.062 + 0.012 * r), 0.96 - 0.16 * r, -0.24 - 0.035 * r - 0.03 * sin(i * 1.6 + r * 0.4)))), false, true)
	f.fade = null
	for s: int in [-1, 1]: f.on(P.SWING if s > 0 else P.ARM_L, Vector3(0.33 * s, 0.9, 0)).c("#7a68a0").ball(Vector3(0.34 * s, 0.93, 0), Vector3(0.14, 0.12, 0.15), 13, 7).c("#d9b35a").ring(Vector3(0.34 * s, 0.89, 0), 0.138, 0.016, 16, 5)
	CastEnemies.arm(f, -1, Vector3(0.33, 0.87, 0), Vector3(0.4, 0.56, 0.26), 0.07, "#6a5a86", "#d9b35a")
	CastEnemies.arm(f, 1, Vector3(0.33, 0.87, 0), Vector3(0.45, 0.55, 0.24), 0.07, "#6a5a86", "#d9b35a")
	f.c("#5a4a34").rod(Vector3(0.45, 0.4, 0.28), Vector3(0.45, 0.64, 0.28), 0.026).c("#d9b35a").box(Vector3(0.45, 0.66, 0.28), Vector3(0.24, 0.04, 0.06)).c("#e4ecf2", 0.1).at(Vector3(0.45, 0.67, 0.28)).plate([Vector2(-0.05, 0), Vector2(0.05, 0), Vector2(0.065, 0.55), Vector2(0.0, 0.7), Vector2(-0.065, 0.55)], 0.026).pop().c("#ffd98a", 0.8)
	for i in 4: f.ball(Vector3(0.45, 0.76 + 0.12 * i, 0.297), Vector3(0.016, 0.022, 0.006), 6, 4)


## A tall wolf with a crescent in its mane.
static func _moonhowl(f: Forge) -> void:
	CastEnemies.quadlegs(f, 0.17, 0.3, 0.42, 0.078, "#4c5470", "#e9e2d2")
	f.on(P.BODY).c("#5d6684").sweep([Vector3(0, 0.6, -0.46), Vector3(0, 0.6, -0.2), Vector3(0, 0.63, 0.1), Vector3(0, 0.74, 0.32)], [0.13, 0.2, 0.25, 0.2], 16, 1.0, 4)
	f.c("#aab2c8").ball(Vector3(0, 0.52, 0.12), Vector3(0.17, 0.15, 0.26), 13, 7)
	for r in 4:	# mane
		for i in 9:
			var a := -100.0 + 25.0 * i
			f.c([["#39405a", "#4c5470"], ["#4c5470", "#6b7494"], ["#6b7494", "#8d97b4"], ["#39405a", "#5d6684"]][r][i % 2]).at(Vector3(0, 0.72 + 0.03 * r, 0.02 + 0.09 * r), Vector3(0, 0, -a)).at(Vector3(0, 0.15, 0), Vector3(-58 + 4 * r, 0, 0)).leaf(0.3, 0.13, 0.15, 3).pop().pop()
	f.on(P.HEAD, Vector3(0, 0.78, 0.36)).c("#5d6684").ball(Vector3(0, 0.93, 0.46), Vector3(0.18, 0.165, 0.18), 15, 9)
	f.c("#8d97b4").sweep([Vector3(0, 0.9, 0.56), Vector3(0, 0.87, 0.7), Vector3(0, 0.86, 0.8)], [0.105, 0.075, 0.055], 11, 0.85, 3).c("#231c26").ball(Vector3(0, 0.895, 0.84), Vector3(0.04, 0.03, 0.03), 9, 6)
	CastEnemies.eyes(f, Vector3(0, 0.965, 0.6), 0.088, 0.04, "#e8d06a", "#5d6684", 0.9, 24)
	f.on(P.JAW, Vector3(0, 0.84, 0.54)).c("#7a84a0").sweep([Vector3(0, 0.82, 0.54), Vector3(0, 0.785, 0.67), Vector3(0, 0.79, 0.76)], [0.065, 0.045, 0.025], 9, 0.7, 2)
	CastEnemies.teeth(f, Vector3(-0.045, 0.82, 0.72), Vector3(0.045, 0.82, 0.72), 0.03, 4, 0.045, false)
	f.on(P.HEAD, Vector3(0, 0.78, 0.36))
	for s: int in [-1, 1]:
		f.c("#4c5470").at(Vector3(0.1 * s, 1.03, 0.4), Vector3(-6, 14 * s, -16 * s)).leaf(0.26, 0.15, 0.12, 4).pop().c("#c9a4b4").at(Vector3(0.1 * s, 1.035, 0.415), Vector3(-6, 14 * s, -16 * s)).leaf(0.18, 0.085, 0.12, 3).pop()
		CastEnemies.teeth(f, Vector3(0.03 * s, 0.835, 0.76), Vector3(0.055 * s, 0.835, 0.7), 0.0, 1, 0.075)
	f.c("#fff1b8", 1.0).at(Vector3(0, 1.1, 0.545), Vector3(-26, 0, 0)).plate(range(9).map(func(i: int) -> Vector2: return Vector2(cos(PI + i * PI / 8.0) * 0.1, sin(PI + i * PI / 8.0) * 0.1)) + range(1, 8).map(func(i: int) -> Vector2: return Vector2(cos(-i * PI / 8.0) * 0.1, sin(-i * PI / 8.0) * 0.045)), 0.025).pop()
	f.on(P.TAIL, Vector3(0, 0.64, -0.5))
	for i in 9: f.c(["#39405a", "#5d6684", "#8d97b4"][i % 3]).sweep([Vector3(0, 0.62, -0.52), Vector3(0.09 * sin(i * 0.7), 0.72 + 0.06 * cos(i * 0.7), -0.74), Vector3(0.12 * sin(i * 0.7), 0.95 + 0.07 * cos(i * 0.7), -0.93)], [0.05, 0.075, 0.004], 7, 1.0, 3)


## A tortoise with a small volcano on its back.
static func _tortoise(f: Forge) -> void:
	CastEnemies.quadlegs(f, 0.33, 0.28, 0.24, 0.12, "#6b4a40", "#2f2424")
	f.on(P.BODY).c("#8a6450").loft([[0.17, 0.36, 0.44], [0.25, 0.44, 0.52], [0.34, 0.42, 0.5]], 20)
	f.c("#4a3634")
	f.fade = Color("#6a4a40")
	f.loft([[0.3, 0.51, 0.59], [0.36, 0.53, 0.61], [0.54, 0.47, 0.54], [0.72, 0.33, 0.38], [0.88, 0.2, 0.22], [1.0, 0.155, 0.165]], 12, 2.0)
	f.fade = null
	for r in 2:	# plates with glowing seams
		for i in 6:
			var a := TAU * (i + 0.5 * r) / 6.0
			f.c(["#5d4640", "#6e5248"][(i + r) % 2]).rock(Vector3(sin(a) * (0.42 - 0.13 * r), 0.5 + 0.2 * r, cos(a) * (0.49 - 0.15 * r)), Vector3(0.17 - 0.03 * r, 0.12, 0.17 - 0.03 * r), 0.08, 8)
			f.c("#ff7a2c", 0.95).sweep([Vector3(sin(a + 0.52) * 0.525, 0.36, cos(a + 0.52) * 0.605), Vector3(sin(a + 0.5) * 0.46, 0.57, cos(a + 0.5) * 0.53), Vector3(sin(a + 0.52) * 0.26, 0.84, cos(a + 0.52) * 0.3)], [0.022, 0.026, 0.012], 6, 1.0, 3)
	f.c("#ffb04a", 1.0).loft([[0.985, 0.13, 0.14], [0.99, 0.0001, 0.0001]], 14)
	f.c("#3a2a2a").ring(Vector3(0, 1.0, 0), 0.155, 0.035, 14, 5)
	f.c("#ff8a34", 1.0).sweep([Vector3(0.1, 1.0, 0.1), Vector3(0.18, 0.9, 0.22), Vector3(0.2, 0.76, 0.33), Vector3(0.24, 0.64, 0.42)], [0.045, 0.04, 0.035, 0.045], 8, 0.7, 3)
	f.on(P.FLOAT, Vector3(1, 0, 0))
	for q: Array in [[0.0, 1.16, 0.0, 0.09], [0.08, 1.3, -0.04, 0.075], [-0.04, 1.43, -0.02, 0.055]]: f.c("#7a6a68").rock(Vector3(q[0], q[1], q[2]), Vector3.ONE * q[3], 0.12, 9)
	for q: Array in [[0.12, 1.2, 0.1, 0.02], [-0.12, 1.28, 0.06, 0.018], [0.05, 1.42, 0.12, 0.014]]: f.c("#ffc04a", 1.0).ball(Vector3(q[0], q[1], q[2]), q[3], 6, 4)
	f.on(P.HEAD, Vector3(0, 0.36, 0.5)).c("#9a7058").sweep([Vector3(0, 0.33, 0.48), Vector3(0, 0.42, 0.66), Vector3(0, 0.55, 0.8)], [0.15, 0.13, 0.13], 12, 1.0, 3)
	f.at(Vector3(0, 0.09, 0.13), Vector3.ZERO, 1.0).ball(Vector3(0, 0.55, 0.8), Vector3(0.19, 0.165, 0.19), 15, 9)
	f.c("#5d4640").sweep([Vector3(-0.05, 0.5, 0.955), Vector3(0, 0.485, 0.99), Vector3(0.05, 0.5, 0.955)], [0.02, 0.034, 0.02], 7, 1.0, 3)
	CastEnemies.eyes(f, Vector3(0, 0.6, 0.91), 0.105, 0.044, "#ff8a1c", "#9a7058", 0.75, 30)
	CastEnemies.mouth(f, Vector3(0, 0.465, 0.955), 0.08, -0.012, 0.012)
	for i in 3: f.c("#4a3634").rock(Vector3((i - 1) * 0.075, 0.685 - 0.012 * absf(i - 1), 0.78), Vector3(0.045, 0.045, 0.06), 0.1, 7)
	f.pop()
	f.on(P.TAIL, Vector3(0, 0.28, -0.54)).c("#8a6450").sweep([Vector3(0, 0.28, -0.52), Vector3(0, 0.2, -0.7), Vector3(0, 0.22, -0.84)], [0.08, 0.045, 0.006], 8, 1.0, 2)


## A robe with no face and five masks to choose from.
static func _choir(f: Forge) -> void:
	f.on(P.FLOAT).c("#7a3f5a")
	f.fade = Color("#472740")
	f.loft([[0.08, 0.42, 0.38], [0.34, 0.35, 0.31], [0.66, 0.25, 0.21], [0.88, 0.27, 0.19], [0.98, 0.13, 0.12]], 24, 2.0, 0.0, 0.0, 10, 0.08)
	f.fade = null
	f.c(GOLD).loft([[0.07, 0.425, 0.385], [0.1, 0.44, 0.4], [0.15, 0.415, 0.375]], 24, 2.0, 0.0, 0.0, 10, 0.08).loft([[0.64, 0.262, 0.222], [0.68, 0.262, 0.222]], 20)
	f.c("#472740").sweep([Vector3(0, 0.95, 0), Vector3(0, 1.1, 0.01)], [0.09, 0.08], 10).ball(Vector3(0, 1.17, 0), Vector3(0.15, 0.17, 0.14), 12, 8)
	var faces := [["#f6efe0", "#c0392f", 0.03], ["#f0cf6c", "#6a3f22", -0.03], ["#9fd0e0", "#2c4a78", -0.02], ["#e59aa8", "#7a2440", 0.03], ["#a9cf86", "#33502a", 0.0]]
	for i in 5:		# the worn mask in front, four others around the head
		var a: float = 0.0 if i == 0 else [0.0, -1.25, 1.25, -2.35, 2.35][i]
		var p := Vector3(0, 1.17, 0.15) if i == 0 else Vector3(sin(a) * 0.52, 1.24 + 0.2 * cos(a), 0.05)
		f.on(P.HEAD if i == 0 else P.SWAY, Vector3(0, 1.1, 0))
		f.at(p, Vector3(0, 0 if i == 0 else rad_to_deg(a) * 0.12, 0 if i == 0 else -rad_to_deg(a) * 0.16), 1.0 if i == 0 else 0.86)
		f.c(faces[i][0]).loft([[-0.19, 0.05, 0.03, 0, 0.0], [-0.12, 0.12, 0.05, 0, 0.0], [0.03, 0.16, 0.065, 0, 0.0], [0.13, 0.14, 0.055, 0, 0.0], [0.19, 0.07, 0.03, 0, 0.0]], 16)
		for s: int in [-1, 1]:
			f.c("#1d141c").ball(Vector3(0.062 * s, 0.045, 0.052), Vector3(0.036, 0.02 if i != 4 else 0.032, 0.02), 9, 5).c(faces[i][1]).sweep([Vector3(0.025 * s, 0.09, 0.06), Vector3(0.07 * s, 0.105, 0.052), Vector3(0.115 * s, 0.085, 0.034)], [0.006, 0.011, 0.004], 5, 1.0, 2).ball(Vector3(0.09 * s, -0.03, 0.045), Vector3(0.02, 0.02, 0.01), 7, 4)
		f.sweep([Vector3(-0.055, -0.085 + faces[i][2], 0.042), Vector3(0, -0.085, 0.056), Vector3(0.055, -0.085 + faces[i][2], 0.042)], [0.006, 0.014, 0.006], 5, 1.0, 3).ball(Vector3(0, 0.135, 0.05), Vector3(0.018, 0.028, 0.01), 7, 4)
		if i > 0: f.c("#e9c9ff", 0.7).sweep([Vector3(0, -0.19, 0), Vector3(-0.06 * signf(a), -0.3, -0.02), Vector3(-0.2 * signf(a), -0.36, -0.03)], [0.012, 0.014, 0.003], 5, 1.0, 3)
		f.pop()
	f.on(P.HEAD, Vector3(0, 1.1, 0)).c("#5a2f48")
	for i in 7: f.at(Vector3(0, 1.22, -0.02), Vector3(0, 0, 66 - 22 * i)).at(Vector3(0, 0.13, 0), Vector3(-14, 0, 0)).c(["#5a2f48", GOLD][i % 2]).leaf(0.2 + 0.05 * (i % 2), 0.09, 0.1, 3).pop().pop()
	for s: int in [-1, 1]:
		var a := Vector3(0.25 * s, 0.86, 0)
		var h := Vector3(0.5 * s, 0.7, 0.24)
		f.on(P.SWING if s > 0 else P.ARM_L, a).c("#7a3f5a").sweep([a, a.lerp(h, 0.5) + Vector3(0.02 * s, -0.07, 0), h], [0.075, 0.09, 0.13], 12, 1.0, 3).c(GOLD).sweep([h - Vector3(0.02 * s, 0, 0.02), h], [0.128, 0.138], 12).c("#f6efe0").ball(h + Vector3(0.02 * s, 0, 0.05), Vector3(0.055, 0.05, 0.06), 9, 6)
		for i in 4: f.sweep([h + Vector3((i - 1.5) * 0.026 + 0.02 * s, 0.0, 0.09), h + Vector3((i - 1.5) * 0.04 + 0.03 * s, 0.05, 0.16)], [0.015, 0.006], 5)


# --- bosses -----------------------------------------------------------------------------------------------------------

## A great crab that wears a lighthouse of ice and shell.
static func _tidewarden(f: Forge) -> void:
	for s: int in [-1, 1]:
		for i in 3:
			f.on(P.LEG_L if (i + (0 if s > 0 else 1)) % 2 == 0 else P.LEG_R, Vector3(0.5 * s, 0.5, 0.16 - 0.26 * i))
			f.c("#3f6f86").sweep([Vector3(0.45 * s, 0.5, 0.14 - 0.24 * i), Vector3(0.85 * s, 0.68, 0.2 - 0.32 * i), Vector3(1.02 * s, 0.32, 0.26 - 0.38 * i), Vector3(1.06 * s, 0.0, 0.3 - 0.42 * i)], [0.11, 0.09, 0.07, 0.012], 9, 1.0, 3).c("#cfe9f2").ball(Vector3(0.86 * s, 0.67, 0.2 - 0.32 * i), 0.085, 10, 6)
	f.on(P.BODY).c("#d9e6e2").ball(Vector3(0, 0.45, 0.04), Vector3(0.58, 0.2, 0.44), 20, 7)
	f.c("#4d86a0")
	f.fade = Color("#7fb8cc")
	f.loft([[0.42, 0.68, 0.5], [0.52, 0.72, 0.53], [0.72, 0.6, 0.44, 0, -0.02], [0.88, 0.4, 0.3, 0, -0.05], [0.93, 0.0001, 0.0001, 0, -0.05]], 26, 2.3)
	f.fade = null
	for i in 9: f.c("#cfe9f2").at(Vector3((i - 4) * 0.145, 0.53, 0.48 - 0.011 * (i - 4) * (i - 4)), Vector3(64, 0, -(i - 4) * 12)).lathe([Vector2(0.05, 0), Vector2(0.035, 0.09), Vector2(0, 0.17)], 7).pop()
	for q: Array in [[0.36, 0.78, 0.24, 0.07], [-0.4, 0.74, 0.2, 0.08], [0.5, 0.64, 0.12, 0.05], [-0.22, 0.86, 0.18, 0.05]]: f.c("#e8d8b0").lathe([Vector2(q[3], 0), Vector2(q[3] * 0.7, q[3] * 0.9), Vector2(q[3] * 0.45, q[3]), Vector2(q[3] * 0.3, q[3] * 0.6)], 9, true, Vector3(q[0], q[1] - 0.02, q[2]))
	# eyes on stalks and the mouth plates
	f.on(P.HEAD, Vector3(0, 0.62, 0.42))
	for s: int in [-1, 1]:
		f.c("#4d86a0").sweep([Vector3(0.17 * s, 0.68, 0.42), Vector3(0.2 * s, 0.84, 0.52), Vector3(0.21 * s, 0.93, 0.55)], [0.055, 0.045, 0.06], 9, 1.0, 3)
		CastEnemies.eyes(f, Vector3(0.21 * s, 0.97, 0.585), 0.0, 0.085, "#e8b53a", "#4d86a0", 0.0)
		f.c("#2f566a").sweep([Vector3(0.13 * s, 1.03, 0.66), Vector3(0.28 * s, 1.09, 0.6)], [0.026, 0.016], 6)
		f.c("#7fb8cc").at(Vector3(0.075 * s, 0.5, 0.53), Vector3(0, 12 * s, 8 * s)).box(Vector3.ZERO, Vector3(0.12, 0.17, 0.05), 0.8).pop()
		f.c("#e79a7a").sweep([Vector3(0.1 * s, 0.6, 0.52), Vector3(0.3 * s, 0.66, 0.8), Vector3(0.52 * s, 0.8, 0.86)], [0.012, 0.009, 0.003], 5, 1.0, 3)
	# claws
	for s: int in [-1, 1]:
		var big := 1.6 if s > 0 else 1.3
		f.on(P.SWING if s > 0 else P.ARM_L, Vector3(0.58 * s, 0.58, 0.3))
		f.c("#3f6f86").sweep([Vector3(0.56 * s, 0.58, 0.28), Vector3(0.86 * s, 0.56, 0.5), Vector3(0.84 * s, 0.74, 0.62)], [0.13, 0.12, 0.13], 11, 1.0, 3)
		f.at(Vector3(0.84 * s, 0.84, 0.64), Vector3(-72, 0, 14 * s), big)
		f.c("#4d86a0").ball(Vector3((0) * s, 0.02, 0.06), Vector3(0.18, 0.15, 0.22), 15, 9)
		f.c("#7fb8cc").sweep([Vector3((0.07) * s, 0.04, 0.2), Vector3((0.17) * s, 0.12, 0.38), Vector3((0.04) * s, 0.2, 0.52)], [0.12, 0.09, 0.008], 11, 0.8, 4).c("#cfe9f2").sweep([Vector3((-0.1) * s, 0.02, 0.18), Vector3((-0.23) * s, 0.06, 0.32), Vector3((-0.14) * s, 0.12, 0.47)], [0.085, 0.065, 0.006], 10, 0.8, 4)
		f.c("#f6f1e2")
		for i in 3: f.ball(Vector3((0.09 - 0.012 * i) * s, 0.12 + 0.03 * i, 0.3 + 0.06 * i), 0.024, 7, 5)
		f.pop()
	# the tower on its back
	f.on(P.SWAY, Vector3(0, 0.85, -0.1)).c("#f2ede0").loft([[0.84, 0.28, 0.28, 0, -0.1], [1.0, 0.22, 0.22, 0, -0.1], [1.34, 0.165, 0.165, 0, -0.1]], 18)
	for i in 3: f.c("#c4574a").loft([[0.94 + 0.14 * i, 0.245 - 0.027 * i, 0.245 - 0.027 * i, 0, -0.1], [1.0 + 0.14 * i, 0.228 - 0.026 * i, 0.228 - 0.026 * i, 0, -0.1]], 18)
	f.c("#3a4a56").loft([[1.33, 0.22, 0.22, 0, -0.1], [1.37, 0.22, 0.22, 0, -0.1]], 18).c("#fff1b0", 1.0).loft([[1.37, 0.12, 0.12, 0, -0.1], [1.53, 0.12, 0.12, 0, -0.1]], 14).c("#3a4a56")
	for i in 6: f.rod(Vector3(sin(i * 1.047) * 0.14, 1.36, cos(i * 1.047) * 0.14 - 0.1), Vector3(sin(i * 1.047) * 0.14, 1.54, cos(i * 1.047) * 0.14 - 0.1), 0.012, 0.012, 5)
	f.c("#c4574a").lathe([Vector2(0.2, 0), Vector2(0.17, 0.04), Vector2(0.03, 0.2), Vector2(0, 0.26)], 18, true, Vector3(0, 1.53, -0.1))
	for i in 7: f.c("#bfe8f6", 0.4).crystal(Vector3(0.3 * sin(i * 0.9 + 0.4), 0.82, 0.3 * cos(i * 0.9 + 0.4) - 0.12), 0.24 + 0.07 * (i % 3), 0.06, Vector3(24 * cos(i * 0.9 + 0.4), 0, -24 * sin(i * 0.9 + 0.4)), 6)


## An old fruit tree with a mouth.
static func _orchard(f: Forge) -> void:
	for i in 7:
		var a := TAU * i / 7.0 + 0.2
		f.on(P.LEG_L if i % 2 == 0 else P.LEG_R, Vector3(sin(a) * 0.3, 0.3, cos(a) * 0.3)).c("#6b4e36").sweep([Vector3(sin(a) * 0.26, 0.34, cos(a) * 0.24), Vector3(sin(a) * 0.55, 0.22, cos(a) * 0.5), Vector3(sin(a + 0.25) * 0.82, 0.03, cos(a + 0.25) * 0.76)], [0.16, 0.1, 0.012], 9, 1.0, 3)
	f.on(P.BODY).c("#8a6848")
	f.fade = Color("#6b4e36")
	f.loft([[0.16, 0.44, 0.4], [0.32, 0.41, 0.37], [0.62, 0.43, 0.39], [0.92, 0.37, 0.33], [1.12, 0.33, 0.3], [1.26, 0.2, 0.2]], 24, 2.0, 0.0, 0.0, 11, 0.06)
	f.fade = null
	f.on(P.JAW, Vector3(0, 0.62, 0.1)).c("#7a5a3e").loft([[0.34, 0.24, 0.1, 0, 0.36], [0.44, 0.33, 0.13, 0, 0.35], [0.51, 0.34, 0.13, 0, 0.33]], 18).c("#c9484e").ball(Vector3(0, 0.52, 0.4), Vector3(0.17, 0.035, 0.1), 12, 5)
	CastEnemies.teeth(f, Vector3(-0.25, 0.5, 0.4), Vector3(0.25, 0.5, 0.4), 0.09, 7, 0.09, false)
	f.on(P.BODY).c("#2c1a1a").loft([[0.47, 0.29, 0.06, 0, 0.345], [0.58, 0.3, 0.06, 0, 0.345], [0.66, 0.24, 0.05, 0, 0.35]], 16)
	CastEnemies.teeth(f, Vector3(-0.23, 0.665, 0.36), Vector3(0.23, 0.665, 0.36), 0.07, 6, 0.1)
	f.c("#7a5a3e").sweep([Vector3(-0.31, 0.66, 0.31), Vector3(0, 0.72, 0.44), Vector3(0.31, 0.66, 0.31)], [0.045, 0.06, 0.045], 9, 1.0, 4).sweep([Vector3(0, 0.88, 0.32), Vector3(0, 0.8, 0.46), Vector3(0.02, 0.76, 0.47)], [0.06, 0.06, 0.03], 9, 1.0, 3)
	CastEnemies.eyes(f, Vector3(0, 0.95, 0.31), 0.16, 0.075, "#c0452c", "#7a5a3e", 1.0, 20)
	for s: int in [-1, 1]:	# arms that end in baskets of twigs
		f.on(P.SWING if s > 0 else P.ARM_L, Vector3(0.38 * s, 1.0, 0)).c("#7a5a3e").sweep([Vector3(0.34 * s, 1.0, 0), Vector3(0.68 * s, 1.02, 0.08), Vector3(0.84 * s, 0.72, 0.28), Vector3(0.82 * s, 0.56, 0.38)], [0.14, 0.1, 0.085, 0.1], 10, 1.0, 4)
		for i in 5: f.sweep([Vector3(0.82 * s, 0.56, 0.38), Vector3((0.7 + 0.065 * i) * s, 0.42, 0.52), Vector3((0.71 + 0.06 * i) * s, 0.26, 0.5)], [0.05, 0.038, 0.006], 7, 1.0, 3)
		f.c("#8fb45a").at(Vector3(0.7 * s, 1.08, 0.08), Vector3(10, 0, -20 * s)).leaf(0.26, 0.15, 0.2, 4).pop().at(Vector3(0.56 * s, 1.1, 0.02), Vector3(-14, 0, 16 * s)).leaf(0.24, 0.14, 0.2, 4).pop()
	# crown of leaves with hanging fruit
	f.on(P.SWAY, Vector3(0, 1.2, 0)).c("#7a5a3e")
	for i in 5: f.sweep([Vector3(0, 1.18, 0), Vector3(0.24 * sin(i * 1.257), 1.4, 0.2 * cos(i * 1.257)), Vector3(0.46 * sin(i * 1.257), 1.55, 0.4 * cos(i * 1.257))], [0.12, 0.07, 0.03], 8, 1.0, 3)
	for q: Array in [[0, 1.8, 0, 0.42, 0.3], [-0.45, 1.62, 0.05, 0.33, 0.25], [0.45, 1.64, 0.02, 0.34, 0.25], [0.1, 1.6, 0.34, 0.32, 0.23], [-0.1, 1.62, -0.36, 0.34, 0.25]]: f.c(Color("#6f9a48").lightened(0.16 * (q[1] - 1.55) * 3.0)).rock(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[3]), 0.1, 13)
	for i in 26: f.c(["#8fb45a", "#a9cc6c", "#7ba64e"][i % 3]).at(Vector3(0.62 * sin(i * 2.4) * (1.0 - 0.012 * i), 1.52 + 0.021 * i, 0.5 * cos(i * 2.4) * (1.0 - 0.012 * i)), Vector3(50 * cos(i * 2.4), 0, -50 * sin(i * 2.4))).leaf(0.23, 0.14, 0.2, 3).pop()
	for i in 9:
		var p := Vector3(0.58 * sin(i * 0.72 - 2.6), 1.38 - 0.05 * (i % 3), 0.46 * cos(i * 0.72 - 2.6) + 0.06)
		f.c("#5a4030").rod(p + Vector3(0, 0.2, 0), p + Vector3(0, 0.07, 0), 0.009, 0.009, 5).c(["#d8433c", "#e8a03c", "#c4365a"][i % 3], 0.12).ball(p, Vector3(0.088, 0.085, 0.088), 12, 8).c("#2b1c1c").ball(p + Vector3(-0.026, 0.012, 0.08), Vector3(0.012, 0.018, 0.008), 5, 4).ball(p + Vector3(0.026, 0.012, 0.08), Vector3(0.012, 0.018, 0.008), 5, 4)


## A crowned figure whose crown holds an eclipse.
static func _regent(f: Forge) -> void:
	f.on(P.BODY).c("#2e2942")
	f.fade = Color("#4b4068")
	f.loft([[0.02, 0.58, 0.54], [0.28, 0.44, 0.4], [0.62, 0.28, 0.24], [0.8, 0.2, 0.17]], 28, 2.0, 0.0, 0.0, 12, 0.08)
	f.fade = null
	f.c("#c9a14a").loft([[0.0, 0.59, 0.55], [0.03, 0.605, 0.565], [0.08, 0.565, 0.525]], 28, 2.0, 0.0, 0.0, 12, 0.08)
	for i in 7: f.c("#c9a14a").sweep([Vector3(sin(i * 0.898) * 0.55, 0.1, cos(i * 0.898) * 0.51), Vector3(sin(i * 0.898) * 0.42, 0.33, cos(i * 0.898) * 0.38), Vector3(sin(i * 0.898) * 0.29, 0.6, cos(i * 0.898) * 0.25)], [0.013, 0.01, 0.004], 5, 1.0, 2)
	f.c("#3d3558").loft([[0.76, 0.2, 0.17], [0.9, 0.24, 0.19], [1.06, 0.3, 0.21], [1.16, 0.2, 0.16], [1.22, 0.08, 0.08]], 20)
	f.c("#c9a14a").loft([[0.76, 0.212, 0.182], [0.81, 0.214, 0.186]], 20)
	_face_on(f, Vector3(0, 1.0, 0.205), -8).ring(Vector3.ZERO, 0.075, 0.014, 18, 5).c("#14101e").lathe([Vector2(0.066, 0.0), Vector2(0, 0.024)], 16).pop()
	# a tall fan collar
	for i in 11:
		var a := deg_to_rad(-75 + 15 * i)
		f.c(["#4b4068", "#3d3558"][i % 2]).at(Vector3(sin(a) * 0.14, 1.12, -0.12), Vector3(-12, 0, -rad_to_deg(a))).leaf(0.62 - 0.08 * absf(sin(a)), 0.17, 0.06, 5).pop().c("#c9a14a").at(Vector3(sin(a) * 0.14, 1.12, -0.115), Vector3(-12, 0, -rad_to_deg(a))).rod(Vector3(0, 0.1, 0.01), Vector3(0, 0.52 - 0.08 * absf(sin(a)), 0.03), 0.007, 0.003, 4).pop()
	for s: int in [-1, 1]:
		var m := Vector3(s, 1, 1)
		CastBosses._arm(f, s, Vector3(0.28, 1.07, 0), Vector3(0.6, 0.82, 0.28), [0.09, 0.08, 0.09, 0.1], "#3d3558")
		f.c("#c9a14a").sweep([Vector3(0.58, 0.835, 0.262) * m, Vector3(0.6, 0.82, 0.28) * m], [0.106, 0.114], 13).ball(Vector3(0.29, 1.1, 0) * m, Vector3(0.14, 0.09, 0.14), 13, 6)
		CastBosses._hand(f, Vector3(0.64, 0.8, 0.33) * m, s, 0.06, "#cfc7dc", s > 0, "#3d3558")
	f.on(P.SWING, Vector3(0.28, 1.07, 0)).c("#5a4a34").rod(Vector3(0.64, 0.02, 0.38), Vector3(0.64, 1.3, 0.38), 0.022, 0.022, 8).c("#c9a14a").ball(Vector3(0.64, 1.32, 0.38), 0.045, 9, 6)
	_face_on(f, Vector3(0.64, 1.47, 0.38)).ring(Vector3.ZERO, 0.115, 0.022, 22, 6).c("#120e1a").lathe([Vector2(0.1, -0.02), Vector2(0.1, 0.02), Vector2(0, 0.035)], 18).pop()
	f.on(P.HEAD, Vector3(0, 1.2, 0)).c("#cfc7dc").sweep([Vector3(0, 1.16, 0), Vector3(0, 1.26, 0.01)], [0.065, 0.06], 10).loft([[1.21, 0.05, 0.06, 0, 0.06], [1.26, 0.12, 0.12, 0, 0.04], [1.37, 0.17, 0.165, 0, 0.01], [1.48, 0.165, 0.16], [1.55, 0.08, 0.08]], 18)
	f.c("#1c1628").loft([[1.345, 0.176, 0.05, 0, 0.128], [1.425, 0.176, 0.05, 0, 0.128]], 16, 2.6)
	CastEnemies.glow_eyes(f, Vector3(0, 1.385, 0.182), 0.072, 0.027, "#e6c9ff", 16)
	f.c("#7a5a80").sweep([Vector3(-0.035, 1.278, 0.158), Vector3(0, 1.272, 0.17), Vector3(0.035, 1.278, 0.158)], [0.004, 0.01, 0.004], 5, 1.0, 2)
	f.c("#c9a14a").loft([[1.47, 0.185, 0.18], [1.52, 0.19, 0.185], [1.55, 0.18, 0.175]], 20)
	for i in 8: f.at(Vector3(sin(i * 0.785) * 0.18, 1.54, cos(i * 0.785) * 0.175), Vector3(10 * cos(i * 0.785), 0, -10 * sin(i * 0.785))).lathe([Vector2(0.034, -0.02), Vector2(0.018, 0.07), Vector2(0, 0.2 + 0.05 * (i % 2))], 6).pop()
	f.on(P.SPIN_Z, Vector3(0, 1.98, -0.02)).at(Vector3(0, 1.98, -0.02))
	for i in 16: f.c(["#ffd98a", "#f0a85a"][i % 2], 1.0).at(Vector3.ZERO, Vector3(0, 0, 22.5 * i)).plate([Vector2(-0.03, 0.17), Vector2(0.03, 0.17), Vector2(0, 0.27 + 0.07 * (i % 2))], 0.014).pop()
	f.pop()
	f.on(P.HEAD, Vector3(0, 1.2, 0)).c("#0e0a16").at(Vector3(0, 1.98, 0)).ball(Vector3.ZERO, Vector3(0.18, 0.18, 0.06), 20, 10).pop()


## A steam engine with a face, driven by nobody.
static func _locomotive(f: Forge) -> void:
	for s: int in [-1, 1]:
		for q: Array in [[0.42, 0.24, 0.24], [-0.1, 0.24, 0.24], [-0.58, 0.28, 0.28]]:
			var c := Vector3(0.36 * s, q[1], q[0])
			f.on(P.BODY).at(c, Vector3(0, 90, 0)).c("#a8423a").plate(range(18).map(func(i: int) -> Vector2: return Vector2(cos(TAU * i / 18.0), sin(TAU * i / 18.0)) * q[2]), 0.09).c("#33353f").at(Vector3.ZERO, Vector3(90, 0, 0)).ring(Vector3.ZERO, q[2], 0.036, 24, 6).pop().c(GOLD).ball(Vector3.ZERO, Vector3(0.05, 0.05, 0.08), 9, 6)
			for i in 4: f.c("#d9b35a").at(Vector3.ZERO, Vector3(0, 0, 45 * i)).box(Vector3.ZERO, Vector3(0.03, q[2] * 1.86, 0.105)).pop()
			f.pop()
		f.on(P.SWAY, Vector3(0.44 * s, 0.24, 0)).c("#c4ccd2").rod(Vector3(0.45 * s, 0.3, 0.42), Vector3(0.45 * s, 0.24, -0.58), 0.03, 0.03, 8).on(P.BODY)
	f.on(P.BODY).c("#33353f").box(Vector3(0, 0.36, -0.08), Vector3(0.6, 0.12, 1.36))
	# boiler
	f.c("#3f5f56")
	f.at(Vector3(0, 0.72, 0.14), Vector3(90, 0, 0)).lathe([Vector2(0.0, -0.62), Vector2(0.33, -0.62), Vector2(0.34, 0.5), Vector2(0.33, 0.53), Vector2(0.29, 0.57), Vector2(0, 0.58)], 26)
	for z: float in [-0.35, -0.05, 0.25, 0.5]: f.c(GOLD).ring(Vector3(0, z, 0), 0.342, 0.016, 26, 5)
	f.pop()
	_face_on(f, Vector3(0, 0.72, 0.7)).c("#8d939c").lathe([Vector2(0.28, -0.02), Vector2(0.27, 0.03), Vector2(0.18, 0.06), Vector2(0, 0.07)], 24)
	for i in 10: f.c(GOLD).ball(Vector3(sin(TAU * i / 10.0) * 0.255, 0.035, cos(TAU * i / 10.0) * 0.255), 0.016, 6, 4)
	f.pop()
	f.on(P.HEAD, Vector3(0, 0.72, 0.6))
	CastEnemies.eyes(f, Vector3(0, 0.79, 0.765), 0.105, 0.066, "#c9641c", "#8d939c", 1.0, 8)
	f.c("#6f7680").sweep([Vector3(0, 0.74, 0.77), Vector3(0, 0.69, 0.85)], [0.04, 0.045], 9)
	f.c("#26222a").sweep([Vector3(-0.13, 0.59, 0.755), Vector3(0, 0.6, 0.79), Vector3(0.13, 0.59, 0.755)], [0.012, 0.04, 0.012], 8, 1.0, 4)
	CastEnemies.teeth(f, Vector3(-0.09, 0.625, 0.785), Vector3(0.09, 0.625, 0.785), 0.02, 6, 0.045)
	f.on(P.BODY)
	# cow catcher and lamp
	for i in 9: f.c("#b8453a" if i % 2 == 0 else "#d9b35a").rod(Vector3((i - 4) * 0.06, 0.38, 0.66), Vector3((i - 4) * 0.095, 0.04, 0.98 - 0.045 * absf(i - 4)), 0.022, 0.018, 6)
	f.c("#b8453a").rod(Vector3(-0.4, 0.05, 0.8), Vector3(0, 0.05, 1.0), 0.028).rod(Vector3(0.4, 0.05, 0.8), Vector3(0, 0.05, 1.0), 0.028)
	f.c(GOLD).box(Vector3(0, 1.1, 0.6), Vector3(0.17, 0.19, 0.16), 0.9).c("#fff1b0", 1.0).ball(Vector3(0, 1.1, 0.69), Vector3(0.065, 0.065, 0.03), 13, 6)
	# chimney, dome and bell
	f.c("#33353f").lathe([Vector2(0.09, 1.02), Vector2(0.085, 1.28), Vector2(0.17, 1.42), Vector2(0.175, 1.47), Vector2(0.12, 1.475), Vector2(0.1, 1.4)], 18, true, Vector3(0, 0, 0.38)).c(GOLD).ring(Vector3(0, 1.45, 0.38), 0.172, 0.018, 20, 5).c("#ff9a3a", 1.0).ball(Vector3(0, 1.43, 0.38), Vector3(0.1, 0.02, 0.1), 12, 4)
	f.c(GOLD).lathe([Vector2(0.15, 1.02), Vector2(0.145, 1.13), Vector2(0.09, 1.21), Vector2(0, 1.235)], 18, true, Vector3(0, 0, 0.02))
	# cab
	f.c("#3f5f56").box(Vector3(0, 0.88, -0.56), Vector3(0.74, 0.92, 0.44)).c("#ffb04a", 0.9).box(Vector3(0, 1.08, -0.335), Vector3(0.5, 0.22, 0.02)).box(Vector3(0, 1.08, -0.56), Vector3(0.752, 0.24, 0.24)).c("#33353f").box(Vector3(0, 1.08, -0.33), Vector3(0.04, 0.24, 0.03)).box(Vector3(0, 1.4, -0.56), Vector3(0.88, 0.075, 0.6), 0.86).c("#b8453a").box(Vector3(0, 0.62, -0.56), Vector3(0.75, 0.06, 0.45))
	f.c("#2b2226")
	for i in 7: f.rock(Vector3(-0.21 + 0.07 * i, 0.99 + 0.02 * (i % 2), -0.88 - 0.04 * (i % 3)), Vector3(0.075, 0.065, 0.07), 0.14, 7)
	f.c("#33353f").box(Vector3(0, 0.74, -0.9), Vector3(0.6, 0.44, 0.24), 1.06)
	f.on(P.FLOAT, Vector3(1, 0, 0))
	for q: Array in [[0.0, 1.62, 0.34, 0.13], [0.08, 1.79, 0.2, 0.16], [-0.05, 1.95, 0.02, 0.13], [0.04, 2.07, -0.16, 0.09]]: f.c("#d9d2cc").rock(Vector3(q[0], q[1], q[2]), Vector3.ONE * q[3], 0.09, 11)
	f.on(P.SWING, Vector3(0.36, 0.8, -0.3)).c("#c4ccd2").sweep([Vector3(0.36, 0.72, 0.3), Vector3(0.6, 0.78, 0.4), Vector3(0.66, 0.6, 0.62)], [0.055, 0.05, 0.045], 9, 1.0, 3).c("#8d939c").ball(Vector3(0.66, 0.57, 0.66), 0.08, 11, 7)
	f.on(P.ARM_L, Vector3(-0.36, 0.8, -0.3)).c("#c4ccd2").sweep([Vector3(-0.36, 0.72, 0.3), Vector3(-0.6, 0.78, 0.4), Vector3(-0.66, 0.6, 0.62)], [0.055, 0.05, 0.045], 9, 1.0, 3).c("#8d939c").ball(Vector3(-0.66, 0.57, 0.66), 0.08, 11, 7)


## A folded crane with an emperor's crown. Everything on it is a crease.
static func _paper(f: Forge) -> void:
	var y := 0.95
	var fold := func(pts: Array, k: Variant, g: float = 0.0) -> void:		# one flat sheet, seen from both sides
		f.c(k, g)
		for i in range(1, pts.size() - 1):
			f.tri(pts[0], pts[i], pts[i + 1])
			f.tri(pts[0], pts[i + 1], pts[i])
	f.on(P.FLOAT)
	for s: int in [-1, 1]:	# body: a tent of four sheets
		fold.call([Vector3(0, y + 0.3, 0.12), Vector3(0.3 * s, y - 0.02, 0.05), Vector3(0, y - 0.22, 0.42)], "#fbf4e4")
		fold.call([Vector3(0, y + 0.3, 0.12), Vector3(0, y + 0.24, -0.3), Vector3(0.3 * s, y - 0.02, 0.05)], "#efe4cc")
		fold.call([Vector3(0.3 * s, y - 0.02, 0.05), Vector3(0, y - 0.24, -0.34), Vector3(0, y - 0.22, 0.42)], "#e0d0b0")
		fold.call([Vector3(0, y + 0.24, -0.3), Vector3(0, y - 0.24, -0.34), Vector3(0.3 * s, y - 0.02, 0.05)], "#e6d8bc")
		fold.call([Vector3(0.03 * s, y + 0.3, 0.125), Vector3(0.2 * s, y + 0.1, 0.16), Vector3(0.04 * s, y - 0.1, 0.37)], "#c4413a")
		fold.call([Vector3(0.06 * s, y + 0.2, 0.17), Vector3(0.14 * s, y + 0.09, 0.2), Vector3(0.05 * s, y - 0.02, 0.32)], GOLD, 0.2)
	# tail fan
	f.on(P.TAIL, Vector3(0, y, -0.3))
	for i in 9:
		var a := deg_to_rad(-64 + 16 * i)
		var b := a + deg_to_rad(8)
		var d := a + deg_to_rad(16)
		var o := Vector3(0, y - 0.02, -0.28)
		var tip := func(q: float, r: float, z: float) -> Vector3: return o + Vector3(sin(q) * r, cos(q) * r, -0.16 - z)
		fold.call([o, tip.call(a, 0.86, 0.12), tip.call(b, 0.98, 0.02)], ["#c4413a", "#fbf4e4"][i % 2])
		fold.call([o, tip.call(b, 0.98, 0.02), tip.call(d, 0.86, 0.12)], ["#a8332e", "#e6d8bc"][i % 2])
		f.c(GOLD, 0.3).ball(tip.call(b, 0.8, -0.03), Vector3(0.04, 0.055, 0.015), 9, 4)
	# neck and head
	f.on(P.HEAD, Vector3(0, y + 0.1, 0.3))
	for s: int in [-1, 1]:
		fold.call([Vector3(0, y - 0.05, 0.4), Vector3(0.11 * s, y + 0.2, 0.24), Vector3(0, y + 0.62, 0.46)], "#fbf4e4")
		fold.call([Vector3(0, y + 0.24, 0.12), Vector3(0, y + 0.62, 0.36), Vector3(0.11 * s, y + 0.2, 0.24)], "#e6d8bc")
		fold.call([Vector3(0.11 * s, y + 0.2, 0.24), Vector3(0, y + 0.62, 0.36), Vector3(0, y + 0.62, 0.46)], "#efe4cc")
		fold.call([Vector3(0, y + 0.76, 0.4), Vector3(0.13 * s, y + 0.62, 0.44), Vector3(0, y + 0.54, 0.62)], "#fbf4e4")
		fold.call([Vector3(0, y + 0.76, 0.4), Vector3(0, y + 0.6, 0.26), Vector3(0.13 * s, y + 0.62, 0.44)], "#e6d8bc")
		fold.call([Vector3(0, y + 0.6, 0.26), Vector3(0, y + 0.5, 0.46), Vector3(0.13 * s, y + 0.62, 0.44)], "#e0d0b0")
		fold.call([Vector3(0, y + 0.66, 0.55), Vector3(0.05 * s, y + 0.56, 0.58), Vector3(0, y + 0.45, 0.88)], "#d9a24a")
		fold.call([Vector3(0.05 * s, y + 0.56, 0.58), Vector3(0, y + 0.51, 0.56), Vector3(0, y + 0.45, 0.88)], "#b8843a")
		f.c("#2b2226").at(Vector3(0.082 * s, y + 0.655, 0.51), Vector3(0, 36 * s, 18 * s)).ball(Vector3.ZERO, Vector3(0.036, 0.016, 0.012), 8, 4).c("#c4413a").ball(Vector3(0, 0.032, 0), Vector3(0.042, 0.008, 0.01), 7, 3).pop()
	for i in 5: f.c(GOLD, 0.15).at(Vector3((i - 2) * 0.042, y + 0.73 - 0.008 * absf(i - 2), 0.42), Vector3(-6, 0, -13 * (i - 2))).plate([Vector2(-0.036, 0), Vector2(0.036, 0), Vector2(0, 0.21 - 0.035 * absf(i - 2))], 0.014).pop()
	f.c("#c4413a").ball(Vector3(0, y + 0.8, 0.44), 0.024, 8, 5)
	f.on(P.SWAY, Vector3(0, y + 0.5, 0.5)).c("#c4413a")
	for s: int in [-1, 1]: f.sweep([Vector3(0.12 * s, y + 0.62, 0.43), Vector3(0.16 * s, y + 0.44, 0.45), Vector3(0.14 * s, y + 0.27, 0.47)], [0.007, 0.007, 0.007], 5, 1.0, 2).ball(Vector3(0.14 * s, y + 0.25, 0.47), 0.024, 7, 5).sweep([Vector3(0.14 * s, y + 0.24, 0.47), Vector3(0.14 * s, y + 0.13, 0.47)], [0.018, 0.026], 7)
	# wings: a fan of folds with a painted edge
	for s: int in [-1, 1]:
		f.on(P.WING_R if s > 0 else P.WING_L, Vector3(0.2 * s, y + 0.1, 0.04))
		var root := Vector3(0.16 * s, y + 0.12, 0.06)
		for i in 6:
			var a0 := deg_to_rad(8 + 20 * i)
			var rim := func(q: float, r: float, dz: float) -> Vector3: return root + Vector3(cos(q) * r * s, sin(q) * r * 0.72 + 0.04, dz - 0.18)
			var l := 1.12 - 0.05 * i
			fold.call([root, rim.call(a0, l, 0.1), rim.call(a0 + 0.175, l * 1.04, 0.0)], ["#fbf4e4", "#efe4cc"][i % 2])
			fold.call([root, rim.call(a0 + 0.175, l * 1.04, 0.0), rim.call(a0 + 0.349, l * 0.955, 0.1)], ["#e0d0b0", "#e6d8bc"][i % 2])
			var e0: Vector3 = rim.call(a0, l, 0.1)
			var e1: Vector3 = rim.call(a0 + 0.175, l * 1.04, 0.0)
			var e2: Vector3 = rim.call(a0 + 0.349, l * 0.955, 0.1)
			for z: float in [0.007, -0.007]:		# a painted band that lies on the folds, front and back
				var o := Vector3(0, 0, z)
				fold.call([root.lerp(e0, 0.8) + o, root.lerp(e0, 0.9) + o, root.lerp(e1, 0.9) + o, root.lerp(e1, 0.8) + o], "#c4413a")
				fold.call([root.lerp(e1, 0.8) + o, root.lerp(e1, 0.9) + o, root.lerp(e2, 0.9) + o, root.lerp(e2, 0.8) + o], "#a8332e")
	f.on(P.FLOAT, Vector3(1, 0, 0))
	for i in 5:	# loose sheets around it
		var a := TAU * i / 5.0
		f.at(Vector3(sin(a) * 0.72, 0.26 + 0.1 * (i % 3), cos(a) * 0.62), Vector3(30 + 40 * i, 70 * i, 25)).c("#fbf4e4").plate([Vector2(-0.07, -0.09), Vector2(0.07, -0.09), Vector2(0.07, 0.09), Vector2(-0.07, 0.09)], 0.008).c("#8a7a5c")
		for v in 3: f.box(Vector3(0, 0.045 - 0.04 * v, 0), Vector3(0.09, 0.009, 0.014))
		f.pop()


## A whale of the deep with a lantern before its mouth.
static func _leviathan(f: Forge) -> void:
	var y := 1.0
	f.on(P.FLOAT).c("#2f4a68")
	f.fade = Color("#46708e")
	f.sweep([Vector3(0, y + 0.2, -0.98), Vector3(0, y + 0.08, -0.62), Vector3(0, y + 0.02, -0.2), Vector3(0, y + 0.03, 0.25), Vector3(0, y + 0.0, 0.58)], [0.07, 0.25, 0.46, 0.55, 0.4], 24, 1.0, 5)
	f.fade = null
	f.on(P.JAW, Vector3(0, y - 0.1, 0.05)).c("#d9d4c4").loft([[y - 0.52, 0.2, 0.36, 0, 0.18], [y - 0.42, 0.42, 0.55, 0, 0.26], [y - 0.22, 0.52, 0.62, 0, 0.28], [y - 0.15, 0.5, 0.61, 0, 0.28]], 24)
	for i in 7: f.c("#b8b09c").sweep([Vector3((i - 3) * 0.11, y - 0.31 - 0.02 * (3 - absf(i - 3)), 0.8 - 0.03 * absf(i - 3) * absf(i - 3)), Vector3((i - 3) * 0.1, y - 0.47, 0.5), Vector3((i - 3) * 0.08, y - 0.5, 0.1)], [0.012, 0.014, 0.006], 5, 1.0, 3)
	CastEnemies.teeth(f, Vector3(-0.4, y - 0.13, 0.62), Vector3(0.4, y - 0.13, 0.62), 0.24, 11, 0.13, false)
	f.on(P.FLOAT).c("#3a1c2c").ball(Vector3(0, y - 0.1, 0.36), Vector3(0.45, 0.07, 0.48), 20, 5)
	CastEnemies.teeth(f, Vector3(-0.43, y - 0.07, 0.6), Vector3(0.43, y - 0.07, 0.6), 0.3, 10, 0.12)
	f.c("#46708e").sweep([Vector3(-0.5, y - 0.07, 0.42), Vector3(-0.3, y - 0.03, 0.82), Vector3(0, y - 0.01, 0.96), Vector3(0.3, y - 0.03, 0.82), Vector3(0.5, y - 0.07, 0.42)], [0.04, 0.055, 0.06, 0.055, 0.04], 9, 1.0, 4)
	CastEnemies.eyes(f, Vector3(0, y + 0.2, 0.66), 0.36, 0.088, "#ffd45a", "#2f4a68", 0.7, 38)
	for s: int in [-1, 1]:
		for i in 6: f.c("#9fe8ff", 0.95).ball(Vector3((0.52 - 0.02 * i) * s, y + 0.1 - 0.01 * i, 0.28 - 0.16 * i), Vector3(0.016, 0.03, 0.03), 8, 5)
		for i in 3: f.c("#223850").sweep([Vector3(0.5 * s, y + 0.0, 0.18 - 0.07 * i), Vector3(0.54 * s, y - 0.1, 0.16 - 0.07 * i), Vector3(0.49 * s, y - 0.18, 0.18 - 0.07 * i)], [0.006, 0.013, 0.005], 5, 1.0, 2)
		f.on(P.WING_R if s > 0 else P.WING_L, Vector3(0.46 * s, y - 0.12, 0.05)).c("#2f4a68").sweep([Vector3(0.42 * s, y - 0.12, 0.05), Vector3(0.78 * s, y - 0.18, -0.1), Vector3(1.06 * s, y - 0.12, -0.36)], [0.14, 0.13, 0.012], 11, 0.35, 4)
		for i in 4: f.c("#9fe8ff", 0.7).sweep([Vector3((0.56 + 0.06 * i) * s, y - 0.09, 0.0 - 0.04 * i), Vector3((0.66 + 0.09 * i) * s, y - 0.1, -0.17 - 0.05 * i)], [0.009, 0.003], 5)
		f.on(P.TAIL, Vector3(0, y + 0.18, -0.9)).c("#2f4a68").sweep([Vector3(0, y + 0.2, -0.94), Vector3(0.24 * s, y + 0.29, -1.08), Vector3(0.5 * s, y + 0.34, -1.3)], [0.08, 0.12, 0.01], 10, 0.35, 4)
		f.on(P.FLOAT)
	for q: Array in [[0.18, 0.5, -0.1, 0.05], [-0.22, 0.47, 0.1, 0.06], [0.08, 0.55, 0.2, 0.045], [-0.1, 0.5, -0.24, 0.05], [0.28, 0.46, 0.22, 0.04]]: f.c("#e4dcc4").lathe([Vector2(q[3] * 1.2, 0), Vector2(q[3] * 0.8, q[3] * 1.1), Vector2(q[3] * 0.5, q[3] * 1.15), Vector2(q[3] * 0.35, q[3] * 0.6)], 9, true, Vector3(q[0], y + q[1] - 0.02, q[2]))
	for i in 5: f.c("#3d6484").at(Vector3(0, y + 0.52 - 0.022 * i * i, -0.08 - 0.13 * i), Vector3(-42, 0, 0)).leaf(0.26 - 0.03 * i, 0.12, -0.1, 4).pop()
	# the lantern on its rod
	f.on(P.SWAY, Vector3(0, y + 0.5, 0.45)).c("#223850").sweep([Vector3(0, y + 0.45, 0.42), Vector3(0, y + 0.82, 0.55), Vector3(0, y + 0.92, 0.9), Vector3(0, y + 0.72, 1.12)], [0.05, 0.034, 0.024, 0.016], 9, 1.0, 5)
	f.c("#8a6a34").lathe([Vector2(0, 0.13), Vector2(0.05, 0.12), Vector2(0.11, 0.06), Vector2(0.1, 0.045), Vector2(0, 0.05)], 12, true, Vector3(0, y + 0.58, 1.12)).lathe([Vector2(0, -0.13), Vector2(0.08, -0.13), Vector2(0.09, -0.1), Vector2(0, -0.09)], 12, true, Vector3(0, y + 0.58, 1.12))
	f.c("#fff3b8", 1.0).ball(Vector3(0, y + 0.56, 1.12), Vector3(0.085, 0.1, 0.085), 14, 9).c("#8a6a34")
	for i in 5: f.rod(Vector3(sin(i * 1.257) * 0.09, y + 0.47, 1.12 + cos(i * 1.257) * 0.09), Vector3(sin(i * 1.257) * 0.1, y + 0.64, 1.12 + cos(i * 1.257) * 0.1), 0.009, 0.009, 5)
