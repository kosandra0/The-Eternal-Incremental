class_name Fauna
extends RefCounted
## Small wild animals beside the road. Feet at y = 0, looking at +Z, in the size they have in the world.

const P := Forge.P
## id: [body of FigureGear.beast, size, fur, belly]
const BEASTS := {
	"hare": ["hare", 1.12, "#a98660", "#f0e2c8"], "snowhare": ["hare", 1.12, "#f2f5f6", "#ffffff"], "starhare": ["hare", 1.12, "#8f8fc8", "#e4e0ff"],
	"deer": ["deer", 1.5, "#b07a4a", "#f2dfc0"], "paledeer": ["deer", 1.5, "#d8cfe0", "#ffffff"], "reindeer": ["deer", 1.45, "#8a7464", "#efe8de"],
	"fox": ["fox", 1.25, "#d9743a", "#fff1dc"], "snowfox": ["fox", 1.25, "#eef3f5", "#ffffff"], "boar": ["boar", 1.4, "#6b5040", "#9a7a62"], "badger": ["badger", 1.15, "#6a6664", "#d8d4cc"],
	"cat": ["cat", 1.1, "#c98a4a", "#fff0da"], "frog": ["frog", 1.15, "#86b04a", "#e8f0b8"], "turtle": ["turtle", 1.25, "#6f8f4a", "#b9b06a"], "snail": ["snail", 0.85, "#c08a5a", "#e8d0a8"], "beetle": ["beetle", 0.9, "#3f7a8a", "#d8c060"]}


static func ids() -> Array: return BEASTS.keys() + ["sheep", "squirrel", "hedgehog", "crab", "bird", "gull", "butterfly", "glowmoth"]


