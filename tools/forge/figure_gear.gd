class_name FigureGear
extends RefCounted
## Shoulder pieces, back items, tails and companions of the figure kit.

const P := Forge.P


static func shoulders(g: Figure) -> void:
	var f := g.f
	var kind := g.s("shoulders", "none")
	if kind == "none" and g.e >= 2: kind = "pads"
	var big := 1.0 + 0.09 * g.e
	for q: int in [-1, 1]:
		if kind == "one" and q < 0: continue
		var p := Vector3((g.sh + 0.012) * q, 1.03, 0)
		f.on(P.BODY).at(p, Vector3(0, 0, -16 * q), big * (0.7 + 0.3 * g.limb))
		match kind:
			"pads", "one": f.c(g.leather.lightened(0.08)).ball(Vector3.ZERO, Vector3(0.12, 0.078, 0.125), 12, 6, -0.25).c(g.trim).ring(Vector3(0, -0.02, 0), 0.118, 0.012, 14, 5)
			"plates":
				for i in 3: f.c(g.metal.darkened(0.05 * i)).at(Vector3(0.032 * i * q, -0.036 * i, 0), Vector3(0, 0, -13 * i * q)).ball(Vector3.ZERO, Vector3(0.132 - 0.008 * i, 0.076, 0.135 - 0.006 * i), 12, 6, -0.1).pop()
				f.c(g.trim).ring(Vector3(0, 0.0, 0), 0.134, 0.012, 16, 5)
			"spikes":
				f.c(g.metal).ball(Vector3.ZERO, Vector3(0.128, 0.084, 0.13), 12, 6, -0.2).c(g.trim)
				for i in 3: f.at(Vector3(0.05 * q, 0.05, -0.07 + 0.07 * i), Vector3(-20 + 20 * i, 0, -34 * q)).lathe([Vector2(0.03, 0), Vector2(0.014, 0.075), Vector2(0, 0.16)], 7).pop()
			"leaf":
				for i in 5: f.c(g.second.lightened(0.07 * (i % 3))).at(Vector3(0, 0.035, 0), Vector3(0, (-64 + 32 * i) * 1.0 + 90 * q, 0)).at(Vector3.ZERO, Vector3(96, 0, 0)).leaf(0.23, 0.13, -0.35, 4).pop().pop()
			"fur":
				for i in 13:
					var a := TAU * i / 13.0
					f.c(Color(g.s("fur_col", "#e9dcc4")).darkened(0.07 * (i % 3))).at(Vector3(sin(a) * 0.075, 0.025, cos(a) * 0.085), Vector3(cos(a) * 78, 0, -sin(a) * 78)).lathe([Vector2(0, -0.03), Vector2(0.042, 0), Vector2(0.028, 0.055), Vector2(0, 0.12)], 6).pop()
				f.c(Color(g.s("fur_col", "#e9dcc4"))).ball(Vector3(0, 0.03, 0), Vector3(0.085, 0.05, 0.09), 9, 5)
			"feather":
				for i in 7: f.c([g.second, g.trim, g.second.lightened(0.2)][i % 3]).at(Vector3(0, 0.03, -0.075 + 0.025 * i), Vector3(-28 + 9 * i, 0, (-104 - 6 * (i % 2)) * q)).leaf(0.27 - 0.018 * absf(i - 3), 0.075, 0.1 * q, 4).pop()
			"epaulette":
				f.c(g.trim).ball(Vector3(0.01 * q, 0.01, 0), Vector3(0.118, 0.04, 0.095), 12, 5)
				for i in 9: f.at(Vector3((0.105 - 0.05 * absf(sin((i - 4) * 0.3))) * q, 0.0, -0.08 + 0.02 * i)).c(g.trim.lightened(0.1 * (i % 2))).rod(Vector3.ZERO, Vector3(0.016 * q, -0.085, 0), 0.011, 0.007, 5).pop()
			"crystal":
				f.c(g.metal).ball(Vector3.ZERO, Vector3(0.115, 0.06, 0.12), 11, 5, -0.2)
				for i in 4: f.c(g.glow, 0.4).crystal(Vector3(0.02 * q, 0.03, -0.06 + 0.04 * i), 0.17 + 0.05 * (i % 2), 0.036, Vector3(-24 + 16 * i, 0, (-26 - 8 * (i % 2)) * q))
			"gear":
				f.c(g.leather).ball(Vector3.ZERO, Vector3(0.115, 0.07, 0.12), 11, 5, -0.2).at(Vector3(0.05 * q, 0.03, 0), Vector3(0, 90, 0)).c(g.trim).plate(Figure.gear(0.13, 9), 0.034).pop().c(g.glow, 0.6).ball(Vector3(0.075 * q, 0.03, 0), Vector3(0.02, 0.04, 0.04), 8, 5)
			"stone": f.c(g.main.lightened(0.05)).rock(Vector3(0.02 * q, 0.0, 0), Vector3(0.155, 0.12, 0.15), 0.12, 8).c(g.second).ball(Vector3(0.01 * q, 0.085, 0), Vector3(0.1, 0.035, 0.1), 8, 4)
			"wing":
				for i in 5: f.c(g.trim.lightened(0.07 * i)).at(Vector3(0.02 * q, 0.03, -0.03), Vector3(-34 - 11 * i, 0, (-30 - 13 * i) * q)).leaf(0.36 - 0.045 * i, 0.085, 0.1, 4).pop()
			"flower": f.c(g.second).ball(Vector3.ZERO, Vector3(0.11, 0.055, 0.115), 11, 5, -0.2).at(Vector3(0.02 * q, 0.055, 0.02), Vector3(16, 0, -18 * q)).flower(Vector3.ZERO, 0.14, 6, g.trim, "#f4cf62", 58).pop()
			"shell": f.c(g.trim).at(Vector3.ZERO, Vector3(0, 0, -8 * q)).ball(Vector3.ZERO, Vector3(0.14, 0.09, 0.14), 11, 6, -0.1).c(g.trim.darkened(0.2)).ring(Vector3(0, 0.03, 0), 0.12, 0.01, 14, 4).ring(Vector3(0, 0.06, 0), 0.085, 0.01, 12, 4).pop()
			"bone":
				f.c("#efe6d2").ball(Vector3.ZERO, Vector3(0.12, 0.075, 0.12), 10, 6, -0.2)
				for i in 3: f.sweep([Vector3(0.05 * q, 0.03, -0.06 + 0.06 * i), Vector3(0.14 * q, 0.08, -0.07 + 0.07 * i), Vector3(0.16 * q, 0.19, -0.05 + 0.05 * i)], [0.024, 0.018, 0.003], 6, 1.0, 2)
		f.pop()


