class_name FigureHead
extends RefCounted
## Heads of the figure kit. The origin is the head centre, the radius is about 0.27, +Z is the face.

const P := Forge.P
const PIV := Vector3(0, -0.3, -0.01)
const FURRY := ["foxkin", "catkin", "bearkin", "harekin", "wolfkin", "otterkin", "ramkin", "stagkin", "mousekin"]


static func make(g: Figure) -> void:
	var f := g.f
	var race := g.s("race", "human")
	f.on(P.HEAD, PIV)
	match race:
		"golem": _golem(g)
		"automaton": _automaton(g)
		"wisp": _wisp(g)
		"mushroom": _mushroom(g)
		"owlkin", "crowkin": _bird(g, race)
		"frogkin", "lizardkin": _scaled(g, race)
		"scarecrow": _scarecrow(g)
		_:
			if race in FURRY: _furry(g, race)
			else: _person(g, race)
	f.on(P.HEAD, PIV)
	if g.o.has("hat"): FigureHat.make(g, g.s("hat"))
	if g.e >= 3 and not g.has_x("no_crown"):
		f.on(P.HEAD, PIV).c(g.trim, 0.12).ring(Vector3(0, 0.1, -0.005), 0.302, 0.011, 20, 4).c(g.glow, 0.6).ball(Vector3(0, 0.115, 0.3), Vector3(0.026, 0.038, 0.018), 6, 5)


## Point on the head surface. `a` degrees from the front, `y` height, `off` distance above the skin.
static func on_head(a: float, y: float, off: float = 0.0) -> Vector3:
	var q := sec(y, off)
	return Vector3(sin(deg_to_rad(a)) * q[1], y, cos(deg_to_rad(a)) * q[2] + q[4])


static func sec(y: float, off: float = 0.0) -> Array:
	var h: Array = Figure.HEAD
	for i in h.size() - 1:
		if y <= h[i + 1][0] or i == h.size() - 2:
			var t := clampf(inverse_lerp(h[i][0], h[i + 1][0], y), 0.0, 1.0)
			return [y, lerpf(h[i][1], h[i + 1][1], t) + off, lerpf(h[i][2], h[i + 1][2], t) + off, 0.0, lerpf(h[i][4], h[i + 1][4], t)]
	return h[-1]


## Shell around the head: hair caps, hoods and helmets. Below `line` the front stays open by `open` degrees to each side.
## Returns the two edges, so a rim can follow them: [right edge bottom to top, left edge].
static func cap(g: Figure, off: float, low: float, line: float, open: float, seg: int = 20, back: float = 0.0, both: bool = false) -> Array:
	var ys: Array = [low, lerpf(low, line, 0.3), lerpf(low, line, 0.6), lerpf(low, line, 0.85), line, lerpf(line, 0.314, 0.35), lerpf(line, 0.314, 0.62), lerpf(line, 0.314, 0.84), 0.314]
	var rows: Array = []
	var right: Array = []
	var left: Array = []
	seg = maxi(8, roundi(seg * Forge.quality))
	for i in ys.size():
		var y: float = ys[i]
		var t := clampf(inverse_lerp(low, line, y), 0.0, 1.0)
		var a0 := deg_to_rad(open * sqrt(maxf(0.0, 1.0 - pow(t, 3.0)))) if y < line else 0.0
		var top := y >= 0.313
		var q := sec(maxf(y, -0.17), off)
		var row := PackedVector3Array()
		for j in seg + 1:
			var a := a0 + (TAU - 2.0 * a0) * j / seg
			var z: float = cos(a) * q[2] + q[4]
			if z < 0.0: z -= back * (1.0 - t) * -cos(a)
			row.append(Vector3(sin(a) * q[1], y + off * clampf(y / 0.3, 0.0, 1.0), z) if not top else Vector3(0, 0.314 + off, -0.022))
		rows.append(row)
		if i <= 4:
			right.append(row[0])
			left.append(row[seg])
	g.f.surface(rows, false, both)
	return [right, left]


static func rim(g: Figure, edges: Array, k: Color, r: float) -> void:
	var path: Array = edges[0].duplicate()
	var l: Array = edges[1].duplicate()
	l.reverse()
	path.pop_back()
	path.append_array(l)
	g.f.c(k).sweep(path, [r, r], 6)


# --- faces ------------------------------------------------------------------------------------------------------