static func build(id: String) -> Forge:
	var f := Forge.new(hash(id))
	if BEASTS.has(id):
		var b: Array = BEASTS[id]
		f.at(Vector3.ZERO, Vector3.ZERO, b[1])
		FigureGear.beast(f, b[0], Color(b[2]), Color(b[3]), Color("#bfe8ff"))
		if id == "deer": for i in 8: f.on(P.BODY).c("#f2dfc0").ball(Vector3(0.1 * (1 if i % 2 == 0 else -1), 0.52 + 0.03 * (i % 3), -0.2 + 0.045 * i), 0.016, 4, 3)
		f.pop()
		return f.soft_shade(0.22).ground_shade(0.4, 0.14)
	var dark := Color("#2c2224")
	match id:
		"sheep":
			f.at(Vector3.ZERO, Vector3.ZERO, 1.15)
			for x: int in [-1, 1]:
				for z: int in [-1, 1]:
					var t := Vector3(0.12 * x, 0.3, 0.17 * z)
					f.on(P.LEG_L if x * z > 0 else P.LEG_R, t).c(dark.lightened(0.12)).sweep([t, Vector3(t.x, 0.02, t.z)], [0.045, 0.034], 6)
			f.on(P.BODY)
			for i in 11:
				var a := i * 2.4
				f.c(Color("#f4ecdc").darkened(0.05 * (i % 2))).ball(Vector3(0.14 * sin(a), 0.44 + 0.1 * cos(i * 1.7), -0.26 + 0.052 * i), 0.17 + 0.03 * (i % 3) * 0.6, 7, 5)
			f.c(dark.lightened(0.14)).sweep([Vector3(0, 0.5, 0.26), Vector3(0, 0.56, 0.4), Vector3(0, 0.49, 0.53)], [0.07, 0.085, 0.05], 8, 0.9, 2)
			f.c("#f4ecdc").ball(Vector3(0, 0.65, 0.36), Vector3(0.1, 0.07, 0.09), 7, 4)
			for q: int in [-1, 1]:
				f.c(dark.lightened(0.14)).sweep([Vector3(0.07 * q, 0.59, 0.37), Vector3(0.17 * q, 0.55, 0.35)], [0.03, 0.01], 5, 0.5).c("#ffffff").ball(Vector3(0.055 * q, 0.57, 0.46), 0.018, 5, 4).c("#14100f").ball(Vector3(0.06 * q, 0.57, 0.475), 0.01, 4, 3)
			f.on(P.TAIL, Vector3(0, 0.5, -0.3)).c("#f4ecdc").ball(Vector3(0, 0.45, -0.38), 0.06, 6, 4)
			f.pop()
		"squirrel":
			var k := Color("#b0623a")
			f.at(Vector3.ZERO, Vector3.ZERO, 0.9).on(P.BODY).c(k).sweep([Vector3(0, 0.1, -0.12), Vector3(0, 0.2, -0.05), Vector3(0, 0.34, 0.06)], [0.1, 0.12, 0.085], 9, 1.0, 2).c("#f6e2c4").ball(Vector3(0, 0.2, 0.05), Vector3(0.07, 0.11, 0.06), 7, 5)
			f.c(k).ball(Vector3(0, 0.44, 0.1), Vector3(0.095, 0.09, 0.105), 9, 6).ball(Vector3(0, 0.41, 0.19), Vector3(0.05, 0.045, 0.05), 7, 4).c(dark).ball(Vector3(0, 0.42, 0.24), 0.014, 5, 3)
			for q: int in [-1, 1]:
				f.c(k).sweep([Vector3(0.055 * q, 0.5, 0.08), Vector3(0.075 * q, 0.62, 0.06)], [0.03, 0.004], 5).c(dark).ball(Vector3(0.062 * q, 0.46, 0.17), 0.016, 5, 4).c(k.darkened(0.1)).sweep([Vector3(0.07 * q, 0.27, 0.07), Vector3(0.05 * q, 0.24, 0.17)], [0.026, 0.02], 5)
				f.on(P.LEG_L if q < 0 else P.LEG_R, Vector3(0.09 * q, 0.1, -0.03)).ball(Vector3(0.09 * q, 0.1, -0.03), Vector3(0.05, 0.09, 0.09), 7, 5).ball(Vector3(0.1 * q, 0.02, 0.05), Vector3(0.03, 0.02, 0.07), 6, 3).on(P.BODY)
			f.on(P.TAIL, Vector3(0, 0.1, -0.16)).c(k.lightened(0.08)).sweep([Vector3(0, 0.08, -0.14), Vector3(0, 0.16, -0.32), Vector3(0, 0.42, -0.34), Vector3(0, 0.62, -0.24), Vector3(0, 0.6, -0.14)], [0.04, 0.1, 0.13, 0.11, 0.03], 8, 0.8, 2)
			f.pop()
		"hedgehog":
			f.at(Vector3.ZERO, Vector3.ZERO, 1.35).on(P.BODY).c("#d8b890").ball(Vector3(0, 0.11, 0.1), Vector3(0.1, 0.09, 0.13), 8, 5).sweep([Vector3(0, 0.11, 0.17), Vector3(0, 0.1, 0.28)], [0.055, 0.016], 6).c(dark).ball(Vector3(0, 0.1, 0.29), 0.018, 5, 4)
			for q: int in [-1, 1]:
				f.c(dark).ball(Vector3(0.045 * q, 0.15, 0.21), 0.013, 5, 3)
				for z: int in [-1, 1]: f.on(P.LEG_L if q * z > 0 else P.LEG_R, Vector3(0.07 * q, 0.06, 0.08 * z)).c("#a98a66").ball(Vector3(0.08 * q, 0.02, 0.08 * z), Vector3(0.026, 0.022, 0.036), 5, 3).on(P.BODY)
			for i in 46:
				var y := f.rng.randf_range(-0.1, 1.0)
				var a := f.rng.randf() * TAU
				var d := Vector3(sqrt(1.0 - y * y) * sin(a), y, sqrt(1.0 - y * y) * cos(a))
				if d.z > 0.72: continue
				f.c(Color("#6b5644").lightened(f.rng.randf_range(0.0, 0.25))).rod(Vector3(0, 0.1, 0) + d * Vector3(0.12, 0.11, 0.15), Vector3(0, 0.1, 0) + (d + Vector3(0, 0.1, -0.25)).normalized() * Vector3(0.2, 0.2, 0.25), 0.022, 0.002, 4)
			f.c("#5a4636").ball(Vector3(0, 0.11, -0.01), Vector3(0.135, 0.125, 0.16), 8, 5)
			f.pop()
		"crab":
			f.at(Vector3.ZERO, Vector3.ZERO, 1.3).on(P.BODY).c("#d9603f").ball(Vector3(0, 0.11, 0), Vector3(0.16, 0.075, 0.12), 9, 5)
			for q: int in [-1, 1]:
				f.c("#d9603f").rod(Vector3(0.04 * q, 0.15, 0.09), Vector3(0.05 * q, 0.22, 0.11), 0.01).c(dark).ball(Vector3(0.05 * q, 0.23, 0.11), 0.018, 5, 4)
				f.on(P.ARM_L if q < 0 else P.SWING, Vector3(0.14 * q, 0.1, 0.06)).c("#e57a55").sweep([Vector3(0.13 * q, 0.1, 0.06), Vector3(0.22 * q, 0.13, 0.13), Vector3(0.18 * q, 0.14, 0.2)], [0.022, 0.025, 0.045], 6).on(P.BODY)
				for i in 3: f.on(P.LEG_L if (i + (q + 1) / 2) % 2 == 0 else P.LEG_R, Vector3(0.13 * q, 0.1, 0.05 - 0.06 * i)).c("#b94f33").sweep([Vector3(0.13 * q, 0.1, 0.04 - 0.06 * i), Vector3(0.23 * q, 0.13, 0.05 - 0.07 * i), Vector3(0.27 * q, 0.01, 0.05 - 0.08 * i)], [0.017, 0.014, 0.006], 4).on(P.BODY)
			f.pop()
		"bird", "gull":
			var k := Color("#5f86b8") if id == "bird" else Color("#f6f7f5")
			f.at(Vector3.ZERO, Vector3.ZERO, 1.7 if id == "bird" else 2.3).on(P.BODY)
			f.c(k).sweep([Vector3(0, 0.0, -0.13), Vector3(0, 0.0, 0.0), Vector3(0, 0.03, 0.1)], [0.022, 0.06, 0.045], 8, 1.0, 2).ball(Vector3(0, 0.05, 0.13), 0.046, 8, 5).c("#e9a23c").sweep([Vector3(0, 0.05, 0.165), Vector3(0, 0.04, 0.215)], [0.014, 0.002], 5).c("#f0d8b0" if id == "bird" else "#ffffff").ball(Vector3(0, -0.02, 0.05), Vector3(0.045, 0.04, 0.07), 7, 4)
			for q: int in [-1, 1]:
				f.c(dark).ball(Vector3(0.03 * q, 0.06, 0.155), 0.009, 4, 3)
				f.on(P.WING_L if q < 0 else P.WING_R, Vector3(0.04 * q, 0.02, 0.02)).c(k.darkened(0.12) if id == "bird" else Color("#c4ccd2"))
				var a := Vector3(0.04 * q, 0.03, 0.07)
				var b := Vector3(0.04 * q, 0.02, -0.06)
				var m := Vector3(0.18 * q, 0.06, 0.05)
				var t := Vector3(0.34 * q, 0.03, -0.06)
				var e := Vector3(0.17 * q, 0.05, -0.07)
				for v: Array in [[a, m, b], [m, e, b], [m, t, e]]: f.tri(v[0], v[1], v[2], Vector3.UP).tri(v[0], v[2], v[1], Vector3.UP)
				f.on(P.BODY)
			f.c(k.darkened(0.16)).tri(Vector3(-0.02, 0.0, -0.11), Vector3(0.02, 0.0, -0.11), Vector3(0.05, 0.0, -0.22), Vector3.UP).tri(Vector3(0.02, 0.0, -0.11), Vector3(-0.02, 0.0, -0.11), Vector3(-0.05, 0.0, -0.22), Vector3.UP)
			f.pop()
		"butterfly", "glowmoth":
			var lit := 0.8 if id == "glowmoth" else 0.1
			f.on(P.BODY).c("#3a302c").sweep([Vector3(0, 0, -0.06), Vector3(0, 0, 0.06)], [0.008, 0.012], 5)
			for q: int in [-1, 1]:
				f.on(P.WING_L if q < 0 else P.WING_R, Vector3.ZERO)
				for w: Array in [[0.2, 0.08, "#ffffff"], [0.14, -0.09, "#e8e0d0"]]:		# white: every one gets its own colour when drawn
					var t := Vector3(w[0] * q, 0.01, w[1] * 1.5)
					var s := Vector3(w[0] * 0.9 * q, 0.01, w[1] * 0.2 - 0.02)
					f.c(w[2], lit).tri(Vector3.ZERO, t, s, Vector3.UP).tri(Vector3.ZERO, s, t, Vector3.UP)
	return f.soft_shade(0.2)