static func _cape(g: Figure, k: Color, length: float, width: float, folds: int, k2: Variant = null) -> void:
	var f := g.f
	f.on(P.SWAY, Vector3(0, 1.05, -0.12))
	var rows: Array = []
	var n := 9
	var low := 1.07 - length
	for i in n:
		var v := float(i) / (n - 1)		# 0 hem, 1 collar
		var y := lerpf(low, 1.07, v)
		var half := lerpf(width, 0.17 * g.w, pow(v, 0.7))
		var row := PackedVector3Array()
		var cols := 13
		for j in cols:
			var u := float(j) / (cols - 1) * 2.0 - 1.0
			var back := -0.155 * g.w * g.belly - (1.0 - v) * 0.2 + absf(u) * absf(u) * 0.1 * v
			row.append(Vector3(-u * half, y + 0.03 * absf(u) * v, back + cos(u * PI * folds * 0.5) * 0.036 * (1.0 - v * 0.8)))
		rows.append(row)
	f.c(k)
	f.fade = k2 if k2 != null else k.darkened(0.22)
	f.surface(rows, false, true)
	f.fade = null
	f.c(g.trim).sweep(Array(rows[0]), [0.015, 0.015], 5)
	f.on(P.BODY).c(g.trim).sweep([g.on_body(-64, 1.05, 0.03), g.on_body(0, 1.03, 0.045), g.on_body(64, 1.05, 0.03)], [0.011, 0.011], 5, 1.0, 3)
	for q: int in [-1, 1]: f.ball(g.on_body(58 * q, 1.045, 0.04), Vector3(0.034, 0.034, 0.022), 8, 5)