static func eyes(g: Figure, y: float = -0.02, x: float = 0.108, size: float = 1.0, z_off: float = 0.0) -> void:
	var f := g.f
	var j := f.jitter
	f.jitter = 0.0
	var mood := g.s("mood", "calm")
	var iris := Color(g.s("eye_col", "#5a7a4a"))
	var lash := g.hairc.darkened(0.55) if g.hairc.v > 0.35 else Color("#2a2022")
	for q: int in [-1, 1]:
		var a := rad_to_deg(asin(clampf(x / 0.27, 0.0, 0.9))) * q
		var p := on_head(a, y, 0.001 + z_off)
		f.at(p, Vector3(-3, a * 0.8, 0), size)
		if mood == "asleep":
			f.c(lash).sweep([Vector3(-0.05, 0.004, 0.006), Vector3(0, -0.02, 0.012), Vector3(0.05, 0.004, 0.006)], [0.007, 0.011, 0.007], 5, 1.0, 2)
		else:
			f.c("#fffdf8", 0.12).ball(Vector3.ZERO, Vector3(0.052, 0.07 if mood != "fierce" else 0.06, 0.017), 12, 7)
			f.c(iris.darkened(0.25)).ball(Vector3(-0.004 * q, -0.004, 0.006), Vector3(0.039, 0.056, 0.0155), 11, 7)
			f.c(iris.lightened(0.18), 0.1).ball(Vector3(-0.004 * q, -0.022, 0.0105), Vector3(0.028, 0.03, 0.0125), 9, 5)
			f.c("#1d1719").ball(Vector3(-0.004 * q, 0.002, 0.0112), Vector3(0.021, 0.034, 0.0135), 9, 6)
			f.c("#ffffff", 0.75).ball(Vector3(0.012, 0.026, 0.019), Vector3(0.0125, 0.0155, 0.007), 6, 4)
			if Forge.quality >= 1.0: f.ball(Vector3(-0.014, -0.022, 0.0195), Vector3(0.006, 0.007, 0.005), 5, 4)
			var out := 1.0 * q
			f.c(lash).sweep([Vector3(-0.047 * out, 0.026, 0.01), Vector3(-0.018 * out, 0.064, 0.015), Vector3(0.026 * out, 0.062, 0.013), Vector3(0.06 * out, 0.028, 0.002)], [0.005, 0.0115, 0.0125, 0.004], 5, 0.8, 2)
		f.pop()
		# brow
		var tilt: float = {"fierce": -0.026, "sad": 0.022, "wide": 0.004}.get(mood, 0.0)
		var by := y + 0.108 * size + (0.012 if mood == "wide" else 0.0)
		f.c(g.hairc.darkened(0.2)).sweep([on_head(a * 0.5, by + tilt, 0.006 + z_off), on_head(a * 1.0, by + 0.017 - tilt * 0.2, 0.007 + z_off), on_head(a * 1.55, by - 0.004 - tilt * 0.5, 0.005 + z_off)], [0.009, 0.0125, 0.005], 5, 0.7, 2)
	f.jitter = j


static func mouth(g: Figure, y: float = -0.152, off: float = 0.0) -> void:
	var f := g.f
	var m := g.s("mouth", "smile")
	var lip := g.skin.darkened(0.42).lerp(Color("#8a3a34"), 0.45)
	match m:
		"grin":
			f.c("#7a2f30").ball(on_head(0, y, off - 0.003), Vector3(0.042, 0.026, 0.012), 9, 5).c("#fffaf0").ball(on_head(0, y + 0.009, off + 0.002), Vector3(0.034, 0.011, 0.01), 8, 4)
		"firm": f.c(lip).sweep([on_head(-9, y, off), on_head(0, y + 0.004, off + 0.002), on_head(9, y, off)], [0.005, 0.0075, 0.005], 5, 1.0, 2)
		"open": f.c("#7a2f30").ball(on_head(0, y, off - 0.002), Vector3(0.024, 0.03, 0.012), 8, 5)
		_: f.c(lip).sweep([on_head(-11, y + 0.013, off), on_head(-4, y - 0.003, off + 0.002), on_head(4, y - 0.003, off + 0.002), on_head(11, y + 0.013, off)], [0.004, 0.0075, 0.0075, 0.004], 5, 1.0, 2)


