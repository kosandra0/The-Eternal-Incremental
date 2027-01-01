class_name Scenery
extends RefCounted
## Things people leave beside a road: signs, lamps, carts, small camps and farms, and the ten restored landmarks.
## Every piece stands on y = 0 and faces +Z (towards the road).

const P := Forge.P
const M := preload("res://tools/forge/mason.gd")
const WOOD := Mason.WOOD
const WOOD_D := Mason.WOOD_D
const STONE := Mason.STONE
const GOLD := Mason.GOLD
const IRON := Mason.IRON
const GREEN := Mason.GREEN
const LANDMARKS := ["bridges", "windmill", "wells", "lamps", "market", "orchard", "shrine", "clock", "observatory", "monument"]

## Per kit: what stands at the roadside, and which small scenes are set up further back.
const SETS := {
	"meadow": {"road": ["signpost", "milestone", "rails", "flowerbed", "bench", "lamp", "hay"], "site": ["farm", "cottage", "stall", "hives", "camp", "cart", "duckpond"]},
	"wood": {"road": ["signpost", "lamp", "logpile", "stump", "rails", "milestone"], "site": ["woodcutter", "camp", "fairyring", "cottage", "stall", "cart", "hives"]},
	"coast": {"road": ["anchor", "barrels", "signpost", "netrack", "lamp", "buoys"], "site": ["dock", "camp", "stall", "sandcastle", "cart", "fishrack", "cottage"]},
	"highlands": {"road": ["windflags", "lamp", "sled", "milestone", "logpile", "signpost"], "site": ["snowman", "camp", "woodcutter", "cottage", "icefishing", "cart", "standing"]},
	"emberfen": {"road": ["brazier", "milestone", "rails", "barrels", "signpost", "bones"], "site": ["kiln", "camp", "stilthut", "cart", "standing", "woodcutter", "stall"]},
	"cloudstep": {"road": ["windflags", "bench", "flowerbed", "lamp", "urn", "signpost"], "site": ["fountain", "bellarch", "stall", "camp", "kites", "cottage", "flowerspiral"]},
	"rootworks": {"road": ["valve", "lamp", "barrels", "milestone", "gearpost", "signpost"], "site": ["pump", "workshop", "camp", "cart", "greenhouse", "stall", "standing"]},
	"starfall": {"road": ["crystallamp", "milestone", "windflags", "signpost", "urn", "barrels"], "site": ["telescope", "camp", "stargarden", "cart", "dome", "standing", "stall"]},
	"archive": {"road": ["statue", "lamp", "bench", "urn", "bookpile", "signpost"], "site": ["readingnook", "bookstall", "fountain", "camp", "globe", "stall", "greenhouse"]},
	"quiet": {"road": ["crystallamp", "bench", "flowerbed", "urn", "statue", "milestone"], "site": ["fountain", "mirror", "stargarden", "camp", "flowerspiral", "bellarch", "globe"]},
}


static func landmark(id: String) -> Forge:
	var f := Forge.new(hash("wld_" + id))
	f.jitter = 0.015
	_landmark(f, id)
	return f.soft_shade(0.12).ground_shade(0.6, 0.2)


static func _cloth(k: Color, i: int) -> Color:
	return k if i % 2 == 0 else Color("#fbf1dc")


## Sloped, striped awning from the back (high) to the front (low), with a scalloped hem.
static func awning(f: Forge, w: float, y: float, d: float, k: Color, n: int = 7) -> void:
	for i in n:
		var x := (i - (n - 1) * 0.5) * w / n
		f.c(_cloth(k, i)).at(Vector3(x, y, 0), Vector3(20, 0, 0)).box(Vector3.ZERO, Vector3(w / n * 1.0, 0.04, d)).pop()
		f.ball(Vector3(x, y - 0.2 * d, d * 0.47), Vector3(w / n * 0.5, 0.1, 0.03), 7, 4)


static func fire(f: Forge, p: Vector3, s: float = 1.0) -> void:
	for i in 7: f.c(M.vary(f, "#8d8577")).rock(p + M.ringp(i, 7, 0.27 * s, 0.04 * s), Vector3(0.09, 0.07, 0.08) * s, 0.15, 5)
	for i in 3: f.c(WOOD_D).rod(p + M.ringp(i, 3, 0.2 * s, 0.04 * s), p + Vector3(0, 0.2 * s, 0), 0.035 * s, 0.03 * s, 5)
	var was := f.part
	f.on(P.SWAY, p)
	f.c("#ff8a3a", 0.9).lathe([Vector2(0.13 * s, 0.08 * s), Vector2(0.11 * s, 0.2 * s), Vector2(0, 0.46 * s)], 6, false, p).c("#ffe08a", 0.98).lathe([Vector2(0.07 * s, 0.1 * s), Vector2(0.06 * s, 0.18 * s), Vector2(0, 0.32 * s)], 6, false, p + Vector3(0.02, 0, 0.03) * s)
	f.on(was)


static func tent(f: Forge, p: Vector3, turn: float, k: Color, s: float = 1.0) -> void:
	f.at(p, Vector3(0, turn, 0), s)
	for q: int in [-1, 1]:
		for i in 3: f.c(_cloth(k, i) if i == 1 else k).at(Vector3(q * 0.36, 0.42, (i - 1) * 0.4), Vector3(0, 0, q * 40)).box(Vector3.ZERO, Vector3(0.035, 1.12, 0.4)).pop()
		f.c(WOOD_D).rod(Vector3(q * 0.74, 0, 0.6), Vector3(-q * 0.06, 0.92, 0.6), 0.025, 0.02, 5)
		f.c("#e8dcc0").rod(Vector3(q * 0.72, 0.1, -0.4), Vector3(q * 1.05, 0, -0.5), 0.01, 0.01, 3)
	f.c(Color(k).darkened(0.55))
	f.tri(Vector3(-0.66, 0.02, 0.56), Vector3(0.66, 0.02, 0.56), Vector3(0, 0.82, 0.56))
	f.tri(Vector3(0.66, 0.02, -0.56), Vector3(-0.66, 0.02, -0.56), Vector3(0, 0.82, -0.56))
	f.c("#d8c39a").box(Vector3(0, 0.05, 0.3), Vector3(0.5, 0.07, 0.8)).c("#b5533c").box(Vector3(0, 0.09, 0.42), Vector3(0.5, 0.05, 0.5))
	f.pop()


static func tree(f: Forge, p: Vector3, h: float, r: float, k: Color, fruit: Variant = null) -> void:
	f.on(P.BODY).at(p)
	f.c("#80623f").sweep([Vector3.ZERO, Vector3(0.05, h * 0.5, 0.02), Vector3(-0.03, h, 0)], [r * 0.2, r * 0.13, r * 0.09], 7)
	for i in 4: f.rod(M.ringp(i, 4, r * 0.1, 0.12), M.ringp(i, 4, r * 0.34, 0.0), r * 0.08, r * 0.03, 5)
	f.pop().on(P.SWAY, p).at(p + Vector3(0, h + r * 0.45, 0))
	f.c(k).ball(Vector3.ZERO, Vector3(r, r * 0.8, r) * 0.82, 9, 6)
	for i in 6:
		var q := M.ringp(i, 6, r * 0.62, r * (0.28 if i % 2 == 0 else -0.16))
		f.c(M.vary(f, k, 0.1)).ball(q, Vector3(r, r * 0.85, r) * f.rng.randf_range(0.42, 0.54), 7, 5)
	if fruit != null:
		for i in 9: f.c(fruit).ball(M.ringp(i, 9, r * 1.02, r * 0.4 * sin(i * 2.4)), r * 0.09, 6, 4)
	f.pop().on(P.BODY)


