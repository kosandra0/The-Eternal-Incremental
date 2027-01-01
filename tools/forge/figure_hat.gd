class_name FigureHat
extends RefCounted
## Everything worn on the head. Origin is the head centre.

const P := Forge.P


static func on_head(a: float, y: float, off: float = 0.0) -> Vector3:
	return FigureHead.on_head(a, y, off)


## Hat made of rings [radius, height], tilted and pushed back a little.
static func _lathe(f: Forge, k: Color, pts: Array, tilt: Vector3 = Vector3(-6, 0, 4), seg: int = 18, p: Vector3 = Vector3(0, 0, -0.01)) -> void:
	f.at(p, tilt).c(k).lathe(pts.map(func(q: Array) -> Vector2: return Vector2(q[0], q[1])), seg).pop()


static func make(g: Figure, kind: String) -> void:
	var f := g.f
	var k := Color(g.s("hat_col")) if g.o.has("hat_col") else g.second
	var m := g.metal
	match kind:
		"hood":
			f.c(k)
			var ed := FigureHead.cap(g, 0.07, -0.33, 0.2, 58.0, 22, 0.05, true)
			FigureHead.rim(g, ed, g.trim, 0.02)
			f.c(k.darkened(0.06)).sweep([Vector3(0, 0.27, -0.13), Vector3(0, 0.27, -0.3), Vector3(0, 0.17, -0.46)], [0.17, 0.12, 0.012], 9, 0.8, 2, Vector3.UP)
			f.on(P.BODY).c(k).loft([[-0.52, 0.27 * g.w, 0.225 * g.w], [-0.42, 0.25 * g.w, 0.2 * g.w], [-0.34, 0.16, 0.15], [-0.3, 0.12, 0.12]], 18, 2.1, 0.0, 0.0, 8, 0.05, true)
		"wizard":
			var pts := [Vector3(0, 0.1, -0.02), Vector3(0.0, 0.36, -0.05), Vector3(0.04, 0.58, -0.12), Vector3(0.13, 0.72, -0.24)]
			f.at(Vector3(0, 0.0, -0.01), Vector3(-7, 0, 0)).c(k).loft([[0.095, 0.29, 0.3], [0.085, 0.4, 0.41], [0.1, 0.5, 0.5], [0.118, 0.5, 0.5], [0.125, 0.4, 0.41], [0.15, 0.295, 0.3], [0.24, 0.262, 0.265]], 22, 2.0, 0.0, 0.0, 5, 0.03)
			f.sweep([Vector3(0, 0.2, -0.01), Vector3(0, 0.36, -0.03), Vector3(0.03, 0.56, -0.08), Vector3(0.1, 0.7, -0.2)], [0.272, 0.2, 0.1, 0.012], 14, 1.0, 3)
			f.c(g.trim).loft([[0.15, 0.297, 0.302], [0.155, 0.308, 0.313], [0.2, 0.296, 0.3], [0.205, 0.28, 0.285]], 20).at(Vector3(0, 0.175, 0.31)).c(g.glow, 0.3)
			g.emblem_shape(g.s("emblem", "star"), 0.055, 0.02)
			f.pop().pop()
		"wide":
			_lathe(f, k, [[0.3, 0.115], [0.5, 0.075], [0.52, 0.09], [0.3, 0.145], [0.27, 0.2], [0.245, 0.31], [0.17, 0.365], [0, 0.37]])
			_lathe(f, g.trim, [[0.293, 0.142], [0.306, 0.15], [0.292, 0.195], [0.27, 0.2]])
			f.c(g.trim.lightened(0.2)).at(Vector3(0.24, 0.17, 0.08), Vector3(-24, 0, -34)).leaf(0.42, 0.1, 0.35, 5).pop()
		"straw":
			_lathe(f, k, [[0.25, 0.09], [0.55, 0.04], [0.56, 0.055], [0.3, 0.22], [0.0, 0.42]], Vector3(-6, 0, 0))
			f.at(Vector3.ZERO, Vector3(-6, 0, 0)).c(k.darkened(0.14))
			for r: Array in [[0.44, 0.13], [0.31, 0.215], [0.17, 0.305]]: f.ring(Vector3(0, r[1], 0), r[0], 0.008, 20, 4)
			f.pop()
			for q: int in [-1, 1]: f.c(g.trim).sweep([on_head(70 * q, 0.09, 0.03), on_head(64 * q, -0.12, 0.02), Vector3(0.02 * q, -0.29, 0.13)], [0.01, 0.01], 4, 1.0, 2)
		"cap", "beret":
			f.c(k).ball(Vector3(0.05, 0.215, -0.02), Vector3(0.36, 0.115, 0.34), 16, 6).c(g.trim).loft([[0.115, 0.285, 0.288, 0, -0.008], [0.12, 0.302, 0.304, 0, -0.008], [0.165, 0.296, 0.298, 0, -0.01], [0.17, 0.27, 0.27, 0, -0.01]], 18)
			f.c(g.trim).ball(Vector3(0.06, 0.335, -0.02), 0.026, 6, 4)
			if kind == "cap": f.c(g.trim.lightened(0.25)).at(Vector3(0.28, 0.19, 0.06), Vector3(-34, 0, -26)).leaf(0.46, 0.12, 0.4, 5).pop()
		"feather_cap":
			f.at(Vector3(0, 0.0, -0.01), Vector3(-10, 0, 0)).c(k).loft([[0.1, 0.29, 0.29], [0.13, 0.31, 0.36, 0, 0.03], [0.2, 0.27, 0.27], [0.29, 0.17, 0.2, 0, -0.04], [0.35, 0.05, 0.1, 0, -0.1], [0.36, 0.0001, 0.0001, 0, -0.12]], 16)
			f.c(g.trim).loft([[0.095, 0.29, 0.29], [0.1, 0.315, 0.33, 0, 0.01], [0.145, 0.315, 0.33, 0, 0.01], [0.15, 0.285, 0.29]], 16).pop()
			for i in 2 + (1 if g.e >= 2 else 0): f.c([g.glow, g.trim, g.metal][i % 3]).at(Vector3(0.26, 0.17, -0.02), Vector3(-38 - 14 * i, 0, -22 - 12 * i)).leaf(0.46, 0.105, 0.35, 5).pop()
		"tricorn":
			f.c(k).ball(Vector3(0, 0.15, -0.01), Vector3(0.272, 0.2, 0.27), 14, 6, 0.0)
			for i in 3:
				f.at(Vector3(0, 0.12, 0), Vector3(0, 60 + 120 * i, 0)).c(k).surface([PackedVector3Array([Vector3(-0.37, -0.01, 0.17), Vector3(-0.15, -0.01, 0.27), Vector3(0.15, -0.01, 0.27), Vector3(0.37, -0.01, 0.17)]), PackedVector3Array([Vector3(-0.44, 0.03, 0.22), Vector3(-0.16, 0.13, 0.33), Vector3(0.16, 0.13, 0.33), Vector3(0.44, 0.03, 0.22)])], false, true)
				f.c(g.trim).sweep([Vector3(-0.44, 0.03, 0.22), Vector3(-0.16, 0.13, 0.33), Vector3(0.16, 0.13, 0.33), Vector3(0.44, 0.03, 0.22)], [0.012, 0.012], 5, 1.0, 2).pop()
		"top_hat":
			_lathe(f, k, [[0.25, 0.12], [0.43, 0.1], [0.44, 0.115], [0.27, 0.15], [0.245, 0.2], [0.26, 0.5], [0.0, 0.51]], Vector3(-8, 0, 7))
			_lathe(f, g.trim, [[0.262, 0.15], [0.273, 0.155], [0.262, 0.225], [0.245, 0.23]], Vector3(-8, 0, 7))
		"goggles":
			f.c(g.leather).loft([[0.105, 0.29, 0.29, 0, -0.008], [0.11, 0.312, 0.313, 0, -0.008], [0.155, 0.302, 0.305, 0, -0.01], [0.16, 0.27, 0.27, 0, -0.01]], 18)
			for q: int in [-1, 1]:
				f.at(on_head(23 * q, 0.145, 0.045), Vector3(72, 0, 0)).at(Vector3.ZERO, Vector3(0, 0, -20 * q)).c(g.trim).lathe([Vector2(0.09, -0.03), Vector2(0.092, 0.024), Vector2(0.07, 0.03), Vector2(0.066, 0.008)], 14).c(g.glow, 0.35).lathe([Vector2(0.07, 0.01), Vector2(0.045, 0.024), Vector2(0, 0.029)], 12).pop().pop()
		"helm", "winged_helm", "horned_helm", "crest_helm":
			f.c(m)
			var ed := FigureHead.cap(g, 0.05, -0.24, 0.13, 50.0, 22, 0.02, true)
			FigureHead.rim(g, ed, g.trim, 0.017)
			f.c(m.lightened(0.12)).sweep([on_head(0, 0.14, 0.055), Vector3(0, 0.36, 0.08), Vector3(0, 0.38, -0.08), on_head(180, 0.12, 0.055)], [0.014, 0.024, 0.024, 0.012], 6, 0.8, 3)
			f.sweep([on_head(0, 0.14, 0.05), on_head(0, 0.02, 0.045), on_head(0, -0.06, 0.05)], [0.03, 0.022, 0.012], 6, 0.5)
			if kind == "winged_helm":
				for q: int in [-1, 1]:
					for i in 4: f.c(g.trim.lightened(0.12 * i)).at(on_head(82 * q, 0.1, 0.06), Vector3(-18 - 16 * i, 0, (-26 - 7 * i) * q)).leaf(0.46 - 0.075 * i, 0.12, 0.12, 4).pop()
			elif kind == "horned_helm": FigureHead._horns(g, g.s("horns", "curved"))
			elif kind == "crest_helm":
				for i in 9:
					var a := deg_to_rad(-42.0 + 21.0 * i)
					f.c(k.lightened(0.06 * (i % 2))).sweep([Vector3(0, cos(a) * 0.34, -sin(a) * 0.32 - 0.01), Vector3(0, cos(a) * 0.52, -sin(a) * 0.5 - 0.03)], [0.045, 0.062], 6, 0.5, 1, Vector3.RIGHT)
		"greathelm":
			f.c(m).loft([[-0.3, 0.2, 0.2], [-0.28, 0.27, 0.27], [0.0, 0.312, 0.315], [0.17, 0.302, 0.302], [0.29, 0.2, 0.2], [0.345, 0.0001, 0.0001]], 18, 2.3)
			f.c("#1f1a1c").at(Vector3(0, 0.0, 0.285)).box(Vector3.ZERO, Vector3(0.36, 0.042, 0.07)).pop()
			f.c(g.trim).sweep([Vector3(0, -0.27, 0.285), Vector3(0, 0.0, 0.33), Vector3(0, 0.17, 0.312), Vector3(0, 0.35, 0.0)], [0.016, 0.02, 0.016, 0.01], 5, 0.8, 2).sweep([Vector3(-0.27, 0.045, 0.17), Vector3(0, 0.05, 0.33), Vector3(0.27, 0.045, 0.17)], [0.015, 0.015], 5, 1.0, 3)
			f.c(g.glow, 0.8)
			for q: int in [-1, 1]: f.ball(Vector3(0.09 * q, 0.0, 0.315), Vector3(0.034, 0.014, 0.012), 6, 4)
			f.c(k)
			for i in 6: f.sweep([Vector3(0, 0.33, -0.04), Vector3(0.02 * (i - 2.5), 0.47 - 0.02 * i, -0.12 - 0.04 * i), Vector3(0.028 * (i - 2.5), 0.3 - 0.05 * i, -0.36 - 0.02 * i)], [0.02, 0.05, 0.008], 6, 0.6, 2)
		"crown":
			f.c(g.trim, 0.08).loft([[0.12, 0.285, 0.286, 0, -0.01], [0.122, 0.302, 0.304, 0, -0.01], [0.19, 0.298, 0.3, 0, -0.012], [0.192, 0.27, 0.27, 0, -0.012]], 20)
			for i in 9:
				var a := 40.0 * i
				f.at(Vector3(sin(deg_to_rad(a)) * 0.295, 0.18, cos(deg_to_rad(a)) * 0.297 - 0.012), Vector3(0, a, 0)).c(g.trim, 0.08).plate([Vector2(-0.05, 0), Vector2(0.05, 0), Vector2(0, 0.15 if i % 3 == 0 else 0.09)], 0.022).c(g.glow, 0.5).ball(Vector3(0, 0.155 if i % 3 == 0 else 0.095, 0), 0.018, 6, 4).pop()
		"circlet":
			f.c(g.trim, 0.08).ring(Vector3(0, 0.115, -0.008), 0.305, 0.013, 22, 5).c(g.glow, 0.55).ball(Vector3(0, 0.12, 0.31), Vector3(0.032, 0.046, 0.02), 7, 6)
			for q: int in [-1, 1]: f.ball(on_head(28 * q, 0.118, 0.035), Vector3(0.017, 0.022, 0.012), 6, 4)
		"flowers":
			f.c("#6f9a50").ring(Vector3(0, 0.13, -0.008), 0.3, 0.018, 20, 5)
			for i in 7:
				var a := -78.0 + 26.0 * i
				f.at(on_head(a, 0.14, 0.03), Vector3(0, a, 0)).at(Vector3.ZERO, Vector3(58, 0, 0))
				f.flower(Vector3.ZERO, 0.085 if i % 2 == 0 else 0.062, 5, [g.trim, g.second.lightened(0.35), g.glow][i % 3], "#f4cf62", 62.0)
				f.pop().pop()
			f.c("#7fae5c")
			for i in 8: f.at(on_head(105 + 21.0 * i, 0.14, 0.03), Vector3(0, 105 + 21.0 * i, 0)).at(Vector3.ZERO, Vector3(50, 0, 30)).leaf(0.13, 0.06, 0.2, 3).pop().pop()
		"leaves":
			for i in 11:
				var a := 32.7 * i
				f.c(k.lightened(0.07 * (i % 3))).at(on_head(a, 0.15, 0.02), Vector3(0, a, 0)).at(Vector3.ZERO, Vector3(24 + 16 * (i % 2), 0, 0)).leaf(0.27, 0.15, 0.25, 4).pop().pop()
			f.c(g.leather).ring(Vector3(0, 0.125, -0.008), 0.3, 0.02, 18, 5)
		"petal_hat":
			for i in 6: f.c(k.darkened(0.03 * (i % 2))).at(Vector3(0, 0.42, -0.02), Vector3(0, 60 * i, 0)).at(Vector3.ZERO, Vector3(128, 0, 0)).leaf(0.5, 0.42, -0.3, 6).pop().pop()
			f.c("#86b07c").loft([[0.4, 0.1, 0.1, 0, -0.02], [0.44, 0.085, 0.085, 0, -0.02], [0.48, 0.03, 0.03, 0, -0.02]], 10).sweep([Vector3(0, 0.46, -0.02), Vector3(0.02, 0.6, -0.02), Vector3(0.11, 0.66, 0.0)], [0.022, 0.02, 0.014], 6, 1.0, 3)
			for i in 6: f.c(g.glow, 0.3).ball(on_head(30 + 60 * i, 0.1, 0.12), 0.018, 6, 4)
		"acorn":
			f.c(k).loft([[0.08, 0.28, 0.28], [0.07, 0.345, 0.345], [0.13, 0.36, 0.36], [0.24, 0.3, 0.3], [0.34, 0.17, 0.17], [0.375, 0.04, 0.04], [0.39, 0.03, 0.03], [0.47, 0.022, 0.022], [0.475, 0.0001, 0.0001]], 18)
			for i in 3: f.c(k.darkened(0.16)).ring(Vector3(0, 0.13 + 0.075 * i, 0), 0.355 - 0.05 * i - 0.012 * i * i, 0.014, 18, 4)
			f.c("#8fb562").at(Vector3(0.02, 0.45, 0), Vector3(0, 0, -62)).leaf(0.24, 0.13, 0.2, 4).pop()
		"turban":
			for i in 5: f.at(Vector3(0, 0.12 + 0.052 * i, -0.012), Vector3(9 - 6 * i, 0, 13 if i % 2 == 0 else -13)).c(k.lightened(0.05 * (i % 2))).ring(Vector3.ZERO, 0.25 - 0.03 * maxf(0.0, i - 1), 0.066, 18, 7).pop()
			f.c(k).ball(Vector3(0, 0.3, -0.01), Vector3(0.18, 0.09, 0.18), 10, 5).c(g.trim).ball(Vector3(0, 0.19, 0.31), Vector3(0.042, 0.052, 0.02), 8, 5).c(g.glow, 0.5).ball(Vector3(0, 0.19, 0.328), Vector3(0.024, 0.032, 0.012), 7, 5)
			f.c(g.trim.lightened(0.2)).at(Vector3(0, 0.22, 0.31), Vector3(-14, 0, 0)).leaf(0.3, 0.085, 0.3, 4).pop()
		"bandana":
			f.c(k)
			FigureHead.cap(g, 0.052, 0.05, 0.115, 12.0, 20)
			f.on(P.SWAY, on_head(180, 0.07, 0.04))
			for q: int in [-1, 1]: f.sweep([on_head(180, 0.07, 0.04), Vector3(0.05 * q, 0.02, -0.42), Vector3(0.1 * q, -0.17, -0.46)], [0.02, 0.05, 0.03], 6, 0.3, 2)
			f.on(P.HEAD, FigureHead.PIV).c(g.trim).ball(on_head(180, 0.07, 0.05), 0.036, 7, 5)
		"mask_half":
			f.c(k).loft([[-0.3, 0.1, 0.1, 0, 0.055], [-0.24, 0.2, 0.19, 0, 0.03], [-0.14, 0.254, 0.254, 0, 0.012], [-0.075, 0.274, 0.276, 0, 0.004], [-0.07, 0.25, 0.25]], 18, 2.1)
			f.c(g.trim).ring(Vector3(0, -0.075, 0.004), 0.272, 0.01, 20, 4)
		"beast_hood":
			f.c(k)
			var ed := FigureHead.cap(g, 0.075, -0.3, 0.17, 56.0, 20, 0.05, true)
			FigureHead.rim(g, ed, k.lightened(0.3), 0.032)
			f.c(k.lightened(0.05)).sweep([Vector3(0, 0.27, 0.12), Vector3(0, 0.27, 0.27), Vector3(0, 0.22, 0.39)], [0.15, 0.11, 0.055], 9, 0.62, 2, Vector3.UP)
			f.c("#30262a").ball(Vector3(0, 0.25, 0.43), Vector3(0.038, 0.028, 0.022), 7, 5)
			for q: int in [-1, 1]:
				f.c(g.glow, 0.5).ball(Vector3(0.09 * q, 0.34, 0.235), Vector3(0.026, 0.02, 0.018), 6, 4)
				f.c(k).at(Vector3(0.19 * q, 0.32, -0.02), Vector3(0, 0, -22 * q)).loft([[0, 0.075, 0.045], [0.09, 0.052, 0.03], [0.18, 0.002, 0.002]], 8).pop()
				f.c("#fffaf0").at(Vector3(0.075 * q, 0.19, 0.37), Vector3(180, 0, 0)).lathe([Vector2(0.016, 0), Vector2(0, 0.065)], 5).pop()
		"shell":
			f.at(Vector3(0, 0.24, -0.05), Vector3(-24, 0, 90)).c(k)
			f.fade = k.darkened(0.3)
			f.sweep([Vector3(-0.02, -0.1, 0.2), Vector3(0.03, 0.12, 0.17), Vector3(0.1, 0.18, -0.05), Vector3(0.1, 0.02, -0.18), Vector3(0.1, -0.12, -0.07), Vector3(0.12, -0.03, 0.05), Vector3(0.16, 0.03, 0.0)], [0.2, 0.18, 0.15, 0.12, 0.085, 0.05, 0.01], 10, 1.0, 3)
			f.fade = null
			f.pop()
		"pumpkin":
			for i in 9: f.at(Vector3.ZERO, Vector3(0, 40 * i, 0)).c(k.darkened(0.06 * (i % 2))).ball(Vector3(0, 0.2, 0.15), Vector3(0.14, 0.17, 0.17), 8, 6).pop()
			f.c("#6f8a45").sweep([Vector3(0, 0.34, 0), Vector3(0.02, 0.45, 0), Vector3(0.09, 0.5, 0.02)], [0.04, 0.026, 0.02], 6, 1.0, 2).at(Vector3(0.02, 0.38, 0), Vector3(20, 0, 62)).leaf(0.24, 0.17, 0.2, 4).pop()
		"nightcap":
			f.c(k).sweep([Vector3(0, 0.12, -0.01), Vector3(0, 0.3, -0.04), Vector3(0.14, 0.42, -0.1), Vector3(0.33, 0.28, -0.13), Vector3(0.36, 0.09, -0.1)], [0.285, 0.21, 0.12, 0.06, 0.03], 14, 1.0, 3)
			f.c(g.trim).ring(Vector3(0, 0.11, -0.01), 0.28, 0.04, 18, 6).ball(Vector3(0.365, 0.03, -0.1), 0.055, 8, 6)
		"miter":
			f.at(Vector3(0, 0.08, -0.01), Vector3(-5, 0, 0)).c(k).loft([[0.0, 0.285, 0.285], [0.12, 0.3, 0.255], [0.28, 0.27, 0.17], [0.42, 0.13, 0.08], [0.49, 0.0001, 0.02]], 16)
			f.c(g.trim).loft([[0.0, 0.285, 0.285], [0.004, 0.3, 0.3], [0.058, 0.306, 0.298], [0.062, 0.28, 0.27]], 16).at(Vector3(0, 0.24, 0.205), Vector3(-26, 0, 0)).c(g.glow, 0.35)
			g.emblem_shape(g.s("emblem", "cross"), 0.075, 0.026)
			f.pop().pop()
		"veil":
			f.c(k)
			FigureHead.cap(g, 0.05, -0.28, 0.2, 60.0, 20, 0.07, true)
			f.on(P.SWAY, Vector3(0, 0.0, -0.25)).loft([[-0.75, 0.3, 0.1, 0, -0.28], [-0.45, 0.27, 0.11, 0, -0.24], [-0.15, 0.25, 0.13, 0, -0.17], [0.0, 0.22, 0.12, 0, -0.14]], 14, 2.0, 0.0, 170.0, 7, 0.07, true)
			f.on(P.HEAD, FigureHead.PIV).c(g.trim).ring(Vector3(0, 0.15, -0.01), 0.31, 0.012, 20, 4)
		"antenna":
			for q: int in [-1, 1]: f.c(g.dark).sweep([on_head(24 * q, 0.24, 0.0), Vector3(0.14 * q, 0.46, 0.06), Vector3(0.24 * q, 0.55, 0.16)], [0.012, 0.009, 0.008], 5, 1.0, 3).c(g.glow, 0.7).ball(Vector3(0.24 * q, 0.56, 0.17), 0.034, 7, 5)
		"lantern_hat":
			_lathe(f, k, [[0.29, 0.1], [0.34, 0.09], [0.345, 0.11], [0.29, 0.16], [0.2, 0.3], [0, 0.33]], Vector3(0, 0, 0))
			f.c(g.trim).at(on_head(0, 0.2, 0.1), Vector3(70, 0, 0)).lathe([Vector2(0.07, -0.05), Vector2(0.075, 0.03), Vector2(0.06, 0.035)], 12).c(g.glow, 1.0).lathe([Vector2(0.062, 0.02), Vector2(0.04, 0.045), Vector2(0, 0.05)], 10).pop()
		"bucket":
			_lathe(f, m, [[0.33, 0.02], [0.335, 0.04], [0.26, 0.38], [0.0, 0.385]], Vector3(-8, 0, 6))
			_lathe(f, g.trim, [[0.34, 0.02], [0.348, 0.03], [0.34, 0.075], [0.32, 0.08]], Vector3(-8, 0, 6))
		"halo": f.on(P.FLOAT, Vector3(0.3, 0, 0)).c(g.glow, 0.7).ring(Vector3(0, 0.47, -0.02), 0.22, 0.02, 22, 5)
		"feathers":
			f.c(g.leather).ring(Vector3(0, 0.12, -0.008), 0.302, 0.02, 20, 5)
			for i in 7:
				var a := 180.0 + (i - 3) * 24.0
				f.c([k, g.trim, k.lightened(0.25)][i % 3]).at(on_head(a, 0.13, 0.02), Vector3(0, a, 0)).at(Vector3.ZERO, Vector3(10, 0, 0)).leaf(0.52 - 0.05 * absf(i - 3), 0.115, 0.15, 5).pop().pop()
			f.c(g.glow, 0.4).ball(on_head(0, 0.12, 0.05), Vector3(0.036, 0.036, 0.018), 7, 5)
