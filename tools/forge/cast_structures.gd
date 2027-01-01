class_name CastStructures
extends RefCounted
## Battlefield structures in three stages, summoned helpers, the outpost gate, and headquarters buildings.

const P := Forge.P
const M := preload("res://tools/forge/mason.gd")
const WOOD := Mason.WOOD
const WOOD_D := Mason.WOOD_D
const STONE := Mason.STONE
const STONE_D := Mason.STONE_D
const ROOF := Mason.ROOF
const GOLD := Mason.GOLD
const IRON := Mason.IRON
const GREEN := Mason.GREEN

const STAGE_LEVELS := [1, 10, 30]


static func ids() -> Array:
	var out := []
	for s: String in Content.structures:
		for t in 3: out.append(s if t == 0 else "%s_t%d" % [s, t])
	return out + ["sprout", "turret", "gate", "gate_d1", "gate_d2", "gate_d3", "palace", "palace_t1", "palace_t2", "dummy", "plot", "barricade", "craft_a", "craft_a_t1", "craft_b", "craft_b_t1"] + Content.hq.keys().map(func(x: String) -> String: return "hq_" + x)


static func stage(level: int) -> int:
	return 2 if level >= STAGE_LEVELS[2] else (1 if level >= STAGE_LEVELS[1] else 0)


static func model(type: String, level: int) -> String:
	var t := stage(level)
	return type if t == 0 else "%s_t%d" % [type, t]


static func build(full: String) -> Forge:
	var t := 0
	var id := full
	if full.length() > 3 and full.substr(full.length() - 3, 2) == "_t" and full.right(1).is_valid_int():
		t = int(full.right(1))
		id = full.left(-3)
	var f := Forge.new(hash(id))
	f.jitter = 0.015
	if id.begins_with("hq_"): _hq(f, id.trim_prefix("hq_"))
	elif id.begins_with("craft_"): _standard(f, id == "craft_a", t)
	elif id == "palace": _palace(f, t)
	elif id == "gate_d3": _gate_ruin(f)
	elif id.begins_with("gate_d"): _gate(f, int(id.right(1)))
	elif id == "dummy": _dummy(f)
	elif id in ["gate", "plot", "barricade", "sprout", "turret"]: _small(f, id)
	else: _tower(f, id, t)
	return f.soft_shade(0.12).ground_shade(0.6, 0.2)


## The standard of a master craft: blue with a round shield for the first, amber with a pointed one for the second.
## A mastered craft has a taller pole, a second pennant and a crown.
static func _standard(f: Forge, first: bool, t: int) -> void:
	var k := "#4f7fa8" if first else "#d98a3a"
	var h := 1.25 + 0.35 * t
	for i in 5: f.c(M.vary(f, STONE)).ball(M.ringp(i, 5, 0.1, 0.05), 0.085, 6, 4)
	M.pennant(f, Vector3.ZERO, h, k, 0.5)
	if t > 0: M.pennant(f, Vector3(0, 0, 0.01), h - 0.36, "#f0e2bc", 0.36, 180.0)
	var o: Array = []
	if first: for i in 10: o.append(Vector2(cos(TAU * i / 10.0), sin(TAU * i / 10.0)) * 0.17)
	else: o = [Vector2(-0.15, 0.17), Vector2(-0.15, -0.02), Vector2(0, -0.2), Vector2(0.15, -0.02), Vector2(0.15, 0.17)]
	f.at(Vector3(0, 0.46, 0.06)).c(WOOD_D).at(Vector3.ZERO, Vector3.ZERO, 1.2).plate(o, 0.03).pop().c(k).at(Vector3(0, 0, 0.025)).plate(o, 0.03).pop()
	f.c(GOLD).ball(Vector3(0, 0, 0.05), 0.05, 7, 4).pop()
	if t > 0:
		f.c(GOLD).rod(Vector3(0, h + 0.05, 0), Vector3(0, h + 0.1, 0), 0.09, 0.1, 8)
		for i in 5: f.c(GOLD).rod(M.ringp(i, 5, 0.085, h + 0.09), M.ringp(i, 5, 0.12, h + 0.21), 0.026, 0.004, 4)


