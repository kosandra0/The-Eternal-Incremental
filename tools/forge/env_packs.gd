class_name EnvPacks
extends RefCounted
## Scenery of the expansion packs: what stands beside the road in each of the six worlds. Used by ForgeEnv when they are baked.

const P := Forge.P
const KITS := {
	"reef": {"big": ["kelp", "coral", "coral", "searock", "tubes"], "mid": ["fan", "shell", "anemone", "searock", "urchin"], "small": ["seagrass", "shellet", "pebbles", "bubbles"], "mark": ["wreck", "bell", "clam"]},
	"carnival": {"big": ["bigtent", "round", "balloon", "bushes", "bigtent"], "mid": ["gear", "crates", "target", "bush", "gear"], "small": ["grass", "confetti", "flowers", "pinwheel"], "mark": ["wheel", "carousel", "clocktower"]},
	"aurora": {"big": ["snowpine", "snowpine", "icearch", "snowrock"], "mid": ["snowlamp", "crystals", "snowman", "snowrock"], "small": ["snowtuft", "icebit", "snowtuft", "starlet"], "mark": ["lampwheel", "icespire", "icepond"]},
	"ash": {"big": ["obsidian", "deadtree", "vent", "basalt", "obsidian"], "mid": ["ribs", "firepool", "basalt", "brazier"], "small": ["emberlet", "pebbles", "ashtuft", "emberlet"], "mark": ["volcano", "throne", "firelake"]},
	"moon": {"big": ["tallshroom", "tallshroom", "hedge", "blossom"], "mid": ["moonlamp", "mask", "column", "tallshroom"], "small": ["starlet", "mushlet", "grass", "flowers"], "mark": ["moongate", "fountain", "moongate"]},
	"dune": {"big": ["palm", "cactus", "dunerock", "cactus", "brokenwall"], "mid": ["pot", "obelisk", "dunerock", "skull"], "small": ["drygrass", "pebbles", "drygrass", "shard2"], "mark": ["pyramid", "sundoor", "colossus"]},
}