static func back(g: Figure) -> void:
	var f := g.f
	var kind := g.s("back", "none")
	var bc := Color(g.s("back_col")) if g.o.has("back_col") else g.second
	f.on(P.BODY)
	if kind == "none" and g.e >= 3 and not g.has_x("no_cape"): kind = "cape"
	var z0 := -0.17 * g.w * maxf(1.0, g.belly * 0.95)
	match kind:
		"cape": _cape(g, bc, 0.78 + 0.03 * g.e + 0.3 * maxf(0.0, g.up), 0.3 + 0.02 * g.e, 4)
		"short_cape": _cape(g, bc, 0.42, 0.3, 4)
		"torn_cape": _cape(g, bc, 0.72, 0.34, 6, bc.darkened(0.5))
		"mantle":
			f.c(bc).loft([[0.78, g.sh + 0.12, 0.23 * g.w], [0.9, g.sh + 0.085, 0.215 * g.w], [1.0, g.sh + 0.03, 0.18 * g.w], [1.075, 0.14, 0.13], [1.09, 0.09, 0.09]], 20, 2.0, 0.0, 26.0, 9, 0.045, true)
			f.c(g.trim).ball(g.on_body(0, 1.05, 0.05), Vector3(0.036, 0.036, 0.022), 8, 5)
		"scarf":
			f.c(bc).loft([[1.02, 0.11, 0.105], [1.03, 0.15, 0.142], [1.09, 0.158, 0.15], [1.14, 0.13, 0.125], [1.15, 0.09, 0.09]], 16, 2.0, 0.0, 0.0, 5, 0.03)
			f.on(P.SWAY, Vector3(0, 1.08, -0.13))
			for i in 2 + mini(1, g.e): f.c(bc.lightened(0.09 * i)).sweep([Vector3(0.05 - 0.05 * i, 1.08, -0.13), Vector3(0.1 - 0.12 * i, 0.98, -0.29), Vector3(0.05 - 0.13 * i, 0.78, -0.42 - 0.05 * i), Vector3(0.12 - 0.15 * i, 0.55, -0.5 - 0.04 * i)], [0.03, 0.06, 0.07, 0.058], 6, 0.24, 3)
		"quiver":
			f.at(Vector3(0.07, 0.86, z0 - 0.06), Vector3(-8, 0, -24)).c(g.leather).loft([[-0.24, 0.05, 0.045], [-0.22, 0.062, 0.055], [0.14, 0.076, 0.068]], 12).c(g.trim).ring(Vector3(0, 0.14, 0), 0.075, 0.014, 12, 5).ring(Vector3(0, -0.16, 0), 0.066, 0.011, 12, 4)
			for i in 5 + g.e:
				var p := Vector3(sin(i * 2.4) * 0.04, 0.1, cos(i * 2.4) * 0.035)
				f.c("#dcc79c").rod(p, p + Vector3(0, 0.17, 0), 0.007, 0.007, 4).c([g.second, g.trim, Color("#fff6e0")][i % 3])
				for a: float in [0.0, 120.0, 240.0]: f.at(p + Vector3(0, 0.12, 0), Vector3(0, a, 0)).at(Vector3(0, 0, 0.005), Vector3(18, 0, 0)).leaf(0.1, 0.05, 0.0, 2).pop().pop()
			f.pop()
			g._strap(1)
		"backpack":
			f.at(Vector3(0, 0.84, z0 - 0.09)).c(g.leather).loft([[-0.2, 0.13, 0.07], [-0.17, 0.165, 0.095], [0.06, 0.165, 0.095], [0.13, 0.12, 0.07]], 14, 3.2).c(g.leather.lightened(0.14)).loft([[0.03, 0.17, 0.1], [0.09, 0.172, 0.102], [0.145, 0.12, 0.072], [0.15, 0.02, 0.02]], 14, 3.0).box(Vector3(0, -0.1, -0.095), Vector3(0.17, 0.12, 0.045), 0.9)
			f.c(g.trim).box(Vector3(0, 0.03, -0.106), Vector3(0.04, 0.05, 0.02)).c(g.second).at(Vector3(0, 0.19, 0.0), Vector3(0, 0, 90)).loft([[-0.19, 0.055, 0.055], [-0.18, 0.066, 0.066], [0.18, 0.066, 0.066], [0.19, 0.055, 0.055]], 12).pop()
			f.c(g.metal).rod(Vector3(0.19, -0.13, 0), Vector3(0.21, 0.13, -0.01), 0.013).ball(Vector3(0.21, 0.16, -0.01), Vector3(0.036, 0.05, 0.016), 8, 5).pop()
			for q: int in [-1, 1]: f.c(g.leather.darkened(0.2)).sweep([g.on_body(36 * q, 0.76, 0.024), g.on_body(38 * q, 0.93, 0.03), g.on_body(60 * q, 1.05, 0.03), g.on_body(120 * q, 1.04, 0.03)], [0.022, 0.022], 5, 0.45, 2)
		"wings", "bat_wings":
			for q: int in [-1, 1]:
				f.on(P.WING_L if q < 0 else P.WING_R, Vector3(0.05 * q, 0.96, z0))
				if kind == "wings":
					for i in 7:
						f.c(bc.lightened(0.07 * i)).at(Vector3((0.06 + 0.055 * i) * q, 1.0 + 0.03 * i - 0.004 * i * i, z0 - 0.02), Vector3(-14, 0, (-112 - 12 * (6 - i)) * q)).leaf(0.3 + 0.05 * i, 0.12, 0.06, 4).pop()
					f.c(bc.lightened(0.15)).sweep([Vector3(0.04 * q, 0.95, z0), Vector3(0.2 * q, 1.1, z0 - 0.03), Vector3(0.42 * q, 1.08, z0 - 0.04)], [0.04, 0.045, 0.012], 7, 0.7, 2)
				else:
					var tips := [Vector3(0.62 * q, 1.2, z0 - 0.1), Vector3(0.64 * q, 0.86, z0 - 0.14), Vector3(0.44 * q, 0.64, z0 - 0.14), Vector3(0.18 * q, 0.62, z0 - 0.08)]
					var root := Vector3(0.05 * q, 0.96, z0)
					var el := Vector3(0.3 * q, 1.24, z0 - 0.05)
					f.c(bc.darkened(0.3)).sweep([root, el], [0.03, 0.022], 6)
					for t: Vector3 in tips: f.sweep([el, t], [0.018, 0.005], 5)
					for i in 3:
						var row := [PackedVector3Array([tips[i + 1], (tips[i] + tips[i + 1]) * 0.5 * 0.88 + el * 0.12, tips[i]]), PackedVector3Array([el, el, el])]
						f.c(bc).surface(row, false, true)
		"fairy":
			for q: int in [-1, 1]:
				f.on(P.WING_L if q < 0 else P.WING_R, Vector3(0.03 * q, 0.95, z0 - 0.02)).c(g.glow.lightened(0.2), 0.4)
				f.at(Vector3(0.03 * q, 0.97, z0 - 0.02), Vector3(0, 18 * q, -46 * q)).leaf(0.62, 0.3, 0.06, 6).pop().at(Vector3(0.03 * q, 0.92, z0 - 0.02), Vector3(0, 18 * q, -118 * q)).leaf(0.42, 0.22, 0.06, 5).pop()
		"banner":
			f.c(g.leather).rod(Vector3(-0.1, 0.62, z0 - 0.04), Vector3(-0.16, 2.02, z0 - 0.08), 0.018, 0.015, 7).c(g.trim).ball(Vector3(-0.16, 2.04, z0 - 0.08), 0.034, 8, 5).rod(Vector3(-0.17, 1.95, z0 - 0.08), Vector3(0.24, 1.95, z0 - 0.08), 0.012)
			f.on(P.SWAY, Vector3(0.05, 1.95, z0 - 0.08))
			var rows: Array = []
			for i in 5:
				var row := PackedVector3Array()
				for j in 5: row.append(Vector3(0.23 - 0.095 * j, 1.5 + 0.11 * i - (0.09 if i == 0 and j % 2 == 0 else 0.0), z0 - 0.09 + 0.02 * sin(j * 1.8 + i)))
				rows.append(row)
			f.c(bc).surface(rows, false, true).at(Vector3(0.04, 1.75, z0 - 0.058)).c(g.trim, 0.15); g.emblem_shape(g.s("emblem", "star"), 0.1, 0.012); f.pop()
		"barrel": f.at(Vector3(0, 0.82, z0 - 0.13)).c(g.leather).loft([[-0.19, 0.1, 0.1], [0, 0.14, 0.14], [0.19, 0.1, 0.1], [0.192, 0.0001, 0.0001]], 14).c(g.metal).ring(Vector3(0, 0.1, 0), 0.128, 0.013, 16, 4).ring(Vector3(0, -0.1, 0), 0.128, 0.013, 16, 4).c(g.trim).at(Vector3(0, -0.06, -0.13), Vector3(-90, 0, 0)).lathe([Vector2(0.024, 0), Vector2(0.018, 0.06), Vector2(0, 0.06)], 7).pop().pop()
		"tanks":
			for q: int in [-1, 1]: f.at(Vector3(0.095 * q, 0.84, z0 - 0.08)).c(g.trim).loft([[-0.2, 0.02, 0.02], [-0.17, 0.075, 0.075], [0.13, 0.075, 0.075], [0.18, 0.02, 0.02]], 12).c(g.glow, 0.7).loft([[-0.08, 0.078, 0.078], [0.05, 0.078, 0.078]], 12).c(g.metal).rod(Vector3(0, 0.17, 0), Vector3(0, 0.23, 0), 0.02).pop().c(g.metal).sweep([Vector3(0.095 * q, 1.07, z0 - 0.08), Vector3(0.18 * q, 1.12, z0 + 0.02), Vector3((g.sh + 0.04) * q, 1.02, 0.02)], [0.017, 0.017], 6, 1.0, 3)
		"crystals":
			for i in 6: f.c(g.glow, 0.4).crystal(Vector3(-0.15 + 0.06 * i, 0.84 + 0.05 * (i % 2), z0), 0.3 + 0.13 * ((i * 2) % 3), 0.055, Vector3(-38 - 8 * (i % 3), 0, 34 - 13.6 * i))
		"shell":
			f.at(Vector3(0, 0.84, z0 + 0.03), Vector3(-90, 0, 0)).c(bc).loft([[0.0, 0.25 * g.w, 0.3], [0.06, 0.24 * g.w, 0.285], [0.15, 0.17 * g.w, 0.2], [0.2, 0.0001, 0.0001]], 16).c(g.trim).at(Vector3.ZERO, Vector3.ZERO, Vector3(g.w, 1, 1.18)).ring(Vector3(0, 0.01, 0), 0.25, 0.028, 20, 5).pop()
			for i in 7:
				var a := i * TAU / 6.0
				f.c(bc.lightened(0.15)).ball(Vector3(sin(a) * 0.13 * g.w, 0.13, cos(a) * 0.16) if i < 6 else Vector3(0, 0.195, 0), Vector3(0.062, 0.02, 0.066), 6, 4)
			f.pop()
		"scrolls":
			for i in 5: f.at(Vector3(-0.12 + 0.06 * i, 0.9 + 0.03 * (i % 2), z0 - 0.06 - 0.03 * (i % 2)), Vector3(-8, 0, 14 - 7 * i)).c("#f3e4c2").rod(Vector3(0, -0.2, 0), Vector3(0, 0.21, 0), 0.034, 0.034, 9).c([g.trim, bc, g.glow][i % 3]).ring(Vector3(0, 0.05, 0), 0.036, 0.009, 9, 4).pop()
			g._strap(-1)
		"books": for i in 4: f.at(Vector3(0.012 * (i % 2), 0.7 + 0.085 * i, z0 - 0.09), Vector3(0, 9 * (i % 3) - 8, 0)).c([bc, g.trim, g.main, g.leather][i]).box(Vector3.ZERO, Vector3(0.29, 0.075, 0.18)).c("#fbf3df").box(Vector3(0, 0, -0.008), Vector3(0.27, 0.052, 0.182)).pop()
		"lantern_pole":
			f.c(g.leather).sweep([Vector3(0.1, 0.62, z0 - 0.04), Vector3(0.13, 1.5, z0 - 0.07), Vector3(0.18, 1.9, z0 - 0.02), Vector3(0.3, 1.94, z0 + 0.1)], [0.02, 0.018, 0.014, 0.01], 7, 1.0, 2).at(Vector3(0.3, 1.94, z0 + 0.1))
			FigureArms._held(g, "lantern")
			f.pop()
		"gear": f.on(P.SPIN_Z, Vector3(0, 0.92, z0 - 0.07)).at(Vector3(0, 0.92, z0 - 0.07)).c(g.trim).plate(Figure.gear(0.25 + 0.02 * g.e, 12), 0.045).c(g.metal).at(Vector3(0, 0, -0.02), Vector3(90, 0, 0)).ring(Vector3.ZERO, 0.13, 0.024, 18, 5).pop().c(g.glow, 0.7).ball(Vector3(0, 0, -0.03), Vector3(0.055, 0.055, 0.03), 9, 5).pop()
		"sun_disc":
			f.on(P.SPIN_Z, Vector3(0, 1.28, z0 - 0.16)).at(Vector3(0, 1.28, z0 - 0.16)).c(g.trim, 0.2).at(Vector3.ZERO, Vector3(90, 0, 0)).ring(Vector3.ZERO, 0.42, 0.022, 26, 5).pop()
			for i in 12: f.at(Vector3.ZERO, Vector3(0, 0, 30 * i)).plate([Vector2(-0.034, 0.44), Vector2(0.034, 0.44), Vector2(0, 0.62 if i % 2 == 0 else 0.54)], 0.02).pop()
			f.pop()
		"clock":
			f.on(P.SPIN_Z, Vector3(0, 1.3, z0 - 0.18)).at(Vector3(0, 1.3, z0 - 0.18), Vector3(90, 0, 0)).c(g.trim, 0.2).ring(Vector3.ZERO, 0.5 + 0.02 * g.e, 0.018, 28, 5).ring(Vector3.ZERO, 0.41 + 0.02 * g.e, 0.01, 26, 4)
			for i in 12: f.rod(Vector3(sin(i * PI / 6.0) * 0.42, 0, cos(i * PI / 6.0) * 0.42), Vector3(sin(i * PI / 6.0) * (0.49 if i % 3 == 0 else 0.46), 0, cos(i * PI / 6.0) * (0.49 if i % 3 == 0 else 0.46)), 0.013 if i % 3 == 0 else 0.008, 0.013 if i % 3 == 0 else 0.008, 5)
			f.pop()
		"swords":
			for q: int in [-1, 1]:
				f.at(Vector3(0.02 * q, 0.86, z0 - 0.05 - 0.02 * q), Vector3(0, 0, 146 * q))
				FigureArms.weapon(g, "sword")
				f.pop()
		"plant":
			f.at(Vector3(0, 0.76, z0 - 0.12)).c("#b0704a").loft([[-0.12, 0.1, 0.09], [0.08, 0.14, 0.125], [0.085, 0.158, 0.142], [0.13, 0.158, 0.142], [0.135, 0.12, 0.11]], 14)
			for i in 7: f.c(Color("#7fae5c").lightened(0.06 * (i % 3))).at(Vector3(0, 0.12, 0), Vector3(0, 51.4 * i, 0)).at(Vector3.ZERO, Vector3(20 + 11 * (i % 3), 0, 0)).leaf(0.52 - 0.05 * (i % 3), 0.16, 0.45, 5).pop().pop()
			f.flower(Vector3(0.03, 0.48, 0.02), 0.13, 6, g.trim, "#f4cf62", 55).pop()
		"mortar":
			f.at(Vector3(-0.1, 1.0, z0 - 0.02), Vector3(26, 0, 8)).c(g.metal.darkened(0.25)).lathe([Vector2(0, -0.3), Vector2(0.12, -0.27), Vector2(0.145, -0.05), Vector2(0.12, 0.34), Vector2(0.165, 0.44), Vector2(0.168, 0.49), Vector2(0.11, 0.49), Vector2(0.09, 0.3), Vector2(0, 0.3)], 14).c(g.trim).ring(Vector3(0, 0.05, 0), 0.142, 0.02, 14, 5).ring(Vector3(0, 0.24, 0), 0.13, 0.018, 14, 5).c(g.glow, 0.8).ball(Vector3(0, 0.34, 0), Vector3(0.085, 0.05, 0.085), 9, 5).pop()
			g._strap(1)


