class_name FigureHair
extends RefCounted
## Hair built from a close cap plus tapered strands. Front (fringe) and back styles combine freely.

const P := Forge.P
const PIV := Vector3(0, -0.3, -0.01)
const FULL := ["helm", "greathelm", "hood", "winged_helm", "horned_helm", "crest_helm", "beast_hood", "turban", "coif", "veil"]
const TOPS := ["wizard", "wide", "straw", "cap", "beret", "feather_cap", "tricorn", "top_hat", "acorn", "nightcap", "miter", "lantern_hat", "bucket", "petal_hat", "pumpkin", "shell", "bandana"]


static func lock(g: Figure, pts: Array, r: float, flat: float = 0.45, sub: int = 2) -> void:
	g.f.sweep(pts, [r * 0.55, r, r * 0.86, r * 0.5, 0.004], 6, flat, sub, Vector3.BACK if absf((pts[-1] - pts[0]).normalized().z) < 0.7 else Vector3.UP)


static var _ceil := 9.0			# hair stays below this height while a hat is worn


## Closed headwear as [distance from the head, lower edge, top of the face opening, half width of the opening in degrees],
## the same numbers as in FigureHat. Hair stays inside this shell and only shows through the opening.
const SHELLS := {
	"helm": [0.05, -0.24, 0.13, 50.0], "winged_helm": [0.05, -0.24, 0.13, 50.0], "horned_helm": [0.05, -0.24, 0.13, 50.0], "crest_helm": [0.05, -0.24, 0.13, 50.0],
	"hood": [0.07, -0.33, 0.2, 58.0], "beast_hood": [0.075, -0.3, 0.17, 56.0], "veil": [0.05, -0.28, 0.2, 60.0]}

static var _shell: Array = []


## Whether the point lies below the shell and not in the face opening.
static func under(a: float, y: float) -> bool:
	if _shell.is_empty() or y < _shell[1]: return false
	if y >= _shell[2]: return true
	var t := inverse_lerp(_shell[1], _shell[2], y)
	return absf(wrapf(a, -180.0, 180.0)) > float(_shell[3]) * sqrt(maxf(0.0, 1.0 - pow(t, 3.0))) - 5.0


static func hp(a: float, y: float, off: float) -> Vector3:
	y = minf(y, _ceil)
	if not _shell.is_empty() and y >= _shell[1]: off = minf(off, float(_shell[0]) - (0.052 if under(a, y) else 0.022))
	return FigureHead.on_head(a, y, off)


static func make(g: Figure) -> void:
	var f := g.f
	var front := g.s("hair_front", "side")
	var back := g.s("hair_back", "short")
	if front == "none" and back in ["none", "bald"]:
		if g.o.has("beard"): beard(g, g.s("beard"))
		return
	f.on(P.HEAD, PIV)
	var k := g.hairc
	var tip := Color(g.s("hair_tip")) if g.o.has("hair_tip") else k.darkened(0.2)
	f.c(k)
	var covered := g.s("hat") in FULL
	var topped := g.s("hat") in TOPS
	if not covered:
		f.fade = tip
		if topped: f.at(Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.86, 1))
		FigureHead.cap(g, 0.03 if not topped else 0.02, -0.235 if back not in ["mohawk", "undercut"] else -0.05, 0.165, 66.0, 22, 0.03)
		if topped: f.pop()
		f.fade = null
	if topped:
		covered = true
		if back in ["spikes", "bun", "topknot", "mohawk", "undercut", "afro", "wild"]: back = "short"
	_ceil = (0.1 if topped else 0.165) if covered else 9.0
	_shell = SHELLS.get(g.s("hat"), [])
	if g.s("hat") != "greathelm": _front(g, front, k, tip, covered)		# nothing shows through a closed helmet
	if not covered or topped or back in ["long", "braids", "wavy", "twintails", "braid"]: _back(g, back, k, tip)
	_ceil = 9.0
	_shell = []
	f.on(P.HEAD, PIV)
	if g.o.has("beard"): beard(g, g.s("beard"))