static func _person(g: Figure, race: String) -> void:
	var f := g.f
	f.c(g.skin).loft(Figure.HEAD, 20, 2.1)
	# nose and cheeks
	f.c(g.skin.lightened(0.05)).ball(Vector3(0, -0.085, 0.262), Vector3(0.023, 0.021, 0.026), 8, 5)
	if not g.has_x("masked"):
		eyes(g)
		mouth(g)
		var j := f.jitter
		f.jitter = 0.0
		for q: int in [-1, 1]:
			var a := 33.0 * q
			f.c(g.skin.lerp(Color("#ee7f6e"), 0.42)).at(on_head(a, -0.112, -0.006), Vector3(0, a, 0)).ball(Vector3.ZERO, Vector3(0.036, 0.021, 0.009), 8, 4).pop()
			if g.has_x("freckles") and Forge.quality >= 1.0:
				f.c(g.skin.darkened(0.25))
				for i in 3: f.ball(on_head(a * 0.75 + (i - 1) * 6.0, -0.088 - 0.012 * (i % 2), 0.001), 0.005, 4, 3)
		if g.has_x("paint"):
			f.c(g.glow, 0.25)
			for q: int in [-1, 1]: f.sweep([on_head(24 * q, -0.1, 0.003), on_head(44 * q, -0.075, 0.003)], [0.009, 0.004], 5, 0.6)
			f.ball(on_head(0, 0.115, 0.002), Vector3(0.016, 0.026, 0.006), 6, 4)
		if g.has_x("scar"): f.c(g.skin.lightened(0.28)).sweep([on_head(16, 0.09, 0.003), on_head(25, -0.13, 0.003)], [0.006, 0.006], 4)
		f.jitter = j
	# ears
	for q: int in [-1, 1]:
		var p := on_head(94 * q, -0.045, 0.004)
		if race in ["elf", "bloomkin", "moonfolk"]:
			f.c(g.skin).sweep([p + Vector3(-0.012 * q, -0.045, 0.01), p + Vector3(0.028 * q, 0.02, -0.02), p + Vector3(0.12 * q, 0.105, -0.075)], [0.034, 0.042, 0.004], 7, 0.5, 2, Vector3.RIGHT * q)
		else:
			f.c(g.skin).ball(p, Vector3(0.03, 0.056, 0.038), 8, 6)
			f.c(g.skin.darkened(0.14)).ball(p + Vector3(0.014 * q, 0.002, 0.008), Vector3(0.02, 0.034, 0.022), 7, 4)
	if g.o.has("horns"): _horns(g, g.s("horns"))
	if race == "bloomkin":
		for i in 9:
			var a := 40.0 * i + 20.0
			f.c(g.glow.lerp(g.hairc, 0.5 * (i % 2))).at(on_head(a, 0.13, 0.01), Vector3(0, a, 0)).at(Vector3.ZERO, Vector3(54, 0, 0)).leaf(0.24, 0.19, -0.2, 4).pop().pop()
	FigureHair.make(g)


static func _horns(g: Figure, kind: String) -> void:
	var f := g.f
	var k := Color(g.s("horn_col", "#e6d6b4"))
	for q: int in [-1, 1]:
		match kind:
			"ram":
				f.c(k)
				f.fade = k.darkened(0.3)
				f.sweep([on_head(68 * q, 0.14, 0.0), Vector3(0.36 * q, 0.2, -0.05), Vector3(0.41 * q, 0.04, -0.12), Vector3(0.38 * q, -0.1, 0.0), Vector3(0.35 * q, -0.04, 0.1)], [0.062, 0.062, 0.048, 0.03, 0.006], 7, 0.85, 3)
				f.fade = null
			"antlers":
				f.c(k)
				f.sweep([on_head(42 * q, 0.22, -0.01), Vector3(0.24 * q, 0.42, -0.04), Vector3(0.33 * q, 0.56, -0.02), Vector3(0.3 * q, 0.74, 0.02)], [0.03, 0.026, 0.02, 0.006], 6, 1.0, 2)
				f.sweep([Vector3(0.24 * q, 0.42, -0.04), Vector3(0.38 * q, 0.47, 0.03), Vector3(0.44 * q, 0.58, 0.07)], [0.02, 0.015, 0.004], 5, 1.0, 2)
				f.sweep([Vector3(0.32 * q, 0.55, -0.02), Vector3(0.43 * q, 0.66, -0.06)], [0.015, 0.004], 5)
			"tall": f.c(k).sweep([on_head(38 * q, 0.23, -0.01), Vector3(0.19 * q, 0.42, 0.0), Vector3(0.15 * q, 0.56, -0.08)], [0.042, 0.03, 0.004], 7, 1.0, 3)
			_: f.c(k).sweep([on_head(44 * q, 0.2, -0.01), Vector3(0.27 * q, 0.31, 0.03), Vector3(0.25 * q, 0.42, 0.07)], [0.044, 0.032, 0.004], 7, 1.0, 3)