static func tail(g: Figure, race: String, fur: Color, tip: Color) -> void:
	var f := g.f
	f.pop()		# leave the head frame
	var hip := Vector3(0, 0.6, -0.14 * g.w)
	f.on(P.TAIL, hip).c(fur)
	match race:
		"foxkin", "wolfkin":
			f.sweep([hip, Vector3(0.04, 0.55, -0.3), Vector3(0.1, 0.62, -0.48), Vector3(0.12, 0.82, -0.56), Vector3(0.09, 0.98, -0.52)], [0.034, 0.075, 0.118, 0.1, 0.04], 10, 1.0, 3)
			f.c(tip if race == "foxkin" else fur.darkened(0.3)).sweep([Vector3(0.118, 0.84, -0.56), Vector3(0.098, 0.97, -0.525), Vector3(0.06, 1.08, -0.47)], [0.088, 0.075, 0.004], 9, 1.0, 2)
		"mousekin": f.c(Color("#e3a598")).sweep([hip, Vector3(0.06, 0.42, -0.3), Vector3(0.18, 0.3, -0.42), Vector3(0.3, 0.4, -0.46), Vector3(0.34, 0.56, -0.42)], [0.02, 0.017, 0.012, 0.004], 6, 1.0, 3)
		"otterkin": f.sweep([hip, Vector3(0, 0.42, -0.28), Vector3(0.02, 0.22, -0.44), Vector3(0.04, 0.12, -0.62)], [0.075, 0.07, 0.05, 0.015], 9, 0.7, 2)
		_: f.sweep([hip, Vector3(0.05, 0.5, -0.27), Vector3(0.14, 0.62, -0.42), Vector3(0.12, 0.84, -0.46), Vector3(0.04, 0.94, -0.42)], [0.032, 0.036, 0.034, 0.018], 8, 1.0, 3)
	f.at(Vector3(0, 1.42 + 0.02 * (g.hs - 1.0), 0.012), Vector3.ZERO, g.hs)