static func _front(g: Figure, kind: String, k: Color, tip: Color, covered: bool) -> void:
	var f := g.f
	var y0 := 0.2 if not covered else (0.085 if _ceil < 0.12 else 0.115)
	# strands in front of the ears frame every face
	if kind != "none":
		for q: int in [-1, 1]:
			f.c(k.darkened(0.05))
			var len := -0.2 if kind in ["curtain", "straight"] else -0.12
			lock(g, [hp(50 * q, y0 - 0.04, 0.02), hp(66 * q, 0.03, 0.038), hp(68 * q, -0.08, 0.034), hp(60 * q, len - 0.03, 0.026)], 0.052, 0.4)
	match kind:
		"side":
			for i in 5:
				f.c(k.lightened(0.05 * (i % 2)))
				var a := -34.0 + 17.0 * i
				lock(g, [hp(-26 + 6 * i, y0 + 0.055, 0.03), hp(a * 0.9 - 2, y0 - 0.035, 0.05), hp(a + 10, y0 - 0.1 - 0.012 * i, 0.034)], 0.06, 0.42)
		"swept":
			for i in 5:
				f.c(k.lightened(0.05 * (i % 2)))
				var a := -36.0 + 18.0 * i
				lock(g, [hp(a * 0.9, y0 - 0.02, 0.02), hp(a * 1.05 + 4, y0 + 0.045, 0.06), hp(a * 1.1 + 12, y0 + 0.085, 0.052), hp(a * 1.3 + 26, y0 + 0.04, 0.03)], 0.058, 0.5)
		"spiky":
			for i in 6:
				f.c(k.lightened(0.06 * (i % 2)))
				var a := -45.0 + 18.0 * i
				lock(g, [hp(a * 0.75, y0 + 0.06, 0.015), hp(a, y0, 0.055), hp(a * 1.05 + (7 if i % 2 == 0 else -7), y0 - 0.115, 0.038)], 0.055, 0.5)
		"straight":
			for i in 7:
				f.c(k.lightened(0.035 * (i % 2)))
				var a := -42.0 + 14.0 * i
				var low := y0 - 0.11 if not covered else y0 - 0.05
				lock(g, [hp(a * 0.8, y0 + 0.05, 0.02), hp(a, lerpf(y0, low, 0.3), 0.043), hp(a, low + 0.01, 0.034), hp(a, low, 0.03)], 0.048, 0.36, 1)
		"curtain":
			for q: int in [-1, 1]:
				for i in 3:
					f.c(k.lightened(0.05 * (i % 2)))
					lock(g, [hp(5 * q, y0 + 0.07, 0.022), hp((20 + 9 * i) * q, y0 - 0.01 + 0.02 * i, 0.05), hp((38 + 9 * i) * q, 0.05, 0.046), hp((46 + 8 * i) * q, -0.07 - 0.03 * i, 0.034)], 0.056, 0.4)
		"curls":
			for i in 7:
				var a := -54.0 + 18.0 * i
				f.c(k.lightened(0.06 * (i % 2))).ball(hp(a, y0 - 0.015 + 0.018 * (i % 2), 0.028), Vector3(0.062, 0.06, 0.05) * (0.5 if not _shell.is_empty() else 1.0), 8, 5)
		"peak":
			lock(g, [hp(0, y0 + 0.08, 0.02), hp(0, y0, 0.05), hp(2, y0 - 0.12, 0.035)], 0.07, 0.4)
			for q: int in [-1, 1]: lock(g, [hp(6 * q, y0 + 0.07, 0.02), hp(28 * q, y0 + 0.02, 0.05), hp(50 * q, y0 - 0.07, 0.04)], 0.064, 0.4)
		"one_eye":
			for i in 4:
				f.c(k.lightened(0.05 * (i % 2)))
				lock(g, [hp(-20, y0 + 0.07, 0.025), hp(4 + 11 * i, y0, 0.056), hp(14 + 12 * i, 0.02, 0.058), hp(16 + 12 * i, -0.13 - 0.01 * i, 0.03)], 0.06, 0.4)