## True when the piece belongs to a pack and was built here.
static func prop(f: Forge, k: String, e: ForgeEnv) -> bool:
	var rng := e.rng
	var rock := Color(e.r.rock)
	match k:
		"kelp":
			for i in 5:
				var o := Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.5, 0.5))
				var h := rng.randf_range(1.8, 3.3)
				f.on(P.SWAY, o).c(e.fol())
				f.tube([o, o + Vector3(0.12, h * 0.35, 0.05), o + Vector3(-0.1, h * 0.7, -0.05), o + Vector3(0.08, h, 0)], 0.06, 0.025, 5)
				for j in 6: f.at(o + Vector3(0.05 * sin(j * 1.9), h * (0.2 + 0.13 * j), 0), Vector3(0, 137.0 * j, 0)).at(Vector3.ZERO, Vector3(48, 0, 0)).leaf(0.62, 0.2, 0.35, 3).pop().pop()
		"coral", "bush_coral":
			var c := e.acc()
			f.c(c).tube([Vector3.ZERO, Vector3(0, 0.6, 0)], 0.24, 0.16, 7)
			for i in 6:
				var a := TAU * i / 6.0 + rng.randf() * 0.5
				var d := Vector3(sin(a), 0, cos(a))
				var h := rng.randf_range(1.2, 2.1)
				f.c(c.lightened(rng.randf_range(0.0, 0.12))).tube([Vector3(0, 0.4, 0), d * 0.5 + Vector3(0, 0.85, 0), d * 0.72 + Vector3(0, h, 0)], 0.14, 0.09, 6).ball(d * 0.72 + Vector3(0, h, 0), 0.13, 7, 5)
				f.tube([d * 0.5 + Vector3(0, 0.85, 0), d * 0.95 + Vector3(0.1, 1.2, 0.1)], 0.09, 0.06, 5).ball(d * 0.95 + Vector3(0.1, 1.2, 0.1), 0.085, 6, 4)
		"tubes":
			for i in 6:
				var o := Vector3(0.42 * sin(i * 2.4), 0, 0.42 * cos(i * 2.4)) * (0.4 + 0.12 * i)
				var h := 1.9 - 0.24 * i
				f.c(e.acc(2).lerp(e.acc(0), i / 6.0)).lathe([Vector2(0.15, 0), Vector2(0.2, h * 0.7), Vector2(0.27, h), Vector2(0.2, h + 0.02), Vector2(0.1, h - 0.18)], 9, true, o)
		"fan":
			f.c(e.acc(2))
			for i in 7: f.at(Vector3.ZERO, Vector3(0, 0, -54 + 18 * i)).leaf(1.25 - 0.1 * absf(i - 3), 0.32, 0.05, 3).pop()
		"anemone":
			f.c(e.acc(1)).lathe([Vector2(0.3, 0), Vector2(0.24, 0.3), Vector2(0, 0.34)], 9)
			f.on(P.SWAY)
			for i in 12:
				var a := TAU * i / 12.0
				f.c(e.acc(0).lightened(0.1)).tube([Vector3(sin(a) * 0.16, 0.3, cos(a) * 0.16), Vector3(sin(a) * 0.3, 0.55, cos(a) * 0.3), Vector3(sin(a) * 0.34, 0.74, cos(a) * 0.34)], 0.045, 0.02, 4)
		"urchin":
			f.c("#4a3a5a").ball(Vector3(0, 0.24, 0), 0.24, 9, 6)
			for i in 22:
				var y := 1.0 - 1.6 * i / 22.0
				var d := Vector3(sin(i * 2.4) * sqrt(maxf(0, 1 - y * y)), y, cos(i * 2.4) * sqrt(maxf(0, 1 - y * y)))
				f.rod(Vector3(0, 0.24, 0) + d * 0.2, Vector3(0, 0.24, 0) + d * 0.5, 0.022, 0.004, 3)
		"bubbles":
			f.on(P.FLOAT, Vector3(rng.randf() * 6.0, 0, 0)).c("#dffaff", 0.4)
			for i in 3: f.ball(Vector3(0.1 * sin(i * 2.0), 0.3 + 0.3 * i, 0.1 * cos(i * 2.0)), 0.07 + 0.02 * i, 7, 5)
		"seagrass", "drygrass", "ashtuft":
			f.on(P.SWAY).c({"seagrass": e.fol(), "drygrass": Color("#c8a858"), "ashtuft": Color("#6a5048")}[k])
			for i in 5:
				var a := TAU * i / 5.0 + rng.randf()
				var o := Vector3(sin(a), 0, cos(a)) * 0.1
				var tip := Vector3(sin(a) * 0.26, rng.randf_range(0.3, 0.6), cos(a) * 0.26)
				var w := Vector3(cos(a), 0, -sin(a)) * 0.045
				f.tri(o - w, o + w, tip); f.tri(o + w, o - w, tip)
		"wreck":
			f.at(Vector3(0, 0.25, 0), Vector3(10, 0, 24))
			var rows := []
			for i in 7:
				var t := (i - 3) / 3.0
				f.c("#7a5a42").tube([Vector3(-0.95 * (1 - t * t * 0.6), 1.35, t * 2.2), Vector3(-0.72 * (1 - t * t * 0.6), 0.4, t * 2.2), Vector3(0, 0, t * 2.2), Vector3(0.72 * (1 - t * t * 0.6), 0.4, t * 2.2), Vector3(0.95 * (1 - t * t * 0.6), 1.35, t * 2.2)], 0.09, 0.09, 5)
				rows.append(t)
			for q: float in [-1.0, 1.0]:
				for j in 4: f.c(Color("#8f6c4e").darkened(0.06 * (j % 2))).tube(rows.map(func(t: float) -> Vector3: return Vector3(q * (0.45 + 0.14 * j) * (1 - t * t * 0.6), 0.2 + 0.32 * j, t * 2.2)), 0.09, 0.09, 4)
			f.c("#7a5a42").rod(Vector3(0, 0.1, 0.3), Vector3(0.1, 3.3, 0.2), 0.11, 0.07).rod(Vector3(-0.9, 2.3, 0.2), Vector3(1.0, 2.4, 0.2), 0.06)
			f.c("#e8dcc0").quad(Vector3(-0.8, 2.25, 0.22), Vector3(0.2, 2.3, 0.22), Vector3(0.05, 1.35, 0.3), Vector3(-0.7, 1.6, 0.3)).quad(Vector3(0.2, 2.3, 0.22), Vector3(-0.8, 2.25, 0.22), Vector3(-0.7, 1.6, 0.3), Vector3(0.05, 1.35, 0.3))
			f.pop()
			f.c(e.acc(0)).ball(Vector3(-1.2, 0.2, 1.2), Vector3(0.4, 0.3, 0.4), 8, 5)
		"bell":
			for q: float in [-1.0, 1.0]: f.c(rock).rock(Vector3(q * 1.1, 0.25, 0), Vector3(0.5, 0.4, 0.5), 0.15, 7).c("#7a6048").rod(Vector3(q * 1.1, 0.3, 0), Vector3(q * 0.95, 2.7, 0), 0.13, 0.1)
			f.rod(Vector3(-1.2, 2.65, 0), Vector3(1.2, 2.7, 0), 0.13)
			f.c("#c8a04c").lathe([Vector2(0.82, 0.9), Vector2(0.72, 1.05), Vector2(0.52, 1.6), Vector2(0.4, 2.1), Vector2(0, 2.35)], 14).c("#8f6c30").ball(Vector3(0, 0.95, 0), 0.17, 8, 6)
			f.c("#6fc4b0").ball(Vector3(0.45, 1.75, 0.3), Vector3(0.18, 0.24, 0.12), 6, 4)
		"clam":
			f.c("#e8c8d8")
			for i in 9: f.at(Vector3(0, 0.12, 0), Vector3(-10, -64 + 16 * i, 0)).at(Vector3.ZERO, Vector3(78, 0, 0)).leaf(1.35, 0.5, 0.15, 3).pop().pop()
			f.c("#d8a8c0")
			for i in 9: f.at(Vector3(0, 0.2, -0.1), Vector3(0, -64 + 16 * i, 0)).at(Vector3.ZERO, Vector3(34, 0, 0)).leaf(1.4, 0.5, -0.2, 3).pop().pop()
			f.c("#fff8f0", 0.6).ball(Vector3(0, 0.42, 0.55), 0.3, 12, 8)
		"bigtent":
			var a1 := e.acc(0) if rng.randf() < 0.6 else e.acc(2)
			for i in 12:
				var a := TAU * i / 12.0
				var b := TAU * (i + 1) / 12.0
				var p := Vector3(sin(a), 0, cos(a))
				var q := Vector3(sin(b), 0, cos(b))
				f.c(a1 if i % 2 == 0 else Color("#fbf0d8"))
				f.quad(p * 1.25, q * 1.25, q * 1.15 + Vector3(0, 1.0, 0), p * 1.15 + Vector3(0, 1.0, 0))
				f.tri(p * 1.38 + Vector3(0, 0.95, 0), q * 1.38 + Vector3(0, 0.95, 0), Vector3(0, 2.2, 0))
				f.ball((p + q) * 0.69 + Vector3(0, 0.92, 0), 0.13, 5, 3)
			f.c("#7a5a3a").rod(Vector3(0, 2.1, 0), Vector3(0, 2.8, 0), 0.04).c(e.acc(1)).tri(Vector3(0, 2.78, 0), Vector3(0, 2.5, 0), Vector3(0.45, 2.64, 0)).tri(Vector3(0, 2.5, 0), Vector3(0, 2.78, 0), Vector3(0.45, 2.64, 0))
			f.c("#3a2a24").box(Vector3(0, 0.42, 1.2), Vector3(0.5, 0.84, 0.08))
		"balloon":
			f.on(P.FLOAT, Vector3(rng.randf() * 6.0, 0, 0))
			for i in 10:
				f.c([e.acc(0), Color("#fbf0d8"), e.acc(1), e.acc(2)][i % 4])
				f.at(Vector3(0, 2.2, 0), Vector3(0, 36 * i, 0))
				var prev := Vector3(0, 0, 0.12)
				for j in 5:
					var t := (j + 1) / 5.0
					var nx := Vector3(0, 1.9 * t, sin(PI * (0.08 + 0.92 * t)) * 0.95)
					var w0 := maxf(0.04, prev.z) * 0.325
					var w1 := maxf(0.01, nx.z) * 0.325
					f.quad(prev + Vector3(-w0, 0, 0), prev + Vector3(w0, 0, 0), nx + Vector3(w1, 0, 0), nx + Vector3(-w1, 0, 0))
					prev = nx
				f.pop()
			f.c("#8a5d3b").lathe([Vector2(0.22, 1.35), Vector2(0.28, 1.7), Vector2(0.22, 1.68)], 8)
			for i in 4: f.rod(Vector3(0.24 * sin(i * PI / 2), 1.68, 0.24 * cos(i * PI / 2)), Vector3(0.14 * sin(i * PI / 2), 2.24, 0.14 * cos(i * PI / 2)), 0.014, 0.014, 3)
		"gear":
			f.c("#c08a3c" if rng.randf() < 0.6 else "#8f9498").at(Vector3(0, 0.52, 0), Vector3(-12, 0, rng.randf_range(-30, 30)))
			CastFighters._gear(f, 0.62, 10, 0.16)
			f.pop()
			f.c("#8a5a34").at(Vector3(0.6, 0.24, 0.25), Vector3(-70, 20, 0))
			CastFighters._gear(f, 0.34, 8, 0.12)
			f.pop()
		"crates":
			for i in 3: f.c(Color("#b08050").darkened(0.08 * i)).at([Vector3(-0.3, 0.28, 0), Vector3(0.36, 0.24, 0.1), Vector3(-0.1, 0.76, 0.05)][i], Vector3(0, 17 * i, 0)).box(Vector3.ZERO, Vector3.ONE * [0.56, 0.48, 0.42][i]).c(e.acc(i)).box(Vector3.ZERO, Vector3([0.58, 0.5, 0.44][i], 0.09, [0.58, 0.5, 0.44][i])).pop()
		"target":
			f.c("#7a5a3a").rod(Vector3(-0.35, 0, -0.1), Vector3(0, 1.1, 0), 0.05).rod(Vector3(0.35, 0, -0.1), Vector3(0, 1.1, 0), 0.05)
			for i in 4: f.c([e.acc(0), Color("#fbf0d8"), e.acc(0), e.acc(1)][i]).at(Vector3(0, 1.0, 0.03 + 0.025 * i), Vector3(90, 0, 0)).lathe([Vector2(0.52 - 0.13 * i, 0), Vector2(0, 0.012)], 14, false).pop()
		"confetti":
			for i in 7: f.c(e.acc()).at(Vector3(rng.randf_range(-0.4, 0.4), 0.03, rng.randf_range(-0.4, 0.4)), Vector3(0, rng.randf() * 90, 0)).box(Vector3.ZERO, Vector3(0.09, 0.012, 0.05)).pop()
		"pinwheel":
			f.c("#fbf0d8").rod(Vector3.ZERO, Vector3(0, 0.62, 0), 0.02, 0.02, 4).on(P.SPIN_Z, Vector3(0, 0.62, 0.04))
			for i in 4: f.c(e.acc(i % 3)).at(Vector3(0, 0.62, 0.04), Vector3(0, 0, 90 * i)).tri(Vector3.ZERO, Vector3(0.2, 0.06, 0), Vector3(0.06, 0.22, 0)).tri(Vector3.ZERO, Vector3(0.06, 0.22, 0), Vector3(0.2, 0.06, 0)).pop()
		"wheel":
			for q: float in [-0.35, 0.35]: f.c("#a05a34").rod(Vector3(-1.0, 0, q), Vector3(0, 2.6, q), 0.09).rod(Vector3(1.0, 0, q), Vector3(0, 2.6, q), 0.09)
			f.on(P.SPIN_Z, Vector3(0, 2.6, 0)).c("#d8b060")
			for q: float in [-0.22, 0.22]: f.at(Vector3(0, 2.6, q), Vector3(90, 0, 0)).ring(Vector3.ZERO, 2.0, 0.07, 26, 4).pop()
			for i in 10:
				var a := TAU * i / 10.0
				var o := Vector3(sin(a) * 2.0, 2.6 + cos(a) * 2.0, 0)
				f.c("#d8b060").rod(Vector3(0, 2.6, 0), o, 0.035).c(e.acc(i % 3)).box(o - Vector3(0, 0.22, 0), Vector3(0.44, 0.36, 0.5), 0.8).c("#fbf0d8").box(o + Vector3(0, 0.04, 0), Vector3(0.52, 0.07, 0.56))
			f.c(e.acc(0)).ball(Vector3(0, 2.6, 0), 0.3, 10, 7).on(P.BODY)
		"carousel":
			f.c("#c8443a").lathe([Vector2(1.9, 0), Vector2(1.85, 0.25), Vector2(0, 0.27)], 18, false).c("#e8c868").lathe([Vector2(0.3, 0.25), Vector2(0.24, 2.2)], 10)
			for i in 14:
				var a := TAU * i / 14.0
				var b := TAU * (i + 1) / 14.0
				f.c(e.acc(0) if i % 2 == 0 else Color("#fbf0d8")).tri(Vector3(sin(a) * 2.05, 2.1, cos(a) * 2.05), Vector3(sin(b) * 2.05, 2.1, cos(b) * 2.05), Vector3(0, 3.1, 0))
				f.quad(Vector3(sin(a) * 2.05, 1.85, cos(a) * 2.05), Vector3(sin(b) * 2.05, 1.85, cos(b) * 2.05), Vector3(sin(b) * 2.05, 2.1, cos(b) * 2.05), Vector3(sin(a) * 2.05, 2.1, cos(a) * 2.05))
			for i in 6:
				var a := TAU * i / 6.0
				var o := Vector3(sin(a) * 1.35, 0.75 + 0.2 * (i % 2), cos(a) * 1.35)
				f.c("#e8c868").rod(Vector3(o.x, 0.25, o.z), Vector3(o.x, 2.1, o.z), 0.035)
				f.c([Color("#fbf0d8"), e.acc(2), e.acc(1)][i % 3]).at(o, Vector3(0, rad_to_deg(a) + 90, 0)).ball(Vector3.ZERO, Vector3(0.16, 0.18, 0.32), 8, 5).limb(Vector3(0, 0.08, 0.24), Vector3(0, 0.36, 0.38), 0.09, 0.07).ball(Vector3(0, 0.4, 0.46), Vector3(0.08, 0.09, 0.15), 6, 4)
				for q: Vector3 in [Vector3(0.09, 0, 0.2), Vector3(-0.09, 0, 0.2), Vector3(0.09, 0, -0.2), Vector3(-0.09, 0, -0.2)]: f.rod(q + Vector3(0, -0.08, 0), q + Vector3(0, -0.4, 0.06), 0.04, 0.03, 4)
				f.pop()
			f.c(e.acc(1), 0.3).ball(Vector3(0, 3.2, 0), 0.17, 9, 6)
		"clocktower":
			f.c("#9a6a44").box(Vector3(0, 1.3, 0), Vector3(1.2, 2.6, 1.2), 0.86).c("#7a4a30").box(Vector3(0, 2.72, 0), Vector3(1.3, 0.18, 1.3)).c("#b88450").box(Vector3(0, 3.35, 0), Vector3(1.05, 1.15, 1.05))
			f.c(e.acc(2)).lathe([Vector2(0.95, 3.9), Vector2(0.4, 4.5), Vector2(0, 5.1)], 4, false)
			for a: float in [0.0, 90.0, 180.0, 270.0]: f.at(Vector3(0, 3.35, 0), Vector3(0, a, 0)).c("#fbf0d8", 0.2).at(Vector3(0, 0, 0.54), Vector3(90, 0, 0)).lathe([Vector2(0.4, 0), Vector2(0, 0.02)], 14, false).pop().c("#3a2a24").box(Vector3(0, 0.12, 0.57), Vector3(0.045, 0.26, 0.02)).box(Vector3(0.09, 0, 0.57), Vector3(0.2, 0.045, 0.02)).pop()
		"icearch":
			for i in 9:
				var a := PI * i / 8.0
				f.c(e.acc(1).lerp(Color.WHITE, 0.45 + 0.04 * i), 0.15).at(Vector3(cos(a) * 1.3, sin(a) * 1.9, 0), Vector3(0, 0, rad_to_deg(a))).box(Vector3.ZERO, Vector3(0.5, 0.62, 0.5), 0.92).pop()
			for i in 5: f.crystal(Vector3(-0.8 + 0.4 * i, 1.62 - 0.2 * absf(i - 2), 0), -0.4, 0.06)
		"snowlamp":
			for i in 4: f.c("#f4faff").rock(Vector3(0.3 * sin(i * PI / 2), 0.16, 0.3 * cos(i * PI / 2)), Vector3(0.22, 0.18, 0.22), 0.08, 7)
			for i in 3: f.c("#f4faff").rock(Vector3(0.18 * sin(i * TAU / 3), 0.46, 0.18 * cos(i * TAU / 3)), Vector3(0.18, 0.15, 0.18), 0.08, 7)
			f.c("#ffe0a0", 0.95).ball(Vector3(0, 0.26, 0), 0.17, 8, 6).c("#f4faff").ball(Vector3(0, 0.68, 0), 0.17, 8, 5)
		"snowman":
			f.c("#f8fcff").ball(Vector3(0, 0.36, 0), 0.42, 11, 8).ball(Vector3(0, 0.95, 0), 0.31, 10, 7).ball(Vector3(0, 1.4, 0), 0.23, 10, 7).c("#e8863a").rod(Vector3(0, 1.4, 0.2), Vector3(0, 1.38, 0.5), 0.045, 0.0, 6)
			f.c("#2a2a38").ball(Vector3(-0.08, 1.47, 0.2), 0.03, 5, 4).ball(Vector3(0.08, 1.47, 0.2), 0.03, 5, 4).lathe([Vector2(0.26, 1.58), Vector2(0.26, 1.61), Vector2(0.17, 1.61), Vector2(0.16, 1.9), Vector2(0, 1.9)], 10).c(e.acc(2)).ring(Vector3(0, 1.18, 0), 0.25, 0.06, 12, 5)
			f.c("#6a4a3a").rod(Vector3(0.26, 1.0, 0), Vector3(0.75, 1.3, 0.1), 0.025).rod(Vector3(-0.26, 1.0, 0), Vector3(-0.7, 1.35, 0.1), 0.025)
		"lampwheel":
			f.c("#5a6080").lathe([Vector2(0.8, 0), Vector2(0.5, 0.35), Vector2(0.16, 0.5), Vector2(0.12, 3.0)], 9, false)
			for j in 3:
				var y := 1.3 + 0.8 * j
				var r2 := 1.45 - 0.38 * j
				f.c("#5a6080").ring(Vector3(0, y, 0), r2, 0.05, 20, 4)
				for i in 8 - 2 * j:
					var a := TAU * i / (8.0 - 2 * j) + j * 0.4
					f.c("#5a6080").rod(Vector3(0, y, 0), Vector3(sin(a) * r2, y, cos(a) * r2), 0.03).c([Color("#ffe0a0"), e.acc(0), e.acc(2)][(i + j) % 3], 0.95).ball(Vector3(sin(a) * r2, y - 0.24, cos(a) * r2), Vector3(0.13, 0.17, 0.13), 7, 5)
			f.c(e.acc(0), 0.9).at(Vector3(0, 3.3, 0)).plate(CastFighters.star(0.42, 0.18), 0.12).pop()
		"obsidian":
			f.c("#2c2430", 0.05)
			for i in 5: f.crystal(Vector3(0.42 * sin(i * 2.4), 0, 0.42 * cos(i * 2.4)), 2.3 - 0.36 * i, 0.32 - 0.03 * i, Vector3(16 * cos(i * 2.4), 0, -16 * sin(i * 2.4)), 5)
			f.c(e.acc(0), 0.85).ball(Vector3(0.1, 0.05, 0.4), Vector3(0.3, 0.08, 0.22), 7, 4)
		"deadtree":
			f.c("#3a2c2c").tube([Vector3.ZERO, Vector3(0.12, 0.9, 0), Vector3(-0.08, 1.7, 0.06), Vector3(0.18, 2.5, 0)], 0.21, 0.05, 6)
			for i in 5:
				var a := i * 2.4
				var y := 1.0 + 0.3 * i
				var o := Vector3(sin(a) * 0.75, y + 0.55, cos(a) * 0.75)
				f.c("#3a2c2c").tube([Vector3(0, y, 0), Vector3(sin(a) * 0.4, y + 0.2, cos(a) * 0.4), o], 0.08, 0.025, 5).c(e.acc(i % 2), 0.9).ball(o, 0.07, 6, 4)
		"vent":
			f.c("#4a3c3e").lathe([Vector2(0.95, 0), Vector2(0.62, 0.6), Vector2(0.36, 1.15), Vector2(0.24, 1.12), Vector2(0.1, 0.8)], 9, false).c(e.acc(0), 0.95).lathe([Vector2(0.27, 1.0), Vector2(0, 1.02)], 9, false)
			f.on(P.FLOAT, Vector3(rng.randf() * 6.0, 0, 0)).c("#7a6a6c")
			for i in 3: f.ball(Vector3(0.12 * i, 1.6 + 0.42 * i, 0.05 * i), 0.24 + 0.09 * i, 8, 5)
		"ribs":
			for i in 5:
				var z := -1.0 + 0.5 * i
				var s := 1.0 - 0.13 * absf(i - 1.5)
				for q: float in [-1.0, 1.0]: f.c("#e0d0bc").tube([Vector3(0, 0.05, z), Vector3(q * 0.7 * s, 0.3, z), Vector3(q * 0.72 * s, 1.0 * s, z), Vector3(q * 0.25 * s, 1.4 * s, z + 0.08)], 0.075, 0.03, 5)
				f.ball(Vector3(0, 0.08, z), Vector3(0.15, 0.12, 0.2), 6, 4)
		"brazier":
			for i in 3: f.c("#4a4048").rod(Vector3(0.34 * sin(i * TAU / 3), 0, 0.34 * cos(i * TAU / 3)), Vector3(0.1 * sin(i * TAU / 3), 0.8, 0.1 * cos(i * TAU / 3)), 0.045)
			f.lathe([Vector2(0.12, 0.7), Vector2(0.42, 1.0), Vector2(0.36, 1.0)], 9)
			Scenery.fire(f, Vector3(0, 0.95, 0), 0.75)
			f.on(P.BODY)
		"volcano":
			f.c("#4a3a3c").lathe([Vector2(2.4, 0), Vector2(1.7, 0.9), Vector2(1.0, 2.2), Vector2(0.7, 3.0), Vector2(0.5, 2.9), Vector2(0.4, 2.6)], 11, false).c(e.acc(0), 0.95).lathe([Vector2(0.52, 2.8), Vector2(0, 2.84)], 11, false)
			for i in 4:
				var a := 0.5 + i * 1.7
				var d := Vector3(sin(a), 0, cos(a))
				f.c(e.acc(0), 0.95).tube([d * 0.62 + Vector3(0, 3.0, 0), d * 0.98 + Vector3(0, 2.25, 0), d.rotated(Vector3.UP, 0.12) * 1.68 + Vector3(0, 0.95, 0), d * 2.3 + Vector3(0, 0.08, 0)], 0.11, 0.16, 5)
			f.on(P.FLOAT).c("#6a5a5c")
			for i in 4: f.ball(Vector3(0.25 * i - 0.2, 3.5 + 0.42 * i, 0.1 * i), 0.4 + 0.12 * i, 9, 6)
			f.on(P.BODY)
		"throne":
			f.c("#3a3038").box(Vector3(0, 0.15, 0), Vector3(2.2, 0.3, 2.0)).box(Vector3(0, 0.4, -0.1), Vector3(1.6, 0.25, 1.4)).c("#4a3c44").box(Vector3(0, 0.85, 0), Vector3(1.1, 0.7, 0.9)).box(Vector3(0, 1.9, -0.42), Vector3(1.1, 1.8, 0.24), 0.8)
			for q: float in [-1.0, 1.0]: f.box(Vector3(q * 0.56, 1.3, 0.05), Vector3(0.2, 0.36, 0.86)).crystal(Vector3(q * 0.52, 2.6, -0.42), 0.8, 0.14, Vector3(0, 0, -14 * q))
			f.crystal(Vector3(0, 2.7, -0.42), 1.1, 0.17).c(e.acc(0), 0.8).ball(Vector3(0, 2.3, -0.28), Vector3(0.17, 0.2, 0.08), 9, 6).c(e.acc(2)).box(Vector3(0, 1.22, 0.05), Vector3(0.86, 0.08, 0.76))
		"tallshroom":
			var h := rng.randf_range(1.1, 2.5)
			var c := e.acc(0) if rng.randf() < 0.5 else e.fol(1).lightened(0.2)
			f.c("#ece4fa").tube([Vector3.ZERO, Vector3(0.1, h * 0.5, 0), Vector3(0, h, 0)], 0.17, 0.12, 8)
			f.c(c, 0.12).lathe([Vector2(0.86, h - 0.12), Vector2(0.78, h + 0.16), Vector2(0.45, h + 0.48), Vector2(0, h + 0.6)], 13).c("#fff4e0", 0.35).lathe([Vector2(0.1, h - 0.02), Vector2(0.84, h - 0.1)], 13)
			f.c("#fff8e8", 0.6)
			for i in 6: f.ball(Vector3(sin(i * 2.4) * 0.52, h + 0.4 - 0.05 * (i % 3), cos(i * 2.4) * 0.52), 0.085, 6, 4)
		"hedge":
			f.on(P.SWAY).c(e.fol()).box(Vector3(0, 0.55, 0), Vector3(1.5, 1.1, 0.55), 0.94).c(e.fol(2).lightened(0.05)).ball(Vector3(-0.5, 1.35, 0), 0.36, 9, 6).ball(Vector3(0.5, 1.35, 0), 0.36, 9, 6).c(e.acc())
			for i in 7: f.ball(Vector3(-0.6 + 0.2 * i, 0.35 + 0.28 * (i % 3), 0.29), 0.06, 5, 4)
			f.on(P.BODY)
		"moonlamp":
			f.c("#5a4c80").tube([Vector3.ZERO, Vector3(0, 1.4, 0), Vector3(0.18, 1.85, 0), Vector3(0.5, 1.85, 0)], 0.06, 0.035, 6).c("#ffeeb8", 0.95).at(Vector3(0.5, 1.48, 0)).plate(_moon(0.27), 0.1).pop()
		"mask":
			f.c("#5a4c80").rod(Vector3.ZERO, Vector3(0, 0.95, 0), 0.04).c("#f8f0ff").at(Vector3(0, 1.2, 0)).ball(Vector3.ZERO, Vector3(0.32, 0.4, 0.12), 11, 8).c("#2a2040").ball(Vector3(-0.12, 0.07, 0.1), Vector3(0.08, 0.05, 0.04), 7, 4).ball(Vector3(0.12, 0.07, 0.1), Vector3(0.08, 0.05, 0.04), 7, 4).c("#c84a78").ball(Vector3(0, -0.17, 0.1), Vector3(0.09, 0.03, 0.03), 7, 4)
			for i in 5: f.c(e.acc(i % 3)).at(Vector3(0, 0.3, 0), Vector3(0, 0, -44 + 22 * i)).leaf(0.52, 0.16, 0.2, 3).pop()
			f.pop()
		"moongate":
			f.c("#c8bcec").lathe([Vector2(1.9, 0), Vector2(1.75, 0.26), Vector2(0, 0.28)], 14, false)
			for i in 18:
				var a := TAU * i / 18.0
				if absf(sin(a / 2.0)) < 0.12: continue
				f.c(Color("#e8e0ff").darkened(0.05 * (i % 2))).at(Vector3(sin(a) * 1.5, 1.85 - cos(a) * 1.5, 0), Vector3(0, 0, rad_to_deg(a))).box(Vector3.ZERO, Vector3(0.56, 0.4, 0.5)).pop()
			f.on(P.FLOAT).c("#fff0c0", 0.95).at(Vector3(0, 1.95, 0)).plate(_moon(0.62), 0.16).pop().on(P.BODY)
		"fountain":
			f.c("#c8bcec").lathe([Vector2(1.7, 0), Vector2(1.75, 0.5), Vector2(1.5, 0.5), Vector2(1.45, 0.3), Vector2(0, 0.3)], 16).c("#b0e0ff", 0.55).lathe([Vector2(1.48, 0.42), Vector2(0, 0.44)], 16, false).c("#e8e0ff").lathe([Vector2(0.24, 0.3), Vector2(0.16, 1.2), Vector2(0.85, 1.5), Vector2(0.78, 1.52), Vector2(0.12, 1.4), Vector2(0.1, 2.0), Vector2(0, 2.05)], 14)
			for i in 8: f.c("#d8f0ff", 0.5).tube([Vector3(0, 2.05, 0), Vector3(sin(i * PI / 4) * 0.45, 2.3, cos(i * PI / 4) * 0.45), Vector3(sin(i * PI / 4) * 0.8, 1.55, cos(i * PI / 4) * 0.8)], 0.035, 0.025, 4)
		"cactus":
			var h := rng.randf_range(1.3, 2.4)
			var c := e.fol()
			f.c(c).lathe([Vector2(0.22, 0), Vector2(0.27, h * 0.5), Vector2(0.23, h * 0.88), Vector2(0, h)], 8)
			for q: float in [-1.0, 1.0]: f.c(c.lightened(0.04)).tube([Vector3(q * 0.18, h * (0.42 + 0.1 * q), 0), Vector3(q * 0.58, h * (0.44 + 0.1 * q), 0), Vector3(q * 0.62, h * (0.78 + 0.1 * q), 0)], 0.15, 0.13, 7).ball(Vector3(q * 0.62, h * (0.78 + 0.1 * q), 0), 0.13, 7, 5)
			f.c("#e86a8a").flower(Vector3(0, h, 0), 0.17, 6, "#f088a0", "#ffe080")
		"dunerock":
			for i in 4: f.c(rock.lightened(0.05 * i)).at(Vector3(0.05 * i, 0.2 + 0.32 * i, 0), Vector3(0, 20 * i, 0)).rock(Vector3.ZERO, Vector3(0.75 - 0.13 * i, 0.22, 0.6 - 0.1 * i), 0.1, 8).pop()
		"brokenwall":
			for i in 7: f.c(rock.lightened(rng.randf_range(0.05, 0.16))).box(Vector3(-0.75 + 0.5 * (i % 4) + (0.25 if i > 3 else 0.0), 0.22 + (0.44 if i > 3 else 0.0), 0), Vector3(0.47, 0.42, 0.45), 0.97)
			f.c(e.acc(0)).box(Vector3(-0.25, 0.24, 0.24), Vector3(0.24, 0.24, 0.03))
		"pot":
			f.c("#c8683c").lathe([Vector2(0.16, 0), Vector2(0.34, 0.3), Vector2(0.3, 0.6), Vector2(0.17, 0.74), Vector2(0.23, 0.84), Vector2(0.13, 0.82)], 10).c(e.acc(0)).lathe([Vector2(0.347, 0.33), Vector2(0.342, 0.45)], 10)
			f.c("#b85c34").at(Vector3(0.55, 0.16, 0.2), Vector3(0, 40, 82)).lathe([Vector2(0.09, -0.3), Vector2(0.2, -0.05), Vector2(0.15, 0.18), Vector2(0.1, 0.24)], 9).pop()
		"obelisk":
			f.c(rock.lightened(0.1)).box(Vector3(0, 0.14, 0), Vector3(0.75, 0.28, 0.75)).box(Vector3(0, 1.15, 0), Vector3(0.44, 1.8, 0.44), 0.7).c(e.acc(1), 0.45).lathe([Vector2(0.22, 2.05), Vector2(0, 2.4)], 4, false).c(e.acc(0))
			for i in 4: f.box(Vector3(0, 0.6 + 0.36 * i, 0.215 - 0.02 * i), Vector3(0.17, 0.07 + 0.06 * (i % 2), 0.03))
		"skull":
			f.c("#f0e4cc").ball(Vector3(0, 0.3, 0), Vector3(0.28, 0.25, 0.32), 9, 6).box(Vector3(0, 0.16, 0.34), Vector3(0.22, 0.17, 0.32), 0.85).c("#4a3828").ball(Vector3(-0.13, 0.32, 0.25), 0.07, 6, 4).ball(Vector3(0.13, 0.32, 0.25), 0.07, 6, 4)
			for q: float in [-1.0, 1.0]: f.c("#d8c8a8").tube([Vector3(q * 0.22, 0.42, 0), Vector3(q * 0.6, 0.5, 0), Vector3(q * 0.78, 0.86, 0.1)], 0.075, 0.015, 5)
		"shard2":
			f.c(e.acc(0)).at(Vector3(0, 0.03, 0), Vector3(8, rng.randf() * 90, 5)).box(Vector3.ZERO, Vector3(0.2, 0.03, 0.14)).pop()
		"pyramid":
			for i in 7:
				var w := 4.2 - 0.56 * i
				if i == 6: f.c(e.acc(1), 0.4).lathe([Vector2(0.62, 2.6), Vector2(0, 3.2)], 4, false)
				else: f.c(rock.lightened(0.16 - 0.015 * i)).box(Vector3(0, 0.22 + 0.44 * i, 0), Vector3(w, 0.44, w))
			f.c("#4a3420").box(Vector3(0, 0.55, 2.0), Vector3(0.62, 1.1, 0.34)).c(e.acc(0)).box(Vector3(0, 1.2, 2.05), Vector3(1.0, 0.2, 0.4))
		"sundoor":
			f.c(rock.lightened(0.12)).box(Vector3(-1.05, 1.3, 0), Vector3(0.62, 2.6, 0.7), 0.88).box(Vector3(1.05, 1.3, 0), Vector3(0.62, 2.6, 0.7), 0.88).box(Vector3(0, 2.8, 0), Vector3(3.0, 0.45, 0.85)).c("#3a2a1c").box(Vector3(0, 1.2, -0.05), Vector3(1.5, 2.4, 0.3)).c("#ffe080", 0.95).at(Vector3(0, 1.5, 0.14), Vector3(90, 0, 0)).lathe([Vector2(0.48, 0), Vector2(0, 0.05)], 16, false).pop()
			for i in 12: f.at(Vector3(0, 1.5, 0.15), Vector3(0, 0, 30 * i)).box(Vector3(0, 0.62, 0), Vector3(0.05, 0.17, 0.03)).pop()
			f.c(e.acc(0)).box(Vector3(0, 2.8, 0.44), Vector3(2.0, 0.17, 0.03))
		"colossus":
			f.c(rock.lightened(0.14)).box(Vector3(0, 0.3, 0), Vector3(2.1, 0.6, 2.4)).box(Vector3(0, 1.0, -0.2), Vector3(1.5, 0.8, 1.3), 0.9).box(Vector3(0, 1.95, -0.3), Vector3(1.3, 1.2, 0.8), 0.86)
			for q: float in [-1.0, 1.0]: f.box(Vector3(q * 0.42, 0.95, 0.75), Vector3(0.42, 0.7, 0.9)).box(Vector3(q * 0.78, 1.7, 0.05), Vector3(0.3, 0.9, 0.5))
			f.ball(Vector3(0, 2.95, -0.25), Vector3(0.42, 0.46, 0.4), 10, 7).c(e.acc(0)).lathe([Vector2(0.62, 2.45), Vector2(0.56, 3.1), Vector2(0.3, 3.45), Vector2(0, 3.5)], 8, false, Vector3(0, 0, -0.38), 0.7).c(e.acc(1), 0.4).ball(Vector3(0, 3.25, 0.1), 0.1, 7, 5)
		_: return false
	return true