static func _tower(f: Forge, id: String, t: int) -> void:
	match id:
		"archer_tower":
			M.plinth(f, 0.82)
			if t > 0: M.stones(f, 0.62, 0.55, 0.2, 0.75, 3, 9, STONE)
			for i in 4:
				var a := M.ringp(i, 4, 0.56, 0.2, 0.5)
				var b := M.ringp(i, 4, 0.5, 1.72, 0.5)
				f.c(M.vary(f, WOOD_D)).rod(a, b, 0.075, 0.062, 7)
				f.c(WOOD).rod(a.lerp(b, 0.35), M.ringp(i + 1, 4, 0.5, 1.45, 0.5), 0.032, 0.032, 5).rod(M.ringp(i + 1, 4, 0.55, 0.75, 0.5), a.lerp(b, 0.82), 0.032, 0.032, 5)
				f.c("#d8c49a").ring(b - Vector3(0, 0.1, 0), 0.075, 0.018, 7, 4)
			M.deck(f, 1.72, 0.72)
			M.rail(f, 1.75, 0.68, 8, 0.32, 0.78)
			for i in 4:
				if i != 0: f.c([GREEN, "#b5533c"][i % 2]).at(M.ringp(i, 4, 0.72, 1.92), M.yaw(i, 4)).box(Vector3.ZERO, Vector3(0.36, 0.26, 0.04), 0.9).c(GOLD).ball(Vector3(0, 0, 0.03), Vector3(0.05, 0.05, 0.02), 7, 4).pop()
			M.cone(f, 2.5, 0.92, 0.72, GREEN if t < 2 else "#5f9460", 4, 13, WOOD if t == 0 else GOLD)
			M.ladder(f, Vector3(-0.3, 0.2, 0.86), Vector3(-0.3, 1.74, 0.68))
			M.barrel(f, Vector3(0.52, 0.22, 0.42), 0.85)
			for i in 5: f.c("#d8c49a").rod(Vector3(0.52, 0.5, 0.42), Vector3(0.44 + 0.05 * i, 0.86, 0.38 + 0.03 * (i % 3)), 0.011, 0.011, 4).c(["#b5533c", "#fff3dc"][i % 2]).ball(Vector3(0.44 + 0.05 * i, 0.86, 0.38 + 0.03 * (i % 3)), Vector3(0.022, 0.05, 0.022), 5, 3)
			f.on(P.AIM, Vector3(0, 1.95, 0)).c(WOOD_D).rod(Vector3(0, 1.75, 0), Vector3(0, 2.05, 0), 0.05, 0.05, 7).box(Vector3(0, 2.08, 0.12), Vector3(0.11, 0.09, 0.72)).at(Vector3(0, 2.12, 0.42), Vector3(0, 0, 90))
			CastFighters._bow(f, 0.46 + 0.06 * t, WOOD_D if t < 2 else GOLD, GOLD)
			f.pop()
			M.growth(f, t, 0.82, GREEN, 1.4)
		"cannon_tower":
			M.plinth(f, 0.9, STONE_D)
			M.stones(f, 0.74, 0.64, 0.2, 1.05, 4, 11, STONE)
			M.stones(f, 0.7, 0.76, 1.05, 1.2, 1, 12, STONE_D, 0.2)
			M.merlons(f, 1.2, 0.7, 8, STONE)
			M.deck(f, 1.2, 0.6)
			M.door(f, Vector3(0, 0.24, 0.7), 0, 0.3, 0.44)
			M.window(f, Vector3(-0.62, 0.72, 0.02), -90, 0.14, 0.24)
			M.window(f, Vector3(0.62, 0.72, 0.02), 90, 0.14, 0.24)
			for i in 6: f.c("#4d4a48").ball(Vector3(0.62 + 0.13 * (i % 3) - (0.0 if i < 3 else -0.06), 0.3 if i < 3 else 0.41, 0.66 - (0.0 if i < 3 else 0.04)), 0.07, 8, 6)
			M.barrel(f, Vector3(-0.7, 0.2, 0.55), 0.9, "#8a5d3b")
			f.on(P.AIM, Vector3(0, 1.45, 0))
			for s: int in [-1, 1]:
				f.c(WOOD).at(Vector3(0.24 * s, 1.44, -0.05)).plate([Vector2(-0.05, -0.2), Vector2(0.05, -0.2), Vector2(0.05, 0.2), Vector2(-0.05, 0.12)], 0.66).pop()
				M.wheel(f, Vector3(0.33 * s, 1.37, 0.12), 0.16)
				M.wheel(f, Vector3(0.33 * s, 1.35, -0.3), 0.12)
			var barrel_k: Color = [Color("#5b5a5e"), Color("#5b5a5e"), Color("#a8763c")][t]
			f.c(barrel_k).at(Vector3(0, 1.58, -0.02), Vector3(74, 0, 0)).lathe([Vector2(0, -0.45), Vector2(0.07, -0.43), Vector2(0.06, -0.37), Vector2(0.19, -0.33), Vector2(0.235, -0.2), Vector2(0.225, 0.1), Vector2(0.18, 0.5), Vector2(0.175, 0.72), Vector2(0.235, 0.78), Vector2(0.235, 0.88), Vector2(0.14, 0.9), Vector2(0.125, 0.55), Vector2(0, 0.55)], 14)
			for y: float in [-0.12, 0.2, 0.5]: f.c(GOLD if t > 0 or y > 0.4 else IRON).ring(Vector3(0, y, 0), 0.238 - 0.05 * clampf(y + 0.1, 0, 1), 0.024, 14, 5)
			f.pop()
			M.growth(f, t, 0.9, "#c4694a", 1.7)
		"arcane_tower":
			M.plinth(f, 0.82, "#928da8")
			M.stones(f, 0.58, 0.4, 0.2, 1.5, 6, 9, "#aca7c4", 0.15)
			for i in 9: f.c(M.vary(f, "#c9c4da")).at(M.ringp(i, 13, 0.66 - 0.012 * i, 0.3 + 0.13 * i), M.yaw(i, 13)).box(Vector3.ZERO, Vector3(0.27, 0.06, 0.24)).pop()
			M.window(f, Vector3(0, 0.95, 0.52), 0, 0.15, 0.3)
			M.window(f, Vector3(-0.42, 1.2, -0.05), -95, 0.13, 0.26)
			M.stones(f, 0.44, 0.58, 1.5, 1.78, 2, 10, "#8f89a8", 0.18)
			f.c(GOLD).ring(Vector3(0, 1.8, 0), 0.57, 0.035, 18, 5).ring(Vector3(0, 1.5, 0), 0.45, 0.026, 16, 4)
			f.c("#5c5678").lathe([Vector2(0.56, 1.8), Vector2(0, 1.81)], 12, false)
			for i in 5: f.c("#9d96ba").sweep([M.ringp(i, 5, 0.46, 1.76), M.ringp(i, 5, 0.66, 2.05), M.ringp(i, 5, 0.6, 2.4), M.ringp(i, 5, 0.34, 2.68)], [0.075, 0.07, 0.05, 0.012], 7, 0.7, 3).c(GOLD).ball(M.ringp(i, 5, 0.655, 2.08), 0.055, 7, 5)
			f.on(P.FLOAT, Vector3(0.6, 0, 0)).c("#c4a8f4", 0.75).crystal(Vector3(0, 1.98, 0), 0.62, 0.2 + 0.03 * t, Vector3.ZERO, 6).c("#efe2ff", 0.95).ball(Vector3(0, 2.3, 0), 0.11, 9, 6)
			f.on(P.SPIN_Y, Vector3(0, 2.3, 0)).c(GOLD).at(Vector3(0, 2.3, 0), Vector3(24, 0, 0)).ring(Vector3.ZERO, 0.38, 0.018, 22, 4).pop()
			if t > 1: f.at(Vector3(0, 2.3, 0), Vector3(-30, 0, 20)).ring(Vector3.ZERO, 0.46, 0.016, 22, 4).pop()
			CastFighters.orbit_runes(f, 4 + 2 * t, 0.52, 2.32, "#e8d8ff")
			M.growth(f, t, 0.82, "#8a74c8", 1.5)
		"frost_tower":
			M.plinth(f, 0.85, "#a3b6c2", false)
			M.stones(f, 0.64, 0.5, 0.2, 0.95, 4, 10, "#c4d6e0", 0.17)
			M.stones(f, 0.54, 0.62, 0.95, 1.12, 1, 11, "#9fb6c4", 0.2)
			f.c("#f8fcff").lathe([Vector2(0.72, 1.12), Vector2(0.7, 1.2), Vector2(0.45, 1.24), Vector2(0, 1.26)], 13)
			for i in 11: f.c("#e4f4fc", 0.15).at(M.ringp(i, 11, 0.68, 1.14), Vector3(180, 0, 0)).lathe([Vector2(0.045, 0), Vector2(0.03, 0.09), Vector2(0, 0.17 + 0.12 * (i % 3))], 5).pop()
			f.c("#a9dcf4", 0.35).crystal(Vector3(0, 1.1, 0), 1.45 + 0.12 * t, 0.29, Vector3(0, 12, 0), 6).c("#dff4fd", 0.6).crystal(Vector3(0, 1.2, 0.06), 1.15, 0.13, Vector3(3, 0, 0), 5)
			for i in 7: f.c(["#a9dcf4", "#c6e9f8", "#8ccbea"][i % 3], 0.3).crystal(M.ringp(i, 7, 0.3, 1.08), 0.55 + 0.17 * (i % 3), 0.12, Vector3(cos(TAU * i / 7.0) * 27, 0, -sin(TAU * i / 7.0) * 27), 5)
			for i in 5: f.c("#c6e9f8", 0.25).crystal(M.ringp(i, 5, 0.72, 0.18, 0.2), 0.3 + 0.1 * (i % 2), 0.075, Vector3(cos(TAU * (i + 0.2) / 5.0) * 24, 0, -sin(TAU * (i + 0.2) / 5.0) * 24))
			for i in 6: f.c("#ffffff").ball(M.ringp(i, 6, 0.86, 0.02, 0.5), Vector3(0.2, 0.1, 0.18), 8, 4, 0.0)
			f.on(P.SPIN_Y, Vector3(0, 1.9, 0))
			for i in 3 + t: f.c("#e4f6ff", 0.6).at(M.ringp(i, 3 + t, 0.62, 1.75 + 0.12 * (i % 2))).lathe([Vector2(0, -0.12), Vector2(0.055, 0), Vector2(0, 0.14)], 5, false).pop()
			M.growth(f, t, 0.85, "#6fa8cf", 1.4)
		"ballista":
			M.plinth(f, 0.9)
			M.stones(f, 0.62, 0.52, 0.2, 0.72, 3, 10, STONE)
			f.c(WOOD).lathe([Vector2(0.62, 0.72), Vector2(0.62, 0.8), Vector2(0, 0.8)], 14, false).c(IRON).ring(Vector3(0, 0.77, 0), 0.62, 0.03, 18, 4)
			for i in 8: f.c(IRON).ball(M.ringp(i, 8, 0.54, 0.81), Vector3(0.03, 0.02, 0.03), 6, 3)
			f.c(WOOD).rod(Vector3(-0.72, 0.24, 0.5), Vector3(-0.4, 0.98, 0.32), 0.022).rod(Vector3(-0.63, 0.24, 0.58), Vector3(-0.36, 0.96, 0.38), 0.022).c(IRON)
			for q: Array in [[Vector3(-0.4, 0.98, 0.32), Vector3(17, 0, -20)], [Vector3(-0.36, 0.96, 0.38), Vector3(17, 0, -18)]]: f.at(q[0], Vector3(-14, 0, -22)).lathe([Vector2(0.045, 0), Vector2(0, 0.14)], 5, false).pop()
			M.crate(f, Vector3(0.66, 0.2, 0.52), 0.28, 20)
			f.on(P.AIM, Vector3(0, 1.05, 0)).c(WOOD_D).lathe([Vector2(0.2, 0.8), Vector2(0.14, 0.98), Vector2(0, 0.98)], 9, false)
			for s: int in [-1, 1]: f.c(WOOD).at(Vector3(0.13 * s, 0, 0)).plate([Vector2(-0.03, 0.85), Vector2(0.03, 0.85), Vector2(0.03, 1.3), Vector2(-0.03, 1.22)], 0.5).pop()
			f.c(M.vary(f, WOOD)).box(Vector3(0, 1.22, 0.1), Vector3(0.18, 0.13, 1.75)).c(WOOD_D).box(Vector3(0, 1.3, 0.1), Vector3(0.05, 0.05, 1.7))
			f.c(IRON)
			for z: float in [-0.6, -0.1, 0.45, 0.85]: f.box(Vector3(0, 1.22, z), Vector3(0.21, 0.16, 0.05))
			for s: int in [-1, 1]:
				f.c(WOOD).sweep([Vector3(0.05 * s, 1.24, 0.78), Vector3(0.42 * s, 1.24, 0.84), Vector3(0.78 * s, 1.24, 0.66), Vector3(1.0 * s, 1.24, 0.34)], [0.085, 0.08, 0.06, 0.035], 7, 0.75, 3)
				f.c("#d8c49a").ring(Vector3(0.24 * s, 1.24, 0.81), 0.07, 0.03, 8, 4).c(GOLD if t > 0 else IRON).ball(Vector3(1.0 * s, 1.24, 0.34), 0.05, 7, 5)
				f.c("#f3ead2").rod(Vector3(1.0 * s, 1.24, 0.34), Vector3(0, 1.33, -0.42), 0.013, 0.013, 4)
				M.wheel(f, Vector3(0.17 * s, 1.12, -0.62), 0.14)
			f.c("#c9c4b4").rod(Vector3(0, 1.36, -0.42), Vector3(0, 1.36, 1.08), 0.034, 0.03, 7).c([IRON, "#cfd6da", GOLD][t]).at(Vector3(0, 1.36, 1.06), Vector3(90, 0, 0)).lathe([Vector2(0, 0), Vector2(0.11, 0.02), Vector2(0.05, 0.14), Vector2(0, 0.32)], 4, false).pop()
			for q in 3: f.c("#b5533c").at(Vector3(0, 1.36, -0.32), Vector3(0, 0, 120 * q)).box(Vector3(0, 0.07, 0), Vector3(0.015, 0.12, 0.22), 0.7).pop()
			M.growth(f, t, 0.9, "#b5533c", 1.4)
		"healing_station":
			M.plinth(f, 0.92)
			M.stones(f, 0.7, 0.74, 0.2, 0.52, 2, 13, "#e2d8c0", 0.13)
			f.c("#f0e8d4").ring(Vector3(0, 0.55, 0), 0.7, 0.055, 20, 6).c("#8fdcc0", 0.45).lathe([Vector2(0.67, 0.47), Vector2(0, 0.48)], 16)
			f.c("#e2d8c0").lathe([Vector2(0.17, 0.42), Vector2(0.12, 0.6), Vector2(0.09, 0.85), Vector2(0.16, 1.0), Vector2(0.4, 1.1), Vector2(0.44, 1.17), Vector2(0.38, 1.17), Vector2(0, 1.12)], 14).c("#8fdcc0", 0.45).lathe([Vector2(0.38, 1.15), Vector2(0, 1.16)], 14)
			for i in 6: f.c("#bff2de", 0.55).sweep([M.ringp(i, 6, 0.4, 1.16), M.ringp(i, 6, 0.52, 1.1), M.ringp(i, 6, 0.58, 0.8), M.ringp(i, 6, 0.6, 0.48)], [0.012, 0.035, 0.03, 0.045], 5, 0.5, 2)
			f.c("#e2d8c0").lathe([Vector2(0.06, 1.12), Vector2(0.05, 1.3), Vector2(0.11, 1.36), Vector2(0, 1.38)], 9)
			for i in 6: f.c(M.vary(f, "#8cc070", 0.08)).at(Vector3(0, 1.36, 0), M.yaw(i, 6)).at(Vector3.ZERO, Vector3(46, 0, 0)).leaf(0.32, 0.18, 0.12, 3).pop().pop()
			f.on(P.FLOAT, Vector3(0.7, 0, 0)).c("#d2ffe0", 0.85).lathe([Vector2(0, 1.46), Vector2(0.1, 1.54), Vector2(0.115, 1.62), Vector2(0.06, 1.76), Vector2(0, 1.9)], 11)
			f.on(P.BODY)
			for i in 4: f.c("#7fb562").at(M.ringp(i, 4, 0.47, 0.49, 0.3)).lathe([Vector2(0.1, 0), Vector2(0, 0.012)], 8, false).pop().flower(M.ringp(i, 4, 0.47, 0.51, 0.3), 0.08, 5, ["#f7c3cf", "#fff8ec"][i % 2], GOLD, 45)
			for i in 7: M.blooms(f, M.ringp(i, 7, 0.88, 0.14), ["#f3b7b0", "#fff3dc", "#cfa8e0"][i % 3], 2, 0.07)
			f.c(WOOD).box(Vector3(0, 0.34, 1.02), Vector3(0.7, 0.05, 0.2)).box(Vector3(-0.27, 0.17, 1.02), Vector3(0.07, 0.32, 0.18)).box(Vector3(0.27, 0.17, 1.02), Vector3(0.07, 0.32, 0.18))
			M.growth(f, t, 0.92, "#6fb58a", 1.4)
		"banner_post":
			M.plinth(f, 0.78)
			M.stones(f, 0.5, 0.42, 0.2, 0.5, 2, 9, STONE)
			f.c(WOOD_D).rod(Vector3(0, 0.4, 0), Vector3(0, 2.85, 0), 0.075, 0.055, 8).c(WOOD).rod(Vector3(-0.56, 2.55, 0.05), Vector3(0.56, 2.55, 0.05), 0.04, 0.04, 7)
			for s: int in [-1, 1]: f.c(GOLD).ball(Vector3(0.58 * s, 2.55, 0.05), 0.06, 8, 5).c("#d8c49a").rod(Vector3(0.5 * s, 2.55, 0.03), Vector3(0, 2.8, 0), 0.012, 0.012, 4)
			f.c(GOLD).lathe([Vector2(0.07, 2.84), Vector2(0.1, 2.9), Vector2(0.03, 2.98), Vector2(0.075, 3.06), Vector2(0, 3.26)], 9)
			f.on(P.SWAY, Vector3(0, 2.52, 0)).c("#b5533c").at(Vector3(0, 0, 0.1)).plate([Vector2(-0.48, 2.52), Vector2(-0.48, 1.2), Vector2(-0.24, 1.02), Vector2(0, 1.18), Vector2(0.24, 1.02), Vector2(0.48, 1.2), Vector2(0.48, 2.52)], 0.035)
			f.c("#efd9a8").box(Vector3(0, 2.4, 0.02), Vector3(0.96, 0.05, 0.03)).box(Vector3(-0.43, 1.85, 0.02), Vector3(0.035, 1.1, 0.03)).box(Vector3(0.43, 1.85, 0.02), Vector3(0.035, 1.1, 0.03))
			f.c(GOLD, 0.12).at(Vector3(0, 1.86, 0.03)).plate(CastFighters.star(0.27, 0.115), 0.035).pop().c("#efd9a8").at(Vector3(0, 1.86, 0.02), Vector3(90, 0, 0)).ring(Vector3.ZERO, 0.33, 0.018, 20, 4).pop().pop()
			f.on(P.BODY)
			for s: int in [-1, 1]:
				f.at(Vector3(0.52 * s, 0.24, 0.34), Vector3(0, 0, 0)).c("#b5533c").lathe([Vector2(0.15, 0), Vector2(0.17, 0.12), Vector2(0.15, 0.25)], 11).c("#fff0d8").lathe([Vector2(0.15, 0.25), Vector2(0, 0.265)], 11).c(GOLD).ring(Vector3(0, 0.02, 0), 0.155, 0.02, 11, 4).ring(Vector3(0, 0.24, 0), 0.155, 0.02, 11, 4).pop()
				f.c(IRON).rod(Vector3(0.6 * s, 0.2, -0.2), Vector3(0.6 * s, 0.95, -0.2), 0.03, 0.024, 6).lathe([Vector2(0.04, 0.9), Vector2(0.11, 1.0), Vector2(0, 1.0)], 7, false, Vector3(0.6 * s, 0, -0.2)).c("#ffb04a", 0.95).lathe([Vector2(0.085, 1.0), Vector2(0.075, 1.08), Vector2(0, 1.26)], 7, true, Vector3(0.6 * s, 0, -0.2))
			M.growth(f, t, 0.78, "#b5533c", 1.7)
		"trap_workshop":
			M.plinth(f, 0.95, STONE_D)
			f.at(Vector3(-0.1, 0.2, -0.14))
			M.cottage(f, 0.92, 0.55, 0.78, "#d9bf94", "#8a5d44", 0.55, null, 0.12)
			M.door(f, Vector3(0, 0.1, 0.42), 0, 0.26, 0.42)
			M.chimney(f, Vector3(-0.3, 0.75, -0.2), 0.56, "#ff9b45")
			f.pop()
			f.c(WOOD_D).box(Vector3(0.62, 0.5, 0.42), Vector3(0.46, 0.06, 0.4))
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]: f.rod(Vector3(0.62 + q.x * 0.19, 0.2, 0.42 + q.y * 0.16), Vector3(0.62 + q.x * 0.19, 0.5, 0.42 + q.y * 0.16), 0.024, 0.024, 4)
			f.on(P.SPIN_Z, Vector3(0.62, 0.62, 0.42)).c("#cdd3d6").at(Vector3(0.62, 0.62, 0.42)).plate(Figure.gear(0.26, 14), 0.025).c(GOLD).ball(Vector3.ZERO, Vector3(0.05, 0.05, 0.04), 7, 4).pop()
			f.on(P.SPIN_Z, Vector3(-0.42, 0.98, 0.42)).at(Vector3(-0.42, 0.98, 0.42))
			M.gear(f, 0.2, 8, 0.06)
			f.pop().on(P.SPIN_Z, Vector3(-0.12, 0.8, 0.43)).at(Vector3(-0.12, 0.8, 0.43), Vector3(0, 0, 18))
			M.gear(f, 0.13, 6, 0.05, IRON)
			f.pop().on(P.BODY)
			for i in 6: f.c([IRON, "#cfd6da"][i % 2]).at(Vector3(-0.62 + 0.13 * i, 0.22, 0.72 - 0.03 * absf(i - 2.5)), Vector3(12, 0, 8 * (i - 2.5))).lathe([Vector2(0.055, 0), Vector2(0.035, 0.16), Vector2(0, 0.42)], 5, false).pop()
			f.c(WOOD).box(Vector3(-0.3, 0.24, 0.72), Vector3(0.9, 0.08, 0.16))
			M.crate(f, Vector3(-0.74, 0.2, 0.1), 0.26, 12)
			M.growth(f, t, 0.95, "#c9824f", 1.4)
		"resource_outpost":
			M.plinth(f, 0.98, WOOD_D)
			f.at(Vector3(-0.16, 0.2, -0.2), Vector3(0, 0, 0))
			M.cottage(f, 0.92, 0.6, 0.82, "#e6cb98", ROOF, 0.55, "#5c8a64", 0.12)
			for s: int in [-1, 1]: f.c(M.vary(f, WOOD)).box(Vector3(0.13 * s, 0.38, 0.43), Vector3(0.25, 0.5, 0.05)).c("#f3e6c8").rod(Vector3(0.02 * s, 0.16, 0.46), Vector3(0.24 * s, 0.6, 0.46), 0.018, 0.018, 4)
			f.pop()
			f.c(WOOD_D).rod(Vector3(-0.16, 1.32, 0.1), Vector3(-0.16, 1.32, 0.62), 0.035, 0.03, 5).c("#d8c49a").rod(Vector3(-0.16, 1.3, 0.58), Vector3(-0.16, 0.92, 0.58), 0.012, 0.012, 4)
			f.on(P.SWAY, Vector3(-0.16, 1.3, 0.58))
			M.sack(f, Vector3(-0.16, 0.66, 0.58), 0.9)
			f.on(P.BODY)
			M.logs(f, Vector3(0.66, 0.22, -0.18), 0, 3, 0.5, 0.085)
			M.crate(f, Vector3(0.62, 0.22, 0.42), 0.3, 15)
			M.crate(f, Vector3(0.58, 0.52, 0.42), 0.22, 40)
			M.barrel(f, Vector3(0.3, 0.22, 0.7), 0.8)
			for i in 4: f.c(M.vary(f, "#9b9384")).rock(Vector3(-0.72 + 0.14 * i, 0.27 + 0.05 * (i % 2), 0.6 + 0.05 * i), Vector3(0.12, 0.1, 0.11), 0.15, 6)
			M.growth(f, t, 0.98, "#c4694a", 1.5)
		"relay_structure":
			M.plinth(f, 0.8, STONE_D)
			M.stones(f, 0.48, 0.36, 0.2, 0.7, 3, 8, STONE)
			f.c("#6d6a72").lathe([Vector2(0.24, 0.7), Vector2(0.15, 1.0), Vector2(0.12, 1.75), Vector2(0.2, 1.85), Vector2(0, 1.88)], 10)
			for i in 6: f.c("#c9824f").ring(Vector3(0, 0.84 + 0.15 * i, 0), 0.25 - 0.018 * i, 0.04, 16, 5)
			for i in 3:
				var p := M.ringp(i, 3, 0.62, 0.2, 0.5)
				f.c(WOOD_D).rod(p, p + Vector3(0, 0.62, 0), 0.04, 0.032, 6).c("#e8f0f0").lathe([Vector2(0.05, 0.6), Vector2(0.075, 0.66), Vector2(0.04, 0.7), Vector2(0.065, 0.76), Vector2(0, 0.8)], 8, true, p - Vector3(0, 0.2, 0) + Vector3(0, 0.2, 0))
				f.c("#c9824f").sweep([p + Vector3(0, 0.76, 0), p.lerp(Vector3(0, 1.3, 0), 0.5) + Vector3(0, 0.02, 0), M.ringp(i, 3, 0.16, 1.62, 0.5)], [0.014, 0.014, 0.014], 5, 1.0, 3)
			f.at(Vector3(0, 0.45, 0.44)).on(P.SPIN_Z, Vector3.ZERO)
			M.gear(f, 0.18, 8, 0.06)
			f.pop()
			for q in 2 + (1 if t > 1 else 0): f.on(P.SPIN_Z if q < 2 else P.SPIN_Y, Vector3(0, 2.3, 0)).c("#d99a5a" if q != 1 else GOLD).at(Vector3(0, 2.3, 0), Vector3(90, 62 * q, 0)).ring(Vector3.ZERO, 0.46 - 0.1 * q, 0.034, 24, 5).pop()
			f.on(P.FLOAT, Vector3(0.6, 0, 0)).c("#fff2b0", 0.95).ball(Vector3(0, 2.3, 0), 0.15, 11, 7)
			for i in 6: f.c("#fff8d8", 0.95).at(Vector3(0, 2.3, 0), Vector3(60 * i, 47 * i, 0)).lathe([Vector2(0.035, 0.12), Vector2(0, 0.28)], 4, false).pop()
			M.growth(f, t, 0.8, "#d0a040", 1.5)
		"observatory":
			M.plinth(f, 0.95)
			M.stones(f, 0.74, 0.68, 0.2, 1.1, 4, 12, "#dcd2ba", 0.15)
			M.door(f, Vector3(0, 0.24, 0.72), 0, 0.32, 0.52, "#4f6f88")
			for i in 3: f.c(M.vary(f, STONE)).box(Vector3(0, 0.05 + 0.06 * i, 1.08 - 0.09 * i), Vector3(0.52 - 0.04 * i, 0.09, 0.16))
			for i in 4: M.window(f, M.ringp([1.2, 2.7, 5.3, 6.8][i], 8, 0.68, 0.78), 45.0 * [1.2, 2.7, 5.3, 6.8][i], 0.17, 0.26)
			f.c(GOLD).ring(Vector3(0, 1.14, 0), 0.73, 0.05, 22, 5)
			var dome: Color = [Color("#4f7f94"), Color("#4a6fa0"), Color("#5a5aa8")][t]
			f.c(dome.darkened(0.3)).ball(Vector3(0, 1.14, 0), Vector3(0.68, 0.62, 0.68), 14, 6, 0.0)
			for i in 12:
				if i == 0: continue
				f.c(M.vary(f, dome, 0.07)).sweep(range(5).map(func(q: int) -> Vector3: return M.ringp(i, 12, 0.7 * cos(q * 0.36), 1.14 + 0.65 * sin(q * 0.36))), [0.165, 0.16, 0.13, 0.085, 0.03], 5, 0.22, 1, Vector3.UP)
			for i in 7: f.c(GOLD, 0.35).ball(M.ringp(1.5 + 1.6 * i, 12, 0.72 * cos(0.35 + 0.16 * (i % 3)), 1.16 + 0.67 * sin(0.35 + 0.16 * (i % 3))), 0.028, 6, 4)
			f.on(P.AIM, Vector3(0, 1.5, 0)).c(GOLD).at(Vector3(0, 1.52, 0.18), Vector3(50, 0, 0)).lathe([Vector2(0, -0.1), Vector2(0.09, -0.1), Vector2(0.09, 0.2), Vector2(0.115, 0.22), Vector2(0.115, 0.55), Vector2(0.15, 0.58), Vector2(0.16, 0.92), Vector2(0.185, 0.95), Vector2(0.185, 1.02), Vector2(0.15, 1.02)], 14).c("#c6ecf6", 0.55).lathe([Vector2(0.15, 1.0), Vector2(0, 1.03)], 12).c(WOOD_D).ring(Vector3(0, 0.4, 0), 0.118, 0.02, 12, 4).pop()
			f.on(P.SPIN_Y, Vector3(0, 1.8, 0)).c(GOLD).rod(Vector3(0, 1.74, -0.12), Vector3(0, 2.2, -0.12), 0.018, 0.014, 5).at(Vector3(0, 2.24, -0.12)).plate(CastFighters.star(0.12, 0.05), 0.03).pop()
			M.growth(f, t, 0.95, "#4f6fa0", 1.6)
		"watchtower":
			M.plinth(f, 0.8)
			M.stones(f, 0.56, 0.46, 0.2, 1.75, 7, 9, STONE)
			M.door(f, Vector3(0, 0.24, 0.55), 0, 0.28, 0.46)
			for q: Array in [[0.0, 1.25], [2.6, 0.95], [5.4, 1.35]]: M.window(f, M.ringp(q[0], 8, 0.475, q[1]), 45.0 * q[0], 0.13, 0.24)
			M.ivy(f, Vector3(-0.42, 0.3, 0.34), Vector3(-0.3, 1.5, 0.38), 10)
			for i in 8: f.c(WOOD_D).rod(M.ringp(i, 8, 0.45, 1.5), M.ringp(i, 8, 0.68, 1.78), 0.032, 0.032, 5)
			M.deck(f, 1.8, 0.7)
			M.rail(f, 1.83, 0.66, 8, 0.28, 0.74)
			M.cone(f, 2.54, 0.88, 0.66, "#6d8fa8", 4, 12)
			f.c(GOLD).at(Vector3(0.42, 1.98, 0.42), Vector3(0, 45, 0)).lathe([Vector2(0.11, 0), Vector2(0.1, 0.04), Vector2(0.06, 0.12), Vector2(0, 0.15)], 9).pop()
			f.on(P.AIM, Vector3(0, 2.1, 0)).c("#8a5d3b").rod(Vector3(0, 1.82, 0), Vector3(0, 2.08, 0), 0.03, 0.03, 6).c(GOLD).rod(Vector3(0, 2.12, -0.16), Vector3(0, 2.18, 0.3), 0.045, 0.06, 9).rod(Vector3(0, 2.175, 0.28), Vector3(0, 2.21, 0.58), 0.065, 0.085, 9).c("#c6ecf6", 0.6).ball(Vector3(0, 2.212, 0.58), Vector3(0.075, 0.075, 0.02), 9, 5)
			M.growth(f, t, 0.8, "#4f7f9a", 1.4)
		"scout_post":
			M.plinth(f, 0.88, "#b5a582")
			for i in 7: f.c(M.vary(f, ["#cf9a58", "#e6cb98"][i % 2], 0.04)).surface([[M.ringp(i, 7, 0.72, 0.22, -0.5), M.ringp(i, 7, 0.76, 0.22, 0.0), M.ringp(i, 7, 0.72, 0.22, 0.5)], [M.ringp(i, 7, 0.44, 0.8, -0.5), M.ringp(i, 7, 0.43, 0.78, 0.0), M.ringp(i, 7, 0.44, 0.8, 0.5)], [M.ringp(i, 7, 0.05, 1.5, -0.5), M.ringp(i, 7, 0.05, 1.5, 0.0), M.ringp(i, 7, 0.05, 1.5, 0.5)]], false, true)
			f.c("#4a3a30").at(Vector3(0, 0.23, 0.66), Vector3(-27, 0, 0)).plate([Vector2(-0.2, 0), Vector2(0.2, 0), Vector2(0, 0.66)], 0.03).pop().c(WOOD_D).rod(Vector3(0, 1.42, 0), Vector3(0.05, 1.76, 0.03), 0.028, 0.02, 5).rod(Vector3(0, 1.42, 0), Vector3(-0.09, 1.72, -0.05), 0.026, 0.02, 5)
			f.c(WOOD).rod(Vector3(0.62, 0.2, 0.36), Vector3(0.62, 1.25, 0.36), 0.045, 0.036, 6)
			for q: Array in [[1.12, 20, "#e6cb98"], [0.93, -28, "#d9b47c"], [0.75, 8, "#e6cb98"]]: f.c(q[2]).at(Vector3(0.62, q[0], 0.38), Vector3(0, q[1], 0)).plate([Vector2(-0.22, -0.065), Vector2(0.2, -0.065), Vector2(0.31, 0), Vector2(0.2, 0.065), Vector2(-0.22, 0.065)], 0.035).pop()
			f.c("#efe0b8").at(Vector3(-0.56, 0.47, 0.5), Vector3(-72, 14, 0)).box(Vector3.ZERO, Vector3(0.44, 0.34, 0.015)).c("#b5533c").box(Vector3(0.05, 0.03, 0.01), Vector3(0.16, 0.014, 0.01)).box(Vector3(-0.08, -0.05, 0.01), Vector3(0.014, 0.14, 0.01)).pop()
			M.crate(f, Vector3(-0.56, 0.2, 0.46), 0.25, 14)
			for i in 6: f.c(M.vary(f, STONE_D)).rock(M.ringp(i, 6, 0.15, 0.26) + Vector3(0.12, 0, 0.78), Vector3(0.06, 0.05, 0.06), 0.15, 5)
			f.c("#ff9b45", 0.95).lathe([Vector2(0.075, 0.26), Vector2(0.09, 0.32), Vector2(0, 0.54)], 7, true, Vector3(0.12, 0, 0.78))
			f.on(P.FLOAT, Vector3(0.9, 0, 0)).at(Vector3(0.0, 1.95, 0.02), Vector3(0, 30, 0), 1.0).c("#8a5d3b").sweep([Vector3(0, 0, -0.14), Vector3(0, 0.0, 0.02), Vector3(0, 0.05, 0.12)], [0.02, 0.07, 0.05], 8, 1.0, 2).c("#f0e2c8").ball(Vector3(0, 0.08, 0.14), 0.05, 8, 5).c(GOLD).at(Vector3(0, 0.07, 0.18), Vector3(95, 0, 0)).lathe([Vector2(0.02, 0), Vector2(0, 0.05)], 5).pop()
			for s: int in [-1, 1]:
				f.on(P.WING_L if s < 0 else P.WING_R, Vector3(0.04 * s, 0.03, 0))
				for i in 4: f.c(Color("#8a5d3b").lightened(0.08 * i)).at(Vector3(0.04 * s, 0.03, 0.04 - 0.03 * i), Vector3(-84, 0, 0)).at(Vector3.ZERO, Vector3(0, 0, (-80 - 9 * i) * s)).leaf(0.28 - 0.03 * i, 0.08, 0.08, 3).pop().pop()
			f.pop()
			M.growth(f, t, 0.88, "#cf9a58", 1.5)
		"barricade_gate":
			M.plinth(f, 0.95, STONE_D)
			for s: int in [-1, 1]:
				f.at(Vector3(0.62 * s, 0, 0))
				M.stones(f, 0.27, 0.23, 0.2, 1.3, 5, 6, STONE, 0.12)
				M.merlons(f, 1.3, 0.2, 4, STONE_D, 0.16)
				f.pop()
				M.lamp(f, Vector3(0.62 * s, 1.0, 0.3))
			f.c(WOOD).box(Vector3(0, 1.3, 0), Vector3(1.0, 0.13, 0.22)).c(IRON).box(Vector3(0, 1.3, 0), Vector3(0.12, 0.17, 0.26))
			f.on(P.FLOAT, Vector3(0.25, 0, 0))
			for i in 5: f.c(M.vary(f, WOOD_D)).box(Vector3((i - 2) * 0.17, 0.78, 0), Vector3(0.09, 0.9, 0.09)).c([IRON, "#cfd6da", GOLD][t]).at(Vector3((i - 2) * 0.17, 0.33, 0), Vector3(180, 0, 0)).lathe([Vector2(0.06, 0), Vector2(0, 0.17)], 4, false).pop()
			f.c(IRON)
			for y: float in [0.55, 0.95]: f.box(Vector3(0, y, 0.01), Vector3(0.86, 0.07, 0.12))
			f.on(P.BODY)
			for s: int in [-1, 1]:
				for i in 2: f.c(M.vary(f, WOOD)).at(Vector3(s * (0.95 + 0.12 * i), 0.1, 0.25 - 0.35 * i), Vector3(28, 0, s * -24)).rod(Vector3.ZERO, Vector3(0, 0.78, 0), 0.06, 0.05, 6).lathe([Vector2(0.055, 0.76), Vector2(0, 0.98)], 6, false).pop()
			M.growth(f, t, 0.95, "#8a6a4a", 1.8)
		"resource_silo":
			M.plinth(f, 0.88)
			for i in 14: f.c(M.vary(f, "#c99a62")).at(M.ringp(i, 14, 0.52, 0.95), M.yaw(i, 14)).box(Vector3.ZERO, Vector3(0.225, 1.45, 0.07)).pop()
			f.c("#6b4c35").lathe([Vector2(0.5, 0.22), Vector2(0.5, 1.66), Vector2(0, 1.66)], 14, false)
			for y: float in [0.4, 0.85, 1.3]: f.c([IRON, IRON, GOLD][t]).ring(Vector3(0, y, 0), 0.555, 0.03, 20, 5)
			M.cone(f, 1.64, 0.72, 0.62, ROOF, 4, 12)
			M.ladder(f, Vector3(0.24, 0.22, 0.66), Vector3(0.2, 1.62, 0.56), 0.22)
			f.c(WOOD_D).at(Vector3(-0.22, 0.52, 0.55), Vector3(38, -14, 0)).box(Vector3.ZERO, Vector3(0.24, 0.05, 0.4)).box(Vector3(-0.11, 0.05, 0), Vector3(0.03, 0.1, 0.4)).box(Vector3(0.11, 0.05, 0), Vector3(0.03, 0.1, 0.4)).c("#f0cc6a").ball(Vector3(0, 0.04, 0), Vector3(0.09, 0.05, 0.19), 8, 5).pop()
			f.c("#f0cc6a").ball(Vector3(-0.27, 0.24, 0.84), Vector3(0.2, 0.16, 0.18), 10, 5, 0.0)
			M.sack(f, Vector3(-0.66, 0.2, 0.36), 1.0)
			M.sack(f, Vector3(-0.72, 0.2, 0.08), 0.85)
			M.wheel(f, Vector3(0.62, 0.42, -0.1), 0.24, 78)
			M.barrel(f, Vector3(0.66, 0.2, 0.34), 0.8)
			M.growth(f, t, 0.88, "#d9a040", 1.6)
		"summoning_circle":
			M.plinth(f, 0.95, "#8f8aa2")
			f.c("#5f5878").lathe([Vector2(0.78, 0.235), Vector2(0.76, 0.27), Vector2(0, 0.275)], 20, false).c("#c8a8ff", 0.85)
			f.ring(Vector3(0, 0.285, 0), 0.66, 0.016, 28, 4).ring(Vector3(0, 0.285, 0), 0.4, 0.014, 22, 4)
			for i in 5: f.rod(M.ringp(i, 5, 0.66, 0.285), M.ringp(i + 2, 5, 0.66, 0.285), 0.012, 0.012, 4)
			for i in 5:
				f.c(M.vary(f, "#8f8aa2")).at(M.ringp(i, 5, 0.86, 0.12, 0.5), M.yaw(i, 5, 0.5) + Vector3(-6, 0, 0)).box(Vector3(0, 0.42, 0), Vector3(0.24, 0.86 + 0.14 * (i % 2), 0.15), 0.72)
				f.c("#d8c0ff", 0.9).plate(range(4).map(func(q: int) -> Vector2: return Vector2(sin(q * PI * 0.5) * 0.045, 0.5 + cos(q * PI * 0.5) * 0.085)), 0.17).pop()
			f.on(P.SPIN_Y, Vector3(0, 0.9, 0))
			for i in 3 + t: f.c("#b48af0", 0.7).at(M.ringp(i, 3 + t, 0.4, 0.75 + 0.14 * (i % 2))).lathe([Vector2(0, -0.13), Vector2(0.06, 0), Vector2(0, 0.17)], 5, false).pop()
			f.on(P.FLOAT, Vector3(0.7, 0, 0)).at(Vector3(0, 0.75, 0), Vector3.ZERO, 0.95).c("#e8dcff", 0.75).lathe([Vector2(0, -0.32), Vector2(0.09, -0.2), Vector2(0.17, 0.02), Vector2(0.21, 0.24), Vector2(0.17, 0.42), Vector2(0, 0.5)], 12).c("#4a3a68").ball(Vector3(-0.065, 0.28, 0.185), Vector3(0.026, 0.042, 0.015), 7, 5).ball(Vector3(0.065, 0.28, 0.185), Vector3(0.026, 0.042, 0.015), 7, 5)
			for s: int in [-1, 1]: f.c("#d4c0fa", 0.7).at(Vector3(0.1 * s, 0.42, 0), Vector3(0, 0, -20 * s)).leaf(0.26, 0.12, 0.05, 3).pop()
			f.pop().on(P.BODY)
			for i in 6: f.c("#fff3dc").rod(M.ringp(i, 6, 0.56, 0.27, 0.2), M.ringp(i, 6, 0.56, 0.38 + 0.05 * (i % 2), 0.2), 0.028, 0.026, 6).c("#ffc860", 0.95).ball(M.ringp(i, 6, 0.56, 0.44 + 0.05 * (i % 2), 0.2), Vector3(0.018, 0.036, 0.018), 6, 4)
			M.growth(f, t, 0.95, "#8a68c8", 1.5)
		"relic_beacon":
			M.plinth(f, 0.85, "#c9bfa6")
			for i in 3: f.c(M.vary(f, "#e2d8c0", 0.04)).lathe([Vector2(0.66 - 0.12 * i, 0.22 + 0.12 * i), Vector2(0.64 - 0.12 * i, 0.34 + 0.12 * i), Vector2(0, 0.34 + 0.12 * i)], 8, false)
			f.c("#ede4ce").lathe([Vector2(0.3, 0.58), Vector2(0.2, 0.7), Vector2(0.17, 1.45), Vector2(0.27, 1.56), Vector2(0.3, 1.64), Vector2(0, 1.64)], 12)
			for i in 8: f.c("#d8cdb2").rod(M.ringp(i, 8, 0.2, 0.72), M.ringp(i, 8, 0.172, 1.44), 0.022, 0.02, 4)
			f.c(GOLD).ring(Vector3(0, 0.66, 0), 0.24, 0.03, 16, 5).ring(Vector3(0, 1.5, 0), 0.22, 0.026, 16, 5).lathe([Vector2(0.1, 1.64), Vector2(0.32, 1.8), Vector2(0.36, 1.92), Vector2(0.3, 1.9), Vector2(0, 1.76)], 12)
			for i in 4: f.sweep([M.ringp(i, 4, 0.34, 1.9), M.ringp(i, 4, 0.44, 2.12), M.ringp(i, 4, 0.3, 2.42)], [0.035, 0.03, 0.008], 6, 0.7, 3)
			f.on(P.FLOAT, Vector3(0.6, 0, 0)).c("#8fe0e8", 0.8).lathe([Vector2(0, 1.9), Vector2(0.18, 2.12), Vector2(0.13, 2.36), Vector2(0, 2.5)], 6, false).c("#e8ffff", 0.95).ball(Vector3(0, 2.18, 0), 0.075, 8, 5)
			CastFighters.orbit_runes(f, 3 + t, 0.6, 2.0, "#c8f6f8")
			f.on(P.BODY)
			for i in 8: f.c(GOLD if i % 2 == 0 else "#3f9aa8").at(M.ringp(i, 8, 0.635, 0.28), Vector3(0, 45.0 * i, 45)).box(Vector3.ZERO, Vector3(0.07, 0.07, 0.04)).pop()
			M.growth(f, t, 0.85, "#3f9aa8", 1.5)
		"rift_anchor":
			M.plinth(f, 0.95, "#7d7896")
			for s: int in [-1, 1]:
				for i in 6:
					var a := deg_to_rad(200.0 - 34.0 * i) if s < 0 else deg_to_rad(-20.0 + 34.0 * i)
					if i > 3 and s > 0: continue
					f.c(M.vary(f, "#8f89ac")).at(Vector3(cos(a) * 0.74, 1.2 + sin(a) * 0.86, 0), Vector3(0, 0, rad_to_deg(a))).box(Vector3.ZERO, Vector3(0.27, 0.42, 0.34), 0.9).c("#e0b8ff", 0.8).box(Vector3(0, 0, 0.17), Vector3(0.05, 0.2, 0.02)).pop()
			f.on(P.SPIN_Z, Vector3(0, 1.2, 0)).at(Vector3(0, 1.2, 0))
			for i in 6: f.c(["#7a48c8", "#b084f0", "#5a2f9a"][i % 3], 0.6).at(Vector3.ZERO, Vector3(0, 0, 60 * i)).sweep([Vector3(0.05, 0.04, 0), Vector3(0.22, 0.16, 0.02), Vector3(0.28, 0.4, 0), Vector3(0.12, 0.56, -0.02)], [0.03, 0.09, 0.07, 0.008], 6, 0.45, 3).pop()
			f.c("#fff0ff", 0.95).ball(Vector3.ZERO, Vector3(0.11, 0.11, 0.07), 10, 6).pop().on(P.BODY)
			for s: int in [-1, 1]:
				f.c(IRON).sweep([Vector3(0.8 * s, 0.8, 0.12), Vector3(0.95 * s, 0.45, 0.3), Vector3(0.82 * s, 0.24, 0.55)], [0.03, 0.03, 0.03], 6, 1.0, 3)
				f.c(IRON).sweep([Vector3(0.62 * s, 0.24, 0.62), Vector3(0.82 * s, 0.2, 0.74), Vector3(1.0 * s, 0.28, 0.6)], [0.015, 0.055, 0.015], 6, 1.0, 3)
			f.on(P.FLOAT, Vector3(0.8, 0, 0))
			for i in 4 + t: f.c("#9a94b8").rock(Vector3(cos(i * 1.7) * 0.95, 1.5 + 0.28 * sin(i * 2.6), sin(i * 1.7) * 0.4), Vector3(0.09, 0.08, 0.09), 0.2, 5)
			M.growth(f, t, 0.95, "#7a48c8", 1.4)
		"star_spire":
			M.plinth(f, 0.95, "#6f7a9c")
			M.stones(f, 0.62, 0.44, 0.2, 0.95, 4, 10, "#8a96bc", 0.16)
			M.stones(f, 0.4, 0.27, 0.95, 2.0, 5, 8, "#a4b0d4", 0.13)
			for i in 4:
				f.c("#8a96bc").sweep([M.ringp(i, 4, 0.76, 0.2, 0.5), M.ringp(i, 4, 0.66, 0.75, 0.5), M.ringp(i, 4, 0.4, 1.15, 0.5)], [0.1, 0.085, 0.04], 6, 0.7, 3)
				f.c(GOLD).lathe([Vector2(0.07, 0), Vector2(0.03, 0.12), Vector2(0, 0.34)], 6, false, M.ringp(i, 4, 0.7, 0.62, 0.5))
				M.window(f, M.ringp(i, 4, 0.315, 1.42), 90.0 * i, 0.11, 0.3)
			f.c(GOLD).ring(Vector3(0, 0.97, 0), 0.45, 0.04, 18, 5).ring(Vector3(0, 2.02, 0), 0.3, 0.035, 16, 5)
			for i in 6: f.c(["#5a68b0", "#7482cc"][i % 2]).at(M.ringp(i, 6, 0.2, 2.0), M.yaw(i, 6)).at(Vector3.ZERO, Vector3(20, 0, 0)).leaf(0.62, 0.3, -0.16, 4).pop().pop()
			f.on(P.FLOAT, Vector3(0.5, 0, 0)).c("#fff0a8", 0.9).at(Vector3(0, 2.62, 0)).plate(CastFighters.star(0.34 + 0.05 * t, 0.15), 0.1).at(Vector3.ZERO, Vector3(0, 90, 0)).plate(CastFighters.star(0.34 + 0.05 * t, 0.15), 0.1).pop().c("#ffffff", 1.0).ball(Vector3.ZERO, 0.11, 9, 6).pop()
			f.on(P.SPIN_Y, Vector3(0, 2.62, 0)).c(GOLD).at(Vector3(0, 2.62, 0), Vector3(18, 0, 10)).ring(Vector3.ZERO, 0.56, 0.02, 26, 4)
			for i in 4: f.c("#fff8d8", 0.9).ball(M.ringp(i, 4, 0.56), 0.05, 7, 5)
			f.pop()
			M.growth(f, t, 0.95, "#5a68b0", 1.7)
		_:
			M.plinth(f, 0.8)