# --- companions ---------------------------------------------------------------------------------------------------

## A small animal or machine beside the fighter.
static func companion(g: Figure) -> void:
	if not g.o.has("pet"): return
	var f := g.f
	var kind := g.s("pet")
	var k := Color(g.s("pet_col", "#d9824a"))
	var k2 := Color(g.s("pet_col2", "#fff0da"))
	var z := 0.95 + 0.09 * g.e
	var p := Vector3(-0.56 - 0.04 * g.e, 0, 0.2)
	if kind in ["hawk", "owl", "bee", "drone", "sprite", "moth", "ghost", "fish"]:
		f.at(Vector3(-0.5, 1.42 + g.up, -0.02), Vector3(0, 12, 0), z)
		_flyer(g, kind, k, k2)
	else:
		f.at(p, Vector3(0, 6, 0), z)
		beast(f, kind, k, k2, g.glow)
	f.pop()


## A summoned helper on its own, about as tall as a fighter's waist.
static func helper(kind: String) -> Forge:
	var c: Array = {"wolf": ["#7f8aa0", "#e4e8ee"], "fox": ["#e0793f", "#fff1dc"], "owl": ["#a8865c", "#f0e2c8"], "sprite": ["#b8e0f8", "#fff6d8"], "beetle": ["#4f8a7a", "#d8c060"], "frog": ["#86b04a", "#e8f0b8"],
		"bear": ["#8a6040", "#d8b890"], "bee": ["#f0b840", "#fff8e0"], "ghost": ["#e0d8f4", "#c8b8f0"], "dragon": ["#c05a44", "#f4d08a"], "drone": ["#b8c0c4", "#ffd070"]}.get(kind, ["#d9824a", "#fff0da"])
	var g := Figure.new()
	g.f = Forge.new(hash(kind))
	g.metal = Color("#b8b0a0")
	g.trim = Color("#e2b14a")
	g.glow = Color("#bfe8ff") if kind != "ghost" else Color("#dcc8ff")
	if kind in ["owl", "bee", "sprite", "ghost", "drone"]:
		g.f.at(Vector3(0, 0.72, 0), Vector3.ZERO, 1.75)
		_flyer(g, kind, Color(c[0]), Color(c[1]))
	else:
		g.f.at(Vector3.ZERO, Vector3.ZERO, 1.45)
		beast(g.f, kind, Color(c[0]), Color(c[1]), g.glow)
	g.f.pop()
	return g.f.soft_shade(0.2).ground_shade(0.4, 0.14)