static func _furry(g: Figure, race: String) -> void:
	var f := g.f
	var fur := g.skin
	var pale := Color(g.s("fur2", "#fff2dd"))
	f.c(fur).loft(Figure.HEAD, 20, 2.1)
	# cheeks give the head its outline
	for q: int in [-1, 1]:
		f.c(pale if race != "bearkin" else fur).ball(Vector3(0.16 * q, -0.12, 0.13), Vector3(0.125, 0.105, 0.115), 10, 6)
		if race in ["foxkin", "wolfkin", "catkin"]:
			for i in 3: f.at(Vector3(0.235 * q, -0.09 - 0.05 * i, 0.06), Vector3(0, 0, (-100 - 16 * i) * q)).lathe([Vector2(0.042, -0.02), Vector2(0.03, 0.05), Vector2(0, 0.125 - 0.02 * i)], 5).pop()
	var m: Array = {"foxkin": [0.085, 0.066, 0.17], "wolfkin": [0.105, 0.086, 0.16], "bearkin": [0.12, 0.095, 0.1], "stagkin": [0.09, 0.085, 0.16], "ramkin": [0.098, 0.09, 0.13],
		"harekin": [0.085, 0.07, 0.075], "otterkin": [0.115, 0.08, 0.075], "mousekin": [0.075, 0.06, 0.115], "catkin": [0.09, 0.066, 0.065]}[race]
	f.c(pale)
	f.sweep([Vector3(0, -0.11, 0.17), Vector3(0, -0.115, 0.235), Vector3(0, -0.12, 0.225 + m[2])], [m[0], m[0] * 0.94, m[0] * 0.5], 10, m[1] / m[0], 2, Vector3.UP)
	f.c(fur).sweep([Vector3(0, -0.02, 0.215), Vector3(0, -0.062, 0.24 + m[2] * 0.45), Vector3(0, -0.092, 0.222 + m[2] * 0.92)], [0.07, 0.05, 0.026], 8, 0.6, 2, Vector3.UP)
	f.c("#30262a").ball(Vector3(0, -0.088, 0.24 + m[2]), Vector3(0.034, 0.025, 0.022), 8, 5)
	f.sweep([Vector3(-0.03, -0.165, 0.2 + m[2] * 0.72), Vector3(0, -0.153, 0.226 + m[2] * 0.86), Vector3(0.03, -0.165, 0.2 + m[2] * 0.72)], [0.004, 0.0065, 0.004], 4, 1.0, 2)
	if race in ["harekin", "mousekin"]: f.c("#fffaf0").box(Vector3(0, -0.18, 0.21 + m[2] * 0.7), Vector3(0.03, 0.036, 0.012))
	if race == "foxkin": f.c(pale).ball(on_head(0, 0.13, -0.008), Vector3(0.036, 0.05, 0.014), 7, 4)
	eyes(g, 0.0, 0.122, 0.92, 0.006)
	# ears
	for q: int in [-1, 1]:
		match race:
			"foxkin", "wolfkin", "catkin":
				var h := 0.27 if race == "foxkin" else 0.2
				f.at(on_head(42 * q, 0.2, -0.02), Vector3(-6, 14 * q, -20 * q))
				f.c(fur).loft([[0, 0.092, 0.05], [h * 0.45, 0.066, 0.036], [h * 0.8, 0.032, 0.02], [h, 0.002, 0.002]], 9)
				f.c(pale.lerp(Color("#e8a090"), 0.45)).loft([[0.02, 0.06, 0.03, 0, 0.026], [h * 0.45, 0.042, 0.02, 0, 0.022], [h * 0.78, 0.004, 0.004, 0, 0.01]], 8)
				if race != "catkin": f.c(dark_of(fur)).loft([[h * 0.72, 0.043, 0.026], [h * 0.86, 0.027, 0.018], [h * 1.04, 0.002, 0.002]], 8)
				f.pop()
			"harekin":
				f.c(fur).sweep([on_head(28 * q, 0.24, -0.02), Vector3(0.13 * q, 0.42, -0.03), Vector3((0.2 if q > 0 else 0.15) * q, 0.6, -0.04), Vector3((0.31 if q > 0 else 0.17) * q, 0.62 if q > 0 else 0.74, 0.0)], [0.045, 0.066, 0.06, 0.012], 8, 0.42, 3)
				f.c(pale.lerp(Color("#e8a090"), 0.4)).sweep([Vector3(0.112 * q, 0.34, 0.0), Vector3(0.14 * q, 0.44, 0.0), Vector3((0.19 if q > 0 else 0.152) * q, 0.57, -0.012)], [0.022, 0.038, 0.012], 6, 0.35, 2)
			"mousekin":
				f.at(on_head(48 * q, 0.2, 0.02), Vector3(0, 22 * q, -22 * q)).c(fur).ball(Vector3(0, 0.09, 0), Vector3(0.125, 0.13, 0.03), 12, 7).c("#e9a79c").ball(Vector3(0, 0.09, 0.016), Vector3(0.09, 0.095, 0.022), 10, 6).pop()
			"stagkin":
				f.c(fur).sweep([on_head(74 * q, 0.1, -0.01), Vector3(0.38 * q, 0.13, -0.02), Vector3(0.48 * q, 0.07, 0.0)], [0.035, 0.055, 0.006], 7, 0.45, 2)
			"ramkin": f.c(fur).sweep([on_head(80 * q, 0.05, -0.01), Vector3(0.36 * q, 0.0, 0.05), Vector3(0.42 * q, -0.08, 0.08)], [0.03, 0.045, 0.006], 7, 0.45, 2)
			_:
				f.c(fur).ball(on_head(52 * q, 0.21, 0.02), Vector3(0.078, 0.08, 0.045), 10, 6).c(pale.lerp(Color("#d89a88"), 0.4)).ball(on_head(50 * q, 0.205, 0.05), Vector3(0.046, 0.048, 0.025), 8, 5)
	if race == "stagkin": _horns(g, "antlers")
	if race == "ramkin":
		_horns(g, "ram")
		f.c(pale)
		for i in 8: f.ball(on_head(45.0 * i, 0.22 + 0.03 * (i % 2), 0.0), 0.075, 7, 5)
		f.ball(Vector3(0, 0.3, 0), 0.09, 7, 5)
	elif g.s("hair_front", "none") != "none" or g.s("hair_back", "none") != "none": FigureHair.make(g)
	if race in ["foxkin", "wolfkin", "catkin", "otterkin", "mousekin"] and not g.has_x("no_tail"): FigureGear.tail(g, race, fur, pale)