static func _small(f: Forge, id: String) -> void:
	match id:
		"sprout":
			CastEnemies.legs(f, 0.1, 0.16, 0.06, WOOD_D)
			f.c("#9cc66a").lathe([Vector2(0, 0.12), Vector2(0.17, 0.16), Vector2(0.245, 0.3), Vector2(0.22, 0.46), Vector2(0.12, 0.57), Vector2(0, 0.6)], 14).c("#c8e29a").ball(Vector3(0, 0.3, 0.13), Vector3(0.14, 0.14, 0.12), 10, 6)
			CastEnemies.eyes(f, Vector3(0, 0.38, 0.215), 0.08, 0.035)
			f.c("#5a3a30").sweep([Vector3(-0.04, 0.3, 0.25), Vector3(0, 0.28, 0.258), Vector3(0.04, 0.3, 0.25)], [0.008, 0.012, 0.008], 5, 1.0, 2)
			for s: int in [-1, 1]:
				f.c("#e8a8a0").ball(Vector3(0.13 * s, 0.32, 0.2), Vector3(0.03, 0.02, 0.012), 7, 4)
				f.on(P.ARM_L if s < 0 else P.SWING, Vector3(0.2 * s, 0.36, 0)).c("#86b45a").at(Vector3(0.2 * s, 0.36, 0.02), Vector3(20, 0, -110 * s)).leaf(0.2, 0.11, 0.1, 3).pop()
			f.on(P.SWAY, Vector3(0, 0.58, 0)).c(GREEN).rod(Vector3(0, 0.56, 0), Vector3(0, 0.68, 0), 0.02, 0.016, 5)
			for i in 6: f.c(["#b48ac0", "#c8a0d2"][i % 2]).at(Vector3(0, 0.67, 0), Vector3(0, 60 * i, 0)).at(Vector3.ZERO, Vector3(48, 0, 0)).leaf(0.26, 0.16, 0.12, 3).pop().pop()
			f.c(GOLD).ball(Vector3(0, 0.7, 0), Vector3(0.07, 0.045, 0.07), 9, 5)
		"turret":
			for i in 3:
				var p := M.ringp(i, 3, 0.34)
				f.c(WOOD_D).rod(Vector3(0, 0.42, 0), p, 0.04, 0.028, 6).c(IRON).ball(p + Vector3(0, 0.02, 0), Vector3(0.05, 0.03, 0.05), 7, 4)
			f.on(P.AIM, Vector3(0, 0.55, 0)).c("#c9824f").lathe([Vector2(0, 0.36), Vector2(0.14, 0.4), Vector2(0.2, 0.52), Vector2(0.18, 0.66), Vector2(0.09, 0.74), Vector2(0, 0.76)], 13).c(GOLD).ring(Vector3(0, 0.53, 0), 0.198, 0.02, 14, 4)
			f.c(IRON).at(Vector3(0, 0.57, 0.12), Vector3(86, 0, 0)).lathe([Vector2(0.075, 0), Vector2(0.06, 0.05), Vector2(0.055, 0.4), Vector2(0.075, 0.42), Vector2(0.075, 0.48), Vector2(0.04, 0.48), Vector2(0.035, 0.3), Vector2(0, 0.3)], 11).pop()
			f.c("#bff0ff", 0.9).ball(Vector3(0, 0.7, 0.12), Vector3(0.05, 0.05, 0.03), 8, 5).c(WOOD_D).box(Vector3(0, 0.55, -0.22), Vector3(0.2, 0.16, 0.12))
			f.on(P.SPIN_Y, Vector3(0, 0.8, 0)).c(GOLD).rod(Vector3(-0.09, 0.84, 0), Vector3(0.09, 0.84, 0), 0.012, 0.012, 4).ball(Vector3(-0.09, 0.84, 0), 0.02, 6, 4).ball(Vector3(0.09, 0.84, 0), 0.02, 6, 4)
		"plot":
			for i in 10: f.c(M.vary(f, "#c9b48a")).at(M.ringp(i, 10, 0.76, 0.03), M.yaw(i, 10)).box(Vector3.ZERO, Vector3(0.44, 0.09, 0.2), 0.9).pop()
			f.c("#b59c6e").lathe([Vector2(0.72, 0.03), Vector2(0, 0.045)], 10, false)
			for i in 4:
				var p := M.ringp(i, 4, 0.84, 0, 0.5)
				f.c(WOOD).rod(p, p + Vector3(0, 0.36, 0), 0.045, 0.035, 6).c("#d8c49a").sweep([p + Vector3(0, 0.28, 0), p.lerp(M.ringp(i + 1, 4, 0.84, 0, 0.5), 0.5) + Vector3(0, 0.17, 0), M.ringp(i + 1, 4, 0.84, 0.28, 0.5)], [0.014, 0.014, 0.014], 4, 1.0, 3)
			f.c(WOOD_D).rod(Vector3(0.1, 0.03, -0.1), Vector3(0.1, 0.62, -0.1), 0.03, 0.025, 5).c("#e6cb98").at(Vector3(0.1, 0.56, -0.07)).box(Vector3.ZERO, Vector3(0.4, 0.26, 0.035)).c(GREEN).box(Vector3(0, 0, 0.02), Vector3(0.16, 0.045, 0.01)).box(Vector3(0, 0, 0.02), Vector3(0.045, 0.16, 0.01)).pop()
			f.c(WOOD).at(Vector3(-0.3, 0.05, 0.2), Vector3(0, 30, 68)).rod(Vector3.ZERO, Vector3(0, 0.55, 0), 0.018, 0.018, 5).c(IRON).box(Vector3(0, 0.6, 0), Vector3(0.14, 0.17, 0.02), 0.8).pop()
		"barricade":
			for i in 5: f.at(Vector3(-1.0 + 0.5 * i, 0, 0)).c(M.vary(f, WOOD)).rod(Vector3(-0.24, 0, -0.22), Vector3(0.24, 0.98, 0.2), 0.07, 0.055, 7).lathe([Vector2(0, 0), Vector2(0, 0)], 4).c(M.vary(f, WOOD)).rod(Vector3(0.24, 0, -0.22), Vector3(-0.24, 0.98, 0.2), 0.07, 0.055, 7).c("#d8c49a").ring(Vector3(0, 0.5, 0), 0.1, 0.03, 8, 4).c("#e2cfa0").ball(Vector3(0.24, 0.99, 0.2), 0.058, 6, 4).ball(Vector3(-0.24, 0.99, 0.2), 0.058, 6, 4).pop()
			f.c(WOOD_D).rod(Vector3(-1.35, 0.5, 0), Vector3(1.35, 0.5, 0), 0.075, 0.075, 7)
			M.ivy(f, Vector3(-1.1, 0.5, 0.08), Vector3(1.2, 0.52, 0.08), 12, 0.22)
			for i in 4: f.flower(Vector3(-0.9 + 0.6 * i, 0.6, 0.12), 0.08, 5, ["#f3b7b0", "#fff3dc"][i % 2], GOLD, 40)
		"gate": _gate(f)


