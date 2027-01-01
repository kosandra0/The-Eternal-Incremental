class_name CastFinds
extends RefCounted
## The 36 pieces of the cabinet as small models, rendered to interface icons. Each has a silhouette of its own.

const GOLD := "#d9a441"
const WOOD := "#8a6242"
const STEEL := "#b4bec4"
const PAPER := "#f3e6c8"
const INK := "#43332a"
const BONE := "#efe6d2"


static func ids() -> Array:
	return Content.journey_data.finds.map(func(x: Dictionary) -> String: return x.id)


## A flat disc that faces the viewer.
static func _disc(f: Forge, p: Vector3, r: float, thick: float, k: Variant, glow: float = 0.0) -> void:
	f.at(p, Vector3(90, 0, 0)).c(k, glow).lathe([Vector2(0, -thick), Vector2(r * 0.94, -thick), Vector2(r, 0), Vector2(r * 0.94, thick), Vector2(0, thick)], 22, false).pop()


static func _hoop(f: Forge, p: Vector3, r: float, thick: float, k: Variant, seg: int = 24) -> void:
	f.at(p, Vector3(90, 0, 0)).c(k).ring(Vector3.ZERO, r, thick, seg, 6).pop()


static func build(id: String) -> Forge:
	var f := Forge.new(hash(id))
	f.jitter = 0.02
	match id:
		"FND-01":		# an onion of stone, with its dry top
			f.c("#b9b1a4").lathe([Vector2(0, -0.8), Vector2(0.34, -0.74), Vector2(0.7, -0.3), Vector2(0.66, 0.08), Vector2(0.3, 0.42), Vector2(0.1, 0.66)], 16)
			f.c("#8f877b")
			for i in 8: f.at(Vector3.ZERO, Vector3(0, 45 * i, 0)).tube([Vector3(0.32, -0.74, 0), Vector3(0.71, -0.3, 0), Vector3(0.67, 0.08, 0), Vector3(0.31, 0.42, 0)], 0.024, 0.024, 4).pop()
			f.c("#a39a8c").rod(Vector3(0, 0.56, 0), Vector3(-0.1, 0.98, 0), 0.1, 0.03).rod(Vector3(0, 0.56, 0), Vector3(0.18, 0.9, 0.04), 0.08, 0.02).c("#8f877b")
			for x: float in [-0.14, 0.0, 0.15]: f.rod(Vector3(x * 0.5, -0.78, 0.04), Vector3(x, -0.98, 0.1), 0.025, 0.01)
		"FND-02":		# the miller on both sides
			_disc(f, Vector3.ZERO, 0.88, 0.1, "#b9803a")
			_hoop(f, Vector3(0, 0, 0.1), 0.76, 0.045, "#e3b45e")
			f.at(Vector3(0, 0, 0.13)).c("#f0cc80").ball(Vector3(0, 0.16, 0), Vector3(0.24, 0.27, 0.08), 10, 6).plate([Vector2(-0.42, -0.52), Vector2(0.42, -0.52), Vector2(0.24, -0.12), Vector2(-0.24, -0.12)], 0.08).box(Vector3(0, 0.42, 0.02), Vector3(0.56, 0.1, 0.08)).box(Vector3(0, 0.54, 0.02), Vector3(0.34, 0.2, 0.08)).pop()
		"FND-03":		# an open book with an eye on each page
			f.at(Vector3(0, -0.05, 0), Vector3(24, 0, 0)).c("#7a3f58").box(Vector3(0, 0, -0.1), Vector3(1.9, 1.3, 0.08)).c(PAPER)
			for q in [-1, 1]:
				f.at(Vector3(0.46 * q, 0, 0.02), Vector3(0, -9 * q, 0)).box(Vector3.ZERO, Vector3(0.88, 1.18, 0.14)).c("#ffffff").ball(Vector3(0, 0.1, 0.08), Vector3(0.28, 0.17, 0.05), 12, 6).c("#3f7f98").ball(Vector3(0, 0.1, 0.12), Vector3(0.12, 0.13, 0.04), 9, 5).c(INK).ball(Vector3(0, 0.1, 0.16), Vector3(0.055, 0.06, 0.02), 7, 4)
				for i in 2: f.box(Vector3(0, -0.22 - 0.16 * i, 0.08), Vector3(0.56, 0.045, 0.02))
				f.pop().c(PAPER)
			f.pop()
		"FND-04":		# a tilted bottle, level ink
			f.at(Vector3.ZERO, Vector3(0, 0, -20)).c("#cfe0e4").lathe([Vector2(0, -0.72), Vector2(0.62, -0.68), Vector2(0.64, 0.1), Vector2(0.26, 0.34), Vector2(0.24, 0.58)], 10, false).c(WOOD).lathe([Vector2(0.27, 0.54), Vector2(0.25, 0.84), Vector2(0, 0.86)], 9, false).c(PAPER).box(Vector3(0, -0.3, 0.62), Vector3(0.66, 0.46, 0.06)).pop()
			f.c("#2f3f78").plate([Vector2(-0.4, -0.16), Vector2(0.62, -0.16), Vector2(0.4, -0.66), Vector2(-0.6, -0.42)], 1.18)
		"FND-05":		# a bell, silent and empty
			f.c("#a9793a").lathe([Vector2(0.8, -0.72), Vector2(0.66, -0.5), Vector2(0.46, 0.2), Vector2(0.24, 0.52), Vector2(0, 0.56)], 18).c("#d9a95a").ring(Vector3(0, -0.68, 0), 0.76, 0.07, 22, 5).ring(Vector3(0, 0.06, 0), 0.52, 0.035, 20, 5)
			_hoop(f, Vector3(0, 0.72, 0), 0.17, 0.06, "#8a6242", 14)
			f.c(INK).ball(Vector3(0, -0.72, 0), Vector3(0.66, 0.06, 0.66), 16, 4)
		"FND-06":		# a glove with a hole in the palm
			f.c("#a8744a").box(Vector3(0, -0.16, 0), Vector3(0.84, 0.76, 0.26), 1.04)
			for i in 4: f.rod(Vector3(-0.32 + 0.215 * i, 0.14, 0), Vector3(-0.37 + 0.245 * i, [0.62, 0.8, 0.82, 0.66][i], 0.02), 0.115, 0.095, 8)
			f.rod(Vector3(0.36, -0.3, 0), Vector3(0.78, 0.12, 0.04), 0.13, 0.1, 8).c("#7a4e30").box(Vector3(0, -0.68, 0), Vector3(0.96, 0.32, 0.34)).c(INK).ball(Vector3(-0.02, -0.12, 0.13), Vector3(0.2, 0.17, 0.03), 10, 5).c(PAPER).box(Vector3(0, -0.6, 0.18), Vector3(0.94, 0.035, 0.02)).box(Vector3(0, -0.76, 0.18), Vector3(0.94, 0.035, 0.02))
		"FND-07":		# a rolled fern
			var p := []
			for i in 26:
				var a := i * 0.42
				var r := 0.44 - i * 0.0155
				p.append(Vector3(0.08 + r * sin(a) * -1.0 + 0.0, 0.42 - r * cos(a), 0.0))
			f.c("#5f9a4a").tube([Vector3(-0.14, -0.98, 0), Vector3(-0.3, -0.5, 0), Vector3(-0.2, -0.16, 0), p[0]], 0.12, 0.1, 7).tube(p, 0.1, 0.045, 7).c("#86c06a")
			for i in 4: f.at(Vector3(-0.26 + 0.02 * i, -0.72 + 0.17 * i, 0.04), Vector3(0, 0, 70 if i % 2 == 0 else -70)).at(Vector3.ZERO, Vector3(-90, 0, 0)).leaf(0.36, 0.17, 0.1, 3).pop().pop()
		"FND-08":		# round spectacles with tufts
			for q in [-1, 1]:
				_disc(f, Vector3(0.46 * q, -0.06, -0.02), 0.36, 0.03, "#cfe6ea", 0.12)
				_hoop(f, Vector3(0.46 * q, -0.06, 0), 0.4, 0.075, "#8a5a34")
				f.c("#c98a4a").rod(Vector3(0.7 * q, 0.26, 0), Vector3(0.96 * q, 0.72, 0), 0.1, 0.01, 5).rod(Vector3(0.5 * q, 0.34, 0), Vector3(0.62 * q, 0.7, 0), 0.08, 0.01, 5)
			f.c("#8a5a34").tube([Vector3(-0.1, 0.0, 0), Vector3(0, 0.09, 0.04), Vector3(0.1, 0.0, 0)], 0.055, 0.055, 6).c("#e0a040").rod(Vector3(0, -0.08, 0.05), Vector3(0, -0.38, 0.1), 0.1, 0.01, 5)
		"FND-09":		# an apple that glows from inside
			f.c("#a33a26").ball(Vector3(-0.16, -0.1, 0), Vector3(0.58, 0.64, 0.56), 13, 9).ball(Vector3(0.16, -0.1, 0), Vector3(0.58, 0.64, 0.56), 13, 9).c("#ffb347", 0.9)
			for v: Array in [[-0.3, 0.2, -0.14, -0.14], [-0.14, -0.14, -0.34, -0.42], [-0.14, -0.14, 0.18, -0.24], [0.18, -0.24, 0.38, 0.04], [0.18, -0.24, 0.14, -0.54]]: f.rod(Vector3(v[0], v[1], 0.55), Vector3(v[2], v[3], 0.57), 0.035)
			f.c(WOOD).rod(Vector3(0, 0.38, 0), Vector3(0.08, 0.86, 0), 0.055, 0.04).c("#6a8a3a").at(Vector3(0.06, 0.62, 0), Vector3(0, 0, -50)).at(Vector3.ZERO, Vector3(-90, 0, 0)).leaf(0.52, 0.28, 0.15, 5).pop().pop()
		"FND-10":		# one boot with a plant in it
			f.c("#6f4d34").lathe([Vector2(0.3, -0.5), Vector2(0.3, 0.1), Vector2(0.36, 0.24)], 12, true, Vector3(-0.24, 0, 0)).ball(Vector3(0.2, -0.56, 0), Vector3(0.52, 0.26, 0.3), 12, 7).ball(Vector3(-0.22, -0.52, 0), Vector3(0.33, 0.32, 0.3), 10, 7).c("#3f2c20").box(Vector3(0.08, -0.8, 0), Vector3(1.24, 0.1, 0.52)).box(Vector3(-0.32, -0.88, 0), Vector3(0.4, 0.12, 0.5)).c("#c9a06a").ring(Vector3(-0.24, 0.24, 0), 0.34, 0.055, 14, 5)
			f.c("#5f9a4a").rod(Vector3(-0.24, 0.2, 0), Vector3(-0.2, 0.62, 0), 0.04)
			for q in [-1, 1]: f.at(Vector3(-0.22, 0.44, 0), Vector3(0, 0, -52 * q)).at(Vector3.ZERO, Vector3(-90, 0, 0)).leaf(0.46, 0.24, 0.2, 4).pop().pop()
			f.flower(Vector3(-0.2, 0.72, 0.05), 0.24, 6, "#f0c850", "#a8652a", 20.0)
		"FND-11":		# a cluster of salt with a note
			f.c("#e9f0f2").crystal(Vector3(-0.08, -0.82, 0), 1.35, 0.32, Vector3(0, 0, 5), 6).c("#cfdfe6").crystal(Vector3(0.36, -0.82, 0.1), 0.86, 0.23, Vector3(0, 0, -20), 6).crystal(Vector3(-0.5, -0.82, 0.08), 0.8, 0.21, Vector3(0, 0, 24), 6).c("#f6c9d0").crystal(Vector3(0.14, -0.84, 0.28), 0.56, 0.16, Vector3(20, 0, -6), 5)
			f.c("#5a7fae").rod(Vector3(0.62, 0.3, 0.1), Vector3(0.62, 0.9, 0.1), 0.045).rod(Vector3(0.62, 0.9, 0.1), Vector3(0.88, 0.72, 0.1), 0.055, 0.03).ball(Vector3(0.51, 0.3, 0.1), Vector3(0.15, 0.11, 0.08), 8, 5)
		"FND-12":		# a footprint with six toes, pressed in glass
			f.c("#9fd0cf", 0.08).plate([Vector2(-0.66, -0.9), Vector2(0.62, -0.94), Vector2(0.86, -0.1), Vector2(0.7, 0.88), Vector2(-0.6, 0.94), Vector2(-0.88, 0.2)], 0.16)
			f.at(Vector3(0, -0.08, 0.1)).c("#3f7f88").ball(Vector3(0.02, -0.46, 0), Vector3(0.24, 0.26, 0.04), 10, 5).ball(Vector3(0.0, 0.0, 0), Vector3(0.36, 0.36, 0.04), 12, 5).ball(Vector3(0.06, -0.24, 0), Vector3(0.22, 0.3, 0.035), 10, 5)
			for i in 6: f.ball(Vector3(-0.42 + 0.165 * i, 0.44 + 0.13 * sin(i * 0.62), 0), Vector3(0.075, 0.1, 0.035), 7, 4)
			f.pop()
		"FND-13":		# a pearl in its cradle of rock
			f.c("#7f7468").rock(Vector3(0, -0.6, 0), Vector3(0.84, 0.34, 0.6), 0.12, 9).c("#988b7c")
			for x: float in [-0.62, 0.64]: f.crystal(Vector3(x, -0.62, 0), 0.76, 0.17, Vector3(0, 0, -14 * signf(x)), 5)
			f.c("#f3ece4", 0.08).ball(Vector3(0, 0.02, 0.1), 0.5, 18, 12).c("#ffffff", 0.35).ball(Vector3(-0.17, 0.21, 0.47), Vector3(0.12, 0.09, 0.05), 8, 5)
		"FND-14":		# a tin whistle on a cord
			f.at(Vector3(0, -0.14, 0), Vector3(0, 0, 14)).at(Vector3(-0.22, 0, 0), Vector3(90, 0, 0)).c("#9aa7ae").lathe([Vector2(0, -0.24), Vector2(0.46, -0.24), Vector2(0.48, 0), Vector2(0.46, 0.24), Vector2(0, 0.24)], 20, false).pop()
			f.c("#aeb9bf").box(Vector3(0.4, 0.3, 0), Vector3(1.0, 0.3, 0.44)).c(INK).box(Vector3(0.12, 0.46, 0), Vector3(0.16, 0.05, 0.34)).c("#c9d2d6").ball(Vector3(-0.22, 0, 0.24), Vector3(0.15, 0.15, 0.05), 9, 5).pop()
			_hoop(f, Vector3(-0.72, 0.16, 0), 0.13, 0.04, "#7f8a90", 12)
			f.c("#b8402f").tube([Vector3(-0.76, 0.24, 0), Vector3(-0.7, 0.72, 0), Vector3(-0.2, 0.92, 0), Vector3(0.4, 0.8, 0), Vector3(0.82, 0.94, 0)], 0.04, 0.04, 5)
		"FND-15":		# one stone step, worn in the middle
			f.at(Vector3.ZERO, Vector3(16, -30, 0)).c("#97948c").box(Vector3(0, -0.3, 0), Vector3(1.5, 0.44, 0.9)).c("#b1ada3").box(Vector3(-0.56, -0.03, 0), Vector3(0.4, 0.12, 0.94)).box(Vector3(0.56, -0.03, 0), Vector3(0.4, 0.12, 0.94)).box(Vector3(0, -0.06, 0), Vector3(0.76, 0.06, 0.94)).c("#5f8a4a").ball(Vector3(-0.62, 0.02, 0.4), Vector3(0.2, 0.07, 0.12), 7, 4).ball(Vector3(0.66, -0.3, 0.42), Vector3(0.12, 0.14, 0.07), 7, 4).c(INK)
			for i in 4: f.box(Vector3(-0.36 + 0.13 * i, -0.3, 0.46), Vector3(0.035, 0.22, 0.02))
			f.at(Vector3(-0.17, -0.3, 0.47), Vector3(0, 0, 58)).box(Vector3.ZERO, Vector3(0.035, 0.52, 0.02)).pop().box(Vector3(0.22, -0.3, 0.46), Vector3(0.035, 0.22, 0.02)).pop()
		"FND-16":		# a candle that burns at its foot
			f.c(GOLD).lathe([Vector2(0, 0.94), Vector2(0.4, 0.92), Vector2(0.44, 0.8), Vector2(0.24, 0.74), Vector2(0.22, 0.6)], 14, false).c(BONE).lathe([Vector2(0.22, 0.7), Vector2(0.22, -0.26), Vector2(0.17, -0.34), Vector2(0, -0.36)], 14).ball(Vector3(0.21, -0.02, 0.05), Vector3(0.07, 0.17, 0.07), 7, 5).c(INK).rod(Vector3(0, -0.34, 0), Vector3(0, -0.48, 0), 0.025).c("#ff9a3a", 0.8).lathe([Vector2(0, -0.98), Vector2(0.13, -0.72), Vector2(0.17, -0.56), Vector2(0, -0.42)], 9).c("#fff0b0", 1.0).ball(Vector3(0, -0.6, 0.12), Vector3(0.08, 0.13, 0.06), 7, 5)
		"FND-17":		# a dry fish on a string
			f.c("#c2a274").ball(Vector3(0.06, 0, 0), Vector3(0.64, 0.3, 0.14), 14, 8).plate([Vector2(-0.46, 0), Vector2(-0.96, 0.36), Vector2(-0.84, 0), Vector2(-0.96, -0.36)], 0.08).c("#9a7c52").plate([Vector2(-0.1, 0.26), Vector2(0.28, 0.26), Vector2(0.02, 0.52)], 0.06).plate([Vector2(0.0, -0.26), Vector2(0.24, -0.26), Vector2(0.0, -0.46)], 0.06)
			for i in 4: f.tube([Vector3(0.24 - 0.17 * i, 0.2, 0.11), Vector3(0.18 - 0.17 * i, 0, 0.15), Vector3(0.24 - 0.17 * i, -0.2, 0.11)], 0.022, 0.022, 4)
			f.c("#ffffff").ball(Vector3(0.46, 0.07, 0.1), 0.075, 8, 5).c(INK).ball(Vector3(0.47, 0.07, 0.165), 0.035, 6, 4).c(PAPER).tube([Vector3(0.68, 0.02, 0), Vector3(0.88, 0.34, 0), Vector3(0.7, 0.8, 0)], 0.03, 0.03, 5)
		"FND-18":		# a card box, one card standing out
			f.at(Vector3(0, -0.1, 0), Vector3(18, -26, 0)).c("#8a5f3e").box(Vector3(0, -0.34, 0), Vector3(1.24, 0.66, 0.94)).c(GOLD).box(Vector3(0, -0.32, 0.49), Vector3(0.44, 0.22, 0.04))
			for i in 5: f.c([PAPER, "#e6d3a8"][i % 2]).box(Vector3(0, 0.1, -0.34 + 0.17 * i), Vector3(1.06, 0.36, 0.07))
			f.c("#fffaf0").box(Vector3(0.08, 0.46, 0.0), Vector3(0.9, 0.7, 0.05)).c("#b8402f").box(Vector3(0.08, 0.66, 0.03), Vector3(0.7, 0.05, 0.02)).c(INK).box(Vector3(0.0, 0.52, 0.03), Vector3(0.54, 0.04, 0.02)).pop()
		"FND-19":		# a stub of a pencil and the line it drew
			f.at(Vector3(0.1, 0.12, 0), Vector3(0, 0, -42)).c("#e0a838").rod(Vector3(0, -0.12, 0), Vector3(0, 0.52, 0), 0.22, 0.22, 6, false).c("#b9c2c6").rod(Vector3(0, 0.5, 0), Vector3(0, 0.68, 0), 0.235, 0.235, 10).c("#d8776a").ball(Vector3(0, 0.74, 0), Vector3(0.22, 0.2, 0.22), 10, 6).c("#ecd2a2").rod(Vector3(0, -0.12, 0), Vector3(0, -0.54, 0), 0.22, 0.07, 6, false).c(INK).rod(Vector3(0, -0.52, 0), Vector3(0, -0.72, 0), 0.075, 0.01, 6).pop()
			f.c("#3f6f98")
			for i in 6: f.rod(Vector3(-0.5 + 0.24 * i, -0.72 + 0.12 * sin(i * 1.7), 0), Vector3(-0.38 + 0.24 * i, -0.72 + 0.12 * sin(i * 1.7 + 0.8), 0), 0.035)
		"FND-20":		# a compass with two needles that disagree
			_disc(f, Vector3(0, -0.12, 0), 0.78, 0.12, "#b98a3a")
			_disc(f, Vector3(0, -0.12, 0.1), 0.64, 0.05, PAPER)
			_hoop(f, Vector3(0, 0.76, 0), 0.14, 0.05, "#b98a3a", 14)
			f.at(Vector3(0, -0.12, 0.2)).c("#b8402f").plate([Vector2(-0.08, 0.02), Vector2(-0.42, 0.4), Vector2(0.04, 0.1)], 0.04).plate([Vector2(0.08, 0.02), Vector2(0.42, 0.4), Vector2(-0.04, 0.1)], 0.04).c("#4f6f88").plate([Vector2(-0.09, 0), Vector2(0.09, 0), Vector2(0, -0.5)], 0.04).c(GOLD).ball(Vector3(0, 0.03, 0.03), 0.08, 8, 5).c(INK)
			for i in 4: f.at(Vector3.ZERO, Vector3(0, 0, 90 * i)).box(Vector3(0, 0.56, -0.02), Vector3(0.05, 0.1, 0.03)).pop()
			f.pop()
		"FND-21":		# a loose thread of light on a card
			f.at(Vector3(-0.12, 0, 0), Vector3(0, 0, 8)).c("#4a3f66").plate([Vector2(-0.5, -0.8), Vector2(0.5, -0.8), Vector2(0.5, 0.8), Vector2(-0.5, 0.8)], 0.08).c("#c79af0", 0.6)
			for i in 6: f.rod(Vector3(-0.54, -0.46 + 0.18 * i, 0.06), Vector3(0.54, -0.38 + 0.18 * i, 0.06), 0.05)
			f.pop().tube([Vector3(0.4, -0.36, 0.08), Vector3(0.8, -0.52, 0.1), Vector3(0.62, -0.92, 0.1), Vector3(0.94, -0.7, 0.1), Vector3(0.9, 0.1, 0.1), Vector3(0.7, 0.44, 0.1)], 0.045, 0.02, 6)
		"FND-22":		# a pebble that hangs above its shadow
			f.c("#8e97a0").rock(Vector3(0, 0.2, 0), Vector3(0.62, 0.52, 0.5), 0.05, 12).c("#c3cad0").ring(Vector3(0, 0.26, 0), 0.58, 0.05, 20, 5).c("#6f6a80").ball(Vector3(0, -0.78, 0), Vector3(0.5, 0.05, 0.3), 14, 4).c("#b892f0", 0.5)
			for x: float in [-0.3, 0.0, 0.3]: f.at(Vector3(x, -0.5, 0.1)).plate([Vector2(-0.08, 0.0), Vector2(0.08, 0.0), Vector2(0, 0.16)], 0.04).pop()
		"FND-23":		# a long receipt with a stamp
			f.c("#fbf5e6").plate([Vector2(-0.46, -0.84), Vector2(-0.3, -0.94), Vector2(-0.15, -0.84), Vector2(0, -0.94), Vector2(0.15, -0.84), Vector2(0.3, -0.94), Vector2(0.46, -0.84), Vector2(0.46, 0.8), Vector2(-0.46, 0.8)], 0.05)
			f.c("#e4d8bc").at(Vector3(0, 0.84, 0.0), Vector3(0, 0, 90)).rod(Vector3(0, -0.48, 0), Vector3(0, 0.48, 0), 0.12, 0.12, 12).pop().c(INK)
			for i in 5: f.box(Vector3(-0.12, 0.56 - 0.17 * i, 0.04), Vector3(0.44, 0.045, 0.02)).box(Vector3(0.29, 0.56 - 0.17 * i, 0.04), Vector3(0.14, 0.045, 0.02))
			f.at(Vector3(0.08, -0.5, 0.05), Vector3(0, 0, 16)).c("#b8402f").box(Vector3(0, 0.15, 0), Vector3(0.62, 0.05, 0.03)).box(Vector3(0, -0.15, 0), Vector3(0.62, 0.05, 0.03)).box(Vector3(-0.3, 0, 0), Vector3(0.05, 0.32, 0.03)).box(Vector3(0.3, 0, 0), Vector3(0.05, 0.32, 0.03)).box(Vector3(0, 0, 0), Vector3(0.4, 0.09, 0.03)).pop()
		"FND-24":		# scales, a feather outweighs a stone
			f.c(GOLD).rod(Vector3(0, -0.8, 0), Vector3(0, 0.66, 0), 0.06).lathe([Vector2(0, -0.94), Vector2(0.42, -0.92), Vector2(0.38, -0.8), Vector2(0, -0.74)], 14).ball(Vector3(0, 0.72, 0), 0.11, 9, 6).rod(Vector3(-0.72, 0.38, 0), Vector3(0.72, 0.7, 0), 0.045)
			for q: Array in [[-0.72, 0.38], [0.72, 0.7]]:
				var y: float = q[1] - 0.72
				for d: float in [-0.24, 0.24]: f.c(INK).rod(Vector3(q[0], q[1], 0), Vector3(q[0] + d, y, 0), 0.016)
				f.c("#c9953c").lathe([Vector2(0, y - 0.13), Vector2(0.2, y - 0.09), Vector2(0.29, y + 0.02)], 14, true, Vector3(q[0], 0, 0))
			f.c("#ffffff").at(Vector3(-0.8, -0.32, 0.1), Vector3(0, 0, -24)).at(Vector3.ZERO, Vector3(-90, 0, 0)).leaf(0.56, 0.2, 0.2, 5).pop().pop().c("#7f7a74").rock(Vector3(0.72, 0.1, 0.04), Vector3(0.19, 0.16, 0.16), 0.1, 7)
		"FND-25":		# a ship inside an hourglass
			f.c(WOOD).lathe([Vector2(0, 0.96), Vector2(0.6, 0.94), Vector2(0.6, 0.8), Vector2(0, 0.78)], 16, false).lathe([Vector2(0, -0.78), Vector2(0.6, -0.8), Vector2(0.6, -0.94), Vector2(0, -0.96)], 16, false)
			for q in [-1, 1]: f.rod(Vector3(0.52 * q, -0.8, -0.1), Vector3(0.52 * q, 0.8, -0.1), 0.045)
			f.c("#cfe4ea", 0.1).lathe([Vector2(0.44, 0.78), Vector2(0.42, 0.4), Vector2(0.09, 0.04), Vector2(0.09, -0.04), Vector2(0.42, -0.4), Vector2(0.44, -0.78)], 16).c("#e7c46a").lathe([Vector2(0.46, -0.76), Vector2(0.45, -0.54), Vector2(0, -0.5)], 14).c("#7a4a2c").plate([Vector2(-0.28, 0.44), Vector2(0.28, 0.44), Vector2(0.18, 0.28), Vector2(-0.18, 0.28)], 1.0).at(Vector3(0, 0, 0.44)).c(INK).rod(Vector3(0, 0.44, 0), Vector3(0, 0.76, 0), 0.02).c("#ffffff").plate([Vector2(0.03, 0.46), Vector2(0.25, 0.5), Vector2(0.03, 0.75)], 0.05).pop()
		"FND-26":		# a warm loaf
			f.at(Vector3(0, -0.14, 0), Vector3(14, -18, 0)).c("#c5803c").ball(Vector3.ZERO, Vector3(0.9, 0.46, 0.5), 16, 9).c("#efc98a")
			for i in 3: f.at(Vector3(-0.42 + 0.4 * i, 0.3, 0.28), Vector3(-36, 0, -28)).ball(Vector3.ZERO, Vector3(0.07, 0.26, 0.05), 7, 5).pop()
			f.pop().c("#ffffff", 0.2)
			for i in 3: f.tube([Vector3(-0.42 + 0.42 * i, 0.42, 0), Vector3(-0.52 + 0.42 * i, 0.58, 0), Vector3(-0.34 + 0.42 * i, 0.74, 0), Vector3(-0.42 + 0.42 * i, 0.92, 0)], 0.045, 0.015, 5)
		"FND-27":		# only the shadow of a dial
			f.at(Vector3(0, -0.05, 0), Vector3(58, 0, 0)).c("#d8c8a4").lathe([Vector2(0, -0.1), Vector2(0.9, -0.1), Vector2(0.94, 0), Vector2(0.88, 0.06), Vector2(0, 0.06)], 26, false).c("#b39a6c").ring(Vector3(0, 0.07, 0), 0.86, 0.04, 28, 5).c("#7a6a48")
			for i in 12: f.at(Vector3.ZERO, Vector3(0, 30 * i, 0)).box(Vector3(0, 0.07, 0.68), Vector3(0.06 if i % 3 == 0 else 0.035, 0.03, 0.2 if i % 3 == 0 else 0.12)).pop()
			f.at(Vector3(0, 0.09, 0), Vector3(-90, 0, 0)).c("#453b5c").plate([Vector2(-0.12, -0.16), Vector2(0.1, -0.2), Vector2(0.44, 0.56)], 0.03).pop().pop()
		"FND-28":		# an open parasol
			f.at(Vector3.ZERO, Vector3(0, 0, 18)).c("#e8c45a")
			for i in 10:
				var a := TAU * i / 10
				var b := TAU * (i + 1) / 10
				f.c(["#e8b84a", "#f8ecd0"][i % 2])
				for r: Array in [[0.0, 0.8, 0.5, 0.62], [0.5, 0.62, 0.92, 0.18]]:
					f.quad(Vector3(sin(a) * r[2], r[3], cos(a) * r[2]), Vector3(sin(b) * r[2], r[3], cos(b) * r[2]), Vector3(sin(b) * r[0], r[1], cos(b) * r[0]), Vector3(sin(a) * r[0], r[1], cos(a) * r[0]))
			f.c(WOOD).rod(Vector3(0, 0.78, 0), Vector3(0, 0.96, 0), 0.05, 0.02).rod(Vector3(0, 0.6, 0), Vector3(0, -0.76, 0), 0.04).tube([Vector3(0, -0.74, 0), Vector3(0.04, -0.94, 0), Vector3(0.2, -0.94, 0), Vector3(0.24, -0.78, 0)], 0.05, 0.05, 6).pop()
		"FND-29":		# a dragonfly of brass
			f.at(Vector3.ZERO, Vector3(0, 0, -28)).c("#b98a3a")
			for i in 6: f.ball(Vector3(0, 0.1 - 0.17 * i, 0), Vector3(0.1 - 0.008 * i, 0.1, 0.1 - 0.008 * i), 8, 5)
			f.ball(Vector3(0, 0.3, 0), Vector3(0.17, 0.2, 0.16), 9, 6).c("#3f8f98", 0.3).ball(Vector3(-0.1, 0.52, 0.06), 0.12, 8, 5).ball(Vector3(0.1, 0.52, 0.06), 0.12, 8, 5)
			for q in [-1, 1]:
				for y: float in [0.34, 0.14]:
					f.c("#bfe0e4", 0.15).at(Vector3(0.1 * q, y, 0), Vector3(0, 0, -90 * q + (12 if y > 0.2 else -14) * q)).plate([Vector2(-0.03, 0), Vector2(-0.13, 0.5), Vector2(-0.05, 0.84), Vector2(0.07, 0.84), Vector2(0.12, 0.5), Vector2(0.03, 0)], 0.03).c("#b98a3a").rod(Vector3(0, 0, 0.02), Vector3(0, 0.82, 0.02), 0.02).pop()
			_hoop(f, Vector3(0, 0.3, 0.16), 0.09, 0.03, "#7a5a24", 10)
			f.pop()
		"FND-30":		# a slice of a clock face, kept in a jar
			f.c("#d4e6ea").lathe([Vector2(0, -0.86), Vector2(0.6, -0.82), Vector2(0.64, 0.24), Vector2(0.44, 0.46), Vector2(0.42, 0.56)], 14, false).c(WOOD).lathe([Vector2(0.46, 0.52), Vector2(0.44, 0.84), Vector2(0, 0.88)], 12, false)
			f.at(Vector3(0, -0.6, 0.62)).c("#fff2c4", 0.4).plate([Vector2(0, 0), Vector2(0.4, 0.62), Vector2(0.14, 0.76), Vector2(-0.14, 0.76), Vector2(-0.4, 0.62)], 0.08).c(INK).rod(Vector3(0, 0.02, 0.06), Vector3(0, 0.56, 0.06), 0.03, 0.015).box(Vector3(0, 0.67, 0.05), Vector3(0.05, 0.11, 0.03)).pop()
		"FND-31":		# a wick with a star for a flame
			f.c("#c9a878").lathe([Vector2(0, -0.94), Vector2(0.5, -0.9), Vector2(0.54, -0.74), Vector2(0.26, -0.68), Vector2(0, -0.68)], 14, false).c(BONE)
			f.tube([Vector3(0, -0.7, 0), Vector3(0.12, -0.44, 0), Vector3(-0.1, -0.2, 0), Vector3(0, 0.06, 0)], 0.08, 0.06, 7)
			f.at(Vector3(0, 0.4, 0)).c("#ffd36a", 0.7).plate(CastFighters.star(0.6, 0.22, 8), 0.12).c("#fff8dc", 1.0).ball(Vector3(0, 0, 0.08), Vector3(0.2, 0.2, 0.08), 10, 6).pop()
		"FND-32":		# a pale moth
			f.at(Vector3.ZERO, Vector3(-8, 0, 0)).c("#6f6a88").ball(Vector3(0, -0.1, 0.05), Vector3(0.12, 0.46, 0.12), 9, 7).ball(Vector3(0, 0.4, 0.07), 0.13, 8, 6)
			for q in [-1, 1]:
				f.c("#d9d4ee", 0.15).plate([Vector2(0.06 * q, 0.24), Vector2(0.92 * q, 0.7), Vector2(0.86 * q, 0.16), Vector2(0.08 * q, -0.08)], 0.05).c("#b3aad6", 0.1).plate([Vector2(0.06 * q, -0.06), Vector2(0.72 * q, 0.06), Vector2(0.6 * q, -0.56), Vector2(0.3 * q, -0.72), Vector2(0.06 * q, -0.4)], 0.05)
				f.c("#ffd36a", 0.8).ball(Vector3(0.62 * q, 0.36, 0.05), Vector3(0.1, 0.1, 0.03), 8, 4).ball(Vector3(0.42 * q, -0.32, 0.05), Vector3(0.08, 0.08, 0.03), 8, 4).c("#6f6a88").tube([Vector3(0.05 * q, 0.5, 0.07), Vector3(0.18 * q, 0.76, 0.07), Vector3(0.36 * q, 0.88, 0.07)], 0.025, 0.012, 5)
			f.pop()
		"FND-33":		# a crook bent around a star
			f.c("#8f6b48").tube([Vector3(-0.26, -0.98, 0), Vector3(-0.24, 0.3, 0), Vector3(-0.2, 0.7, 0), Vector3(0.08, 0.92, 0), Vector3(0.44, 0.8, 0), Vector3(0.56, 0.46, 0), Vector3(0.4, 0.2, 0)], 0.085, 0.06, 8).c("#c9a06a")
			for y: float in [-0.3, -0.2, -0.1]: f.ring(Vector3(-0.245, y, 0), 0.09, 0.03, 10, 5)
			f.at(Vector3(0.14, 0.5, 0.02)).c("#fff0b0", 0.8).plate(CastFighters.star(0.24, 0.09, 4), 0.08).pop()
		"FND-34":		# a tuft of cloud that rains
			f.c("#eef2f6").ball(Vector3(0, 0.3, 0), Vector3(0.5, 0.42, 0.36), 12, 8).ball(Vector3(-0.46, 0.14, 0.04), Vector3(0.38, 0.3, 0.3), 10, 7).ball(Vector3(0.48, 0.16, 0.02), Vector3(0.4, 0.32, 0.3), 10, 7).c("#d3dde8").ball(Vector3(0.02, 0.02, 0.08), Vector3(0.62, 0.2, 0.28), 12, 6).c("#5f9ac4", 0.2)
			for i in 4: f.lathe([Vector2(0, -0.5 - 0.16 * (i % 2)), Vector2(0.075, -0.4 - 0.16 * (i % 2)), Vector2(0, -0.18 - 0.16 * (i % 2))], 7, true, Vector3(-0.48 + 0.32 * i, -0.06, 0.08))
		"FND-35":		# a match that was never struck
			f.at(Vector3.ZERO, Vector3(0, 0, -34)).c("#e4c890").box(Vector3(0, -0.14, 0), Vector3(0.17, 1.5, 0.17)).c("#5a4f8a").ball(Vector3(0, 0.7, 0), Vector3(0.19, 0.27, 0.19), 10, 7).pop()
			f.c("#b9aee0", 0.6)
			for v: Array in [[-0.62, 0.5, 0.17], [-0.36, 0.86, 0.12], [0.72, -0.24, 0.13]]: f.at(Vector3(v[0], v[1], 0)).plate(CastFighters.star(v[2], v[2] * 0.36, 4), 0.05).pop()
		"FND-36":		# a dark seed with a bright sprout
			f.c("#2f2a48").ball(Vector3(0, -0.3, 0), Vector3(0.52, 0.6, 0.46), 14, 10).c("#5f56a0", 0.4)
			for v: Array in [[-0.2, -0.16, 0.42], [0.18, -0.44, 0.42], [0.06, -0.08, 0.46], [-0.1, -0.6, 0.38], [0.32, -0.16, 0.32]]: f.ball(Vector3(v[0], v[1], v[2]), 0.05, 6, 4)
			f.c("#d8ccff", 0.6).tube([Vector3(0, 0.26, 0), Vector3(0.06, 0.5, 0), Vector3(-0.04, 0.72, 0)], 0.05, 0.035, 6).at(Vector3(-0.04, 0.82, 0)).plate(CastFighters.star(0.2, 0.08, 5), 0.08).pop()
	return f