static func _flyer(g: Figure, kind: String, k: Color, k2: Color) -> void:
	var f := g.f
	f.on(P.FLOAT, Vector3(0.7, 0, 0))
	match kind:
		"hawk", "owl":
			f.c(k).sweep([Vector3(0, 0.0, -0.15), Vector3(0, 0.0, 0.0), Vector3(0, 0.05, 0.1)], [0.03, 0.082, 0.07], 9, 1.0, 2).c(k2).ball(Vector3(0, 0.085, 0.13), Vector3(0.07, 0.066, 0.066), 10, 6).c("#e2a23c").sweep([Vector3(0, 0.08, 0.185), Vector3(0, 0.06, 0.235)], [0.02, 0.003], 6)
			for q: int in [-1, 1]:
				f.c("#1d1719").ball(Vector3(0.042 * q, 0.1, 0.178), 0.014, 6, 4)
				f.on(P.WING_L if q < 0 else P.WING_R, Vector3(0.05 * q, 0.03, 0))
				for i in 5: f.c(k.lightened(0.07 * i)).at(Vector3(0.05 * q, 0.04, 0.05 - 0.03 * i), Vector3(-90 + 10 * i, 0, 0)).at(Vector3.ZERO, Vector3(0, 0, (-84 - 9 * i) * q)).leaf(0.33 - 0.035 * i, 0.09, 0.08, 4).pop().pop()
				f.on(P.FLOAT, Vector3(0.7, 0, 0))
			for i in 3: f.c(k.darkened(0.1)).at(Vector3(0, 0, -0.14), Vector3(-96, 0, -16 + 16 * i)).leaf(0.18, 0.06, 0.0, 3).pop()
		"bee", "moth":
			for i in 4: f.c([k, Color("#3a302c")][i % 2] if kind == "bee" else k.lightened(0.08 * i)).ball(Vector3(0, 0, 0.09 - 0.06 * i), Vector3(0.075 - 0.008 * absf(i - 1), 0.075 - 0.008 * absf(i - 1), 0.05), 9, 6)
			f.c("#1d1719").ball(Vector3(-0.04, 0.02, 0.135), 0.018, 6, 4).ball(Vector3(0.04, 0.02, 0.135), 0.018, 6, 4)
			for q: int in [-1, 1]: f.on(P.WING_L if q < 0 else P.WING_R, Vector3(0.02 * q, 0.06, 0)).c(k2, 0.3).at(Vector3(0.02 * q, 0.06, 0.02), Vector3(-60, 0, -52 * q)).leaf(0.3 if kind == "moth" else 0.22, 0.17 if kind == "moth" else 0.11, 0.1, 4).pop()
		"drone":
			f.c(g.metal).loft([[-0.07, 0.04, 0.04], [-0.05, 0.1, 0.1], [0.04, 0.11, 0.11], [0.08, 0.05, 0.05], [0.085, 0.0001, 0.0001]], 14).c(g.trim).ring(Vector3(0, 0.0, 0), 0.112, 0.014, 16, 5).c(g.glow, 1.0).ball(Vector3(0, 0.0, 0.1), Vector3(0.042, 0.042, 0.02), 9, 5).c(g.metal).rod(Vector3(0, 0.08, 0), Vector3(0, 0.15, 0), 0.01)
			f.on(P.SPIN_Y, Vector3(0, 0.15, 0)).c(g.trim)
			for i in 3: f.at(Vector3(0, 0.15, 0), Vector3(0, 120 * i, 0)).box(Vector3(0, 0, 0.1), Vector3(0.036, 0.008, 0.19)).pop()
		"fish":
			f.c(k).sweep([Vector3(0, 0, -0.14), Vector3(0, 0, 0.0), Vector3(0, 0, 0.13)], [0.015, 0.09, 0.035], 10, 1.0, 3, Vector3.UP).c(k2)
			f.at(Vector3(0, 0, -0.13), Vector3(-90, 0, 0)).at(Vector3.ZERO, Vector3(0, 90, 32)).leaf(0.14, 0.09, 0, 3).pop().at(Vector3.ZERO, Vector3(0, 90, -32)).leaf(0.14, 0.09, 0, 3).pop().pop()
			for q: int in [-1, 1]: f.c("#1d1719").ball(Vector3(0.06 * q, 0.02, 0.075), 0.015, 6, 4)
		_:
			f.c(g.glow, 0.7).ball(Vector3.ZERO, 0.075, 11, 7).sweep([Vector3(0, -0.02, -0.02), Vector3(0, -0.13, -0.04), Vector3(0.03, -0.22, -0.02)], [0.062, 0.04, 0.004], 8, 1.0, 2).c("#2a2230").ball(Vector3(-0.026, 0.01, 0.068), Vector3(0.011, 0.018, 0.008), 6, 4).ball(Vector3(0.026, 0.01, 0.068), Vector3(0.011, 0.018, 0.008), 6, 4)
			for q: int in [-1, 1]: f.on(P.WING_L if q < 0 else P.WING_R, Vector3(0.03 * q, 0.02, -0.03)).c(k2, 0.5).at(Vector3(0.03 * q, 0.02, -0.04), Vector3(0, 0, -58 * q)).leaf(0.2, 0.1, 0.1, 4).pop()