static func piece(f: Forge, k: String, e: ForgeEnv) -> void:
	f.on(P.BODY)
	var rock := Color(e.r.rock)
	var a0 := Color(e.r.accent[0])
	var a1 := Color(e.r.accent[1])
	var cloth: Color = [Color("#b5533c"), Color("#4f7f92"), Color("#7a9a4a"), Color("#8a6aa8"), Color("#d08a3c")][f.rng.randi() % 5]
	match k:
		# --- beside the road
		"signpost":
			f.c(WOOD_D).rod(Vector3.ZERO, Vector3(0.03, 1.3, 0), 0.055, 0.045, 6).c(GOLD).ball(Vector3(0.03, 1.33, 0), 0.06, 7, 4)
			for i in 3:
				var s := 1.0 if i % 2 == 0 else -1.0
				f.c(M.vary(f, WOOD, 0.1)).at(Vector3(0.03, 1.13 - 0.24 * i, 0.05), Vector3(0, 12.0 * s, f.rng.randf_range(-6, 6)))
				f.plate([Vector2(-0.14 * s, -0.085), Vector2(0.42 * s, -0.085), Vector2(0.56 * s, 0), Vector2(0.42 * s, 0.085), Vector2(-0.14 * s, 0.085)] if s > 0 else [Vector2(0.14, -0.085), Vector2(0.14, 0.085), Vector2(-0.42, 0.085), Vector2(-0.56, 0), Vector2(-0.42, -0.085)], 0.045)
				f.c("#fff3dc").box(Vector3(0.14 * s, 0.015, 0.03), Vector3(0.3, 0.022, 0.01)).box(Vector3(0.1 * s, -0.035, 0.03), Vector3(0.2, 0.018, 0.01)).pop()
			for i in 3: f.c(rock).rock(M.ringp(i, 3, 0.1, 0.03), Vector3(0.1, 0.08, 0.09), 0.15, 5)
			M.tuft(f, Vector3(-0.12, 0, 0.08), 0.22, Color(e.r.foliage[0]))
		"milestone":
			f.c(rock.lightened(0.12)).box(Vector3(0, 0.26, 0), Vector3(0.4, 0.52, 0.2), 0.9).at(Vector3(0, 0.52, 0), Vector3(90, 0, 0)).lathe([Vector2(0.18, -0.09), Vector2(0.18, 0.09), Vector2(0, 0.09)], 12, false).pop()
			f.c(rock.darkened(0.35)).box(Vector3(0, 0.44, 0.1), Vector3(0.18, 0.03, 0.02)).box(Vector3(0, 0.36, 0.1), Vector3(0.12, 0.03, 0.02)).c(GOLD).at(Vector3(0, 0.56, 0.1)).plate(CastFighters.star(0.075, 0.032), 0.025).pop()
			f.c(e.fol(0)).ball(Vector3(-0.17, 0.05, 0.08), Vector3(0.13, 0.07, 0.09), 7, 4).ball(Vector3(0.1, 0.63, -0.04), Vector3(0.12, 0.05, 0.08), 7, 4)
		"rails":
			for i in 4: f.c(M.vary(f, WOOD_D, 0.1)).box(Vector3(-1.05 + 0.7 * i, 0.32, 0), Vector3(0.1, 0.66, 0.1), 0.75)
			for i in 3:
				for y: float in [0.24, 0.5]: f.c(M.vary(f, WOOD, 0.12)).at(Vector3(-0.7 + 0.7 * i, y + f.rng.randf_range(-0.02, 0.02), 0.055), Vector3(0, 0, f.rng.randf_range(-4, 4))).box(Vector3.ZERO, Vector3(0.78, 0.085, 0.04)).pop()
			M.blooms(f, Vector3(-0.7, 0, 0.16), a0, 3, 0.2)
			M.tuft(f, Vector3(0.4, 0, 0.12), 0.26, e.fol(1))
		"flowerbed":
			for i in 10: f.c(M.vary(f, rock.lightened(0.1), 0.08)).rock(Vector3(0.62 * cos(TAU * i / 10.0), 0.05, 0.36 * sin(TAU * i / 10.0)), Vector3(0.15, 0.1, 0.1), 0.12, 5)
			f.c("#6f4f38").ball(Vector3(0, 0.02, 0), Vector3(0.56, 0.1, 0.3), 9, 4)
			for i in 9:
				var q := Vector3(0.4 * cos(i * 2.4) * sqrt(i / 9.0), 0.08, 0.2 * sin(i * 2.4) * sqrt(i / 9.0))
				f.c(e.fol(1)).rod(q, q + Vector3(0, 0.14, 0), 0.014, 0.01, 4).flower(q + Vector3(0, 0.15 + 0.04 * (i % 3), 0), 0.095, 5, [a0, a1, Color("#fff6e6")][i % 3], GOLD, 60)
		"bench":
			for q: int in [-1, 1]:
				f.c(IRON).box(Vector3(q * 0.42, 0.15, 0), Vector3(0.06, 0.3, 0.32)).box(Vector3(q * 0.42, 0.46, -0.17), Vector3(0.06, 0.4, 0.05))
			for i in 3: f.c(M.vary(f, WOOD, 0.08)).box(Vector3(0, 0.32, -0.1 + 0.11 * i), Vector3(1.05, 0.04, 0.095))
			for i in 2: f.c(M.vary(f, WOOD, 0.08)).box(Vector3(0, 0.47 + 0.13 * i, -0.15 - 0.02 * i), Vector3(1.05, 0.1, 0.035))
			f.c(cloth).ball(Vector3(-0.3, 0.42, -0.03), Vector3(0.13, 0.1, 0.07), 8, 5)
		"lamp":
			f.c(rock).box(Vector3(0, 0.06, 0), Vector3(0.26, 0.12, 0.26), 0.8)
			M.lamp_post(f, Vector3.ZERO, 1.5)
			M.pennant(f, Vector3(0, 0.3, -0.03), 0.95, cloth, 0.3, 90)
		"hay":
			for q: Vector3 in [Vector3(-0.34, 0.2, 0), Vector3(0.36, 0.2, 0.05), Vector3(0, 0.58, 0)]:
				f.c(M.vary(f, "#e0bd5c", 0.08)).at(q, Vector3(90, f.rng.randf_range(-9, 9), 0)).lathe([Vector2(0, -0.27), Vector2(0.2, -0.27), Vector2(0.21, 0), Vector2(0.2, 0.27), Vector2(0, 0.27)], 11, false)
				f.c("#b78d3c").ring(Vector3(0, 0.1, 0), 0.208, 0.014, 11, 3).ring(Vector3(0, -0.1, 0), 0.208, 0.014, 11, 3).c("#c9a044").ring(Vector3(0, 0.272, 0), 0.1, 0.012, 9, 3).pop()
			f.c(WOOD_D).rod(Vector3(0.68, 0, 0.1), Vector3(0.4, 0.95, 0), 0.022, 0.02, 5)
			for i in 3: f.c(IRON).rod(Vector3(0.4 + (i - 1) * 0.06, 0.95, 0), Vector3(0.34 + (i - 1) * 0.07, 1.16, 0), 0.012, 0.006, 4)
		"logpile": M.logs(f, Vector3.ZERO, 0, 3, 0.95, 0.12)
		"stump":
			f.c("#7a5c3e").lathe([Vector2(0.36, 0), Vector2(0.26, 0.14), Vector2(0.25, 0.34)], 9).c("#dcc08e").lathe([Vector2(0.25, 0.34), Vector2(0, 0.35)], 9, false).c("#b8955e").ring(Vector3(0, 0.352, 0), 0.15, 0.01, 10, 3).ring(Vector3(0, 0.352, 0), 0.07, 0.01, 8, 3)
			f.c(WOOD).at(Vector3(0.1, 0.36, 0.02), Vector3(0, 0, -48)).rod(Vector3.ZERO, Vector3(0, 0.62, 0), 0.022, 0.026, 5).c(IRON).plate([Vector2(-0.03, -0.05), Vector2(-0.03, 0.07), Vector2(0.17, 0.11), Vector2(0.17, -0.09)], 0.035).pop()
			f.c("#c9604e").ball(Vector3(-0.3, 0.13, 0.16), Vector3(0.09, 0.07, 0.09), 7, 4, 0.0).c("#f0e6d0").rod(Vector3(-0.3, 0, 0.16), Vector3(-0.3, 0.13, 0.16), 0.03, 0.025, 5)
		"anchor":
			f.at(Vector3(0, 0.05, 0), Vector3(-12, 20, 24)).c("#6f7a82").rod(Vector3(0, 0, 0), Vector3(0, 1.05, 0), 0.05, 0.045, 6).rod(Vector3(-0.27, 0.86, 0), Vector3(0.27, 0.86, 0), 0.035, 0.035, 5)
			f.sweep([Vector3(-0.46, 0.34, 0), Vector3(-0.3, 0.08, 0), Vector3(0, 0, 0), Vector3(0.3, 0.08, 0), Vector3(0.46, 0.34, 0)], [0.03, 0.05, 0.06, 0.05, 0.03], 6)
			f.at(Vector3(0, 1.13, 0), Vector3(90, 0, 0)).ring(Vector3.ZERO, 0.09, 0.022, 10, 4).pop().pop()
			f.c("#d9c394").ring(Vector3(0.3, 0.05, 0.2), 0.24, 0.045, 12, 5).ring(Vector3(0.3, 0.12, 0.2), 0.19, 0.045, 12, 5)
		"barrels":
			M.barrel(f, Vector3(-0.25, 0, 0), 1.25)
			M.barrel(f, Vector3(0.16, 0, 0.22), 1.0, "#8f6a45")
			M.crate(f, Vector3(0.32, 0, -0.16), 0.4, 14)
			M.sack(f, Vector3(-0.1, 0, 0.42), 0.9)
		"netrack":
			for q: int in [-1, 1]: f.c(WOOD_D).rod(Vector3(q * 0.7, 0, 0), Vector3(q * 0.62, 1.1, 0), 0.05, 0.035, 5)
			f.rod(Vector3(-0.75, 1.02, 0), Vector3(0.75, 1.06, 0), 0.035, 0.03, 5).c("#d8c8a0")
			for i in 8: f.rod(Vector3(-0.58 + 0.166 * i, 1.02, 0.02), Vector3(-0.5 + 0.14 * i, 0.24 + 0.1 * absf(i - 3.5) * 0.4, 0.1), 0.009, 0.009, 3)
			for i in 4: f.sweep([Vector3(-0.57, 0.9 - 0.17 * i, 0.03), Vector3(0, 0.8 - 0.18 * i, 0.08), Vector3(0.57, 0.9 - 0.17 * i, 0.03)], [0.009, 0.009, 0.009], 3)
			for i in 4: f.c(["#d9735a", "#f3ead6"][i % 2]).ball(Vector3(-0.45 + 0.3 * i, 0.98, 0.05), 0.06, 7, 4)
			f.c("#f2a65a").at(Vector3(0.56, 0.03, 0.3), Vector3(-90, 0, 20)).plate(CastFighters.star(0.16, 0.07), 0.04).pop()
		"buoys":
			for i in 3:
				f.at(Vector3(-0.35 + 0.33 * i, 0, 0.1 * (i % 2)), Vector3(0, 0, -14 + 13 * i)).c(["#d9735a", "#e2b14a", "#4f7f92"][i]).lathe([Vector2(0, 0), Vector2(0.15, 0.1), Vector2(0.17, 0.3), Vector2(0.06, 0.48), Vector2(0, 0.5)], 9).c("#f3ead6").ring(Vector3(0, 0.24, 0), 0.165, 0.026, 11, 4).c(WOOD).rod(Vector3(0, 0.46, 0), Vector3(0, 0.78, 0), 0.02, 0.016, 5).pop()
		"windflags":
			for q: int in [-1, 1]: f.c(WOOD_D).rod(Vector3(q * 0.95, 0, 0), Vector3(q * 0.95, 1.45 + 0.1 * q, 0), 0.045, 0.03, 6).c(GOLD).ball(Vector3(q * 0.95, 1.48 + 0.1 * q, 0), 0.05, 7, 4)
			f.on(P.SWAY, Vector3(0, 0.6, 0)).c("#e8dcc0").sweep([Vector3(-0.95, 1.32, 0), Vector3(0, 1.12, 0), Vector3(0.95, 1.5, 0)], [0.012, 0.012, 0.012], 3)
			for i in 7:
				var t := (i + 0.7) / 7.4
				var y := lerpf(1.32, 1.5, t) - 0.29 * 4.0 * t * (1.0 - t)
				f.c(["#b5533c", "#e2b14a", "#4f7f92", "#fbf1dc", "#7a9a4a"][i % 5]).plate([Vector2(-1.03 + 1.9 * t, y), Vector2(-0.95 + 1.9 * t, y - 0.27), Vector2(-0.87 + 1.9 * t, y)], 0.012)
			f.on(P.BODY)
		"sled":
			for q: int in [-1, 1]:
				f.c(M.vary(f, "#8f5a3c")).sweep([Vector3(q * 0.2, 0.05, -0.55), Vector3(q * 0.2, 0.04, 0.35), Vector3(q * 0.2, 0.14, 0.58), Vector3(q * 0.2, 0.3, 0.6)], [0.03, 0.03, 0.028, 0.02], 5)
				for z: float in [-0.35, 0.2]: f.rod(Vector3(q * 0.2, 0.05, z), Vector3(q * 0.17, 0.2, z), 0.02, 0.02, 4)
			for i in 4: f.c(M.vary(f, WOOD)).box(Vector3(-0.17 + 0.115 * i, 0.22, -0.1), Vector3(0.1, 0.03, 0.95))
			M.sack(f, Vector3(0, 0.23, -0.3), 1.1, "#b5533c")
			f.c("#5a8a6a").box(Vector3(0.02, 0.32, 0.1), Vector3(0.24, 0.18, 0.24)).c(GOLD).box(Vector3(0.02, 0.32, 0.1), Vector3(0.05, 0.19, 0.25)).box(Vector3(0.02, 0.32, 0.1), Vector3(0.25, 0.19, 0.05))
		"brazier":
			for i in 3: f.c("#4a4648").rod(M.ringp(i, 3, 0.26, 0), M.ringp(i, 3, 0.1, 0.62), 0.03, 0.028, 5)
			f.lathe([Vector2(0.08, 0.56), Vector2(0.24, 0.68), Vector2(0.3, 0.84), Vector2(0.24, 0.8), Vector2(0, 0.72)], 10)
			fire(f, Vector3(0, 0.68, 0), 0.8)
		"bones":
			f.c("#ece2cc").sweep([Vector3(-0.7, 0.04, 0), Vector3(-0.2, 0.2, 0), Vector3(0.35, 0.16, 0), Vector3(0.7, 0.05, 0.1)], [0.05, 0.06, 0.055, 0.03], 6)
			for i in 5:
				for q: int in [-1, 1]: f.sweep([Vector3(-0.4 + 0.2 * i, 0.17, 0), Vector3(-0.4 + 0.2 * i, 0.46 - 0.05 * i, q * 0.24), Vector3(-0.37 + 0.2 * i, 0.02, q * 0.36)], [0.028, 0.028, 0.012], 4)
			f.ball(Vector3(-0.86, 0.14, 0), Vector3(0.2, 0.15, 0.16), 8, 5).c("#4a4648").ball(Vector3(-0.93, 0.19, 0.12), 0.04, 5, 3)
		"urn":
			f.c(rock.lightened(0.15)).box(Vector3(0, 0.14, 0), Vector3(0.42, 0.28, 0.42), 0.88).c(rock.lightened(0.24)).lathe([Vector2(0.1, 0.28), Vector2(0.12, 0.34), Vector2(0.25, 0.5), Vector2(0.28, 0.68), Vector2(0.22, 0.72), Vector2(0, 0.66)], 11).c(GOLD).ring(Vector3(0, 0.6, 0), 0.272, 0.016, 14, 4)
			f.on(P.SWAY, Vector3(0, 0.6, 0))
			for i in 7: f.c(M.vary(f, e.fol(i % 3))).at(Vector3(0, 0.7, 0), Vector3(0, 51.0 * i, 0)).at(Vector3.ZERO, Vector3(38, 0, 0)).leaf(0.38, 0.11, 0.6, 3).pop().pop()
			for i in 5: f.flower(M.ringp(i, 5, 0.13, 0.84 + 0.06 * (i % 2)), 0.09, 5, [a0, a1][i % 2], GOLD, 58)
			f.on(P.BODY)
		"valve":
			f.c("#b87a48").tube([Vector3(-0.62, 0, 0), Vector3(-0.6, 0.38, 0), Vector3(-0.4, 0.5, 0), Vector3(0.4, 0.5, 0), Vector3(0.6, 0.38, 0), Vector3(0.62, 0, 0)], 0.1, 0.1, 8)
			for x: float in [-0.36, 0.0, 0.36]: f.c("#8f5c38").at(Vector3(x, 0.5, 0), Vector3(0, 0, 90)).lathe([Vector2(0.14, -0.035), Vector2(0.14, 0.035)], 10).pop()
			f.c(IRON).rod(Vector3(0, 0.55, 0), Vector3(0, 0.76, 0), 0.03, 0.03, 6).c("#b5533c").ring(Vector3(0, 0.78, 0), 0.16, 0.022, 14, 5)
			for i in 3: f.rod(Vector3(0, 0.78, 0), M.ringp(i, 3, 0.16, 0.78), 0.014, 0.014, 4)
			f.c("#fbf1dc").ball(Vector3(0.36, 0.7, 0.06), Vector3(0.1, 0.1, 0.035), 10, 5).c("#b5533c").box(Vector3(0.38, 0.72, 0.1), Vector3(0.08, 0.014, 0.01))
		"gearpost":
			f.c(WOOD_D).rod(Vector3.ZERO, Vector3(0, 1.0, 0), 0.07, 0.05, 6)
			f.on(P.SPIN_Z, Vector3(0, 1.0, 0.1)).at(Vector3(0, 1.0, 0.1))
			M.gear(f, 0.34, 9, 0.09)
			f.pop().on(P.BODY).c("#8d8577").rock(Vector3(0.18, 0.06, 0.1), Vector3(0.16, 0.12, 0.14), 0.14, 6)
		"crystallamp":
			f.c(rock.lightened(0.08)).lathe([Vector2(0.22, 0), Vector2(0.17, 0.12), Vector2(0.08, 0.2), Vector2(0.06, 0.95), Vector2(0.15, 1.04), Vector2(0, 1.04)], 8, false).c(GOLD).ring(Vector3(0, 0.98, 0), 0.13, 0.018, 12, 4)
			f.on(P.FLOAT, Vector3(f.rng.randf() * 6.0, 0, 0)).c(a0.lightened(0.25), 0.8).lathe([Vector2(0, 1.12), Vector2(0.12, 1.32), Vector2(0.08, 1.5), Vector2(0, 1.62)], 6, false).on(P.BODY)
			for i in 3: f.c(a0, 0.4).crystal(M.ringp(i, 3, 0.2, 0), 0.24, 0.05, Vector3(20, 120 * i, 0))
		"statue":
			f.c(rock.lightened(0.1)).box(Vector3(0, 0.16, 0), Vector3(0.62, 0.32, 0.62), 0.9).c(rock.lightened(0.2)).box(Vector3(0, 0.36, 0), Vector3(0.5, 0.08, 0.5))
			f.c(rock.lightened(0.26)).lathe([Vector2(0.21, 0.4), Vector2(0.17, 0.72), Vector2(0.2, 0.98), Vector2(0.08, 1.1), Vector2(0, 1.1)], 10).ball(Vector3(0, 1.23, 0), Vector3(0.14, 0.16, 0.14), 10, 7).ball(Vector3(0, 1.3, -0.05), Vector3(0.16, 0.13, 0.15), 9, 5)
			f.sweep([Vector3(-0.18, 0.95, 0), Vector3(-0.24, 0.78, 0.12), Vector3(-0.06, 0.74, 0.22)], [0.055, 0.045, 0.04], 6).sweep([Vector3(0.18, 0.95, 0), Vector3(0.24, 0.78, 0.12), Vector3(0.06, 0.74, 0.22)], [0.055, 0.045, 0.04], 6)
			f.box(Vector3(0, 0.78, 0.25), Vector3(0.24, 0.17, 0.05)).c(e.fol(0)).ball(Vector3(-0.24, 0.36, 0.2), Vector3(0.12, 0.06, 0.1), 7, 4)
		"bookpile":
			for i in 6: f.c(M.vary(f, ["#a34f4a", "#5a6f9a", "#7a8a4a", "#c08a4a", "#7a5a8a", "#3f6f6a"][i])).at(Vector3(0, 0.07 + 0.125 * i, 0), Vector3(0, 27 * i, 0)).box(Vector3.ZERO, Vector3(0.62 - 0.05 * i, 0.12, 0.44 - 0.03 * i)).c("#f6ecd4").box(Vector3(0.012, 0, 0.012), Vector3(0.62 - 0.05 * i, 0.08, 0.44 - 0.03 * i)).pop()
			f.c("#fff3dc").rod(Vector3(0, 0.78, 0), Vector3(0, 0.94, 0), 0.035, 0.03, 7).c("#ffd27a", 0.95).ball(Vector3(0, 1.0, 0), Vector3(0.025, 0.05, 0.025), 6, 5)
		# --- small scenes
		"farm":
			for i in 4:
				var x := -1.05 + 0.7 * i
				f.c("#7a563a").box(Vector3(x, 0.05, 0), Vector3(0.42, 0.12, 2.1), 0.8)
				for j in 6:
					var q := Vector3(x, 0.11, -0.85 + 0.34 * j)
					match i:
						0: f.c("#7fae4a").ball(q + Vector3(0, 0.07, 0), Vector3(0.14, 0.12, 0.14), 7, 5).c("#a8cc72").ball(q + Vector3(0.02, 0.13, 0.02), Vector3(0.09, 0.07, 0.09), 6, 4)
						1:
							f.c("#e8893c").ball(q + Vector3(0, 0.07, 0), Vector3(0.14, 0.11, 0.14), 8, 5).c("#5f8a3a").rod(q + Vector3(0, 0.16, 0), q + Vector3(0.02, 0.23, 0), 0.016, 0.012, 4)
						2: M.tuft(f, q, 0.26, "#6ea044")
						3:
							for z in 3: f.c("#e2c25a").rod(q + Vector3(0.06 * (z - 1), 0, 0), q + Vector3(0.08 * (z - 1), 0.42, 0), 0.012, 0.01, 3).ball(q + Vector3(0.08 * (z - 1), 0.47, 0), Vector3(0.03, 0.07, 0.03), 5, 4)
			f.c(WOOD_D).rod(Vector3(1.5, 0, 0.2), Vector3(1.5, 1.25, 0.2), 0.04, 0.035, 5).rod(Vector3(1.05, 0.86, 0.2), Vector3(1.95, 0.9, 0.2), 0.03, 0.03, 5)
			f.c("#a34f4a").lathe([Vector2(0.24, 0.42), Vector2(0.17, 0.92), Vector2(0, 0.95)], 9, true, Vector3(1.5, 0, 0.2)).box(Vector3(1.24, 0.88, 0.2), Vector3(0.36, 0.13, 0.13)).box(Vector3(1.76, 0.88, 0.2), Vector3(0.36, 0.13, 0.13))
			f.c("#ead9a4").ball(Vector3(1.5, 1.12, 0.2), 0.17, 9, 6).c("#4a3a30").ball(Vector3(1.44, 1.15, 0.36), 0.022, 5, 3).ball(Vector3(1.56, 1.15, 0.36), 0.022, 5, 3)
			f.c("#c9a044").lathe([Vector2(0.32, 1.2), Vector2(0.3, 1.23), Vector2(0.15, 1.25), Vector2(0.12, 1.4), Vector2(0, 1.42)], 11, false, Vector3(1.5, 0, 0.2))
			for i in 5: f.c(M.vary(f, WOOD)).box(Vector3(-1.5, 0.24, -0.95 + 0.47 * i), Vector3(0.08, 0.48, 0.08), 0.75)
			for y: float in [0.2, 0.38]: f.box(Vector3(-1.5, y, 0), Vector3(0.04, 0.06, 2.0))
		"cottage":
			var top := M.cottage(f, 1.5, 0.95, 1.25, "#efe2c4", [Color("#c4694a"), Color("#5f7f8a"), Color("#8a9a4a")][f.rng.randi() % 3] if e.kit != "highlands" else Color("#dfe8ee"))
			M.door(f, Vector3(-0.32, 0.22, 0.64), 0)
			M.window(f, Vector3(0.35, 0.72, 0.64), 0, 0.3, 0.3, "#5f7f8a", a0)
			M.chimney(f, Vector3(0.42, top * 0.5 + 0.3, -0.2), 0.8)
			for i in 4: f.c(rock.lightened(0.1)).rock(Vector3(-0.32 + 0.05 * (i % 2), 0.03, 0.9 + 0.24 * i), Vector3(0.15, 0.04, 0.1), 0.1, 6)
			M.blooms(f, Vector3(0.7, 0, 0.9), a0, 5, 0.25)
			M.barrel(f, Vector3(-0.95, 0, 0.45), 0.9)
			M.logs(f, Vector3(1.05, 0, -0.1), 90, 2, 0.55, 0.08)
		"stall", "bookstall":
			for x: int in [-1, 1]:
				f.c(WOOD_D).rod(Vector3(x * 0.78, 0, -0.42), Vector3(x * 0.78, 1.5, -0.42), 0.04, 0.035, 6).rod(Vector3(x * 0.78, 0, 0.4), Vector3(x * 0.78, 1.22, 0.4), 0.04, 0.035, 6)
			awning(f, 1.8, 1.38, 1.15, cloth)
			for i in 6: f.c(M.vary(f, WOOD, 0.1)).box(Vector3(-0.67 + 0.268 * i, 0.3, 0.28), Vector3(0.25, 0.6, 0.05))
			f.c(WOOD).box(Vector3(0, 0.62, 0.12), Vector3(1.7, 0.06, 0.5))
			if k == "stall":
				for b in 4:
					var x := -0.6 + 0.4 * b
					f.c("#8f6a45").at(Vector3(x, 0.69, 0.14), Vector3(14, 0, 0)).box(Vector3.ZERO, Vector3(0.34, 0.1, 0.36)).pop()
					for i in 7: f.c([["#c9503c", "#d96a4a"], ["#e8a33c", "#f0c05a"], ["#7fae4a", "#9cc464"], ["#8a5a9a", "#a878b4"]][b][i % 2]).ball(Vector3(x - 0.1 + 0.1 * (i % 3), 0.77 - 0.02 * (i / 3), 0.04 + 0.1 * (i / 3)), 0.062, 7, 5)
				f.c("#e8c48a").ball(Vector3(-0.5, 1.02, -0.3), Vector3(0.05, 0.12, 0.05), 6, 5).ball(Vector3(-0.3, 1.02, -0.3), Vector3(0.05, 0.12, 0.05), 6, 5)
			else:
				for i in 13: f.c(["#a34f4a", "#5a6f9a", "#7a8a4a", "#c08a4a", "#7a5a8a"][i % 5]).at(Vector3(-0.74 + 0.115 * i, 0.8, 0.08), Vector3(0, 0, 9 if i % 4 == 3 else 0)).box(Vector3.ZERO, Vector3(0.085, 0.28 + 0.04 * (i % 3), 0.22)).pop()
			M.crate(f, Vector3(1.05, 0, 0.3), 0.36, 20)
			M.sack(f, Vector3(-1.05, 0, 0.35), 1.0)
			M.lamp(f, Vector3(0.6, 1.06, 0.42))
		"hives":
			for i in 3:
				f.at(Vector3(-0.75 + 0.75 * i, 0, 0.12 * (i % 2)))
				for q: int in [-1, 1]: f.c(WOOD_D).box(Vector3(q * 0.16, 0.13, 0), Vector3(0.06, 0.26, 0.3))
				f.c(WOOD).box(Vector3(0, 0.28, 0), Vector3(0.5, 0.05, 0.46))
				for j in 5: f.c(M.vary(f, "#e0b552", 0.07)).ring(Vector3(0, 0.35 + 0.085 * j, 0), [0.17, 0.18, 0.165, 0.125, 0.06][j], 0.055, 13, 6)
				f.c("#4a3a30").ball(Vector3(0, 0.36, 0.21), Vector3(0.05, 0.05, 0.03), 7, 4).pop()
				f.on(P.FLOAT, Vector3(i * 2.0, 0, 0))
				for j in 2: f.c("#f0c04a").ball(Vector3(-0.8 + 0.75 * i + 0.4 * j, 0.95 + 0.1 * j, 0.25), Vector3(0.045, 0.035, 0.035), 6, 4).c("#ffffff", 0.2).ball(Vector3(-0.8 + 0.75 * i + 0.4 * j, 1.0 + 0.1 * j, 0.25), Vector3(0.02, 0.03, 0.045), 5, 3)
				f.on(P.BODY)
			M.blooms(f, Vector3(-0.4, 0, 0.55), a0, 5, 0.3)
			M.blooms(f, Vector3(0.6, 0, 0.55), a1, 5, 0.3)
		"camp":
			tent(f, Vector3(-0.55, 0, -0.55), 28, cloth, 1.05)
			fire(f, Vector3(0.7, 0, 0.55), 1.15)
			for i in 3: f.c(WOOD_D).rod(Vector3(0.7, 0, 0.55) + M.ringp(i, 3, 0.42, 0, 0.5), Vector3(0.7, 0.98, 0.55), 0.022, 0.018, 4)
			f.c("#4a4648").ball(Vector3(0.7, 0.62, 0.55), Vector3(0.14, 0.12, 0.14), 9, 6, 0.2)
			f.c("#8a6a4a").at(Vector3(1.4, 0.13, 0.3), Vector3(90, 25, 0)).lathe([Vector2(0, -0.35), Vector2(0.13, -0.35), Vector2(0.13, 0.35), Vector2(0, 0.35)], 8, false).pop()
			M.sack(f, Vector3(-0.1, 0, 0.75), 0.9, "#8a9a5a")
			M.lamp_post(f, Vector3(-1.4, 0, 0.45), 1.15)
		"cart":
			f.at(Vector3(0, 0, 0), Vector3(0, 0, 0))
			for q: int in [-1, 1]: M.wheel(f, Vector3(q * 0.5, 0.36, -0.12), 0.36)
			f.c(WOOD_D).rod(Vector3(-0.5, 0.36, -0.12), Vector3(0.5, 0.36, -0.12), 0.03, 0.03, 5)
			for i in 4: f.c(M.vary(f, WOOD)).box(Vector3(-0.3 + 0.2 * i, 0.44, -0.1), Vector3(0.19, 0.05, 1.3))
			for q: int in [-1, 1]:
				for y in 2: f.c(M.vary(f, WOOD)).box(Vector3(q * 0.4, 0.55 + 0.13 * y, -0.1), Vector3(0.05, 0.11, 1.3))
				f.c(WOOD_D).rod(Vector3(q * 0.28, 0.44, 0.5), Vector3(q * 0.26, 0.1, 1.45), 0.032, 0.028, 5)
			for z: float in [-0.74, 0.54]: f.c(M.vary(f, WOOD)).box(Vector3(0, 0.6, z), Vector3(0.8, 0.24, 0.05))
			f.pop()
			for i in 9: f.c(["#e8893c", "#7fae4a", "#c9503c"][i % 3]).ball(Vector3(-0.25 + 0.25 * (i % 3), 0.62 + 0.05 * (i % 2), -0.5 + 0.36 * (i / 3)), 0.15, 8, 5)
			M.crate(f, Vector3(0.95, 0, 0.5), 0.36, 30)
		"duckpond":
			f.c("#7fc4c8", 0.15).lathe([Vector2(1.45, 0.06), Vector2(0, 0.07)], 16, false).c("#a8dcdc", 0.2).ring(Vector3(0.3, 0.07, 0.2), 0.5, 0.014, 16, 3)
			for i in 13: f.c(M.vary(f, rock, 0.08)).rock(M.ringp(i, 13, 1.5, 0.04), Vector3(0.24, 0.13, 0.18), 0.14, 6)
			for i in 3: f.c("#7fae5a").lathe([Vector2(0.24, 0.085), Vector2(0, 0.1)], 9, false, M.ringp(i, 3, 0.85, 0, 0.3)).flower(M.ringp(i, 3, 0.85, 0.12, 0.3), 0.13, 7, "#f8c8d4", GOLD, 40)
			f.on(P.FLOAT, Vector3(1, 0, 0))
			for i in 3:
				f.at(Vector3(0.3 - 0.42 * i, 0.1, 0.35 - 0.15 * i), Vector3(0, 65, 0), 1.0 if i == 0 else 0.55).c("#fdf6e4" if i == 0 else "#f4d25a").ball(Vector3(0, 0.08, 0), Vector3(0.13, 0.1, 0.2), 9, 6).ball(Vector3(0, 0.27, 0.14), 0.085, 8, 6).rod(Vector3(0, 0.12, 0.12), Vector3(0, 0.25, 0.14), 0.05, 0.045, 6)
				f.c("#e8893c").ball(Vector3(0, 0.255, 0.235), Vector3(0.045, 0.02, 0.05), 6, 4).c("#3a2c24").ball(Vector3(0.05, 0.3, 0.2), 0.014, 5, 3).ball(Vector3(-0.05, 0.3, 0.2), 0.014, 5, 3).pop()
			f.on(P.BODY)
			for i in 6: f.c("#a89a5a").rod(Vector3(-1.2 + 0.08 * i, 0, -0.75 - 0.06 * (i % 3)), Vector3(-1.22 + 0.1 * i, 0.75 + 0.07 * (i % 3), -0.8), 0.016, 0.01, 3).c("#7a4a34").rod(Vector3(-1.22 + 0.1 * i, 0.6, -0.8), Vector3(-1.22 + 0.1 * i, 0.78, -0.8), 0.036, 0.036, 5)
		"woodcutter":
			M.logs(f, Vector3(-0.85, 0, -0.35), 0, 4, 1.1, 0.12)
			piece(f.at(Vector3(0.35, 0, 0.35)), "stump", e)
			f.pop()
			for q: int in [-1, 1]:
				f.c(WOOD_D).rod(Vector3(0.8, 0, -0.5 + 0.32 * q), Vector3(1.12, 0.62, -0.5 + 0.32 * q), 0.03, 0.03, 5).rod(Vector3(1.12, 0, -0.5 + 0.32 * q), Vector3(0.8, 0.62, -0.5 + 0.32 * q), 0.03, 0.03, 5)
			f.c("#8a6a4a").at(Vector3(0.96, 0.42, -0.5), Vector3(90, 0, 0)).lathe([Vector2(0, -0.62), Vector2(0.1, -0.62), Vector2(0.11, 0.62), Vector2(0, 0.62)], 8, false).pop()
			for i in 9: f.c("#e8d0a0").at(Vector3(0.35 + 0.5 * sin(i * 2.3), 0.02, 0.45 + 0.42 * cos(i * 1.7)), Vector3(0, i * 50, 8)).box(Vector3.ZERO, Vector3(0.1, 0.025, 0.05)).pop()
		"fairyring":
			for i in 10:
				var q := M.ringp(i, 10, 1.15, 0)
				var s := f.rng.randf_range(0.2, 0.42)
				f.c("#f0e6d0").rod(q, q + Vector3(0, s, 0), 0.07 * s / 0.4, 0.05 * s / 0.4, 7).c(["#c9604e", "#d9a24a", "#8f7fb8"][i % 3]).ball(q + Vector3(0, s, 0), Vector3(s * 0.62, s * 0.46, s * 0.62), 9, 5, 0.0)
				for j in 3: f.c("#fff6e2").ball(q + Vector3(0, s, 0) + M.ringp(j, 3, s * 0.4, s * 0.31), s * 0.08, 5, 3)
			f.on(P.FLOAT, Vector3(2, 0, 0))
			for i in 5: f.c("#fff0b0", 0.98).ball(M.ringp(i, 5, 0.6, 0.6 + 0.2 * (i % 3)), 0.04, 6, 4)
			f.on(P.BODY)
		"dock":
			for i in 8: f.c(M.vary(f, WOOD, 0.12)).box(Vector3(0, 0.34, -1.3 + 0.33 * i), Vector3(1.05, 0.06, 0.29))
			for i in 3:
				for q: int in [-1, 1]:
					var p := Vector3(q * 0.52, 0, -1.2 + 1.1 * i)
					f.c(WOOD_D).rod(p, p + Vector3(0, 0.66, 0), 0.065, 0.055, 7).c("#e8dcc0").ring(p + Vector3(0, 0.5, 0), 0.07, 0.018, 9, 4)
			f.at(Vector3(1.25, 0.16, -0.2), Vector3(0, 8, 4))
			f.at(Vector3(0, 0.26, 0), Vector3(180, 0, 0)).c("#4f7f92").ball(Vector3.ZERO, Vector3(0.4, 0.34, 1.0), 14, 7, 0.0).pop()
			f.c("#6b4c35").ball(Vector3(0, 0.25, 0), Vector3(0.33, 0.03, 0.88), 14, 4)
			for z: float in [-0.35, 0.3]: f.c(WOOD).box(Vector3(0, 0.29, z), Vector3(0.66, 0.04, 0.17))
			f.c("#e8d8b0").rod(Vector3(-0.55, 0.32, 0.5), Vector3(0.3, 0.34, -0.1), 0.02, 0.02, 4)
			f.pop()
			M.barrel(f, Vector3(-0.25, 0.37, -1.05), 0.85)
			M.lamp_post(f, Vector3(-0.42, 0.37, 1.0), 1.0)
		"sandcastle":
			f.c("#e6cd98").ball(Vector3(0, 0, 0), Vector3(1.0, 0.16, 0.85), 14, 4)
			for i in 4:
				var q := M.ringp(i, 4, 0.55, 0.1, 0.5)
				f.c(M.vary(f, "#e0c48a", 0.05)).lathe([Vector2(0.19, 0), Vector2(0.15, 0.42), Vector2(0.18, 0.46), Vector2(0.18, 0.54), Vector2(0, 0.54)], 9, false, q)
				for j in 5: f.box(q + M.ringp(j, 5, 0.15, 0.57), Vector3(0.06, 0.07, 0.06))
			f.lathe([Vector2(0.3, 0.1), Vector2(0.24, 0.75), Vector2(0.27, 0.8), Vector2(0, 0.8)], 10, false).c("#dabd82").lathe([Vector2(0.26, 0.8), Vector2(0, 1.15)], 10, false)
			M.pennant(f, Vector3(0, 1.1, 0), 0.4, "#b5533c", 0.24)
			f.c("#d9735a").lathe([Vector2(0.11, 0), Vector2(0.15, 0.24), Vector2(0.12, 0.23), Vector2(0, 0.05)], 10, true, Vector3(1.05, 0, 0.45))
			for i in 4: f.c([a0, a1][i % 2]).at(M.ringp(i, 4, 0.92, 0.08), Vector3(-70, 90 * i, 0)).leaf(0.16, 0.14, 0.2, 2).pop()
		"fishrack":
			for q: int in [-1, 1]:
				f.c(WOOD_D).rod(Vector3(q * 0.8 - 0.22, 0, 0), Vector3(q * 0.8 + 0.05, 1.25, 0), 0.04, 0.03, 5).rod(Vector3(q * 0.8 + 0.22, 0, 0), Vector3(q * 0.8 - 0.05, 1.25, 0), 0.04, 0.03, 5)
			f.rod(Vector3(-1.0, 1.15, 0), Vector3(1.0, 1.15, 0), 0.035, 0.035, 5)
			for i in 6:
				var x := -0.62 + 0.25 * i
				f.c(["#9ab8c4", "#c4a88a", "#8fb0a0"][i % 3]).ball(Vector3(x, 0.86, 0), Vector3(0.06, 0.18, 0.035), 8, 6).plate([Vector2(x, 0.7), Vector2(x - 0.07, 0.58), Vector2(x + 0.07, 0.58)], 0.02).c("#e8dcc0").rod(Vector3(x, 1.02, 0), Vector3(x, 1.14, 0), 0.008, 0.008, 3)
			M.barrel(f, Vector3(1.25, 0, 0.3), 1.1)
			f.c("#d9c394").ring(Vector3(-1.2, 0.05, 0.3), 0.2, 0.045, 12, 5)
		"snowman":
			f.c("#f8fbfc").ball(Vector3(0, 0.3, 0), 0.38, 12, 8).ball(Vector3(0, 0.78, 0), 0.27, 11, 7).ball(Vector3(0, 1.15, 0), 0.2, 11, 7)
			f.c("#e8893c").rod(Vector3(0, 1.15, 0.18), Vector3(0.02, 1.13, 0.42), 0.035, 0.006, 6).c("#3a3438").ball(Vector3(-0.07, 1.22, 0.18), 0.025, 6, 4).ball(Vector3(0.07, 1.22, 0.18), 0.025, 6, 4)
			for i in 3: f.ball(Vector3(0, 0.66 + 0.11 * i, 0.26 - 0.01 * i), 0.024, 6, 4)
			f.c("#b5533c").ring(Vector3(0, 0.98, 0), 0.19, 0.05, 14, 5).box(Vector3(0.13, 0.84, 0.2), Vector3(0.1, 0.3, 0.04))
			f.c("#4a3f45").lathe([Vector2(0.27, 1.3), Vector2(0.27, 1.33), Vector2(0.17, 1.34), Vector2(0.18, 1.6), Vector2(0, 1.6)], 12, false).c("#e2b14a").ring(Vector3(0, 1.37, 0), 0.175, 0.02, 12, 4)
			for q: int in [-1, 1]: f.c(WOOD_D).rod(Vector3(q * 0.24, 0.84, 0), Vector3(q * 0.62, 1.05, 0.05), 0.02, 0.012, 4).rod(Vector3(q * 0.5, 0.98, 0.03), Vector3(q * 0.6, 0.92, 0.1), 0.012, 0.008, 3)
			piece(f.at(Vector3(1.1, 0, 0.1), Vector3(0, 60, 0)), "sled", e)
			f.pop()
			for i in 6: f.c("#f2f7f9").ball(Vector3(-0.8 + 0.13 * (i % 3), 0.08 + 0.13 * (i / 3), 0.35), 0.085, 7, 5)
		"icefishing":
			f.c("#cfeaf4", 0.15).lathe([Vector2(1.35, 0.07), Vector2(0, 0.08)], 15, false).c("#4f8aa4", 0.1).lathe([Vector2(0.26, 0.085), Vector2(0, 0.09)], 11, false, Vector3(0.35, 0, 0.3)).c("#f4fafc").ring(Vector3(0.35, 0.09, 0.3), 0.28, 0.04, 13, 4)
			for i in 11: f.c(["#f6fafb", "#dfe8ee"][i % 2]).ball(M.ringp(i, 11, 1.4, 0.03), Vector3(0.3, 0.16, 0.24), 8, 4)
			f.c(WOOD).box(Vector3(-0.2, 0.3, 0.25), Vector3(0.34, 0.05, 0.3))
			for i in 4: f.rod(Vector3(-0.2 + [-0.13, 0.13, -0.13, 0.13][i], 0.07, 0.25 + [-0.1, -0.1, 0.1, 0.1][i]), Vector3(-0.2 + [-0.1, 0.1, -0.1, 0.1][i], 0.29, 0.25 + [-0.08, -0.08, 0.08, 0.08][i]), 0.02, 0.02, 4)
			f.c(WOOD_D).rod(Vector3(-0.1, 0.12, 0.3), Vector3(0.36, 0.72, 0.3), 0.018, 0.01, 4).c("#ffffff").rod(Vector3(0.36, 0.72, 0.3), Vector3(0.35, 0.1, 0.3), 0.005, 0.005, 3)
			tent(f, Vector3(-0.55, 0.05, -0.6), 30, cloth, 0.8)
			f.c("#9ab8c4").at(Vector3(0.85, 0.12, 0.1), Vector3(0, 30, 90)).ball(Vector3.ZERO, Vector3(0.05, 0.16, 0.08), 8, 5).pop()
		"standing":
			for i in 6:
				var h := f.rng.randf_range(0.9, 1.6)
				f.at(M.ringp(i, 6, 1.1), Vector3(f.rng.randf_range(-5, 5), 60 * i, f.rng.randf_range(-7, 7))).c(M.vary(f, rock.lightened(0.05), 0.07)).box(Vector3(0, h * 0.5, 0), Vector3(0.42, h, 0.26), 0.78)
				f.c(a0, 0.55).box(Vector3(0, h * 0.62, 0.115), Vector3(0.05, 0.24, 0.02)).at(Vector3(0, h * 0.62, 0.115), Vector3(0, 0, 50)).box(Vector3.ZERO, Vector3(0.04, 0.17, 0.02)).pop()
				f.c(e.fol(i % 3)).ball(Vector3(0.1, h, 0), Vector3(0.14, 0.05, 0.12), 7, 4).pop()
			f.c(rock.lightened(0.12)).lathe([Vector2(0.42, 0), Vector2(0.36, 0.24), Vector2(0, 0.25)], 9, false).c(a1, 0.8).ball(Vector3(0, 0.42, 0), 0.14, 9, 6)
		"kiln":
			for i in 5: M.stones(f, 0.72 - 0.1 * i, 0.64 - 0.1 * i, 0.22 * i, 0.22 * (i + 1), 1, 9 - i, "#a8664a")
			f.c("#6e4636").lathe([Vector2(0.24, 1.06), Vector2(0.2, 1.4), Vector2(0.16, 1.38), Vector2(0, 1.2)], 9, false).c("#ffb050", 0.9).lathe([Vector2(0.13, 1.33), Vector2(0, 1.34)], 8, false)
			f.c("#3a2a26").ball(Vector3(0, 0.26, 0.62), Vector3(0.24, 0.27, 0.12), 9, 6, 0.0).c("#ff9a4a", 0.95).ball(Vector3(0, 0.2, 0.7), Vector3(0.16, 0.16, 0.05), 8, 5)
			for i in 4: f.c(["#c9764a", "#d9a06a", "#8f6a8a", "#5f8a8a"][i]).lathe([Vector2(0.07, 0), Vector2(0.13, 0.14), Vector2(0.06, 0.28), Vector2(0.09, 0.33), Vector2(0, 0.28)], 10, true, Vector3(1.0 + 0.02 * i, 0, -0.35 + 0.28 * i))
			M.logs(f, Vector3(-1.05, 0, 0.1), 90, 3, 0.7, 0.085)
		"stilthut":
			for i in 4: f.c(WOOD_D).rod(M.ringp(i, 4, 0.85, 0, 0.5), M.ringp(i, 4, 0.72, 1.0, 0.5), 0.06, 0.05, 6)
			f.at(Vector3(0, 0.92, 0))
			for i in 6: f.c(M.vary(f, WOOD)).box(Vector3(-0.62 + 0.25 * i, 0.03, 0.1), Vector3(0.23, 0.05, 1.6))
			for i in range(1, 9): f.c(M.vary(f, "#a8884a", 0.1)).box(M.ringp(i, 9, 0.5, 0.4) + Vector3(0, 0, -0.1), Vector3(0.36, 0.7, 0.3), 0.95)
			f.c("#4a3a30").box(Vector3(0, 0.36, 0.3), Vector3(0.32, 0.6, 0.04))
			M.cone(f, 0.72, 0.86, 0.72, "#c9a55a", 3, 11, null)
			M.lamp(f, Vector3(0.42, 0.5, 0.66))
			f.pop()
			M.ladder(f, Vector3(0, 0, 1.25), Vector3(0, 0.95, 0.88))
			for i in 7: f.c("#a89a5a").rod(Vector3(-1.1 + 0.07 * i, 0, 0.5), Vector3(-1.15 + 0.1 * i, 0.8, 0.5), 0.016, 0.01, 3)
		"fountain":
			for i in 14: f.c(M.vary(f, rock.lightened(0.2), 0.05)).at(M.ringp(i, 14, 1.12, 0.18), M.yaw(i, 14)).box(Vector3.ZERO, Vector3(0.49, 0.36, 0.2)).pop()
			f.c("#8fd0dc", 0.25).lathe([Vector2(1.05, 0.27), Vector2(0, 0.28)], 16, false).c(rock.lightened(0.28)).lathe([Vector2(0.24, 0.2), Vector2(0.13, 0.5), Vector2(0.13, 0.8), Vector2(0.52, 0.98), Vector2(0.55, 1.05), Vector2(0.46, 1.02), Vector2(0, 0.98)], 14)
			f.lathe([Vector2(0.09, 0.98), Vector2(0.07, 1.25), Vector2(0.23, 1.36), Vector2(0.18, 1.36), Vector2(0, 1.32)], 12).c("#8fd0dc", 0.3).lathe([Vector2(0.45, 1.03), Vector2(0, 1.04)], 13, false)
			for i in 6: f.c("#c8ecf2", 0.45).sweep([M.ringp(i, 6, 0.48, 1.04), M.ringp(i, 6, 0.68, 0.98), M.ringp(i, 6, 0.78, 0.3)], [0.02, 0.026, 0.035], 5)
			f.ball(Vector3(0, 1.46, 0), Vector3(0.07, 0.13, 0.07), 7, 5)
		"bellarch":
			for q: int in [-1, 1]:
				M.stones(f.at(Vector3(q * 0.85, 0, 0)), 0.26, 0.2, 0, 1.6, 6, 5, rock.lightened(0.18))
				f.c(rock.lightened(0.25)).box(Vector3(0, 1.66, 0), Vector3(0.52, 0.12, 0.52)).pop()
			f.c(WOOD_D).box(Vector3(0, 1.8, 0), Vector3(2.3, 0.16, 0.2))
			for q: int in [-1, 1]: f.c(M.vary(f, "#4f7f92")).at(Vector3(0, 2.05, q * 0.18), Vector3(q * 38, 0, 0)).box(Vector3.ZERO, Vector3(2.5, 0.05, 0.52)).pop()
			f.on(P.SWAY, Vector3(0, 1.0, 0)).c(GOLD).lathe([Vector2(0.03, 1.72), Vector2(0.15, 1.6), Vector2(0.19, 1.34), Vector2(0.3, 1.18), Vector2(0.24, 1.2), Vector2(0, 1.5)], 14).c("#8f6a2a").ball(Vector3(0, 1.18, 0), 0.07, 8, 5).on(P.BODY)
			M.blooms(f, Vector3(-0.85, 0, 0.4), a0, 4, 0.2)
			M.blooms(f, Vector3(0.85, 0, 0.4), a1, 4, 0.2)
		"kites":
			for i in 3:
				var b := Vector3(-0.7 + 0.7 * i, 0, 0)
				f.c(WOOD_D).rod(b, b + Vector3(0, 0.45, 0), 0.03, 0.025, 5)
				var t := b + Vector3(0.45 + 0.2 * i, 2.1 + 0.35 * (i % 2), -0.5)
				f.c("#fff6e6").rod(b + Vector3(0, 0.42, 0), t, 0.006, 0.006, 3)
				f.on(P.FLOAT, Vector3(i * 1.7, 0, 0)).at(t, Vector3(-28, 20, 12 - 10 * i)).c(["#d9735a", "#e2b14a", "#4f7f92"][i]).plate([Vector2(0, 0.42), Vector2(0.28, 0.08), Vector2(0, -0.42), Vector2(-0.28, 0.08)], 0.02).c("#fff3dc").box(Vector3(0, 0.0, 0.016), Vector3(0.02, 0.82, 0.01)).box(Vector3(0, 0.08, 0.016), Vector3(0.54, 0.02, 0.01))
				for j in 3: f.c(["#fff3dc", "#d9735a"][j % 2]).ball(Vector3(0.05 * sin(j * 2.0), -0.55 - 0.16 * j, 0), Vector3(0.07, 0.035, 0.012), 6, 4)
				f.pop().on(P.BODY)
			M.sack(f, Vector3(1.05, 0, 0.3), 0.8)
		"flowerspiral":
			for i in 26:
				var t := i / 25.0
				var q := Vector3(sin(t * TAU * 1.7), 0, cos(t * TAU * 1.7)) * (0.18 + 1.1 * t)
				if i % 2 == 0: f.c(M.vary(f, rock.lightened(0.15))).rock(q + Vector3(0, 0.04, 0), Vector3(0.1, 0.07, 0.09), 0.12, 5)
				else: M.blooms(f, q, [a0, a1, Color("#fff6e6")][(i / 2) % 3], 3, 0.1)
			f.c(rock.lightened(0.24)).lathe([Vector2(0.14, 0), Vector2(0.08, 0.1), Vector2(0.07, 0.5), Vector2(0.24, 0.58), Vector2(0.24, 0.62), Vector2(0, 0.6)], 11).c("#8fd0dc", 0.3).lathe([Vector2(0.2, 0.625), Vector2(0, 0.63)], 10, false)
		"pump":
			f.c(rock).lathe([Vector2(0.85, 0), Vector2(0.78, 0.16), Vector2(0, 0.17)], 11, false).c("#b87a48").lathe([Vector2(0.4, 0.16), Vector2(0.42, 0.3), Vector2(0.38, 0.34), Vector2(0.38, 1.0), Vector2(0.42, 1.04), Vector2(0.3, 1.26), Vector2(0, 1.32)], 13)
			for y: float in [0.4, 0.94]: f.c("#8f5c38").ring(Vector3(0, y, 0), 0.39, 0.03, 16, 4)
			f.c("#8fe0d0", 0.6).box(Vector3(0, 0.66, 0.37), Vector3(0.12, 0.4, 0.05))
			f.c("#b87a48").tube([Vector3(0.36, 0.85, 0), Vector3(0.8, 0.9, 0), Vector3(0.95, 0.6, 0), Vector3(0.95, 0, 0)], 0.08, 0.08, 8).tube([Vector3(-0.1, 1.28, 0), Vector3(-0.12, 1.62, 0), Vector3(-0.42, 1.68, 0)], 0.06, 0.06, 7)
			f.on(P.SPIN_Z, Vector3(-0.62, 0.62, 0.3)).at(Vector3(-0.62, 0.62, 0.3))
			M.gear(f, 0.4, 11, 0.1)
			f.pop().on(P.SPIN_Z, Vector3(-0.2, 1.12, 0.34)).at(Vector3(-0.2, 1.12, 0.34))
			M.gear(f, 0.22, 8, 0.08, "#d8b06a")
			f.pop().on(P.BODY)
			M.barrel(f, Vector3(0.6, 0, 0.75), 0.95)
		"workshop":
			M.cottage(f, 1.6, 0.95, 1.2, "#cdb890", "#7a6a4a")
			M.door(f, Vector3(0, 0.22, 0.61), 0, 0.5, 0.72)
			f.on(P.SPIN_Z, Vector3(0.56, 0.85, 0.68)).at(Vector3(0.56, 0.85, 0.68))
			M.gear(f, 0.24, 9, 0.07)
			f.pop().on(P.BODY)
			M.chimney(f, Vector3(-0.45, 1.1, -0.2), 0.9)
			f.c(WOOD).box(Vector3(1.15, 0.42, 0.35), Vector3(0.7, 0.06, 0.4))
			for i in 4: f.c(WOOD_D).box(Vector3(0.86 + 0.58 * (i % 2), 0.2, 0.2 + 0.3 * (i / 2)), Vector3(0.05, 0.4, 0.05))
			f.at(Vector3(1.05, 0.5, 0.35), Vector3(90, 0, 0))
			M.gear(f, 0.14, 8, 0.06, "#d8b06a")
			f.pop()
			M.crate(f, Vector3(-1.05, 0, 0.45), 0.4, 12)
		"greenhouse":
			for i in 5:
				for q: int in [-1, 1]: f.c("#f2ead6").box(Vector3(q * 0.7, 0.4, -0.8 + 0.4 * i), Vector3(0.05, 0.8, 0.05)).at(Vector3(q * 0.35, 1.02, -0.8 + 0.4 * i), Vector3(0, 0, -q * 32)).box(Vector3.ZERO, Vector3(0.86, 0.04, 0.05)).pop()
			f.c("#c4e4dc", 0.2)
			for q: int in [-1, 1]:
				f.at(Vector3(q * 0.35, 1.0, 0), Vector3(0, 0, -q * 32)).box(Vector3.ZERO, Vector3(0.8, 0.012, 1.6)).pop()
			f.c("#a88a62").box(Vector3(-0.7, 0.14, 0), Vector3(0.09, 0.28, 1.7)).box(Vector3(0.7, 0.14, 0), Vector3(0.09, 0.28, 1.7)).box(Vector3(0, 0.14, -0.82), Vector3(1.4, 0.28, 0.08))
			for i in 8:
				var q := Vector3(-0.42 + 0.84 * (i % 2), 0, -0.6 + 0.4 * (i / 2))
				f.c("#b5653c").lathe([Vector2(0.09, 0), Vector2(0.13, 0.2), Vector2(0, 0.18)], 8, false, q)
				M.tuft(f, q + Vector3(0, 0.18, 0), 0.32, e.fol(i % 3))
				f.flower(q + Vector3(0, 0.46, 0), 0.1, 6, [a0, a1][i % 2], GOLD, 50)
		"telescope":
			for i in 3: f.c(WOOD_D).rod(M.ringp(i, 3, 0.5, 0), Vector3(0, 0.95, 0), 0.035, 0.03, 5)
			f.at(Vector3(0, 1.1, 0), Vector3(-38, 25, 0)).c(GOLD).at(Vector3.ZERO, Vector3(90, 0, 0)).lathe([Vector2(0.09, -0.6), Vector2(0.09, -0.2), Vector2(0.13, -0.18), Vector2(0.13, 0.3), Vector2(0.17, 0.32), Vector2(0.18, 0.72), Vector2(0.14, 0.7)], 12).c("#bfe8f4", 0.5).lathe([Vector2(0.15, 0.69), Vector2(0, 0.7)], 11, false).pop().pop()
			f.c(rock).lathe([Vector2(1.15, 0), Vector2(1.08, 0.09), Vector2(0, 0.1)], 13, false)
			f.c("#ffefb8", 0.8)
			for i in 6: f.at(M.ringp(i, 6, 0.85, 0.11), Vector3(-90, 0, 40 * i)).plate(CastFighters.star(0.09, 0.04), 0.012).pop()
			f.c(WOOD).box(Vector3(0.8, 0.42, 0.15), Vector3(0.5, 0.05, 0.4)).c(WOOD_D).rod(Vector3(0.8, 0.1, 0.15), Vector3(0.8, 0.42, 0.15), 0.04, 0.04, 6).c("#fbf3df").at(Vector3(0.8, 0.455, 0.15), Vector3(0, 14, 0)).box(Vector3.ZERO, Vector3(0.36, 0.012, 0.26)).pop()
		"stargarden":
			f.c("#6f5c78").ball(Vector3(0, 0, 0), Vector3(1.2, 0.1, 1.0), 14, 4)
			for i in 11:
				var q := Vector3(0.95 * sin(i * 2.4) * sqrt(i / 11.0), 0.06, 0.8 * cos(i * 2.4) * sqrt(i / 11.0))
				var h := 0.35 + 0.1 * (i % 4)
				f.on(P.SWAY, q).c(e.fol(i % 3)).rod(q, q + Vector3(0.03, h, 0), 0.02, 0.014, 5).at(q + Vector3(0, h * 0.45, 0), Vector3(0, 70 * i, 0)).at(Vector3.ZERO, Vector3(50, 0, 0)).leaf(0.2, 0.08, 0.3, 2).pop().pop()
				f.c(["#ffefb8", "#ffd0e4", "#cfe4ff"][i % 3], 0.8).at(q + Vector3(0.03, h + 0.08, 0), Vector3(-20, 30 * i, 0)).plate(CastFighters.star(0.13, 0.055), 0.05).pop()
			f.on(P.BODY)
			for i in 11: f.c(M.vary(f, rock.lightened(0.1))).rock(Vector3(1.22 * sin(TAU * i / 11.0), 0.05, 1.02 * cos(TAU * i / 11.0)), Vector3(0.16, 0.1, 0.12), 0.12, 5)
		"dome":
			M.stones(f, 0.95, 0.9, 0, 0.7, 3, 13, rock.lightened(0.15))
			f.c("#4f5f9a").lathe([Vector2(0.97, 0.7), Vector2(0.9, 1.05), Vector2(0.62, 1.4), Vector2(0, 1.6)], 16).c(GOLD).ring(Vector3(0, 0.72, 0), 0.97, 0.04, 20, 4)
			M.door(f, Vector3(0, 0, 0.9), 0, 0.4, 0.62)
			for i in 9: f.c("#ffefb8", 0.8).ball(M.ringp(i, 9, 0.8 - 0.1 * (i % 3), 1.12 + 0.12 * (i % 3)), 0.03, 5, 3)
			f.c("#ffefb8", 0.9).at(Vector3(0, 1.78, 0)).plate(CastFighters.star(0.17, 0.07), 0.06).pop()
		"readingnook":
			f.c("#a34f4a").box(Vector3(0, 0.02, 0.2), Vector3(1.9, 0.03, 1.4)).c(GOLD).box(Vector3(0, 0.03, 0.2), Vector3(1.7, 0.02, 1.2)).c("#a34f4a").box(Vector3(0, 0.04, 0.2), Vector3(1.6, 0.02, 1.1))
			f.c("#5a6f9a").box(Vector3(-0.35, 0.25, 0.1), Vector3(0.62, 0.3, 0.56)).box(Vector3(-0.35, 0.6, -0.14), Vector3(0.62, 0.55, 0.13)).ball(Vector3(-0.35, 0.88, -0.14), Vector3(0.31, 0.1, 0.075), 10, 5)
			for q: int in [-1, 1]: f.ball(Vector3(-0.35 + q * 0.33, 0.42, 0.1), Vector3(0.08, 0.1, 0.3), 8, 5)
			f.c("#e0b56a").ball(Vector3(-0.35, 0.46, 0.12), Vector3(0.24, 0.07, 0.22), 9, 5)
			f.c(WOOD_D).rod(Vector3(0.45, 0, 0.1), Vector3(0.45, 0.5, 0.1), 0.05, 0.04, 6).c(WOOD).lathe([Vector2(0.3, 0.5), Vector2(0.3, 0.55), Vector2(0, 0.55)], 12, false, Vector3(0.45, 0, 0.1))
			f.c("#f6ecd4").lathe([Vector2(0.06, 0.55), Vector2(0.08, 0.64), Vector2(0, 0.63)], 9, true, Vector3(0.35, 0, 0.2))
			M.lamp(f, Vector3(0.55, 0.66, 0.05))
			e.prop(f.at(Vector3(0.1, 0, -0.75)), "shelf")
			f.pop()
		"globe":
			f.c(WOOD_D).lathe([Vector2(0.5, 0), Vector2(0.44, 0.1), Vector2(0.09, 0.18), Vector2(0.08, 0.5), Vector2(0, 0.5)], 11).c(GOLD)
			f.at(Vector3(0, 1.05, 0), Vector3(0, 0, 23)).at(Vector3.ZERO, Vector3(90, 0, 0)).ring(Vector3.ZERO, 0.62, 0.035, 26, 5).pop().rod(Vector3(0, -0.66, 0), Vector3(0, 0.66, 0), 0.03, 0.03, 6).c("#6fa8b8").ball(Vector3.ZERO, 0.53, 18, 12)
			for q: Array in [[0.2, 0.3, 0.24], [1.6, -0.1, 0.3], [2.9, 0.25, 0.26], [4.3, -0.2, 0.28], [5.3, 0.35, 0.18]]: f.c(["#9cb860", "#c8b06a"][int(q[0]) % 2]).ball(Vector3(sin(q[0]) * cos(q[1]), sin(q[1]), cos(q[0]) * cos(q[1])) * 0.43, Vector3(q[2], q[2] * 0.7, q[2]) * 0.62, 8, 6)
			f.pop()
			piece(f.at(Vector3(0.95, 0, 0.2)), "bookpile", e)
			f.pop()
		"mirror":
			f.c(rock.lightened(0.2)).lathe([Vector2(0.8, 0), Vector2(0.7, 0.14), Vector2(0, 0.15)], 12, false).c(GOLD)
			f.at(Vector3(0, 1.15, 0), Vector3(90, 0, 0)).ring(Vector3.ZERO, 0.78, 0.085, 28, 7).pop()
			f.c("#dcd4f4", 0.5).at(Vector3(0, 1.15, 0), Vector3(90, 0, 0)).lathe([Vector2(0.76, 0.012), Vector2(0, 0.02)], 22, false).lathe([Vector2(0, -0.02), Vector2(0.76, -0.012)], 22, false).pop()
			for i in 8: f.c([a0, a1][i % 2], 0.35).ball(Vector3(cos(TAU * i / 8.0) * 0.78, 1.15 + sin(TAU * i / 8.0) * 0.78, 0.07), 0.055, 8, 5)
			for q: int in [-1, 1]: f.c(GOLD).sweep([Vector3(q * 0.6, 0.1, 0), Vector3(q * 0.72, 0.4, 0), Vector3(q * 0.5, 0.6, 0)], [0.06, 0.045, 0.03], 6)
			M.blooms(f, Vector3(-0.8, 0, 0.35), a0, 4, 0.2)
			M.blooms(f, Vector3(0.8, 0, 0.35), a1, 4, 0.2)