## The outpost gate: faces +Z, 7 units wide with towers, walls beyond.
## `hurt` 1 and 2 show what the enemies have done to it.
static func _gate(f: Forge, hurt: int = 0) -> void:
	for s: int in [-1, 1]:
		var cut := hurt >= 2 and s == 1		# this tower has lost its top
		f.on(P.BODY).at(Vector3(2.5 * s, 0, 0))
		M.stones(f, 1.02, 0.95, 0.0, 0.45, 2, 13, STONE_D, 0.24)
		M.stones(f, 0.88, 0.78 if not cut else 0.82, 0.45, 2.55 if not cut else 1.65, 7 if not cut else 4, 12, STONE, 0.18)
		if cut:
			for i in 9:		# a jagged edge where the top broke off
				f.c(M.vary(f, STONE, 0.12)).at(M.ringp(i, 9, 0.78, 1.72 + 0.34 * absf(sin(i * 1.7))), M.yaw(i, 9) + Vector3(f.rng.randf_range(-9, 9), 0, f.rng.randf_range(-12, 12))).box(Vector3.ZERO, Vector3(0.5, 0.34 + 0.4 * absf(sin(i * 1.7)), 0.2), 0.85).pop()
			for i in 3: f.c("#5a4030").rod(Vector3(-0.3 + 0.3 * i, 1.6, 0.1 * i), Vector3(-0.5 + 0.55 * i, 2.7 - 0.25 * i, 0.3 - 0.2 * i), 0.07, 0.04, 5)
			_rubble(f, Vector3(0.2, 0, 1.25), 12, 0.75)
			_rubble(f, Vector3(0.1, 1.75, 0.0), 5, 0.45)
			f.at(Vector3(0.55, 0.3, 1.5), Vector3(64, 20, 18), 0.6)
			M.cone(f, 0.0, 1.0, 1.1, ROOF, 4, 12)
			f.pop()
			f.pop()
			_cracks(f, Vector3(2.5 * s, 0, 0), hurt)
			_gate_wall(f, s, hurt)
			continue
		M.stones(f, 0.82, 0.98, 2.55, 2.85, 1, 13, STONE_D, 0.24)
		M.merlons(f, 2.85, 0.92, 9 if hurt == 0 else 6, STONE, 0.28)
		for i in 4: f.c(WOOD_D).rod(M.ringp(i, 4, 0.66, 2.8, 0.5), M.ringp(i, 4, 0.66, 3.6, 0.5), 0.065, 0.06, 6)
		M.cone(f, 3.52, 1.14, 1.35, ROOF, 6, 16)
		M.window(f, Vector3(0, 1.75, 0.86), 0, 0.26, 0.46, "#5f7f8a", "#f3b7b0")
		M.window(f, Vector3(0.84 * s, 1.5, 0.1), 90.0 * s, 0.2, 0.36)
		M.ivy(f, Vector3(-0.5 * s, 0.1, 0.78), Vector3(-0.35 * s, 2.2, 0.72), 16, 0.24)
		M.ivy(f, Vector3(-0.2 * s, 0.1, 0.92), Vector3(-0.42 * s, 1.3, 0.8), 9, 0.2)
		f.c("#ffce70", 0.95).ball(Vector3(0, 3.12, 0), Vector3(0.16, 0.2, 0.16), 9, 6)
		f.pop()
		if hurt > 0: _cracks(f, Vector3(2.5 * s, 0, 0), hurt)
		_gate_wall(f, s, hurt)
	_gate_door(f, hurt)