## Four-legged or crawling animals; feet at y = 0, looking at +Z.
static func beast(f: Forge, kind: String, k: Color, k2: Color, glow: Color) -> void:
	var dark := Color("#2c2224")
	match kind:
		"turtle", "snail", "beetle":
			f.on(P.BODY)
			if kind == "turtle":
				f.c(k2).sweep([Vector3(0, 0.12, 0.17), Vector3(0, 0.2, 0.3), Vector3(0, 0.25, 0.38)], [0.05, 0.05, 0.068], 9, 1.0, 2)
				f.c(k).loft([[0.08, 0.2, 0.24], [0.14, 0.21, 0.25], [0.25, 0.15, 0.18], [0.31, 0.0001, 0.0001]], 14)
				for i in 7: f.c(k.lightened(0.16)).ball(Vector3(sin(i * 1.047) * 0.12, 0.225, cos(i * 1.047) * 0.145) if i < 6 else Vector3(0, 0.3, 0), Vector3(0.05, 0.022, 0.05), 6, 4)
			elif kind == "snail":
				f.c(k2).sweep([Vector3(0, 0.04, -0.3), Vector3(0, 0.05, 0.0), Vector3(0, 0.08, 0.2), Vector3(0, 0.24, 0.3)], [0.015, 0.09, 0.08, 0.055], 9, 0.8, 2)
				f.at(Vector3(0, 0.27, -0.04)).c(k)
				f.fade = k.darkened(0.3)
				f.sweep([Vector3(0, -0.17, -0.02), Vector3(0, 0.0, -0.17), Vector3(0, 0.16, 0.0), Vector3(0, 0.03, 0.12), Vector3(0, -0.07, 0.03), Vector3(0.04, 0.0, -0.04)], [0.12, 0.14, 0.12, 0.09, 0.06, 0.03], 9, 1.0, 3)
				f.fade = null
				f.pop()
				for q: int in [-1, 1]: f.c(k2).sweep([Vector3(0.03 * q, 0.27, 0.31), Vector3(0.06 * q, 0.4, 0.36)], [0.013, 0.01], 5).c(dark).ball(Vector3(0.06 * q, 0.41, 0.365), 0.02, 6, 4)
			else:
				f.c(k).loft([[0.08, 0.15, 0.2], [0.15, 0.18, 0.23], [0.25, 0.12, 0.16], [0.3, 0.0001, 0.0001]], 14).c(k.darkened(0.3)).sweep([Vector3(0, 0.29, -0.12), Vector3(0, 0.3, 0.05)], [0.007, 0.007], 4).c(dark).ball(Vector3(0, 0.14, 0.24), Vector3(0.1, 0.075, 0.075), 9, 6).sweep([Vector3(0, 0.17, 0.3), Vector3(0, 0.27, 0.4), Vector3(0, 0.38, 0.38)], [0.024, 0.02, 0.004], 6, 1.0, 2)
			if kind != "snail":
				for x: int in [-1, 1]:
					for i in 2 if kind == "turtle" else 3:
						f.on(P.LEG_L if (i + (1 if x > 0 else 0)) % 2 == 0 else P.LEG_R, Vector3(0.15 * x, 0.12, -0.12 + 0.13 * i * (2 if kind == "turtle" else 1))).c(k2 if kind == "turtle" else dark).sweep([Vector3(0.13 * x, 0.12, -0.12 + 0.12 * i * (2 if kind == "turtle" else 1)), Vector3(0.21 * x, 0.09, -0.12 + 0.12 * i * (2 if kind == "turtle" else 1)), Vector3(0.21 * x, 0.015, -0.1 + 0.12 * i * (2 if kind == "turtle" else 1))], [0.045, 0.036, 0.03] if kind == "turtle" else [0.022, 0.018, 0.01], 6)
				f.on(P.BODY)
			for q: int in [-1, 1]:
				if kind == "turtle": f.c(dark).ball(Vector3(0.042 * q, 0.27, 0.42), 0.014, 6, 4)
				if kind == "beetle": f.c(glow, 0.8).ball(Vector3(0.05 * q, 0.16, 0.3), 0.018, 6, 4)
		"slime", "frog":
			f.on(P.BODY)
			if kind == "slime": f.c(k, 0.25).loft([[0.0, 0.17, 0.17], [0.06, 0.2, 0.2], [0.17, 0.16, 0.16], [0.26, 0.07, 0.07], [0.29, 0.0001, 0.0001]], 14).c(k.lightened(0.5), 0.5).ball(Vector3(-0.06, 0.2, 0.1), Vector3(0.028, 0.036, 0.02), 6, 4)
			else:
				f.c(k).loft([[0.03, 0.12, 0.13], [0.1, 0.16, 0.17], [0.2, 0.12, 0.12, 0, 0.04], [0.26, 0.05, 0.06, 0, 0.05], [0.265, 0.0001, 0.0001, 0, 0.05]], 12).c(k2).ball(Vector3(0, 0.1, 0.1), Vector3(0.1, 0.07, 0.08), 9, 5)
				for q: int in [-1, 1]: f.c(k).ball(Vector3(0.075 * q, 0.25, 0.09), 0.044, 8, 5).on(P.LEG_L if q < 0 else P.LEG_R, Vector3(0.13 * q, 0.1, -0.04)).c(k.darkened(0.08)).sweep([Vector3(0.13 * q, 0.09, -0.08), Vector3(0.2 * q, 0.12, 0.0), Vector3(0.18 * q, 0.02, 0.07)], [0.05, 0.04, 0.026], 7, 1.0, 2).on(P.BODY)
			var ez := 0.17 if kind == "slime" else 0.125
			var ey := 0.14 if kind == "slime" else 0.26
			for q: int in [-1, 1]: f.c(dark).ball(Vector3((0.062 if kind == "slime" else 0.082) * q, ey, ez), Vector3(0.018, 0.026, 0.012), 7, 5)
			f.sweep([Vector3(-0.035, 0.085, 0.19), Vector3(0, 0.075, 0.195), Vector3(0.035, 0.085, 0.19)], [0.004, 0.006, 0.004], 4)
		_:
			# fox, wolf, cat, hare, boar, bear, deer, dragon, badger
			var big: float = {"wolf": 1.16, "bear": 1.25, "boar": 1.05, "deer": 1.12, "hare": 0.8, "cat": 0.84, "dragon": 1.1}.get(kind, 0.95)
			f.at(Vector3.ZERO, Vector3.ZERO, big)
			var fat: float = {"bear": 1.4, "boar": 1.35, "badger": 1.2, "deer": 0.92}.get(kind, 1.0)
			var leg: float = {"deer": 0.38, "boar": 0.2, "badger": 0.17, "bear": 0.22}.get(kind, 0.26)
			var by := leg + 0.1 * fat
			f.on(P.BODY).c(k).sweep([Vector3(0, by, -0.25), Vector3(0, by + 0.01, -0.08), Vector3(0, by + 0.02, 0.1), Vector3(0, by + 0.05, 0.2)], [0.07 * fat, 0.115 * fat, 0.12 * fat, 0.08 * fat], 11, 1.0, 2)
			f.c(k2).ball(Vector3(0, by - 0.015, 0.17), Vector3(0.085 * fat, 0.1 * fat, 0.08), 10, 6)
			for x: int in [-1, 1]:
				for z: int in [-1, 1]:
					var top := Vector3(0.07 * x * fat, by - 0.02, 0.13 * z - 0.02)
					f.on(P.LEG_L if x * z > 0 else P.LEG_R, top).c(k).sweep([top, top + Vector3(0.008 * x, -leg * 0.5, -0.015 * z), Vector3(top.x + 0.008 * x, 0.035, top.z + 0.01)], [0.055 * fat, 0.036, 0.028], 7, 1.0, 2).c(k.darkened(0.45)).ball(Vector3(top.x + 0.008 * x, 0.022, top.z + 0.025), Vector3(0.032, 0.022, 0.042), 7, 4)
			var hy := by + 0.17 + (0.13 if kind == "deer" else 0.0)
			var hz := 0.27
			f.on(P.BODY).c(k).sweep([Vector3(0, by + 0.04, 0.15), Vector3(0, hy, hz - 0.02)], [0.085 * fat, 0.075], 9)
			f.ball(Vector3(0, hy, hz), Vector3(0.115, 0.105, 0.11), 12, 8)
			var sn: float = {"cat": 0.05, "hare": 0.05, "bear": 0.08, "badger": 0.1}.get(kind, 0.12)
			f.c(k2 if kind != "boar" else k.lightened(0.12)).sweep([Vector3(0, hy - 0.03, hz + 0.06), Vector3(0, hy - 0.045, hz + 0.08 + sn)], [0.062, 0.036 if kind != "boar" else 0.05], 9, 0.85)
			f.c(dark if kind != "boar" else Color("#d98f86")).ball(Vector3(0, hy - 0.028, hz + 0.09 + sn), Vector3(0.021, 0.016, 0.014) * (1.0 if kind != "boar" else 1.9), 7, 4)
			for q: int in [-1, 1]:
				f.c(dark).ball(Vector3(0.052 * q, hy + 0.025, hz + 0.097), Vector3(0.0165, 0.022, 0.012), 7, 5).c("#ffffff", 0.7).ball(Vector3(0.052 * q + 0.005, hy + 0.033, hz + 0.107), 0.0055, 4, 3)
				match kind:
					"hare": f.c(k).sweep([Vector3(0.045 * q, hy + 0.08, hz - 0.02), Vector3(0.07 * q, hy + 0.2, hz - 0.05), Vector3(0.075 * q, hy + 0.31, hz - 0.09)], [0.024, 0.036, 0.008], 7, 0.5, 2)
					"bear", "badger", "boar": f.c(k.darkened(0.1)).ball(Vector3(0.08 * q, hy + 0.085, hz - 0.02), Vector3(0.036, 0.04, 0.022), 8, 5)
					"dragon": f.c(glow).sweep([Vector3(0.05 * q, hy + 0.08, hz - 0.02), Vector3(0.08 * q, hy + 0.16, hz - 0.09)], [0.022, 0.003], 6)
					_: f.c(k).at(Vector3(0.066 * q, hy + 0.075, hz - 0.01), Vector3(-6, 0, -17 * q)).loft([[0, 0.042, 0.026], [0.06, 0.028, 0.016], [0.115, 0.002, 0.002]], 8).pop().c(k2.lerp(Color("#e8a090"), 0.4)).at(Vector3(0.066 * q, hy + 0.08, hz + 0.008), Vector3(-6, 0, -17 * q)).loft([[0, 0.024, 0.012], [0.08, 0.002, 0.002]], 6).pop()
				if kind == "boar": f.c("#fff6e2").sweep([Vector3(0.045 * q, hy - 0.06, hz + 0.15), Vector3(0.075 * q, hy - 0.04, hz + 0.19), Vector3(0.07 * q, hy + 0.02, hz + 0.19)], [0.012, 0.01, 0.002], 5)
				if kind == "deer": f.c("#d8c096").sweep([Vector3(0.04 * q, hy + 0.09, hz - 0.02), Vector3(0.1 * q, hy + 0.23, hz - 0.05), Vector3(0.08 * q, hy + 0.36, hz)], [0.014, 0.011, 0.003], 5, 1.0, 2).sweep([Vector3(0.09 * q, hy + 0.21, hz - 0.045), Vector3(0.17 * q, hy + 0.29, hz + 0.01)], [0.01, 0.003], 5)
				if kind == "dragon":
					f.on(P.WING_L if q < 0 else P.WING_R, Vector3(0.05 * q, by + 0.1, 0.0)).c(k2).surface([PackedVector3Array([Vector3(0.05 * q, by + 0.08, -0.16), Vector3(0.26 * q, by + 0.1, -0.22), Vector3(0.42 * q, by + 0.2, -0.12)]), PackedVector3Array([Vector3(0.05 * q, by + 0.1, 0.08), Vector3(0.22 * q, by + 0.28, 0.02), Vector3(0.42 * q, by + 0.22, -0.1)])], false, true).on(P.BODY)
			if kind == "badger": f.c("#fff6e2").sweep([Vector3(0, hy + 0.02, hz + 0.1), Vector3(0, hy + 0.1, hz + 0.02), Vector3(0, hy + 0.06, hz - 0.1)], [0.012, 0.024, 0.012], 5, 0.5, 2)
			# tail
			var t0 := Vector3(0, by + 0.03, -0.27)
			f.on(P.TAIL, t0).c(k)
			match kind:
				"fox", "wolf": f.sweep([t0, t0 + Vector3(0, 0.05, -0.14), t0 + Vector3(0, 0.17, -0.24)], [0.03, 0.068, 0.062], 9, 1.0, 2).c(k2 if kind == "fox" else k.darkened(0.25)).sweep([t0 + Vector3(0, 0.16, -0.235), t0 + Vector3(0, 0.28, -0.24)], [0.062, 0.004], 8)
				"cat": f.sweep([t0, t0 + Vector3(0, 0.06, -0.13), t0 + Vector3(0, 0.24, -0.16), t0 + Vector3(0, 0.33, -0.08)], [0.024, 0.024, 0.022, 0.012], 7, 1.0, 3)
				"dragon": f.sweep([t0, t0 + Vector3(0, -0.06, -0.15), t0 + Vector3(0.06, -0.12, -0.3), t0 + Vector3(0.14, -0.08, -0.4)], [0.06, 0.045, 0.025, 0.004], 8, 1.0, 3).c(glow).at(t0 + Vector3(0.14, -0.08, -0.4), Vector3(-70, 0, 0)).leaf(0.12, 0.09, 0.0, 3).pop()
				"boar": f.sweep([t0, t0 + Vector3(0.02, 0.05, -0.06), t0 + Vector3(-0.01, 0.0, -0.1)], [0.012, 0.01, 0.006], 5, 1.0, 2)
				_: f.c(k2).ball(t0 + Vector3(0, 0.03, -0.02), 0.052, 8, 6)
			f.pop()