static func dark_of(k: Color) -> Color:
	return k.darkened(0.55).lerp(Color("#3a2a28"), 0.4)


static func _bird(g: Figure, race: String) -> void:
	var f := g.f
	var k := g.skin
	var pale := Color(g.s("fur2", "#f3e6cc"))
	f.c(k).loft(Figure.HEAD, 20, 2.1)
	if race == "owlkin":
		for q: int in [-1, 1]:
			var a := 24.0 * q
			f.at(on_head(a, 0.0, 0.004), Vector3(0, a, 0))
			f.c(pale)
			for i in 11: f.at(Vector3.ZERO, Vector3(0, 0, 32.7 * i)).at(Vector3(0, 0.05, 0.002), Vector3(8, 0, 0)).leaf(0.105, 0.062, -0.1, 2).pop().pop()
			f.c("#f2b43c", 0.15).ball(Vector3(0, 0, 0.012), Vector3(0.07, 0.07, 0.02), 13, 6).c("#1d1719").ball(Vector3(0, 0, 0.024), Vector3(0.042, 0.046, 0.016), 11, 6).c("#ffffff", 0.7).ball(Vector3(0.016, 0.02, 0.038), 0.012, 6, 4)
			f.pop()
			f.c(k.darkened(0.2)).at(on_head(36 * q, 0.2, 0.0), Vector3(-20, 0, -34 * q)).leaf(0.27, 0.12, 0.25, 4).pop()
			f.at(on_head(48 * q, 0.19, 0.0), Vector3(-28, 0, -52 * q)).leaf(0.2, 0.1, 0.25, 4).pop()
	else:
		eyes(g, 0.02, 0.125, 0.86, 0.004)
		f.c(k.darkened(0.25))
		for i in 5: f.at(Vector3(0, 0.27, -0.06 * i + 0.04), Vector3(-38 - 14 * i, 0, 0)).leaf(0.26, 0.12, 0.3, 4).pop()
	f.c(Color(g.s("beak", "#e2a23c")))
	var l := 0.13 if race == "owlkin" else 0.26
	f.sweep([Vector3(0, -0.055, 0.235), Vector3(0, -0.075, 0.24 + l * 0.5), Vector3(0, -0.125, 0.24 + l)], [0.052, 0.04, 0.003], 8, 0.8, 2, Vector3.UP)
	f.on(P.JAW, Vector3(0, -0.1, 0.2)).c(Color(g.s("beak", "#e2a23c")).darkened(0.18)).sweep([Vector3(0, -0.11, 0.21), Vector3(0, -0.135, 0.23 + l * 0.6)], [0.036, 0.004], 7, 0.6).on(P.HEAD, PIV)
	f.c(k.darkened(0.08))
	for i in 12: f.at(on_head(30.0 * i, -0.2, 0.0), Vector3(0, 30 * i, 0)).at(Vector3.ZERO, Vector3(155, 0, 0)).leaf(0.17, 0.12, 0.2, 3).pop().pop()