static func _gate_wall(f: Forge, s: int, hurt: int) -> void:
		if hurt > 0: _rubble(f, Vector3((3.3 + 0.9 * hurt) * s, 0, 0.75), 5 * hurt, 0.5)
		for j in 5 - (2 if hurt > 1 and s > 0 else 0):
			for i in 7: f.c(M.vary(f, STONE)).box(Vector3((3.62 + 0.53 * i + 0.26 * (j % 2)) * s, 0.17 + 0.33 * j, -0.1), Vector3(0.51, 0.315, 0.66 - 0.02 * j))
		var low := hurt > 1 and s > 0
		f.c(Color(STONE).darkened(0.35)).box(Vector3(5.2 * s, 0.82 if not low else 0.45, -0.1), Vector3(3.7, 1.6 if not low else 0.9, 0.54))
		if hurt > 1 and s > 0: return
		for i in 5:
			if hurt == 0 or i % 3 != 1: f.c(M.vary(f, STONE_D)).box(Vector3((3.75 + 0.76 * i) * s, 1.82, -0.1), Vector3(0.42, 0.32, 0.7), 0.94)
		M.lamp_post(f, Vector3(1.45 * s, 0, 0.95), 1.25, 0)
		M.barrel(f, Vector3(3.7 * s, 0, 0.62), 1.15)
		M.crate(f, Vector3(4.2 * s, 0, 0.6), 0.42, 20)
		for i in 3: M.blooms(f, Vector3((4.7 + 0.5 * i) * s, 0, 0.5), ["#f3b7b0", "#fff3dc", "#cfa8e0"][i], 4, 0.16)
		M.pennant(f, Vector3(2.5 * s, 4.85, 0), 0.75, "#b5533c", 0.75)


static func _gate_door(f: Forge, hurt: int) -> void:
	f.on(P.BODY)
	for i in 9:
		if hurt > 1 and i < 4: continue
		var a := PI * i / 8.0
		f.c(M.vary(f, STONE_D)).at(Vector3(cos(a) * 1.62, 1.72 + sin(a) * 0.72, 0), Vector3(0, 0, rad_to_deg(a) * 0.92 + 7.0)).box(Vector3.ZERO, Vector3(0.5, 0.52, 0.92), 0.94).pop()
	for i in 7:
		if hurt > 1 and i > 3: continue
		f.c(M.vary(f, STONE)).box(Vector3((i - 3) * 0.5, 2.78, 0), Vector3(0.485, 0.34, 0.84))
	for i in 4 - hurt: f.c(M.vary(f, STONE_D)).box(Vector3((i - 1.5) * 0.86, 3.06, 0.3), Vector3(0.4, 0.24, 0.2))
	# the leaves of the door: a hurt gate has boards that are split, bent or gone
	var boards: Array = [[1, 1, 1, 1, 1, 1, 1, 1], [1, 0.55, 1, 1, 0.75, 1, 0.4, 1], [0.8, 0.3, 0.55, 1, 0.35, 0.0, 0.2, 0.6]][hurt]
	for i in 8:
		var l := (2.16 + 0.16 * sin(PI * (i + 0.5) / 8.0)) * float(boards[i])
		if l < 0.1: continue
		f.c(M.vary(f, WOOD)).at(Vector3((i - 3.5) * 0.385, l * 0.5, 0), Vector3(f.rng.randf_range(-5, 5) * hurt, 0, f.rng.randf_range(-2.5, 2.5) * hurt)).box(Vector3.ZERO, Vector3(0.37, l, 0.2))
		if l < 2.0: for q in 3: f.c("#d0a673").at(Vector3((q - 1) * 0.11, l * 0.5 + 0.07, 0), Vector3(0, 0, (q - 1) * 9)).lathe([Vector2(0.07, -0.08), Vector2(0, 0.12 + 0.1 * (q % 2))], 4, false).pop()
		f.pop()
	if hurt > 0:
		_rubble(f, Vector3(0, 0, 0.8), 6 * hurt, 0.9)
		for i in 3 * hurt: f.c(M.vary(f, WOOD)).at(Vector3(f.rng.randf_range(-1.3, 1.3), 0.08, f.rng.randf_range(0.5, 1.7)), Vector3(f.rng.randf_range(-7, 7), f.rng.randf_range(0, 180), 0)).box(Vector3.ZERO, Vector3(0.2, 0.08, f.rng.randf_range(0.5, 1.1))).pop()
	f.c(IRON)
	for y: float in [0.45, 1.1, 1.75].slice(0, 3 - hurt):
		f.box(Vector3(0, y, 0.12), Vector3(3.0, 0.11, 0.05))
		for i in 8: f.ball(Vector3((i - 3.5) * 0.385, y, 0.155), Vector3(0.035, 0.035, 0.025), 6, 4)
	if hurt > 1: return		# the arch, the shield and the bell have come down
	f.c(WOOD_D).box(Vector3(0, 1.05, 0.13), Vector3(0.07, 2.2, 0.05))
	for s: int in [-1, 1]: f.c(GOLD).at(Vector3(0.24 * s, 1.1, 0.2), Vector3(90, 0, 0)).ring(Vector3.ZERO, 0.095, 0.022, 12, 5).pop()
	f.c("#b5533c").at(Vector3(0, 2.4, 0.52)).plate([Vector2(-0.34, 0.28), Vector2(-0.34, -0.12), Vector2(0, -0.4), Vector2(0.34, -0.12), Vector2(0.34, 0.28)], 0.06).c(GOLD, 0.1).at(Vector3(0, 0.0, 0.04)).plate(CastFighters.star(0.2, 0.085), 0.04).pop().pop()
	# the bell
	for s: int in [-1, 1]: f.c(WOOD_D).rod(Vector3(0.6 * s, 2.9, 0), Vector3(0.6 * s, 3.9, 0), 0.075, 0.065, 7).rod(Vector3(0.6 * s, 3.5, 0), Vector3(0.3 * s, 3.88, 0), 0.035, 0.035, 5)
	f.rod(Vector3(-0.8, 3.9, 0), Vector3(0.8, 3.9, 0), 0.075, 0.075, 7)
	f.at(Vector3(0, 3.92, 0), Vector3(0, 90, 0))
	M.gable(f, 0.8, 1.7, 0.02, 0.36, ROOF, WOOD, 3, 6)
	f.pop().on(P.TAIL, Vector3(0, 3.86, 0)).c(GOLD, 0.08).lathe([Vector2(0.33, 3.2), Vector2(0.38, 3.2), Vector2(0.35, 3.29), Vector2(0.25, 3.46), Vector2(0.2, 3.68), Vector2(0.1, 3.77), Vector2(0, 3.78)], 15).ring(Vector3(0, 3.3, 0), 0.345, 0.018, 16, 4).c(IRON).rod(Vector3(0, 3.7, 0), Vector3(0, 3.18, 0), 0.02, 0.02, 5).ball(Vector3(0, 3.16, 0), 0.065, 8, 5)


static func _yard(f: Forge, r: float, k: Variant = "#8fb860") -> void:
	f.on(P.BODY).c(k).lathe([Vector2(0, 0), Vector2(r, 0), Vector2(r * 0.96, 0.06), Vector2(r * 0.6, 0.085), Vector2(0, 0.09)], 20)
	for i in 9: M.tuft(f, M.ringp(i, 9, r * 0.92, 0.04, 0.33 * (i % 3)), 0.18)