static func _back(g: Figure, kind: String, k: Color, tip: Color) -> void:
	var f := g.f
	f.c(k)
	match kind:
		"short":
			for i in 7:
				var a := 105.0 + 25.0 * i
				f.c(k.darkened(0.05 * (i % 2)))
				lock(g, [hp(a, -0.06, 0.02), hp(a, -0.17, 0.042), hp(a, -0.27, 0.02)], 0.058, 0.42)
		"spikes":
			for i in 11:
				var a := 60.0 + 24.0 * i
				var y := 0.2 if i % 2 == 0 else 0.02
				f.c(k.lightened(0.05 * (i % 3)))
				lock(g, [hp(a, y, 0.0), hp(a, y + 0.05, 0.1), hp(a + 6, y + 0.09, 0.24)], 0.072, 0.6)
			for i in 4: lock(g, [Vector3(-0.09 + 0.06 * i, 0.28, -0.02), Vector3(-0.13 + 0.09 * i, 0.4, -0.05), Vector3(-0.17 + 0.12 * i, 0.5 - 0.03 * absf(i - 1.5), -0.12)], 0.066, 0.6)
		"bob":
			f.fade = tip
			for i in 13:
				var a := 62.0 + 19.6 * i
				f.c(k.lightened(0.04 * (i % 2)))
				lock(g, [hp(a, 0.08, 0.02), hp(a, -0.08, 0.062), hp(a, -0.22, 0.07), hp(a, -0.32, 0.03)], 0.066, 0.45)
			f.fade = null
		"long", "wavy":
			f.on(P.SWAY, Vector3(0, 0.0, -0.2))
			f.fade = tip
			for i in 9:
				var a := 108.0 + 18.0 * i
				var wv := 0.035 * (1 if i % 2 == 0 else -1) if kind == "wavy" else 0.0
				var p := hp(a, -0.02, 0.02)
				f.c(k.lightened(0.045 * (i % 2)))
				lock(g, [hp(a, 0.09, 0.02), p + Vector3(0, -0.14, -0.035), Vector3(p.x * 1.08 + wv, -0.4, p.z - 0.06), Vector3(p.x * 1.02 - wv, -0.62, p.z - 0.075), Vector3(p.x * 0.8, -0.76 - 0.03 * (i % 3), p.z - 0.05)], 0.074, 0.5)
			f.fade = null
		"ponytail":
			f.c(g.trim).ring(hp(180, 0.16, 0.07), 0.045, 0.018, 10, 5)
			f.on(P.TAIL, hp(180, 0.16, 0.04))
			f.fade = tip
			for i in 5:
				f.c(k.lightened(0.05 * (i % 2)))
				var x := (i - 2) * 0.03
				lock(g, [hp(180, 0.17, 0.04), Vector3(x, 0.19, -0.4), Vector3(x * 2.0, 0.0, -0.5), Vector3(x * 2.0, -0.25, -0.48), Vector3(x * 1.2, -0.46 - 0.03 * (i % 2), -0.4)], 0.062, 0.7)
			f.fade = null
		"twintails":
			for q: int in [-1, 1]:
				var b := hp(118 * q, 0.13, 0.05)
				f.on(P.HEAD, PIV).c(g.trim).ball(b, 0.042, 8, 5)
				f.on(P.TAIL, b)
				f.fade = tip
				for i in 3:
					f.c(k.lightened(0.05 * i))
					lock(g, [b, b + Vector3((0.13 + 0.02 * i) * q, 0.03, -0.02 * i), b + Vector3((0.19 + 0.03 * i) * q, -0.22, -0.03 * i), b + Vector3((0.13 + 0.03 * i) * q, -0.52, 0.0)], 0.064, 0.7)
				f.fade = null
		"braid":
			f.on(P.SWAY, Vector3(0, -0.15, -0.25))
			for i in 7:
				var y := -0.14 - 0.095 * i
				f.c(k.lightened(0.05 * (i % 2))).ball(Vector3(0.018 * (1 if i % 2 == 0 else -1), y, -0.29 - 0.012 * i), Vector3(0.066 - 0.004 * i, 0.066, 0.055 - 0.003 * i), 8, 5)
			f.c(g.trim).ball(Vector3(0, -0.8, -0.37), Vector3(0.034, 0.02, 0.034), 7, 4).c(k).lathe([Vector2(0, -0.94), Vector2(0.035, -0.86), Vector2(0.02, -0.8)], 6, true, Vector3(0, 0, -0.37))
		"braids":
			for q: int in [-1, 1]:
				f.on(P.SWAY, Vector3(0.2 * q, -0.1, 0.02))
				for i in 6: f.c(k.lightened(0.05 * (i % 2))).ball(Vector3((0.262 + 0.008 * (i % 2)) * q, -0.14 - 0.075 * i, 0.05 + 0.02 * i), Vector3(0.047 - 0.003 * i, 0.054, 0.045 - 0.003 * i), 7, 5)
				f.c(g.trim).ball(Vector3(0.262 * q, -0.6, 0.165), Vector3(0.03, 0.02, 0.03), 6, 4)
		"bun":
			f.c(k.lightened(0.04)).ball(Vector3(0, 0.27, -0.17), Vector3(0.125, 0.115, 0.12), 11, 7).c(g.trim).at(Vector3(0, 0.22, -0.135), Vector3(-38, 0, 0)).ring(Vector3.ZERO, 0.085, 0.017, 12, 5).pop()
			f.c(g.trim).rod(Vector3(-0.17, 0.33, -0.2), Vector3(0.17, 0.25, -0.16), 0.01).ball(Vector3(-0.17, 0.33, -0.2), 0.022, 6, 4)
		"buns":
			for q: int in [-1, 1]:
				f.c(k.lightened(0.04)).ball(hp(116 * q, 0.24, 0.07), 0.105, 11, 7).c(g.trim).ball(hp(108 * q, 0.2, 0.05), Vector3(0.05, 0.025, 0.05), 7, 4)
		"mohawk":
			f.fade = tip
			for i in 8:
				var a := -0.35 + 0.42 * i
				f.c(k.lightened(0.06 * (i % 2)))
				var d := Vector3(0, cos(a), -sin(a))
				lock(g, [d * 0.27, d * 0.4 + Vector3(0, 0, -0.03), d * (0.55 - 0.018 * i) + Vector3(0, 0, -0.08)], 0.074, 0.55)
			f.fade = null
		"undercut":
			for i in 5: lock(g, [Vector3(-0.1 + 0.05 * i, 0.29, 0.1), Vector3(-0.08 + 0.05 * i, 0.38, -0.08), Vector3(-0.06 + 0.04 * i, 0.27, -0.27), Vector3(-0.04 + 0.03 * i, 0.12, -0.32)], 0.06, 0.55)
		"afro":
			for i in 22:
				var a := 62.0 + 38.0 * i
				var y := -0.12 + 0.42 * float(i) / 21.0
				f.c(k.lightened(0.05 * (i % 3))).ball(hp(clampf(fposmod(a, 360.0), 50.0, 310.0) if y < 0.17 else a, y, 0.075), 0.105, 8, 5)
		"wild":
			f.fade = tip
			for i in 14:
				var a := 66.0 + 17.5 * i
				var y := 0.14 - 0.07 * (i % 3)
				f.c(k.lightened(0.05 * (i % 2)))
				lock(g, [hp(a, y, 0.01), hp(a, y - 0.05, 0.1), hp(a + 4, y - 0.2, 0.13), hp(a - 3, y - 0.36, 0.17)], 0.068, 0.55)
			f.fade = null
		"dreads":
			f.on(P.SWAY, Vector3(0, 0.05, -0.15))
			for i in 11:
				var a := 82.0 + 19.6 * i
				var p := hp(a, 0.02, 0.03)
				f.c(k.lightened(0.05 * (i % 2))).sweep([hp(a, 0.14, 0.02), p + Vector3(p.x * 0.1, -0.12, p.z * 0.1), p + Vector3(p.x * 0.12, -0.33 - 0.03 * (i % 3), p.z * 0.1)], [0.024, 0.03, 0.02], 5, 1.0, 2)
				f.c(g.trim).ball(p + Vector3(p.x * 0.12, -0.3, p.z * 0.1), Vector3(0.027, 0.017, 0.027), 6, 3)
		"topknot":
			f.c(g.trim).ring(Vector3(0, 0.31, -0.06), 0.05, 0.018, 10, 5).c(k)
			for i in 5: lock(g, [Vector3(0, 0.3, -0.06), Vector3(0.03 * (i - 2), 0.43, -0.08), Vector3(0.065 * (i - 2), 0.5, -0.17), Vector3(0.05 * (i - 2), 0.42, -0.28)], 0.045, 0.7)