## Outline of a waxing moon, for Forge.plate.
static func _moon(r: float) -> Array:
	var out := []
	for i in 13:
		var a := lerpf(-0.75, 0.75, i / 12.0) * PI
		out.append(Vector2(cos(a), sin(a)) * r)
	for i in range(11, 0, -1):
		var a := lerpf(-1.855, 1.855, i / 12.0)
		out.append(Vector2(cos(a) * 0.737 - 0.5, sin(a) * 0.737) * r)
	return out


## The relic of a pack, for its icon. About 0.85 from the middle to every side.
static func relic(id: String) -> Forge:
	var f := Forge.new(3)
	match id:
		"REL-P1":
			f.c("#f0d8b8")
			for i in 26:
				var a := i * 0.42
				var r := 0.09 + 0.026 * i
				f.c(Color("#f4e2c4") if i % 4 < 2 else Color("#d88a6a")).ball(Vector3(cos(a) * r * 0.86 - 0.06, sin(a) * r * 0.86, 0), Vector3(0.07 + 0.011 * i, 0.07 + 0.011 * i, 0.08 + 0.011 * i), 9, 6)
			f.c("#c8a04c").at(Vector3(0.12, -0.66, 0), Vector3(0, 0, 74)).lathe([Vector2(0.2, -0.1), Vector2(0.32, 0.14), Vector2(0.26, 0.14)], 12).pop()
		"REL-P2":
			f.at(Vector3.ZERO, Vector3(0, 0, -18)).c("#d8a848").box(Vector3.ZERO, Vector3(1.45, 0.82, 0.1)).c("#f4d888").box(Vector3(0, 0, 0.055), Vector3(1.2, 0.6, 0.03)).c("#a8402c")
			f.at(Vector3(0, 0, 0.09)).plate(CastFighters.star(0.26, 0.11), 0.05).pop()
			for q: float in [-1.0, 1.0]:
				for i in 4: f.c("#a87a2c").ball(Vector3(q * 0.72, -0.3 + 0.2 * i, 0), 0.075, 7, 5)
			f.pop()
		"REL-P3":
			f.c("#5a6a90").lathe([Vector2(0.42, -0.8), Vector2(0.36, -0.66), Vector2(0, -0.64)], 10).lathe([Vector2(0.44, 0.34), Vector2(0.2, 0.62), Vector2(0, 0.66)], 10).ring(Vector3(0, 0.76, 0), 0.13, 0.035, 12, 5)
			for i in 6: f.rod(Vector3(sin(i * TAU / 6) * 0.38, -0.68, cos(i * TAU / 6) * 0.38), Vector3(sin(i * TAU / 6) * 0.38, 0.38, cos(i * TAU / 6) * 0.38), 0.035)
			f.c("#ffe8a0", 0.95).ball(Vector3(0, -0.18, 0), Vector3(0.23, 0.36, 0.23), 11, 8)
		"REL-P4":
			f.c("#4a3a40").lathe([Vector2(0.62, -0.5), Vector2(0.66, -0.12), Vector2(0.58, -0.12), Vector2(0.55, -0.46)], 14)
			for i in 7:
				var a := TAU * i / 7.0
				f.c("#4a3a40").crystal(Vector3(sin(a) * 0.61, -0.16, cos(a) * 0.61), 0.72 if i % 2 == 0 else 0.5, 0.13).c("#ff8a3a", 0.95).ball(Vector3(sin(a) * 0.66, -0.3, cos(a) * 0.66), 0.09, 7, 5)
		"REL-P5":
			f.c("#f8f2ff").ball(Vector3(0, -0.06, 0), Vector3(0.56, 0.7, 0.2), 15, 11).c("#2a2040").ball(Vector3(-0.21, 0.08, 0.16), Vector3(0.14, 0.08, 0.06), 9, 5).ball(Vector3(0.21, 0.08, 0.16), Vector3(0.14, 0.08, 0.06), 9, 5)
			f.c("#c84a78").tube([Vector3(-0.22, -0.32, 0.17), Vector3(0, -0.42, 0.18), Vector3(0.22, -0.32, 0.17)], 0.045, 0.045, 6).c("#d8b050").ring(Vector3(0, 0.5, 0.05), 0.12, 0.04, 10, 5).c("#e8a0b8").ball(Vector3(-0.34, -0.16, 0.14), 0.07, 7, 5).ball(Vector3(0.34, -0.16, 0.14), 0.07, 7, 5)
		"REL-P6":
			f.at(Vector3(0, -0.12, 0), Vector3(32, 0, 0)).c("#c89a4c").lathe([Vector2(0.8, -0.1), Vector2(0.82, 0.04), Vector2(0.7, 0.06), Vector2(0, 0.06)], 22).c("#f4e0a8").lathe([Vector2(0.62, 0.065), Vector2(0, 0.075)], 22).c("#1f9a94")
			for i in 12: f.ball(Vector3(sin(i * TAU / 12) * 0.52, 0.08, cos(i * TAU / 12) * 0.52), 0.045, 6, 4)
			f.c("#a8402c").tri(Vector3(0, 0.08, 0.42), Vector3(0, 0.08, -0.3), Vector3(0, 0.75, -0.34)).tri(Vector3(0, 0.08, -0.3), Vector3(0, 0.08, 0.42), Vector3(0, 0.75, -0.34)).rod(Vector3(0, 0.08, 0.42), Vector3(0, 0.75, -0.34), 0.05).rod(Vector3(0, 0.08, -0.32), Vector3(0, 0.75, -0.34), 0.05).pop()
	return f