static func _hq(f: Forge, id: String) -> void:
	_yard(f, 1.35)
	match id:
		"training_grounds":
			f.c("#dcc492").lathe([Vector2(1.08, 0.08), Vector2(1.05, 0.12), Vector2(0, 0.125)], 18, false)
			for i in 12:
				if i in [0, 1, 11]: continue
				var p := M.ringp(i, 12, 1.14, 0.05)
				f.c(M.vary(f, WOOD)).rod(p, p + Vector3(0, 0.42, 0), 0.04, 0.036, 6)
				if i < 10: f.rod(p + Vector3(0, 0.33, 0), M.ringp(i + 1, 12, 1.14, 0.38), 0.024, 0.024, 4)
			f.c(WOOD_D).rod(Vector3(-0.42, 0.1, -0.1), Vector3(-0.42, 1.2, -0.1), 0.06, 0.05, 7).rod(Vector3(-0.86, 0.96, -0.1), Vector3(0.02, 0.96, -0.1), 0.045, 0.045, 6)
			f.c("#e6cb94").lathe([Vector2(0.12, 0.52), Vector2(0.24, 0.62), Vector2(0.26, 0.85), Vector2(0.18, 1.05), Vector2(0, 1.1)], 11, true, Vector3(-0.42, 0, -0.1)).ball(Vector3(-0.42, 1.25, -0.1), Vector3(0.18, 0.2, 0.18), 11, 7)
			f.c("#b5533c").ring(Vector3(-0.42, 0.72, -0.1), 0.25, 0.028, 14, 4).c("#4a3a30").ball(Vector3(-0.48, 1.29, 0.075), 0.022, 6, 4).ball(Vector3(-0.36, 1.29, 0.075), 0.022, 6, 4).c(IRON).ball(Vector3(-0.42, 1.36, -0.1), Vector3(0.2, 0.14, 0.2), 11, 5, 0.0)
			f.at(Vector3(0.56, 0.85, -0.3), Vector3(76, -14, 0)).c("#e6cb94").lathe([Vector2(0, -0.12), Vector2(0.44, -0.12), Vector2(0.44, 0.0)], 18, false)
			for i in 5: f.c(["#fff3dc", "#b5533c"][i % 2]).lathe([Vector2(0.44 - 0.088 * i, 0.004 + 0.006 * i), Vector2(0, 0.006 + 0.006 * i)], 18, false)
			f.pop().c(WOOD_D).rod(Vector3(0.3, 0.1, -0.5), Vector3(0.52, 1.3, -0.42), 0.035).rod(Vector3(0.95, 0.1, -0.35), Vector3(0.66, 1.3, -0.4), 0.035).rod(Vector3(0.62, 0.1, -0.9), Vector3(0.6, 1.2, -0.42), 0.035)
			for q: Vector3 in [Vector3(0.48, 0.92, -0.1), Vector3(0.68, 0.78, -0.12)]: f.c("#c9b48a").rod(q, q + Vector3(0.02, 0.09, 0.4), 0.012, 0.012, 4).c("#5c8a64").ball(q + Vector3(0.02, 0.09, 0.4), Vector3(0.025, 0.025, 0.06), 6, 4)
			f.c(WOOD).box(Vector3(0.05, 0.42, -0.86), Vector3(0.7, 0.05, 0.08)).box(Vector3(-0.26, 0.26, -0.86), Vector3(0.06, 0.34, 0.08)).box(Vector3(0.36, 0.26, -0.86), Vector3(0.06, 0.34, 0.08))
			for i in 3: f.c("#d0d6d9").at(Vector3(-0.12 + 0.18 * i, 0.12, -0.76), Vector3(-10, 0, 0)).box(Vector3(0, 0.42, 0), Vector3(0.055, 0.5, 0.016), 0.6).c(GOLD).box(Vector3(0, 0.16, 0), Vector3(0.15, 0.03, 0.035)).c(WOOD_D).box(Vector3(0, 0.08, 0), Vector3(0.03, 0.14, 0.03)).pop()
			M.pennant(f, Vector3(-1.0, 0.06, 0.5), 1.25, "#b5533c")
		"recruitment_hall":
			f.at(Vector3(0, 0.05, -0.15))
			M.cottage(f, 1.5, 0.85, 1.0, "#ecd6b4", "#c98a4a", 0.8, "#b5533c")
			M.door(f, Vector3(0, 0.2, 0.53), 0, 0.42, 0.66)
			for s: int in [-1, 1]: M.window(f, Vector3(0.5 * s, 0.7, 0.53), 0, 0.24, 0.3, "#b5533c", "#f3b7b0")
			f.c(WOOD).at(Vector3(0, 1.2, 0.74)).plate([Vector2(-0.46, -0.12), Vector2(0.46, -0.12), Vector2(0.54, 0), Vector2(0.46, 0.12), Vector2(-0.46, 0.12), Vector2(-0.54, 0)], 0.05).c(GOLD).at(Vector3(0, 0, 0.03)).plate(CastFighters.star(0.09, 0.04), 0.03).pop().box(Vector3(-0.27, 0, 0.03), Vector3(0.24, 0.03, 0.02)).box(Vector3(0.27, 0, 0.03), Vector3(0.24, 0.03, 0.02)).pop()
			f.pop()
			f.c(WOOD_D).box(Vector3(0.95, 0.42, 0.62), Vector3(0.05, 0.75, 0.05)).box(Vector3(0.5, 0.42, 0.62), Vector3(0.05, 0.75, 0.05)).c("#d9b47c").box(Vector3(0.725, 0.6, 0.62), Vector3(0.52, 0.36, 0.04))
			for i in 4: f.c(["#fff8e8", "#f3dfb0", "#fff8e8", "#e8c8b8"][i]).at(Vector3(0.57 + 0.1 * i, 0.61 + 0.05 * (i % 2 * 2 - 1), 0.645), Vector3(0, 0, 5 - 4 * i)).box(Vector3.ZERO, Vector3(0.1, 0.14, 0.01)).pop()
			M.pennant(f, Vector3(-0.95, 0.06, 0.6), 1.3, "#b5533c", 0.5)
			M.barrel(f, Vector3(-0.7, 0.07, 0.62), 0.85)
		"research_lodge":
			f.at(Vector3(-0.2, 0.05, -0.1))
			M.cottage(f, 1.15, 0.85, 1.0, "#e6dabc", "#5f7f94", 0.8, "#c9924a")
			M.door(f, Vector3(-0.14, 0.2, 0.53), 0, 0.34, 0.6, "#4f6f88")
			M.window(f, Vector3(0.32, 0.72, 0.53), 0, 0.22, 0.3, null, "#cfa8e0")
			f.pop().at(Vector3(0.72, 0.03, -0.15))
			M.stones(f, 0.42, 0.38, 0.0, 1.65, 7, 9, "#dcd2ba", 0.12)
			M.window(f, Vector3(0.05, 1.15, 0.41), 0, 0.15, 0.3)
			f.c(GOLD).ring(Vector3(0, 1.67, 0), 0.41, 0.035, 16, 4).c("#4f7f94").ball(Vector3(0, 1.67, 0), Vector3(0.4, 0.4, 0.4), 13, 6, 0.0).c(GOLD).at(Vector3(0, 1.85, 0.1), Vector3(48, 0, 0)).lathe([Vector2(0, 0), Vector2(0.07, 0), Vector2(0.07, 0.25), Vector2(0.095, 0.27), Vector2(0.1, 0.58), Vector2(0.12, 0.6), Vector2(0.12, 0.65), Vector2(0, 0.64)], 11).pop()
			f.pop()
			f.c(WOOD).box(Vector3(-0.3, 0.42, 0.78), Vector3(0.62, 0.05, 0.3))
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]: f.rod(Vector3(-0.3 + q.x * 0.27, 0.07, 0.78 + q.y * 0.11), Vector3(-0.3 + q.x * 0.27, 0.42, 0.78 + q.y * 0.11), 0.022, 0.022, 4)
			for i in 3: f.c(["#6fc0b0", "#e08a6a", "#b48af0"][i], 0.35).lathe([Vector2(0.05, 0.445), Vector2(0.06, 0.5), Vector2(0.018, 0.57), Vector2(0.018, 0.63), Vector2(0.028, 0.64), Vector2(0, 0.64)], 9, true, Vector3(-0.5 + 0.15 * i, 0, 0.78))
			for i in 3: f.c(["#b5533c", "#4f7f94", "#7aa050"][i]).at(Vector3(-0.08, 0.46 + 0.042 * i, 0.78), Vector3(0, 14 * i, 0)).box(Vector3.ZERO, Vector3(0.17, 0.038, 0.13)).pop()
		"smithy":
			f.at(Vector3(-0.12, 0.05, -0.2))
			M.cottage(f, 1.25, 0.8, 0.95, "#bfae92", "#6f5e58", 0.65, "#4a4a52")
			M.chimney(f, Vector3(-0.45, 1.05, -0.2), 0.9, "#ff9b45")
			f.c("#3a2c28").box(Vector3(0.1, 0.56, 0.5), Vector3(0.62, 0.66, 0.06)).c("#ff8a3a", 0.9).box(Vector3(0.1, 0.42, 0.52), Vector3(0.5, 0.26, 0.05)).c("#ffd070", 1.0)
			for i in 4: f.lathe([Vector2(0.05, 0.3), Vector2(0.05, 0.36), Vector2(0, 0.52 + 0.06 * (i % 2))], 5, true, Vector3(-0.1 + 0.13 * i, 0, 0.56))
			f.pop()
			f.c(WOOD_D).lathe([Vector2(0.18, 0.06), Vector2(0.16, 0.32), Vector2(0, 0.32)], 9, false, Vector3(0.82, 0, 0.45)).c("#5d6068").box(Vector3(0.82, 0.36, 0.45), Vector3(0.22, 0.07, 0.2)).box(Vector3(0.82, 0.42, 0.45), Vector3(0.13, 0.09, 0.14)).box(Vector3(0.82, 0.51, 0.45), Vector3(0.38, 0.1, 0.19)).at(Vector3(1.0, 0.52, 0.45), Vector3(0, 0, -90)).lathe([Vector2(0.075, 0), Vector2(0, 0.2)], 7).pop()
			f.c("#ffb060", 0.8).at(Vector3(0.8, 0.575, 0.45), Vector3(0, 12, 0)).box(Vector3.ZERO, Vector3(0.3, 0.022, 0.05), 0.8).pop().c(WOOD).at(Vector3(0.72, 0.58, 0.5), Vector3(0, 40, -62)).rod(Vector3.ZERO, Vector3(0, 0.36, 0), 0.018, 0.018, 5).c(IRON).box(Vector3(0, 0.37, 0), Vector3(0.17, 0.09, 0.09)).pop()
			M.barrel(f, Vector3(0.45, 0.06, 0.72), 0.9)
			f.c("#8fd0e8", 0.3).lathe([Vector2(0.1, 0.41), Vector2(0, 0.415)], 9, false, Vector3(0.45, 0, 0.72))
			for i in 3: f.c("#d0d6d9").at(Vector3(-0.85 + 0.12 * i, 0.08, 0.5), Vector3(-16, 0, 6 - 6 * i)).box(Vector3(0, 0.3, 0), Vector3(0.05, 0.46, 0.016), 0.6).c(GOLD).box(Vector3(0, 0.07, 0), Vector3(0.13, 0.026, 0.03)).pop()
			f.c("#4a4448").rock(Vector3(-0.85, 0.12, 0.18), Vector3(0.18, 0.12, 0.16), 0.2, 6)
		"mining_workshop":
			for q: Array in [[Vector3(0, 0.55, -0.45), Vector3(1.05, 0.95, 0.62)], [Vector3(-0.62, 0.35, -0.2), Vector3(0.52, 0.55, 0.5)], [Vector3(0.68, 0.32, -0.28), Vector3(0.5, 0.5, 0.48)]]: f.c(M.vary(f, "#8f8678", 0.05)).rock(q[0], q[1], 0.13, 10)
			for i in 6: M.tuft(f, Vector3(-0.7 + 0.28 * i, 1.15 - 0.17 * absf(i - 2.5), -0.4), 0.2)
			f.c("#2e2624").box(Vector3(0, 0.5, 0.18), Vector3(0.66, 0.86, 0.24))
			for s: int in [-1, 1]: f.c(M.vary(f, WOOD)).box(Vector3(0.38 * s, 0.52, 0.32), Vector3(0.13, 0.92, 0.15)).rod(Vector3(0.38 * s, 0.7, 0.36), Vector3(0.16 * s, 0.97, 0.36), 0.03, 0.03, 5)
			f.c(WOOD).box(Vector3(0, 1.03, 0.32), Vector3(1.06, 0.14, 0.18))
			M.lamp(f, Vector3(0, 0.84, 0.36))
			for s: int in [-1, 1]: f.c(IRON).box(Vector3(0.14 * s, 0.13, 0.72), Vector3(0.035, 0.035, 1.05))
			for i in 5: f.c(WOOD_D).box(Vector3(0, 0.1, 0.32 + 0.2 * i), Vector3(0.44, 0.035, 0.08))
			for s: int in [-1, 1]:
				for z: float in [0.72, 0.98]: M.wheel(f, Vector3(0.17 * s, 0.2, z), 0.065, 90, "#4a4a50")
			f.c("#7a6a5a").box(Vector3(0, 0.38, 0.85), Vector3(0.36, 0.24, 0.44)).c(IRON).box(Vector3(0, 0.5, 0.85), Vector3(0.44, 0.04, 0.52)).box(Vector3(0, 0.27, 0.85), Vector3(0.4, 0.04, 0.48))
			for i in 5: f.c(["#a9dcf4", "#e2b14a", "#9b9384"][i % 3], 0.35 if i % 3 == 0 else 0.0).rock(Vector3(-0.11 + 0.055 * i, 0.53 + 0.03 * (i % 2), 0.76 + 0.07 * (i % 3)), Vector3(0.075, 0.07, 0.075), 0.2, 5)
			f.c("#8fd8ee", 0.45)
			for q: Array in [[Vector3(0.72, 0.62, 0.02), 0.4, 26], [Vector3(0.6, 0.7, 0.0), 0.3, 6], [Vector3(-0.7, 0.66, 0.05), 0.34, -20]]: f.crystal(q[0], q[1], 0.085, Vector3(16, 0, -q[2]))
			f.c(WOOD).at(Vector3(-0.62, 0.07, 0.62), Vector3(0, 30, 28)).rod(Vector3.ZERO, Vector3(0, 0.62, 0), 0.022, 0.022, 5).c(IRON).sweep([Vector3(-0.2, 0.54, 0), Vector3(0, 0.63, 0), Vector3(0.2, 0.54, 0)], [0.006, 0.035, 0.006], 5, 0.8, 3).pop()
		"formation_hall":
			for i in 3: f.c(M.vary(f, "#d9cfb8", 0.03)).box(Vector3(0, 0.08 + 0.08 * i, 0), Vector3(2.06 - 0.14 * i, 0.085, 1.66 - 0.14 * i))
			for s: int in [-1, 1]:
				for z: int in [-1, 0, 1]: f.c("#f2ead8").lathe([Vector2(0.13, 0.28), Vector2(0.13, 0.33), Vector2(0.095, 0.37), Vector2(0.08, 1.2), Vector2(0.1, 1.24), Vector2(0.135, 1.32)], 10, true, Vector3(0.76 * s, 0, 0.55 * z)).c(GOLD).ring(Vector3(0.76 * s, 1.22, 0.55 * z), 0.09, 0.014, 10, 4)
			f.c("#e6dcc4").box(Vector3(0, 1.38, 0), Vector3(1.86, 0.12, 1.42))
			f.at(Vector3.ZERO, Vector3(0, 0, 0))
			M.gable(f, 2.1, 1.7, 1.43, 0.62, "#6d8fa8", "#efe6d2", 4, 7)
			f.pop().c(GOLD, 0.1).at(Vector3(0, 1.66, 0.75)).plate(CastFighters.star(0.15, 0.065), 0.04).pop()
			f.c(WOOD).box(Vector3(0, 0.62, 0), Vector3(0.94, 0.06, 0.7)).lathe([Vector2(0.1, 0.32), Vector2(0.07, 0.6)], 8, true).c("#8fb860").box(Vector3(0, 0.655, 0), Vector3(0.84, 0.02, 0.6)).c("#e8cf96").box(Vector3(0, 0.665, 0.02), Vector3(0.84, 0.015, 0.14))
			for i in 7: f.c(["#b5533c", "#4f7f94", GOLD][i % 3]).lathe([Vector2(0.035, 0.67), Vector2(0.018, 0.71), Vector2(0.02, 0.74), Vector2(0, 0.77)], 7, true, Vector3(-0.33 + 0.11 * i, 0, 0.2 * (i % 2 * 2 - 1)))
			for s: int in [-1, 1]: f.on(P.SWAY, Vector3(0.42 * s, 1.32, 0.72)).c("#b5533c").at(Vector3(0.42 * s, 0, 0.73)).plate([Vector2(-0.12, 1.32), Vector2(-0.12, 0.8), Vector2(0, 0.7), Vector2(0.12, 0.8), Vector2(0.12, 1.32)], 0.02).pop()
		"resource_garden":
			f.at(Vector3(-0.38, 0.05, -0.38))
			M.cottage(f, 0.9, 0.7, 0.8, "#e6d4a4", GREEN, 0.6, "#c4694a")
			M.door(f, Vector3(0, 0.2, 0.43), 0, 0.3, 0.52)
			f.pop()
			for j in 3:
				f.c("#7d5c40").box(Vector3(0.62, 0.11, -0.45 + 0.36 * j), Vector3(0.86, 0.1, 0.24), 0.92).c(WOOD).box(Vector3(0.62, 0.1, -0.32 + 0.36 * j), Vector3(0.92, 0.1, 0.03)).box(Vector3(0.62, 0.1, -0.58 + 0.36 * j), Vector3(0.92, 0.1, 0.03))
				for i in 5:
					var p := Vector3(0.28 + 0.17 * i, 0.16, -0.45 + 0.36 * j)
					match j:
						0: f.c("#8cc070").ball(p + Vector3(0, 0.06, 0), Vector3(0.085, 0.08, 0.085), 9, 5).c("#b4dc94").ball(p + Vector3(0, 0.08, 0.02), Vector3(0.05, 0.06, 0.05), 7, 4)
						1:
							M.tuft(f, p, 0.17)
							f.c("#e0703a").ball(p + Vector3(0, 0.01, 0), Vector3(0.035, 0.03, 0.035), 7, 4)
						2:
							f.c(GREEN).rod(p, p + Vector3(0, 0.3, 0), 0.014, 0.012, 4).leaf(0.1, 0.05, 0.1, 2)
							f.flower(p + Vector3(0, 0.31, 0), 0.1, 8, "#f4c440", "#6b4c35", 80)
			f.c(WOOD).lathe([Vector2(0.26, 0.07), Vector2(0.28, 0.1), Vector2(0.27, 0.34), Vector2(0.23, 0.34), Vector2(0.22, 0.26)], 11, false, Vector3(-0.5, 0, 0.72)).c("#8fd0e8", 0.3).lathe([Vector2(0.23, 0.29), Vector2(0, 0.295)], 11, false, Vector3(-0.5, 0, 0.72))
			for s: int in [-1, 1]: f.c(WOOD_D).rod(Vector3(-0.5 + 0.27 * s, 0.1, 0.72), Vector3(-0.5 + 0.27 * s, 0.86, 0.72), 0.026, 0.024, 5)
			f.rod(Vector3(-0.8, 0.72, 0.72), Vector3(-0.2, 0.72, 0.72), 0.03, 0.03, 6).at(Vector3(-0.5, 0.84, 0.72), Vector3(0, 90, 0))
			M.gable(f, 0.46, 0.74, 0.0, 0.22, ROOF, WOOD, 2, 4)
			f.pop()
			f.on(P.SPIN_Z, Vector3(-0.38, 1.55, 0.1)).at(Vector3(-0.38, 1.55, 0.1)).c(WOOD_D).ball(Vector3.ZERO, 0.05, 8, 5)
			for i in 4: f.at(Vector3.ZERO, Vector3(0, 0, 90 * i)).c(WOOD_D).rod(Vector3.ZERO, Vector3(0, 0.55, 0), 0.02, 0.016, 5).c("#fff3dc").box(Vector3(0.075, 0.33, 0), Vector3(0.14, 0.38, 0.015)).pop()
			f.pop()
		"expedition_gate":
			for i in 4: f.c(M.vary(f, STONE, 0.05)).box(Vector3(0, 0.09 + 0.05 * i, 0.55 - 0.16 * i), Vector3(1.25 - 0.06 * i, 0.09, 0.4))
			f.c(STONE_D).box(Vector3(0, 0.16, -0.1), Vector3(2.0, 0.22, 0.75))
			for i in 13:
				var a := PI * i / 12.0
				var up := 0.3 if i in [0, 12] else 0.0
				f.c(M.vary(f, STONE if i % 2 == 0 else "#c6bda8")).at(Vector3(cos(a) * 0.82, 0.78 + sin(a) * 0.96, -0.1), Vector3(0, 0, rad_to_deg(a))).box(Vector3.ZERO, Vector3(0.34, 0.3, 0.42), 0.92).pop()
				if up > 0.0: f.c(M.vary(f, STONE)).box(Vector3(cos(a) * 0.82, 0.45, -0.1), Vector3(0.38, 0.4, 0.44))
			f.c(GOLD).at(Vector3(0, 1.78, 0.14)).plate(CastFighters.star(0.15, 0.065), 0.06).pop()
			f.c("#8fd4e4", 0.6).at(Vector3(0, 0.82, -0.1), Vector3(90, 0, 0), Vector3(0.68, 1, 0.8)).lathe([Vector2(0, 0.03), Vector2(1, 0.0)], 20).lathe([Vector2(1, 0.0), Vector2(0, -0.03)], 20).pop()
			f.on(P.SPIN_Z, Vector3(0, 0.85, -0.05)).at(Vector3(0, 0.85, -0.04))
			for i in 5: f.c("#e2fbff", 0.85).at(Vector3.ZERO, Vector3(0, 0, 72 * i)).sweep([Vector3(0.05, 0, 0), Vector3(0.2, 0.12, 0), Vector3(0.22, 0.36, 0), Vector3(0.05, 0.5, 0)], [0.012, 0.03, 0.022, 0.004], 5, 0.4, 3).pop()
			f.pop().on(P.BODY)
			M.lamp_post(f, Vector3(-0.95, 0.06, 0.5), 1.0, 0)
			M.lamp_post(f, Vector3(0.95, 0.06, 0.5), 1.0, 0)
			M.crate(f, Vector3(0.92, 0.06, 0.02), 0.32, 14)
			M.sack(f, Vector3(-0.92, 0.06, 0.05), 1.0, "#c98a5a")
			M.pennant(f, Vector3(-1.08, 0.06, -0.2), 1.6, "#4f7f94")
			M.pennant(f, Vector3(1.08, 0.06, -0.2), 1.6, "#4f7f94")
		"relic_archive":
			for i in 3: f.c(M.vary(f, "#cfc4ac", 0.03)).box(Vector3(0, 0.08 + 0.08 * i, 0), Vector3(2.05 - 0.16 * i, 0.085, 1.62 - 0.16 * i))
			f.c("#eadfc8").box(Vector3(0, 0.86, -0.22), Vector3(1.42, 1.2, 0.76))
			M.door(f, Vector3(0, 0.29, 0.17), 0, 0.42, 0.72, "#6a5aa0")
			for i in 4: f.c("#f6eedc").lathe([Vector2(0.14, 0.28), Vector2(0.14, 0.33), Vector2(0.1, 0.37), Vector2(0.088, 1.34), Vector2(0.105, 1.38), Vector2(0.15, 1.46)], 11, true, Vector3(-0.72 + 0.48 * i, 0, 0.5))
			f.c("#e2d6ba").box(Vector3(0, 1.52, 0.05), Vector3(1.86, 0.13, 1.34))
			M.gable(f, 2.0, 1.5, 1.58, 0.56, "#8a80b8", "#efe6d2", 4, 6)
			f.c("#ffe7a0", 0.6).ball(Vector3(0, 1.79, 0.68), Vector3(0.13, 0.13, 0.05), 11, 6).c(GOLD).at(Vector3(0, 1.79, 0.67), Vector3(90, 0, 0)).ring(Vector3.ZERO, 0.15, 0.022, 14, 4).pop()
			for s: int in [-1, 1]:
				f.c(STONE).lathe([Vector2(0.14, 0.06), Vector2(0.12, 0.42), Vector2(0.17, 0.48), Vector2(0, 0.48)], 8, false, Vector3(1.06 * s, 0, 0.7)).on(P.FLOAT, Vector3(0.4, 0, 0)).c(["#8fe0e8", "#f0b0d0"][0 if s < 0 else 1], 0.7).crystal(Vector3(1.06 * s, 0.56, 0.7), 0.34, 0.1).on(P.BODY)
		"observatory":
			M.stones(f, 0.86, 0.8, 0.05, 1.15, 5, 13, "#7a86ac", 0.15)
			M.door(f, Vector3(0, 0.12, 0.84), 0, 0.34, 0.56, "#4a4478")
			for i in 4: M.window(f, M.ringp([1.2, 2.6, 5.4, 6.8][i], 8, 0.79, 0.78), 45.0 * [1.2, 2.6, 5.4, 6.8][i], 0.17, 0.3)
			f.c(GOLD).ring(Vector3(0, 1.18, 0), 0.84, 0.05, 24, 5).c("#544d88").ball(Vector3(0, 1.18, 0), Vector3(0.78, 0.74, 0.78), 16, 7, 0.0)
			for i in 14:
				if i != 0: f.c(M.vary(f, "#7a70b4", 0.07)).sweep(range(5).map(func(q: int) -> Vector3: return M.ringp(i, 14, 0.8 * cos(q * 0.36), 1.18 + 0.77 * sin(q * 0.36))), [0.16, 0.155, 0.13, 0.085, 0.03], 5, 0.22, 1, Vector3.UP)
			f.c(GOLD).at(Vector3(0, 1.62, 0.2), Vector3(48, 0, 0)).lathe([Vector2(0, -0.1), Vector2(0.1, -0.1), Vector2(0.1, 0.25), Vector2(0.13, 0.28), Vector2(0.14, 0.7), Vector2(0.175, 0.74), Vector2(0.18, 1.05), Vector2(0.21, 1.08), Vector2(0.21, 1.16), Vector2(0.17, 1.16)], 14).c("#c6ecf6", 0.55).lathe([Vector2(0.17, 1.14), Vector2(0, 1.17)], 12).pop()
			f.on(P.SPIN_Y, Vector3(0, 1.9, 0))
			for i in 5: f.c("#fff0b0", 0.9).at(M.ringp(i, 5, 1.06, 1.62 + 0.24 * (i % 3)), M.yaw(i, 5)).plate(CastFighters.star(0.11, 0.045), 0.035).pop()
			f.c(GOLD).at(Vector3(0, 1.75, 0), Vector3(14, 0, 8)).ring(Vector3.ZERO, 1.06, 0.014, 32, 4).pop()
		"trophy_gallery":
			f.at(Vector3(-0.2, 0.05, -0.2))
			M.cottage(f, 1.3, 0.85, 0.95, "#dcc094", "#8a5d44", 0.7, "#b5533c")
			M.door(f, Vector3(-0.2, 0.2, 0.5), 0, 0.38, 0.62)
			M.window(f, Vector3(0.32, 0.7, 0.5), 0, 0.3, 0.34, null, "#f4c440")
			f.c("#f0e6d0").at(Vector3(0, 1.36, 0.6)).ball(Vector3.ZERO, Vector3(0.1, 0.09, 0.06), 9, 6)
			for s: int in [-1, 1]: f.sweep([Vector3(0.07 * s, 0.04, 0), Vector3(0.2 * s, 0.1, 0.02), Vector3(0.27 * s, 0.24, 0.06)], [0.035, 0.028, 0.004], 6, 1.0, 3)
			f.pop().pop()
			for i in 3:
				var p := Vector3(0.62 + 0.36 * (i - 1) * 0.9, 0.06, 0.62 - 0.12 * absf(i - 1))
				var h: float = [0.26, 0.4, 0.18][i]
				f.c(M.vary(f, "#e2d8c0")).box(p + Vector3(0, h * 0.5, 0), Vector3(0.32, h, 0.32), 0.94)
				f.c([Color("#c8ccd0"), Color(GOLD), Color("#c9824f")][i]).lathe([Vector2(0.09, h), Vector2(0.03, h + 0.05), Vector2(0.03, h + 0.12), Vector2(0.11, h + 0.2), Vector2(0.125, h + 0.33), Vector2(0.1, h + 0.32), Vector2(0, h + 0.24)], 12, true, p)
				for s: int in [-1, 1]: f.sweep([p + Vector3(0.11 * s, h + 0.3, 0), p + Vector3(0.18 * s, h + 0.26, 0), p + Vector3(0.09 * s, h + 0.17, 0)], [0.013, 0.013, 0.013], 5, 1.0, 3)
			M.pennant(f, Vector3(-1.05, 0.06, 0.4), 1.4, "#d9a040", 0.5)
		"prestige_monument":
			for i in 3: f.c(M.vary(f, "#d9cfb8", 0.04)).lathe([Vector2(1.02 - 0.15 * i, 0.06 + 0.09 * i), Vector2(1.0 - 0.15 * i, 0.15 + 0.09 * i), Vector2(0, 0.15 + 0.09 * i)], 12, false)
			f.c("#8a6a4a").sweep([Vector3(0, 0.3, 0), Vector3(0.06, 0.75, 0.02), Vector3(-0.03, 1.15, 0), Vector3(0.02, 1.5, 0)], [0.24, 0.15, 0.13, 0.08], 9, 1.0, 3)
			for i in 6: f.c(M.vary(f, "#8a6a4a")).sweep([Vector3(0, 0.42, 0), M.ringp(i, 6, 0.28, 0.36), M.ringp(i, 6, 0.44, 0.31)], [0.09, 0.055, 0.01], 6, 1.0, 3)
			for i in 5: f.c("#8a6a4a").sweep([Vector3(0, 1.05 + 0.06 * i, 0), M.ringp(i, 5, 0.3, 1.36 + 0.05 * (i % 2)), M.ringp(i, 5, 0.5, 1.58)], [0.07, 0.045, 0.02], 6, 1.0, 3)
			for i in 8: f.c(["#f0b6c6", "#f7cdd6", "#f4a8bc"][i % 3]).ball(M.ringp(i, 8, 0.42 + 0.1 * (i % 2), 1.6 + 0.12 * (i % 3)) if i < 7 else Vector3(0, 1.98, 0), Vector3(0.36, 0.28, 0.36), 11, 7)
			for i in 16: f.flower(M.ringp(i, 16, 0.66 + 0.1 * (i % 3), 1.5 + 0.17 * (i % 4)), 0.08, 5, ["#fff0f4", "#f9d4de"][i % 2], GOLD, 40)
			for i in 5: f.c("#f7cdd6").at(M.ringp(i, 5, 0.7, 0.36, 0.4), Vector3(-80, 70 * i, 0)).leaf(0.09, 0.06, 0.2, 2).pop()
			f.on(P.FLOAT, Vector3(0.6, 0, 0)).c("#fff0b0", 0.95)
			for i in 7: f.ball(M.ringp(i, 7, 0.85, 1.15 + 0.16 * (i % 3)), 0.04, 7, 4)
			f.on(P.BODY).c(GOLD).box(Vector3(0, 0.42, 0.62), Vector3(0.44, 0.24, 0.05)).c("#4a3a30").box(Vector3(0, 0.46, 0.65), Vector3(0.3, 0.02, 0.01)).box(Vector3(0, 0.4, 0.65), Vector3(0.22, 0.02, 0.01))
		_:
			M.cottage(f, 1.4, 0.9, 1.0, "#e6dabc", ROOF)