static func _scaled(g: Figure, race: String) -> void:
	var f := g.f
	var k := g.skin
	var pale := Color(g.s("fur2", "#f0e8b8"))
	if race == "frogkin":
		var low := g.s("hat") in FigureHair.FULL or g.s("hat") in FigureHair.TOPS
		f.c(k).at(Vector3(0, -0.03, 0.01), Vector3.ZERO, Vector3(1.14 if not g.s("hat") in FigureHair.FULL else 1.0, 0.86, 1.08)).loft(Figure.HEAD, 20, 2.2).pop()
		f.c(pale).ball(Vector3(0, -0.175, 0.045), Vector3(0.25, 0.11, 0.22), 14, 6)
		f.c(dark_of(k)).sweep([Vector3(-0.23, -0.07, 0.17), Vector3(-0.12, -0.125, 0.27), Vector3(0.12, -0.125, 0.27), Vector3(0.23, -0.07, 0.17)], [0.005, 0.008, 0.008, 0.005], 5, 1.0, 3)
		for q: int in [-1, 1]:
			# eyes sit on top of the head; below a hat they look out from under the brim instead
			if low: f.at(Vector3(-0.012 * q, -0.135 if g.s("hat") in FigureHair.FULL else -0.185, 0.125), Vector3.ZERO, 0.85)
			f.c(k).ball(Vector3(0.15 * q, 0.2, 0.09), Vector3(0.105, 0.105, 0.1), 11, 7)
			f.c("#f4d35a", 0.12).ball(Vector3(0.158 * q, 0.21, 0.125), Vector3(0.082, 0.082, 0.078), 11, 7).c("#1d1719").ball(Vector3(0.163 * q, 0.212, 0.185), Vector3(0.05, 0.026, 0.024), 9, 5).c("#ffffff", 0.7).ball(Vector3(0.163 * q + 0.018, 0.232, 0.205), 0.01, 5, 4)
			if low: f.pop()
			f.c(k.lightened(0.18)).ball(Vector3(0.2 * q, -0.09, 0.17), Vector3(0.035, 0.025, 0.02), 7, 4)
	else:
		f.c(k).loft(Figure.HEAD, 18, 2.2)
		f.sweep([Vector3(0, -0.06, 0.16), Vector3(0, -0.08, 0.3), Vector3(0, -0.1, 0.42)], [0.15, 0.11, 0.06], 10, 0.62, 2, Vector3.UP)
		f.c(pale).sweep([Vector3(0, -0.15, 0.14), Vector3(0, -0.155, 0.29), Vector3(0, -0.145, 0.39)], [0.13, 0.095, 0.045], 9, 0.45, 2, Vector3.UP)
		for q: int in [-1, 1]:
			f.c(dark_of(k)).ball(Vector3(0.026 * q, -0.065, 0.462), 0.011, 5, 4)
			f.c(k.lightened(0.1)).sweep([on_head(28 * q, 0.1, 0.0), on_head(50 * q, 0.13, 0.02), on_head(80 * q, 0.09, 0.03)], [0.03, 0.035, 0.008], 6, 0.7, 2)
		eyes(g, 0.03, 0.14, 0.82, 0.008)
		f.c(g.glow.lerp(k, 0.35))
		for i in 6: f.at(Vector3(0, 0.27 - 0.03 * i - 0.012 * i * i, 0.05 - 0.075 * i), Vector3(-34 - 20 * i, 0, 0)).at(Vector3.ZERO, Vector3(0, 90, 0)).leaf(0.19, 0.11, 0.0, 3).pop().pop()