## The ten World Restoration projects, as they stand once they are rebuilt.
static func _landmark(f: Forge, id: String) -> void:
	match id:
		"bridges":
			f.c("#7fc4c8", 0.2).box(Vector3(0, 0.03, 0), Vector3(1.5, 0.05, 3.2)).c("#a8dcdc", 0.3)
			for i in 5: f.box(Vector3(-0.45 + 0.22 * i, 0.06, -1.1 + 0.5 * i), Vector3(0.04, 0.012, 0.5))
			for q: int in [-1, 1]:
				for i in 9: f.c(M.vary(f, STONE, 0.08)).rock(Vector3(q * 0.86, 0.05, -1.45 + 0.36 * i), Vector3(0.2, 0.15, 0.2), 0.14, 6)
			for z: int in [-1, 1]:
				for i in 11:
					var a := PI * (i + 0.5) / 11.0
					f.c(M.vary(f, STONE, 0.07)).at(Vector3(cos(a) * 1.0, sin(a) * 0.62, z * 0.62), Vector3(0, 0, rad_to_deg(atan2(sin(a) * 0.62, cos(a) * 1.0)))).box(Vector3.ZERO, Vector3(0.3, 0.27, 0.16)).pop()
				for i in 9:
					var x := -1.4 + 0.35 * i
					f.c(M.vary(f, STONE, 0.07)).box(Vector3(x, 0.98 - 0.28 * x * x * 0.6, z * 0.62), Vector3(0.33, 0.3, 0.17))
				for x: float in [-1.55, 1.55]: f.c("#c9c0ae").box(Vector3(x, 0.45, z * 0.62), Vector3(0.28, 0.9, 0.28), 0.92).box(Vector3(x, 0.94, z * 0.62), Vector3(0.34, 0.08, 0.34))
			for i in 13:
				var x := -1.5 + 0.25 * i
				f.c(M.vary(f, "#a89d88", 0.08)).at(Vector3(x, 0.76 - 0.27 * x * x * 0.8 * 0.9, 0), Vector3(0, 0, rad_to_deg(atan(-0.39 * x)))).box(Vector3.ZERO, Vector3(0.25, 0.12, 1.1)).pop()
			for x: float in [-1.55, 1.55]: M.lamp(f, Vector3(x, 1.12, 0.62))
			M.tuft(f, Vector3(-0.95, 0.05, 1.3), 0.4)
		"windmill":
			M.plinth(f, 1.3, STONE)
			M.stones(f, 0.95, 0.84, 0.2, 0.9, 3, 12, STONE)
			f.c("#f1e4c8").lathe([Vector2(0.84, 0.9), Vector2(0.62, 2.35), Vector2(0, 2.35)], 12, false)
			for i in 6: f.c(WOOD_D).rod(M.ringp(i, 6, 0.85, 0.9, 0.5), M.ringp(i, 6, 0.64, 2.35, 0.5), 0.04, 0.035, 4)
			f.c(WOOD).ring(Vector3(0, 1.15, 0), 0.98, 0.05, 18, 4)
			M.rail(f, 1.18, 1.0, 10, 0.26)
			M.cone(f, 2.32, 0.86, 0.95, "#c4694a", 4, 13)
			M.door(f, Vector3(0, 0.2, 0.92), 0, 0.42, 0.68)
			M.window(f, Vector3(0, 1.75, 0.7), 0, 0.22, 0.28, "#5f7f8a")
			f.on(P.SPIN_Z, Vector3(0, 2.42, 1.0)).c(WOOD_D).rod(Vector3(0, 2.42, 0.4), Vector3(0, 2.42, 1.06), 0.07, 0.06, 7).ball(Vector3(0, 2.42, 1.08), 0.11, 9, 6)
			for i in 4:
				f.at(Vector3(0, 2.42, 1.02), Vector3(0, 0, 90 * i + 18)).c(WOOD_D).box(Vector3(0, 0.95, 0), Vector3(0.07, 1.8, 0.05))
				f.c("#fbf3df").box(Vector3(0.2, 1.1, -0.01), Vector3(0.36, 1.4, 0.02)).c(WOOD)
				for j in 5: f.box(Vector3(0.19, 0.45 + 0.32 * j, 0.01), Vector3(0.4, 0.03, 0.03))
				f.box(Vector3(0.39, 1.1, 0.01), Vector3(0.03, 1.42, 0.03)).pop()
			f.on(P.BODY)
			M.sack(f, Vector3(0.75, 0.2, 0.75), 1.0)
			M.sack(f, Vector3(1.0, 0.2, 0.5), 0.85)
		"wells":
			M.plinth(f, 1.05, STONE)
			M.stones(f, 0.62, 0.58, 0.2, 0.78, 3, 11, STONE)
			f.c("#c9c0ae").ring(Vector3(0, 0.8, 0), 0.56, 0.075, 18, 5).c("#5aa4b4", 0.25).lathe([Vector2(0.5, 0.62), Vector2(0, 0.63)], 13, false)
			for q: int in [-1, 1]: f.c(WOOD_D).box(Vector3(q * 0.6, 1.15, 0), Vector3(0.1, 1.2, 0.1))
			f.c(WOOD).rod(Vector3(-0.68, 1.42, 0), Vector3(0.72, 1.42, 0), 0.05, 0.05, 7).c("#d9c394")
			for i in 5: f.at(Vector3(-0.12 + 0.06 * i, 1.42, 0), Vector3(0, 0, 90)).ring(Vector3.ZERO, 0.06, 0.02, 9, 4).pop()
			f.rod(Vector3(0.1, 1.4, 0.06), Vector3(0.1, 0.98, 0.06), 0.012, 0.012, 3)
			M.barrel(f, Vector3(0.1, 0.8, 0.06), 0.5)
			f.at(Vector3(0, 1.62, 0), Vector3(0, 90, 0))
			M.gable(f, 1.35, 1.6, 0.0, 0.5, "#b5533c", WOOD, 3, 5)
			f.pop()
			M.blooms(f, Vector3(-0.75, 0.2, 0.5), "#f2a6b4", 5, 0.16)
			M.blooms(f, Vector3(0.8, 0.2, 0.4), "#f4d25a", 5, 0.16)
		"lamps":
			M.plinth(f, 1.0, STONE)
			f.c("#5b6068").lathe([Vector2(0.3, 0.2), Vector2(0.22, 0.36), Vector2(0.09, 0.46), Vector2(0.07, 1.9), Vector2(0.11, 1.96), Vector2(0, 1.98)], 10)
			for i in 4:
				var a := M.ringp(i, 4, 0.55, 1.98)
				f.c("#5b6068").sweep([Vector3(0, 1.8, 0), M.ringp(i, 4, 0.3, 2.12), a], [0.035, 0.03, 0.025], 5)
				f.lathe([Vector2(0.17, 1.92), Vector2(0.04, 2.04), Vector2(0, 2.05)], 8, false, Vector3(a.x, 0, a.z)).c("#ffe08a", 0.96).ball(Vector3(a.x, 1.82, a.z), Vector3(0.11, 0.14, 0.11), 9, 6).c("#5b6068").ball(Vector3(a.x, 1.68, a.z), 0.045, 6, 4)
			f.c("#5b6068").lathe([Vector2(0.2, 2.36), Vector2(0.04, 2.5), Vector2(0, 2.52)], 8, false).c("#ffe08a", 0.96).ball(Vector3(0, 2.22, 0), Vector3(0.14, 0.17, 0.14), 10, 7).c(GOLD).ring(Vector3(0, 1.1, 0), 0.09, 0.022, 10, 4)
			for i in 6: M.blooms(f, M.ringp(i, 6, 0.62, 0.2), ["#f2a6b4", "#fff6e6", "#f4d25a"][i % 3], 3, 0.1)
		"market":
			for i in 5:
				for j in 4: f.c(M.vary(f, "#c0b6a2", 0.07)).box(Vector3(-1.3 + 0.65 * i, 0.03, -0.98 + 0.65 * j), Vector3(0.62, 0.07, 0.62))
			for s in 2:
				f.at(Vector3(-0.8 + 1.6 * s, 0.06, -0.45), Vector3(0, 14 - 28 * s, 0), 0.85)
				for x: int in [-1, 1]: f.c(WOOD_D).rod(Vector3(x * 0.72, 0, -0.4), Vector3(x * 0.72, 1.5, -0.4), 0.04, 0.035, 6).rod(Vector3(x * 0.72, 0, 0.4), Vector3(x * 0.72, 1.22, 0.4), 0.04, 0.035, 6)
				awning(f, 1.7, 1.38, 1.15, Color(["#b5533c", "#4f7f92"][s]))
				f.c(WOOD).box(Vector3(0, 0.34, 0.15), Vector3(1.5, 0.62, 0.46))
				for i in 12: f.c([["#c9503c", "#e8a33c", "#7fae4a"], ["#e8c48a", "#c9925a", "#f4e4c0"]][s][i % 3]).ball(Vector3(-0.62 + 0.25 * (i % 6), 0.71, 0.04 + 0.2 * (i / 6)), 0.085, 8, 5)
				f.pop()
			f.c(STONE).lathe([Vector2(0.34, 0.06), Vector2(0.3, 0.3), Vector2(0, 0.31)], 10, false, Vector3(0, 0, 0.75)).c(WOOD_D).rod(Vector3(0, 0.3, 0.75), Vector3(0, 1.7, 0.75), 0.045, 0.035, 6)
			for i in 6:
				var q := M.ringp(i, 6, 1.35, 0.95)
				f.c(["#b5533c", "#fbf1dc", "#e2b14a"][i % 3]).rod(Vector3(0, 1.66, 0.75), Vector3(q.x, 1.35, 0.75 + q.z * 0.6), 0.012, 0.012, 3)
			M.pennant(f, Vector3(0, 1.4, 0.75), 0.8, "#b5533c", 0.4)
			M.crate(f, Vector3(1.45, 0.06, 0.7), 0.36, 20)
			M.barrel(f, Vector3(-1.45, 0.06, 0.65), 1.0)
		"orchard":
			f.c("#7fa953").ball(Vector3(0, -0.02, 0), Vector3(1.75, 0.1, 1.5), 18, 4)
			for i in 5:
				var q: Vector3 = [Vector3(-1.05, 0.04, -0.6), Vector3(0.15, 0.04, -0.85), Vector3(1.15, 0.04, -0.35), Vector3(-0.6, 0.04, 0.55), Vector3(0.75, 0.04, 0.7)][i]
				tree(f, q, 0.75 + 0.08 * (i % 2), 0.52, Color(["#6fa04a", "#f0b4c0", "#7fae4a", "#86b454", "#f4c4cc"][i]), "#d9503c" if i in [0, 2, 3] else null)
			M.ladder(f, Vector3(-0.35, 0.05, 1.0), Vector3(-0.55, 1.05, 0.72), 0.22)
			f.c("#c9a064").lathe([Vector2(0.15, 0), Vector2(0.2, 0.2), Vector2(0, 0.17)], 10, false, Vector3(0.05, 0.05, 0.5))
			for i in 7: f.c("#d9503c").ball(Vector3(0.05, 0.25, 0.5) + M.ringp(i, 7, 0.1, 0.02 * (i % 2)), 0.06, 7, 5)
		"shrine":
			M.plinth(f, 1.25, "#c9c0ae")
			for i in 2: f.c("#d8cfbb").box(Vector3(0, 0.26 + 0.1 * i, 0), Vector3(1.7 - 0.25 * i, 0.12, 1.4 - 0.25 * i))
			for x: int in [-1, 1]:
				for z: int in [-1, 1]: f.c("#a34f3c").rod(Vector3(x * 0.55, 0.4, z * 0.42), Vector3(x * 0.52, 1.6, z * 0.4), 0.07, 0.06, 9).c(GOLD).ring(Vector3(x * 0.54, 0.5, z * 0.415), 0.075, 0.018, 10, 4)
			f.c("#7a3a2e").box(Vector3(0, 1.62, 0), Vector3(1.4, 0.1, 1.1))
			M.cone(f, 1.66, 1.18, 0.72, "#4f7f7a", 4, 12)
			f.on(P.SWAY, Vector3(0, 0.6, 0)).c(GOLD).lathe([Vector2(0.03, 1.52), Vector2(0.17, 1.42), Vector2(0.22, 1.1), Vector2(0.32, 0.92), Vector2(0.27, 0.93), Vector2(0, 1.3)], 16).c("#b8862e").ring(Vector3(0, 1.08, 0), 0.225, 0.02, 16, 4).c("#8f6a2a").ball(Vector3(0, 0.92, 0), 0.075, 8, 5).on(P.BODY)
			for q: int in [-1, 1]: M.lamp_post(f, Vector3(q * 0.98, 0.2, 0.62), 0.9)
		"clock":
			M.plinth(f, 1.05, STONE)
			f.c("#cfc3a8").box(Vector3(0, 1.0, 0), Vector3(0.95, 1.65, 0.95), 0.9)
			for x: int in [-1, 1]:
				for z: int in [-1, 1]:
					for i in 6: f.c(M.vary(f, STONE, 0.07)).box(Vector3(x * (0.46 - 0.008 * i), 0.32 + 0.27 * i, z * (0.46 - 0.008 * i)), Vector3(0.2, 0.25, 0.2))
			f.c("#8f7a5a").box(Vector3(0, 1.88, 0), Vector3(1.15, 0.12, 1.15)).c("#e4d8bc").box(Vector3(0, 2.32, 0), Vector3(0.96, 0.8, 0.96))
			for i in 4:
				f.at(Vector3(0, 2.32, 0), Vector3(0, 90 * i, 0)).at(Vector3(0, 0, 0.49), Vector3(90, 0, 0)).c("#fdf6e2", 0.3).lathe([Vector2(0.34, 0), Vector2(0, 0.02)], 20, false).c(GOLD).ring(Vector3.ZERO, 0.35, 0.03, 22, 5).pop()
				for h in 12: f.c("#4a3a30").at(Vector3(sin(TAU * h / 12.0) * 0.28, cos(TAU * h / 12.0) * 0.28, 0.515), Vector3(0, 0, -30 * h)).box(Vector3.ZERO, Vector3(0.018, 0.05 if h % 3 else 0.08, 0.01)).pop()
				f.at(Vector3(0, 0, 0.525), Vector3(0, 0, -50)).box(Vector3(0, 0.08, 0), Vector3(0.03, 0.19, 0.012)).pop().at(Vector3(0, 0, 0.53), Vector3(0, 0, 25)).box(Vector3(0, 0.11, 0), Vector3(0.02, 0.26, 0.012)).pop().c(GOLD).ball(Vector3(0, 0, 0.53), 0.03, 7, 4).pop()
			f.c("#8f7a5a").box(Vector3(0, 2.75, 0), Vector3(1.12, 0.09, 1.12))
			M.cone(f, 2.78, 0.82, 0.95, "#4f6f8a", 4, 8)
			M.door(f, Vector3(0, 0.2, 0.47), 0, 0.42, 0.7)
			f.on(P.SPIN_Z, Vector3(0.62, 1.3, 0.52)).at(Vector3(0.62, 1.3, 0.52))
			M.gear(f, 0.24, 9, 0.07)
			f.pop().on(P.BODY)
		"observatory":
			M.plinth(f, 1.35, "#8f92b0")
			for i in 3: f.c(M.vary(f, "#a4a8c4", 0.04)).lathe([Vector2(1.2 - 0.24 * i, 0.2 + 0.13 * i), Vector2(1.17 - 0.24 * i, 0.33 + 0.13 * i), Vector2(0, 0.33 + 0.13 * i)], 14, false)
			f.c("#ffefb8", 0.7)
			for i in 8: f.at(M.ringp(i, 8, 1.06, 0.335), Vector3(-90, 0, 45 * i)).plate(CastFighters.star(0.08, 0.035), 0.012).pop()
			f.c("#5a5f8a").lathe([Vector2(0.3, 0.59), Vector2(0.14, 0.75), Vector2(0.12, 1.1), Vector2(0.2, 1.18), Vector2(0, 1.2)], 11)
			f.at(Vector3(0, 1.72, 0)).on(P.SPIN_Y, Vector3.ZERO).c(GOLD)
			for i in 3: f.at(Vector3.ZERO, Vector3([90, 50, 20][i], [0, 40, 110][i], 0)).ring(Vector3.ZERO, 0.62 - 0.08 * i, 0.026, 28, 5).pop()
			f.c("#ffe9a0", 0.95).ball(Vector3.ZERO, 0.17, 12, 8)
			for i in 4: f.c(["#8fd0e0", "#f2a6b4", "#c8b0f0", "#a8d8a0"][i], 0.4).ball(M.ringp(i, 4, 0.54 - 0.06 * i, 0.12 * sin(i * 2.0)), 0.06, 8, 6)
			f.pop().on(P.BODY)
			for i in 4: f.c("#a4a8c4").at(M.ringp(i, 4, 1.12, 0.33, 0.5)).lathe([Vector2(0.09, 0), Vector2(0.06, 0.12), Vector2(0.05, 0.62), Vector2(0.1, 0.68), Vector2(0, 0.68)], 8).c("#cfe0ff", 0.85).ball(Vector3(0, 0.78, 0), 0.09, 8, 6).pop()
		"monument":
			M.plinth(f, 1.25, "#c9c0ae")
			for i in 3: f.c(M.vary(f, "#d8cfbb", 0.04)).box(Vector3(0, 0.28 + 0.16 * i, 0), Vector3(1.4 - 0.26 * i, 0.17, 1.4 - 0.26 * i))
			f.c("#8a6a2e").box(Vector3(0, 0.5, 0.46), Vector3(0.5, 0.2, 0.03)).c("#d8a94a")
			for q: int in [-1, 1]: f.sweep([Vector3(q * 0.12, 1.15, 0), Vector3(q * 0.15, 0.9, 0.02), Vector3(q * 0.16, 0.7, 0)], [0.11, 0.09, 0.08], 8).ball(Vector3(q * 0.16, 0.7, 0.05), Vector3(0.09, 0.06, 0.14), 8, 5)
			f.lathe([Vector2(0.2, 1.08), Vector2(0.24, 1.25), Vector2(0.27, 1.55), Vector2(0.12, 1.68), Vector2(0, 1.7)], 12).ball(Vector3(0, 1.88, 0), Vector3(0.19, 0.21, 0.19), 12, 8).c("#c08f38").lathe([Vector2(0.21, 1.9), Vector2(0.2, 2.02), Vector2(0, 2.12)], 12)
			f.sweep([Vector3(0, 2.08, -0.1), Vector3(0, 2.3, -0.16), Vector3(0, 2.2, -0.42)], [0.05, 0.07, 0.02], 6)
			f.c("#d8a94a").sweep([Vector3(0.25, 1.52, 0), Vector3(0.42, 1.72, 0.05), Vector3(0.46, 2.02, 0.08)], [0.08, 0.07, 0.06], 7).sweep([Vector3(-0.25, 1.52, 0), Vector3(-0.36, 1.3, 0.1), Vector3(-0.24, 1.14, 0.2)], [0.08, 0.07, 0.06], 7)
			f.c("#f0d080").box(Vector3(0.46, 2.55, 0.08), Vector3(0.07, 0.95, 0.03), 0.4).c("#c08f38").box(Vector3(0.46, 2.1, 0.08), Vector3(0.26, 0.05, 0.07))
			f.c("#c08f38").at(Vector3(0, 1.14, -0.24), Vector3(12, 0, 0)).box(Vector3.ZERO, Vector3(0.62, 0.95, 0.05), 0.62).pop()
			f.at(Vector3(-0.24, 1.0, 0.28), Vector3(-8, -12, 0)).c("#d8a94a").plate([Vector2(-0.22, 0.26), Vector2(0.22, 0.26), Vector2(0.2, -0.08), Vector2(0, -0.32), Vector2(-0.2, -0.08)], 0.06).c("#f0d080").at(Vector3(0, 0, 0.04)).plate(CastFighters.star(0.13, 0.055), 0.03).pop().pop()
			for i in 4: M.blooms(f, M.ringp(i, 4, 0.98, 0.2, 0.5), ["#f2a6b4", "#f4d25a"][i % 2], 4, 0.14)