static func _rubble(f: Forge, p: Vector3, n: int, wide: float) -> void:
	for i in n:
		var z := f.rng.randf_range(0.13, 0.34)
		f.c(M.vary(f, [STONE, STONE_D][i % 2], 0.14)).at(p + Vector3(f.rng.randf_range(-wide, wide), z * 0.35, f.rng.randf_range(-wide, wide) * 0.7), Vector3(f.rng.randf_range(-40, 40), f.rng.randf_range(0, 180), f.rng.randf_range(-40, 40)))
		f.box(Vector3.ZERO, Vector3(z * 1.4, z, z * 1.1), 0.88).pop()


## Dark splits that run down the front of a tower.
static func _cracks(f: Forge, at: Vector3, hurt: int) -> void:
	for c in 1 + hurt:
		var p := at + Vector3(-0.35 + 0.38 * c, 2.2 - 0.25 * c - (0.6 if hurt > 1 else 0.0), 0.94)
		for i in 4:
			var q := p + Vector3(f.rng.randf_range(-0.2, 0.2), -0.28, 0.015)
			f.c("#3a2f2a").rod(p, q, 0.035, 0.026, 4)
			if i == 1: f.rod(p, p + Vector3(0.24, -0.13, -0.05), 0.024, 0.008, 4)
			p = q