static func _golem(g: Figure) -> void:
	var f := g.f
	var k := g.skin
	f.c(k).rock(Vector3(0, 0, 0), Vector3(0.29, 0.29, 0.28), 0.06, 9)
	f.c(k.lightened(0.08)).box(Vector3(0, 0.075, 0.2), Vector3(0.42, 0.075, 0.13), 0.9)
	f.c(k.darkened(0.1)).box(Vector3(0, -0.2, 0.12), Vector3(0.36, 0.14, 0.26), 1.12).box(Vector3(0, -0.075, 0.26), Vector3(0.09, 0.11, 0.09), 0.7)
	for q: int in [-1, 1]:
		f.c("#2b2526").ball(Vector3(0.115 * q, -0.01, 0.235), Vector3(0.062, 0.05, 0.03), 8, 5)
		f.c(g.glow, 0.95).ball(Vector3(0.115 * q, -0.012, 0.257), Vector3(0.036, 0.034, 0.018), 8, 5)
		f.c(k.darkened(0.08)).rock(Vector3(0.28 * q, -0.02, 0), Vector3(0.07, 0.1, 0.1), 0.16, 6)
	if g.s("hat") in FigureHair.FULL or g.s("hat") in FigureHair.TOPS: return		# no moss and no sprout below headwear
	f.c(g.second)
	for i in 6: f.ball(Vector3(sin(i * 1.05) * 0.16, 0.25 + 0.02 * (i % 2), cos(i * 1.05) * 0.14 - 0.02), Vector3(0.11, 0.055, 0.1), 7, 4)
	if g.s("sprout", "leaf") == "crystal":
		for i in 4: f.c(g.glow, 0.4).crystal(Vector3(-0.12 + 0.08 * i, 0.24, -0.03), 0.17 + 0.07 * ((i + 1) % 3), 0.045, Vector3(0, 0, 18 - 12 * i))
	else:
		f.c("#7a5c3e").sweep([Vector3(0.03, 0.27, 0), Vector3(0.05, 0.42, 0.0)], [0.016, 0.01], 5)
		for a: float in [-55.0, 40.0, 5.0]: f.c(g.second.lightened(0.18)).at(Vector3(0.05, 0.41, 0), Vector3(0, 0, a)).leaf(0.2, 0.12, 0.2, 4).pop()


static func _automaton(g: Figure) -> void:
	var f := g.f
	f.c(g.metal).loft([[-0.27, 0.13, 0.13], [-0.25, 0.21, 0.2], [-0.1, 0.255, 0.245], [0.1, 0.26, 0.25], [0.2, 0.22, 0.21], [0.27, 0.12, 0.12], [0.29, 0.0001, 0.0001]], 16, 2.9)
	f.c(g.trim).loft([[0.085, 0.262, 0.252], [0.09, 0.276, 0.266], [0.12, 0.276, 0.266], [0.125, 0.255, 0.245]], 16, 2.9)
	f.c("#2a2628").at(Vector3(0, -0.02, 0.21)).plate([Vector2(-0.19, -0.05), Vector2(-0.15, -0.085), Vector2(0.15, -0.085), Vector2(0.19, -0.05), Vector2(0.19, 0.05), Vector2(0.15, 0.085), Vector2(-0.15, 0.085), Vector2(-0.19, 0.05)], 0.09).pop()
	if g.has_x("one_eye"): f.c(g.glow, 1.0).ball(Vector3(0, -0.02, 0.262), Vector3(0.062, 0.062, 0.022), 12, 6).c(g.trim).at(Vector3(0, -0.02, 0.262), Vector3(90, 0, 0)).ring(Vector3.ZERO, 0.07, 0.013, 14, 5).pop()
	else:
		for q: int in [-1, 1]: f.c(g.glow, 1.0).ball(Vector3(0.09 * q, -0.018, 0.262), Vector3(0.038, 0.048, 0.016), 9, 6)
	f.c(g.metal.darkened(0.3))
	for i in 5: f.box(Vector3(-0.08 + 0.04 * i, -0.17, 0.228), Vector3(0.018, 0.07, 0.02))
	for q: int in [-1, 1]:
		f.c(g.trim).at(Vector3(0.265 * q, 0.0, 0), Vector3(0, 0, 90)).lathe([Vector2(0, -0.03), Vector2(0.075, -0.03), Vector2(0.075, 0.03), Vector2(0, 0.03)], 12, false).pop()
	f.c(g.metal.darkened(0.2)).rod(Vector3(0, 0.28, 0), Vector3(0, 0.42, 0), 0.013).c(g.glow, 0.8).ball(Vector3(0, 0.44, 0), 0.035, 8, 6)
	f.c(g.trim).rod(Vector3(0.12, 0.2, -0.1), Vector3(0.14, 0.4, -0.12), 0.035, 0.035, 8).rod(Vector3(0.14, 0.4, -0.12), Vector3(0.14, 0.43, -0.12), 0.05, 0.05, 8)