static func beard(g: Figure, kind: String) -> void:
	var f := g.f
	var k := g.hairc
	f.on(P.HEAD, PIV).c(k)
	if kind != "goatee":
		for q: int in [-1, 1]: lock(g, [hp(2 * q, -0.115, 0.02), hp(13 * q, -0.118, 0.034), hp(25 * q, -0.142, 0.02)], 0.032, 0.7)
	match kind:
		"full":
			for i in 9:
				var a := -72.0 + 18.0 * i
				f.c(k.lightened(0.05 * (i % 2)))
				lock(g, [hp(a, -0.1, 0.01), hp(a, -0.2, 0.05), hp(a * 0.8, -0.3, 0.07), hp(a * 0.5, -0.4 + 0.000028 * a * a, 0.08)], 0.066, 0.55)
		"long":
			f.fade = k.lightened(0.18)
			for i in 9:
				var a := -68.0 + 17.0 * i
				f.c(k.lightened(0.05 * (i % 2)))
				lock(g, [hp(a, -0.1, 0.01), hp(a, -0.21, 0.055), Vector3(sin(deg_to_rad(a)) * 0.16, -0.38, 0.22), Vector3(sin(deg_to_rad(a)) * 0.09, -0.55, 0.23), Vector3(sin(deg_to_rad(a)) * 0.03, -0.66, 0.21)], 0.07, 0.55)
			f.fade = null
		"braided":
			beard(g, "short")
			for q: int in [-1, 1]:
				for i in 4: f.c(k.lightened(0.06 * (i % 2))).ball(Vector3(0.075 * q, -0.32 - 0.065 * i, 0.2), Vector3(0.045 - 0.004 * i, 0.044, 0.04), 7, 5)
				f.c(g.trim).ball(Vector3(0.075 * q, -0.56, 0.2), Vector3(0.032, 0.022, 0.032), 7, 4)
		"short":
			for i in 7:
				var a := -66.0 + 22.0 * i
				lock(g, [hp(a, -0.11, 0.008), hp(a, -0.2, 0.036), hp(a * 0.8, -0.285, 0.036)], 0.06, 0.5)
		"goatee":
			lock(g, [hp(0, -0.195, 0.01), hp(0, -0.26, 0.05), Vector3(0, -0.39, 0.22)], 0.045, 0.6)