## What is left when the gate has fallen: stumps, boards and stones, and the bell in the dust.
static func _gate_ruin(f: Forge) -> void:
	f.on(P.BODY)
	for s: int in [-1, 1]:
		f.at(Vector3(2.5 * s, 0, 0))
		M.stones(f, 1.02, 0.95, 0.0, 0.45, 2, 13, STONE_D, 0.24)
		for i in 10:
			var h := 0.25 + 0.85 * absf(sin(i * 1.3 + s))
			f.c(M.vary(f, STONE, 0.12)).at(M.ringp(i, 10, 0.8, 0.42 + h * 0.5), M.yaw(i, 10) + Vector3(f.rng.randf_range(-7, 7), 0, f.rng.randf_range(-9, 9))).box(Vector3.ZERO, Vector3(0.5, h, 0.22), 0.84).pop()
		f.pop()
		_rubble(f, Vector3(2.5 * s, 0.35, 0.1), 12, 0.6)
		_rubble(f, Vector3(2.3 * s, 0, 1.1), 14, 1.1)
		for i in 5 if s < 0 else 3: f.c(M.vary(f, STONE)).box(Vector3((3.7 + 0.55 * i) * s, 0.2, -0.1), Vector3(0.52, 0.4 + 0.3 * (i % 2), 0.6), 0.92)
		_rubble(f, Vector3(4.9 * s, 0, 0.4), 9, 1.0)
		f.at(Vector3(1.9 * s, 0.35, 1.4), Vector3(70, 30 * s, 24 * s), 0.55)
		M.cone(f, 0.0, 1.05, 1.1, ROOF, 4, 12)
		f.pop()
		for i in 3: f.c("#5a4030").rod(Vector3((2.1 + 0.3 * i) * s, 0.5, 0), Vector3((1.8 + 0.5 * i) * s, 1.7 - 0.3 * i, 0.3 - 0.3 * i), 0.07, 0.04, 5)
	_rubble(f, Vector3(0, 0, 0.3), 26, 1.5)
	for i in 11: f.c(M.vary(f, WOOD)).at(Vector3(f.rng.randf_range(-1.6, 1.6), 0.12 + 0.05 * (i % 3), f.rng.randf_range(-0.8, 1.9)), Vector3(f.rng.randf_range(-12, 12), f.rng.randf_range(0, 180), f.rng.randf_range(-9, 9))).box(Vector3.ZERO, Vector3(0.36, 0.14, f.rng.randf_range(0.7, 1.9))).pop()
	f.at(Vector3(0.5, 0.3, 1.5), Vector3(0, 25, 104)).c(GOLD).lathe([Vector2(0.34, -0.3), Vector2(0.27, -0.12), Vector2(0.2, 0.14), Vector2(0.07, 0.25), Vector2(0, 0.26)], 12, false).pop()


## A straw figure on a post to practise on.
static func _dummy(f: Forge) -> void:
	f.on(P.BODY)
	for i in 2: f.c(WOOD_D).at(Vector3(0, 0.05, 0), Vector3(0, 45 + 90 * i, 0)).box(Vector3.ZERO, Vector3(0.95, 0.1, 0.13)).pop()
	f.c(WOOD).rod(Vector3(0, 0, 0), Vector3(0, 1.0, 0), 0.06, 0.055, 7)
	f.c("#d9b566").lathe([Vector2(0.0, 0.42), Vector2(0.2, 0.45), Vector2(0.29, 0.68), Vector2(0.27, 0.95), Vector2(0.15, 1.1), Vector2(0, 1.12)], 11, false)
	for i in 14: f.c(M.vary(f, "#e2c27a", 0.12)).rod(M.ringp(i, 14, 0.18, 0.5), M.ringp(i, 14, 0.3, 0.3 + 0.05 * (i % 3)), 0.022, 0.008, 4)
	f.c("#9c6a3c").ring(Vector3(0, 0.6, 0), 0.275, 0.03, 14, 5).ring(Vector3(0, 0.92, 0), 0.275, 0.03, 14, 5)
	f.c(WOOD).rod(Vector3(-0.68, 0.9, 0), Vector3(0.68, 0.9, 0), 0.05, 0.05, 6)
	for s: int in [-1, 1]:
		f.c("#d9b566").rod(Vector3(0.22 * s, 0.9, 0), Vector3(0.56 * s, 0.9, 0), 0.115, 0.095, 8)
		for i in 7: f.c(M.vary(f, "#e2c27a", 0.12)).rod(Vector3(0.54 * s, 0.9, 0), Vector3(0.74 * s, 0.9 + 0.1 * sin(i * 0.9), 0.1 * cos(i * 0.9)), 0.022, 0.007, 4)
	f.at(Vector3(0, 0.78, 0.275), Vector3(90, 0, 0))
	for q: Array in [[0.19, "#fff3dc"], [0.135, "#c9503a"], [0.08, "#fff3dc"], [0.035, "#c9503a"]]: f.c(q[1]).lathe([Vector2(q[0], 0.0), Vector2(q[0], 0.03 - float(q[0]) * 0.1 + 0.02), Vector2(0, 0.03 - float(q[0]) * 0.1 + 0.02)], 14, false)
	f.pop()
	f.c("#e6cfa0").ball(Vector3(0, 1.31, 0), Vector3(0.235, 0.24, 0.225), 12, 8).c("#9c6a3c").ring(Vector3(0, 1.12, 0), 0.14, 0.03, 12, 5)
	for s: int in [-1, 1]:
		for z: int in [-1, 1]: f.c("#4a3528").rod(Vector3(0.09 * s - 0.04, 1.35 - 0.04 * z, 0.22), Vector3(0.09 * s + 0.04, 1.35 + 0.04 * z, 0.22), 0.014, 0.014, 4)
	f.c("#4a3528").rod(Vector3(-0.08, 1.23, 0.215), Vector3(0.08, 1.23, 0.215), 0.012, 0.012, 4)
	f.c("#8f9aa2").lathe([Vector2(0.27, 1.38), Vector2(0.25, 1.5), Vector2(0.14, 1.62), Vector2(0, 1.66)], 12, false).c("#6f7a82").ring(Vector3(0, 1.4, 0), 0.265, 0.025, 14, 5)
	f.c("#c9503a").rod(Vector3(0, 1.64, 0), Vector3(0, 1.84, -0.1), 0.045, 0.015, 6)


## The palace behind the gate: faces +Z. It grows when the road has been held for long (stages 0 to 2).
static func _palace(f: Forge, t: int) -> void:
	var wall := "#efe3c8"
	var trim := "#cdb98f"
	var roof := ["#4f86a8", "#4a7fb0", "#3f6fb0"][t] as String
	f.on(P.BODY)
	# terrace with steps, deep enough for a slope
	f.c(STONE_D).box(Vector3(0, -0.35, -0.3), Vector3(10.2, 1.3, 6.6), 0.97)
	for i in 20:
		for z: float in [3.02, -3.62]: f.c(M.vary(f, STONE)).box(Vector3((i - 9.5) * 0.51, 0.12, z), Vector3(0.49, 0.4, 0.2), 0.94)
	f.c("#d8cdb2").box(Vector3(0, 0.33, -0.3), Vector3(10.0, 0.08, 6.4))
	for i in 4: f.c(M.vary(f, "#d8cdb2", 0.04)).box(Vector3(0, 0.28 - 0.08 * i, 3.2 + 0.24 * i), Vector3(3.0 + 0.2 * i, 0.1, 0.3))
	# the avenue to the gate
	for j in 7:
		for i in 4: f.c(M.vary(f, "#cfc0a0", 0.09)).box(Vector3((i - 1.5) * 0.62 + 0.15 * (j % 2), -0.02, 4.25 + 0.5 * j), Vector3(0.58, 0.1, 0.46), 0.93)
	for s: int in [-1, 1]:
		for j in 2: M.lamp_post(f, Vector3(1.75 * s, 0, 4.6 + 1.9 * j), 1.35, 0)
		for j in 3: f.c([GREEN, "#6a9a4a"][j % 2]).ball(Vector3(2.1 * s, 0.25, 4.1 + 1.1 * j), Vector3(0.3, 0.34, 0.3), 9, 6)
	# the great hall
	f.c(wall).box(Vector3(0, 1.75, -0.6), Vector3(5.2, 2.8, 3.6))
	f.c(trim).box(Vector3(0, 0.5, -0.6), Vector3(5.4, 0.26, 3.8)).box(Vector3(0, 3.15, -0.6), Vector3(5.5, 0.2, 3.9)).box(Vector3(0, 1.95, -0.6), Vector3(5.3, 0.09, 3.7))
	f.at(Vector3(0, 0, -0.6), Vector3(0, 90, 0))
	M.gable(f, 4.0, 5.5, 3.25, 1.45, roof, wall, 6, 9)
	f.pop()
	for i in 4:
		var x: float = [-2.05, -1.25, 1.25, 2.05][i]
		M.window(f, Vector3(x, 1.25, 1.22), 0, 0.36, 0.62)
		M.window(f, Vector3(x, 2.5, 1.22), 0, 0.34, 0.6)
	# the porch: columns, steps and a gilded front
	for i in 4:
		var x := (i - 1.5) * 0.72
		f.at(Vector3(x, 0, 2.05)).c("#fbf3e0").lathe([Vector2(0.17, 0.37), Vector2(0.17, 0.48), Vector2(0.12, 0.55), Vector2(0.105, 2.25), Vector2(0.17, 2.38), Vector2(0, 2.4)], 10, false).pop()
	f.c(trim).box(Vector3(0, 2.5, 1.75), Vector3(2.9, 0.24, 1.2))
	f.c("#fbf3e0").at(Vector3(0, 2.62, 1.75)).plate([Vector2(-1.5, 0), Vector2(1.5, 0), Vector2(0, 0.85)], 1.15).pop()
	f.c(GOLD, 0.1).at(Vector3(0, 2.95, 2.36)).plate(CastFighters.star(0.27, 0.12), 0.06).pop()
	for s: int in [-1, 1]: f.c(roof).at(Vector3(0.76 * s, 3.1, 1.75), Vector3(0, 0, -29.5 * s)).box(Vector3.ZERO, Vector3(1.8, 0.09, 1.35)).pop()
	M.door(f, Vector3(0, 0.37, 1.24), 0, 0.95, 1.35, "#8a5a34")
	# a round tower at each corner, higher at the back
	for s: int in [-1, 1]:
		for b: int in [0, 1]:
			var h: float = [3.5, 4.7][b] + 0.45 * t
			f.at(Vector3((3.35 if b == 0 else 2.75) * s, 0.35, 1.25 if b == 0 else -2.35))
			M.stones(f, 0.86, 0.72, 0.0, h, 8 + 2 * b, 12, wall, 0.14)
			f.c(trim).lathe([Vector2(0.75, h - 0.1), Vector2(0.98, h + 0.15), Vector2(0.98, h + 0.3), Vector2(0, h + 0.3)], 14, false)
			M.merlons(f, h + 0.3, 0.9, 9, wall, 0.24)
			M.cone(f, h + 0.5, 0.95, 1.9 + 0.25 * b, roof, 7, 15)
			for w in 2: M.window(f, Vector3(0, h * (0.38 + 0.36 * w), 0.8 - 0.04 * w), 0, 0.24, 0.5)
			M.pennant(f, Vector3(0, h + 2.4 + 0.25 * b, 0), 0.8, ["#c9503a", "#e2b14a"][b], 0.7)
			f.pop()
	# wings with their own roofs
	for s: int in [-1, 1]:
		f.c(wall).box(Vector3(3.5 * s, 1.35, -0.55), Vector3(1.9, 2.0, 2.3))
		f.c(trim).box(Vector3(3.5 * s, 2.4, -0.55), Vector3(2.1, 0.16, 2.5))
		f.at(Vector3(3.5 * s, 0, -0.55))
		M.gable(f, 2.2, 2.6, 2.45, 0.95, roof, wall, 4, 5)
		f.pop()
		M.window(f, Vector3(4.47 * s, 1.4, -0.5), 90.0 * s, 0.4, 0.7)
		M.ivy(f, Vector3(2.5 * s, 0.4, 1.24), Vector3(2.4 * s, 2.6, 1.24), 12, 0.2)
		for i in 3: M.blooms(f, Vector3((1.9 + 0.55 * i) * s, 0.37, 2.5), ["#f3b7b0", "#fff3dc", "#cfa8e0"][i], 5, 0.2)
		f.c("#4f8a4a").at(Vector3(4.4 * s, 0.37, 2.4)).lathe([Vector2(0.3, 0), Vector2(0.34, 0.35), Vector2(0.16, 1.2), Vector2(0, 1.5)], 9, false).pop()
	# the keep that rises over everything
	var k := 5.9 + 0.8 * t
	f.at(Vector3(0, 0, -1.3))
	f.c(wall).box(Vector3(0, k * 0.5, 0), Vector3(2.1, k, 2.1))
	for i in 4:
		f.at(Vector3.ZERO, Vector3(0, 90 * i, 0))
		for x: float in [-0.52, 0.52]: M.window(f, Vector3(x, k - 0.75, 1.06), 0, 0.3, 0.7)
		for x: int in [-1, 1]: f.c(trim).box(Vector3(1.0 * x, k * 0.5, 1.0), Vector3(0.22, k, 0.22))
		f.pop()
	f.c(trim).box(Vector3(0, k, 0), Vector3(2.55, 0.26, 2.55)).box(Vector3(0, k - 1.35, 0), Vector3(2.25, 0.12, 2.25))
	M.cone(f, k + 0.15, 1.62, 2.6 + 0.3 * t, roof, 8, 18)
	f.c(GOLD, 0.15).ball(Vector3(0, k + 2.95 + 0.3 * t, 0), 0.2, 10, 7)
	M.pennant(f, Vector3(0, k + 3.0 + 0.3 * t, 0), 1.1, "#c9503a", 1.0)
	f.pop()
	if t > 0:		# gardens and banners
		for s: int in [-1, 1]:
			for i in 3: f.c("#c9503a").at(Vector3((1.65 if i == 0 else 2.45 if i == 1 else 3.5) * s, 2.0 if i < 2 else 1.5, 1.27 if i < 2 else 0.64)).box(Vector3.ZERO, Vector3(0.3, 1.1, 0.03)).c(GOLD, 0.1).ball(Vector3(0, 0.15, 0.02), Vector3(0.09, 0.09, 0.02), 8, 4).pop()
			f.c(STONE).at(Vector3(4.2 * s, 0, 4.7)).lathe([Vector2(0.9, 0), Vector2(0.9, 0.3), Vector2(0.76, 0.3), Vector2(0.76, 0.18), Vector2(0, 0.18)], 16, false).c("#8fd0e6").lathe([Vector2(0.76, 0.24), Vector2(0, 0.24)], 14, false).c(STONE).rod(Vector3(0, 0.1, 0), Vector3(0, 0.8, 0), 0.1, 0.08, 8).lathe([Vector2(0.1, 0.75), Vector2(0.4, 0.9), Vector2(0, 0.9)], 12, false).c("#bfeaff").ball(Vector3(0, 1.0, 0), Vector3(0.1, 0.24, 0.1), 7, 5).pop()
	if t > 1:		# golden statues and a crown of lights around the keep
		for s: int in [-1, 1]:
			f.at(Vector3(2.3 * s, 0.37, 3.0)).c(STONE).box(Vector3(0, 0.25, 0), Vector3(0.6, 0.5, 0.6)).c(GOLD, 0.05).lathe([Vector2(0.2, 0.5), Vector2(0.15, 0.95), Vector2(0.2, 1.2), Vector2(0, 1.3)], 9, false).ball(Vector3(0, 1.45, 0), 0.15, 9, 6).rod(Vector3(0.18, 1.1, 0), Vector3(0.3, 1.9, 0.1), 0.035, 0.02, 5).pop()
		f.on(P.BODY)
		for i in 10: f.c("#ffe59a", 0.9).ball(M.ringp(i, 10, 1.75, k + 0.35) + Vector3(0, 0, -1.3), 0.1, 7, 5)