static func _wisp(g: Figure) -> void:
	var f := g.f
	f.c(g.glow.darkened(0.35), 0.3).ball(Vector3(0, -0.03, 0), Vector3(0.22, 0.225, 0.21), 14, 9)
	for i in 9:
		var a := TAU * i / 9.0
		f.on(P.SWAY, Vector3(0, -0.2, 0)).c(g.glow.lightened(0.12 * (i % 3)), 0.7)
		f.sweep([Vector3(sin(a) * 0.17, -0.06, cos(a) * 0.15 - 0.05), Vector3(sin(a) * 0.2, 0.15, cos(a) * 0.17 - 0.07), Vector3(sin(a) * 0.1 + 0.03, 0.34 + 0.07 * (i % 3), cos(a) * 0.08 - 0.1), Vector3(0.05, 0.46 + 0.1 * (i % 3), -0.12)], [0.075, 0.095, 0.055, 0.004], 6, 0.8, 2)
	f.on(P.HEAD, PIV)
	for q: int in [-1, 1]: f.c("#fffef4", 1.0).ball(Vector3(0.085 * q, -0.02, 0.19), Vector3(0.036, 0.056, 0.02), 9, 6)
	f.c("#fffef4", 0.9).sweep([Vector3(-0.04, -0.12, 0.185), Vector3(0, -0.135, 0.19), Vector3(0.04, -0.12, 0.185)], [0.005, 0.009, 0.005], 5, 1.0, 2)


static func _mushroom(g: Figure) -> void:
	var f := g.f
	_person_plain(g)
	var k := Color(g.s("cap_col", str("#" + g.main.to_html(false))))
	f.c(k).loft([[0.05, 0.3, 0.3], [0.03, 0.44, 0.44], [0.07, 0.475, 0.475], [0.17, 0.44, 0.44], [0.3, 0.31, 0.31], [0.38, 0.17, 0.17], [0.41, 0.0001, 0.0001]], 20)
	f.c("#f4e6cc").loft([[0.115, 0.2, 0.2], [0.05, 0.3, 0.3], [0.031, 0.44, 0.44]].map(func(q: Array) -> Array: return q), 18)
	for i in 7:
		var a := 51.4 * i + 12.0
		var y := 0.17 + 0.09 * (i % 3)
		var r := lerpf(0.44, 0.26, (y - 0.17) / 0.18)
		f.c("#fff4de").at(Vector3(sin(deg_to_rad(a)) * r, y + 0.01, cos(deg_to_rad(a)) * r), Vector3(0, a, 0)).at(Vector3.ZERO, Vector3(-40, 0, 0)).ball(Vector3.ZERO, Vector3(0.06 - 0.012 * (i % 2), 0.05, 0.016), 9, 4).pop().pop()


static func _person_plain(g: Figure) -> void:
	g.f.c(g.skin).loft(Figure.HEAD, 18, 2.1)
	eyes(g, -0.045, 0.1, 0.9)
	mouth(g)


static func _scarecrow(g: Figure) -> void:
	var f := g.f
	f.c(g.skin).loft([[-0.3, 0.07, 0.07], [-0.26, 0.15, 0.14], [-0.1, 0.25, 0.24], [0.08, 0.265, 0.25], [0.22, 0.19, 0.18], [0.31, 0.08, 0.08], [0.33, 0.0001, 0.0001]], 14, 2.4)
	f.c(g.dark)
	for q: int in [-1, 1]:
		f.at(on_head(24 * q, 0.0, 0.004), Vector3(0, 24 * q, 0)).c(g.glow, 0.7).ball(Vector3.ZERO, Vector3(0.042, 0.048, 0.02), 8, 5).c(g.dark).rod(Vector3(-0.05, 0.075, 0), Vector3(0.05, 0.06, 0), 0.008).pop()
	f.sweep([on_head(-30, -0.11, 0.0), on_head(-10, -0.15, 0.004), on_head(10, -0.15, 0.004), on_head(30, -0.11, 0.0)], [0.007, 0.007], 5, 1.0, 2)
	for i in 5: f.rod(on_head(-20 + 10 * i, -0.115 - 0.012 * (2 - absf(i - 2)), 0.004), on_head(-20 + 10 * i, -0.155 - 0.012 * (2 - absf(i - 2)), 0.004), 0.005, 0.005, 4)
	f.c("#d9b45c")
	for i in 14:
		var a := 25.7 * i
		f.at(on_head(a, -0.24, -0.02), Vector3(0, a, 0)).at(Vector3.ZERO, Vector3(118 + 12 * (i % 3), 0, 0)).lathe([Vector2(0.018, 0), Vector2(0.002, 0.19)], 4).pop().pop()
