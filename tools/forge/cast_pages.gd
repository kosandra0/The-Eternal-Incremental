class_name CastPages
extends RefCounted
## Small models for the menu: one sign for each of the six groups and one for every page.
## Every sign has an outline of its own, so the menu can be read without its words.

const GOLD := "#eeb63a"
const WOOD := "#96683f"
const STEEL := "#c3ced6"
const DARK := "#7f8f9b"
const PAPER := "#fbeecb"
const INK := "#4a3424"
const RED := "#d2492f"
const GREEN := "#5fa045"
const BLUE := "#3f86bd"

## Pictures of a film: `phase` runs from 0 to 1 and the last picture leads into the first. At 0 every sign looks as it does at rest.
static var phase := 0.0


static func ids() -> Array:
	return ["grp_battle", "grp_army", "grp_growth", "grp_world", "grp_progress", "grp_system",
		"pg_battle", "pg_lanes", "pg_formation", "pg_plans", "pg_orders", "pg_recruit", "pg_synergies", "pg_automation", "pg_events", "pg_wayside", "pg_realms", "pg_expeditions", "pg_mining",
		"pg_restoration", "pg_codex", "pg_achievements", "pg_profile", "pg_statistics", "pg_themes", "pg_packs", "pg_mods", "pg_practice", "pg_updates", "pg_account", "pg_help", "pg_gate", "pg_damage"]


static func _round(n: int, r: float) -> Array:
	var out := []
	for i in n: out.append(Vector2(cos(TAU * i / n) * r, sin(TAU * i / n) * r))
	return out


static func _sword(f: Forge, turn: float, z: float) -> void:
	f.at(Vector3(0, 0, z), Vector3(0, 0, turn))
	f.c("#e9f0f4").plate([Vector2(-0.13, -0.3), Vector2(0, -0.3), Vector2(0, 1.12), Vector2(-0.13, 0.9)], 0.1).c(STEEL).plate([Vector2(0, -0.3), Vector2(0.13, -0.3), Vector2(0.13, 0.9), Vector2(0, 1.12)], 0.1)
	f.c(GOLD).box(Vector3(0, -0.38, 0), Vector3(0.62, 0.15, 0.17)).ball(Vector3(-0.32, -0.38, 0), 0.1, 8, 6).ball(Vector3(0.32, -0.38, 0), 0.1, 8, 6)
	f.c("#7a4a2c").rod(Vector3(0, -0.45, 0), Vector3(0, -0.84, 0), 0.085).c(GOLD).ball(Vector3(0, -0.93, 0), 0.13, 9, 7).pop()


static func _shield(f: Forge, z: float, s: float) -> void:
	f.at(Vector3(0, -0.02, z), Vector3.ZERO, s)
	var rim := [Vector2(-0.72, 0.68), Vector2(0, 0.9), Vector2(0.72, 0.68), Vector2(0.66, -0.16), Vector2(0.38, -0.6), Vector2(0, -0.92), Vector2(-0.38, -0.6), Vector2(-0.66, -0.16)]
	f.c(GOLD).plate(rim, 0.2)
	f.at(Vector3(0, 0, 0.1)).c(RED).plate(rim.map(func(p: Vector2) -> Vector2: return p * 0.84), 0.12).pop()
	f.at(Vector3(0, 0.05, 0.19)).c("#fff0c0").plate(CastFighters.star(0.38, 0.17), 0.08).pop().pop()


static func _cog(f: Forge, p: Vector3, r: float, teeth: int, k: String, heart: String, turn: float = 0.0) -> void:
	f.at(p, Vector3(0, 0, turn)).c(k)
	CastFighters._gear(f, r, teeth, 0.3)
	f.at(Vector3(0, 0, 0.13), Vector3(90, 0, 0)).c(Color(k).lightened(0.22)).lathe([Vector2(0, 0.09), Vector2(r * 0.62, 0.09), Vector2(r * 0.66, 0.0)], 18, false).pop()
	f.at(Vector3(0, 0, 0.24), Vector3(90, 0, 0)).c(heart).lathe([Vector2(0, 0.04), Vector2(r * 0.3, 0.04), Vector2(r * 0.34, -0.04)], 16, false).pop().pop()


static func _helmet(f: Forge, k: String, plume: String) -> void:
	f.at(Vector3(0, -0.12 + 0.05 * absf(sin(phase * TAU)), 0), Vector3(4 + 7.0 * sin(phase * TAU * 2.0), -26 + 34.0 * sin(phase * TAU), 0))
	f.c(k).ball(Vector3(0, 0.1, 0), Vector3(0.7, 0.76, 0.72), 16, 11, -0.55)
	f.c(Color(k).darkened(0.16)).lathe([Vector2(0.74, -0.34), Vector2(0.8, -0.62), Vector2(0.66, -0.66)], 16)
	f.c(GOLD).ring(Vector3(0, -0.02, 0), 0.71, 0.085, 20, 6).ring(Vector3(0, -0.62, 0), 0.76, 0.06, 20, 5)
	f.c("#2c211b").ball(Vector3(0, -0.12, 0.02), Vector3(0.66, 0.6, 0.68), 14, 9).c(k)
	for q: int in [-1, 1]: f.at(Vector3(0.46 * q, -0.42, 0.48), Vector3(0, 40 * q, 0)).box(Vector3.ZERO, Vector3(0.4, 0.5, 0.12), 0.86).pop()
	f.c(GOLD).box(Vector3(0, -0.2, 0.74), Vector3(0.14, 0.46, 0.1))
	f.c(plume).tube([Vector3(0, 0.84, 0.34), Vector3(0, 1.12, 0.02), Vector3(0, 1.0, -0.5), Vector3(0, 0.44, -0.92), Vector3(0, -0.12, -1.04)], 0.2, 0.1, 8).pop()


static func build(id: String) -> Forge:
	var f := Forge.new(hash(id))
	f.jitter = 0.01
	match id:
		"grp_battle":
			var open := 6.0 * sin(phase * TAU) - 6.0 * pow(maxf(0.0, sin(phase * TAU * 2.0 + PI)), 3.0)		# drawn apart, then struck together
			_sword(f, 42.0 + open, -0.18)
			_sword(f, -42.0 - open, -0.02)
			_shield(f, 0.24, 0.66 + 0.07 * pow(maxf(0.0, -sin(phase * TAU)), 2.0))
		"grp_army":
			_helmet(f, "#b9c6cf", RED)
		"grp_growth":
			for i in 3: f.at(Vector3(0.05 * (i % 2), -0.86 + 0.17 * i, 0)).c(GOLD if i % 2 == 0 else "#d99a2a").lathe([Vector2(0, -0.08), Vector2(0.62, -0.08), Vector2(0.66, 0), Vector2(0.62, 0.08), Vector2(0, 0.08)], 20, false).pop()
			f.c("#6b9c3f").tube([Vector3(0, -0.46, 0), Vector3(0.05, 0.0, 0), Vector3(0, 0.42, 0)], 0.1, 0.07, 7)
			var sway := sin(phase * TAU)
			for q: int in [-1, 1]: f.at(Vector3(0, 0.0 + 0.1 * q, 0.02), Vector3(0, 0, -50 * q + 13.0 * sway - 9.0 * q * sin(phase * TAU * 2.0))).c("#7cc04c" if q < 0 else GREEN).plate([Vector2(0, 0), Vector2(-0.25, 0.3), Vector2(-0.24, 0.62), Vector2(0, 0.95), Vector2(0.24, 0.62), Vector2(0.25, 0.3)], 0.11).pop()
			f.at(Vector3(0, 0.4, 0.06), Vector3(0, 0, 15.0 * sway), 1.0 + 0.14 * sin(phase * PI)).c("#8fd45a").plate([Vector2(0, -0.05), Vector2(-0.2, 0.2), Vector2(0, 0.6), Vector2(0.2, 0.2)], 0.12).pop()
		"grp_world":
			f.c("#3c8cc4").ball(Vector3(0, 0.12, 0), 0.7, 20, 14)
			for turn in 3:		# the same lands three times around, so a third of a turn closes the film
				f.at(Vector3(0, 0.12, 0), Vector3(0, 0, -23)).at(Vector3.ZERO, Vector3(0, 120.0 * (turn + phase), 0))
				for p: Array in [[Vector3(-0.2, 0.3, 0.52), Vector3(0.3, 0.22, 0.16)], [Vector3(0.28, -0.04, 0.56), Vector3(0.2, 0.3, 0.12)], [Vector3(-0.22, -0.34, 0.5), Vector3(0.18, 0.16, 0.12)], [Vector3(0.1, 0.56, 0.32), Vector3(0.22, 0.1, 0.14)]]:
					f.c("#79b84a").ball(p[0], p[1], 9, 6)
				f.pop().pop()
			f.c(GOLD).at(Vector3(0, 0.12, 0), Vector3(0, 0, -23)).at(Vector3.ZERO, Vector3(90, 0, 0)).ring(Vector3.ZERO, 0.86, 0.06, 28, 6).pop().ball(Vector3(0, 0.9, 0), 0.1, 8, 6).ball(Vector3(0, -0.9, 0), 0.1, 8, 6).pop()
			f.c(WOOD).lathe([Vector2(0, -0.98), Vector2(0.5, -0.98), Vector2(0.44, -0.86), Vector2(0.14, -0.78), Vector2(0.1, -0.66)], 14)
		"grp_progress":
			f.at(Vector3(0, 0.14 * sin(phase * PI), 0), Vector3(0, 0, 9.0 * sin(phase * TAU)))
			f.c(GOLD).lathe([Vector2(0, -0.3), Vector2(0.16, -0.26), Vector2(0.46, -0.02), Vector2(0.58, 0.4), Vector2(0.62, 0.78), Vector2(0.54, 0.78), Vector2(0.46, 0.4), Vector2(0, 0.2)], 18).rod(Vector3(0, -0.28, 0), Vector3(0, -0.62, 0), 0.11, 0.15, 10)
			for q: int in [-1, 1]: f.c("#d99a2a").sweep([Vector3(0.52 * q, 0.6, 0), Vector3(0.9 * q, 0.58, 0), Vector3(0.86 * q, 0.16, 0), Vector3(0.42 * q, 0.0, 0)], [0.07, 0.07], 7, 1.0, 3)
			f.c(WOOD).box(Vector3(0, -0.76, 0), Vector3(0.84, 0.3, 0.6), 0.86).c(GOLD).box(Vector3(0, -0.76, 0.28), Vector3(0.36, 0.14, 0.06))
			f.at(Vector3(0, 0.36, 0.56), Vector3(0, 0, 72.0 * phase), 1.0 + 0.3 * pow(sin(phase * PI), 2.0)).c("#fff6d2").plate(CastFighters.star(0.3, 0.13), 0.08).pop().pop()
		"grp_system":
			_cog(f, Vector3(-0.24, 0.2, 0), 0.7, 8, "#8b9aa6", "#3c2c22", -45.0 * phase)		# one tooth further closes the film
			_cog(f, Vector3(0.5, -0.5, 0.16), 0.46, 7, "#e2a83a", "#3c2c22", 360.0 / 7.0 * phase)
		"pg_battle":
			_sword(f, 42.0, -0.08)
			_sword(f, -42.0, 0.1)
		"pg_lanes":
			f.c(WOOD).rod(Vector3(0, -0.96, 0), Vector3(0, 0.96, 0), 0.1, 0.08, 8)
			for i in 3:
				var q := 1 if i % 2 == 0 else -1
				f.at(Vector3(0.1 * q, 0.62 - 0.5 * i, 0.12), Vector3(0, 0, [4, -5, 3][i])).c([RED, GOLD, BLUE][i]).plate([Vector2(-0.5 * q, 0.18), Vector2(0.42 * q, 0.18), Vector2(0.72 * q, 0), Vector2(0.42 * q, -0.18), Vector2(-0.5 * q, -0.18)], 0.12).pop()
			f.c(GREEN).ball(Vector3(-0.2, -0.92, 0.1), Vector3(0.36, 0.14, 0.26), 9, 5).ball(Vector3(0.24, -0.94, 0.1), Vector3(0.3, 0.12, 0.24), 9, 5)
		"pg_formation":
			f.at(Vector3(0, -0.42, 0), Vector3(26, 0, 0))
			for i in 9: f.c("#f4dfae" if i % 2 == 0 else "#b98652").box(Vector3((i % 3 - 1) * 0.56, 0, (i / 3 - 1) * 0.56), Vector3(0.55, 0.16, 0.55))
			f.pop()
			for p: Array in [[Vector3(-0.5, -0.12, -0.2), BLUE, 0.84], [Vector3(0.52, -0.14, -0.2), GREEN, 0.84], [Vector3(0, -0.5, 0.5), RED, 1.05]]:
				f.at(p[0], Vector3.ZERO, p[2]).c(p[1]).lathe([Vector2(0, 0), Vector2(0.28, 0), Vector2(0.25, 0.12), Vector2(0.12, 0.28), Vector2(0.11, 0.5), Vector2(0.2, 0.58), Vector2(0, 0.6)], 12).ball(Vector3(0, 0.74, 0), 0.22, 12, 9).pop()
		"pg_plans":
			f.at(Vector3.ZERO, Vector3(0, -10, -6)).c("#f3dca4").plate([Vector2(-0.78, -0.58), Vector2(-0.26, -0.68), Vector2(0.26, -0.54), Vector2(0.78, -0.66), Vector2(0.78, 0.58), Vector2(0.26, 0.7), Vector2(-0.26, 0.56), Vector2(-0.78, 0.68)], 0.1).c("#8fbf62")
			f.at(Vector3(-0.4, 0.3, 0.07)).plate(_round(9, 0.24), 0.04).pop().c("#7db4d8").at(Vector3(0.44, -0.34, 0.07)).plate(_round(9, 0.2), 0.04).pop().c(INK)
			for p: Vector2 in [Vector2(-0.56, -0.36), Vector2(-0.36, -0.2), Vector2(-0.12, -0.16), Vector2(0.1, -0.02), Vector2(0.22, 0.18)]: f.ball(Vector3(p.x, p.y, 0.09), Vector3(0.065, 0.065, 0.03), 7, 4)
			f.c(RED)
			for a: float in [45.0, -45.0]: f.at(Vector3(0.46, 0.34, 0.1), Vector3(0, 0, a)).box(Vector3.ZERO, Vector3(0.42, 0.12, 0.06)).pop()
			f.pop()
		"pg_orders":
			f.at(Vector3(0, -0.06, 0), Vector3(0, -12, 3)).c(WOOD).box(Vector3.ZERO, Vector3(1.24, 1.62, 0.14)).c(PAPER).box(Vector3(0, -0.06, 0.1), Vector3(1.02, 1.34, 0.06)).c(STEEL).box(Vector3(0, 0.8, 0.12), Vector3(0.5, 0.2, 0.16)).ball(Vector3(0, 0.92, 0.12), 0.12, 9, 6)
			for i in 3:
				f.c(INK).box(Vector3(0.16, 0.34 - 0.4 * i, 0.15), Vector3(0.5, 0.09, 0.03)).c(GREEN).rod(Vector3(-0.42, 0.36 - 0.4 * i, 0.16), Vector3(-0.32, 0.25 - 0.4 * i, 0.16), 0.045).rod(Vector3(-0.32, 0.25 - 0.4 * i, 0.16), Vector3(-0.16, 0.47 - 0.4 * i, 0.16), 0.045)
			f.pop()
		"pg_recruit":
			f.at(Vector3.ZERO, Vector3(0, 0, 18)).c("#f0e0bc").sweep([Vector3(0.84, -0.3, 0), Vector3(0.3, -0.44, 0), Vector3(-0.22, -0.2, 0), Vector3(-0.48, 0.2, 0.05), Vector3(-0.62, 0.6, 0.1)], [0.08, 0.16, 0.24, 0.34, 0.48], 14, 1.0, 3)
			f.c(GOLD).at(Vector3(-0.64, 0.66, 0.11), Vector3(0, 0, 18)).ring(Vector3.ZERO, 0.48, 0.07, 18, 6).pop().at(Vector3(0.3, -0.43, 0), Vector3(0, 0, 96)).ring(Vector3.ZERO, 0.17, 0.05, 14, 5).pop().ball(Vector3(0.88, -0.29, 0), 0.12, 9, 6)
			f.c(RED).tube([Vector3(0.34, -0.3, 0.1), Vector3(0.1, 0.24, 0.2), Vector3(-0.3, 0.1, 0.3)], 0.05, 0.05, 6).pop()
		"pg_synergies":
			f.c(GOLD).at(Vector3(-0.32, 0.06, 0), Vector3(90, 0, 0)).ring(Vector3.ZERO, 0.46, 0.13, 26, 8).pop().c(BLUE).at(Vector3(0.32, -0.06, 0), Vector3(62, 0, 0)).ring(Vector3.ZERO, 0.46, 0.13, 26, 8).pop()
			f.c("#fff4c4", 0.6).at(Vector3(0.5, 0.66, 0.2)).plate(CastFighters.star(0.3, 0.1, 4), 0.1).pop().at(Vector3(-0.66, -0.64, 0.2)).plate(CastFighters.star(0.22, 0.07, 4), 0.1).pop()
		"pg_automation":
			_cog(f, Vector3(0, 0, 0), 0.66, 8, "#cf8a3a", "#3c2c22")
			var turn: Array = []
			for i in 15: turn.append(Vector3(cos(0.5 + i * 0.28) * 0.92, sin(0.5 + i * 0.28) * 0.92, 0.1))
			f.c("#4f9fd0").sweep(turn, [0.085, 0.085], 7)
			f.at(turn[14], Vector3(0, 0, rad_to_deg(0.5 + 14 * 0.28))).plate([Vector2(-0.26, 0), Vector2(0.26, 0), Vector2(0, 0.38)], 0.16).pop()
		"pg_events":
			f.c(GOLD).lathe([Vector2(0, 0.74), Vector2(0.3, 0.72), Vector2(0.32, 0.56)], 14).c("#e2513a", 0.25).lathe([Vector2(0.3, 0.58), Vector2(0.62, 0.34), Vector2(0.7, 0.0), Vector2(0.62, -0.32), Vector2(0.3, -0.54)], 14)
			for i in 7: f.at(Vector3.ZERO, Vector3(0, 360.0 / 7 * i + 12, 0)).c("#ffcf6a", 0.35).sweep([Vector3(0, 0.56, 0.32), Vector3(0, 0.33, 0.63), Vector3(0, 0.0, 0.71), Vector3(0, -0.31, 0.63), Vector3(0, -0.52, 0.32)], [0.035, 0.035], 5, 1.0, 2).pop()
			f.c(GOLD).lathe([Vector2(0.32, -0.52), Vector2(0.3, -0.66), Vector2(0, -0.68)], 14).c(INK).rod(Vector3(0, 0.72, 0), Vector3(0, 0.98, 0), 0.05).c(RED)
			for i in 3: f.rod(Vector3(-0.12 + 0.12 * i, -0.66, 0.1), Vector3(-0.14 + 0.14 * i, -1.0, 0.1), 0.05, 0.03)
		"pg_wayside":
			f.at(Vector3(0, -0.2, 0), Vector3(16, 0, -6)).c("#8a5a34").lathe([Vector2(0, -0.04), Vector2(1.0, -0.1), Vector2(1.02, 0.0), Vector2(0.56, 0.1)], 22).c("#9d6a3e").lathe([Vector2(0.56, 0.06), Vector2(0.5, 0.46), Vector2(0.3, 0.72), Vector2(0, 0.66)], 16).c(RED).lathe([Vector2(0.585, 0.08), Vector2(0.555, 0.28)], 18, false)
			f.at(Vector3(0.44, 0.24, 0.3), Vector3(0, 20, -24)).c("#f6f0dc").plate([Vector2(0, 0), Vector2(-0.18, 0.34), Vector2(-0.06, 0.86), Vector2(0.16, 0.56), Vector2(0.14, 0.2)], 0.06).pop().pop()
		"pg_realms":
			f.c("#8a6a4c").rock(Vector3(0, -0.56, 0), Vector3(0.72, 0.42, 0.56), 0.14, 9).c("#78b84a").ball(Vector3(0, -0.24, 0), Vector3(0.86, 0.18, 0.66), 14, 6)
			f.c("#9aa7b2").lathe([Vector2(0.52, -0.2), Vector2(0.24, 0.42), Vector2(0, 0.86)], 7, false, Vector3(-0.18, 0, -0.1)).c("#ffffff").lathe([Vector2(0.25, 0.42), Vector2(0.13, 0.64), Vector2(0, 0.9)], 7, false, Vector3(-0.18, 0, -0.1))
			f.c(WOOD).rod(Vector3(0.46, -0.16, 0.24), Vector3(0.46, 0.1, 0.24), 0.07).c("#4c9a3c").lathe([Vector2(0.3, 0.04), Vector2(0, 0.62)], 8, false, Vector3(0.46, 0, 0.24))
		"pg_expeditions":
			f.c("#b06a38").box(Vector3(0, -0.14, 0), Vector3(1.16, 1.24, 0.66), 0.9).c("#c98048").at(Vector3(0, 0.36, 0.06)).ball(Vector3.ZERO, Vector3(0.6, 0.34, 0.42), 14, 8).pop().box(Vector3(0, -0.42, 0.4), Vector3(0.72, 0.5, 0.2)).c(GOLD).box(Vector3(-0.24, 0.0, 0.42), Vector3(0.13, 0.22, 0.08)).box(Vector3(0.24, 0.0, 0.42), Vector3(0.13, 0.22, 0.08))
			f.c("#4f8fc0").at(Vector3(0, 0.84, 0), Vector3(0, 0, 90)).lathe([Vector2(0, -0.66), Vector2(0.22, -0.66), Vector2(0.22, 0.66), Vector2(0, 0.66)], 12, false).pop().c("#7a4a2c")
			for q: int in [-1, 1]: f.box(Vector3(0.36 * q, 0.84, 0), Vector3(0.1, 0.48, 0.48)).sweep([Vector3(0.56 * q, 0.4, -0.1), Vector3(0.8 * q, 0.0, -0.1), Vector3(0.6 * q, -0.6, -0.1)], [0.07, 0.07], 6, 1.0, 2)
		"pg_mining":
			f.at(Vector3(0.02, 0, 0), Vector3(0, 0, -40)).c(WOOD).rod(Vector3(0, -1.0, 0), Vector3(0, 0.72, 0), 0.09, 0.1, 8).c(STEEL).sweep([Vector3(-0.84, 0.3, 0), Vector3(-0.5, 0.62, 0), Vector3(0, 0.76, 0), Vector3(0.5, 0.62, 0), Vector3(0.84, 0.3, 0)], [0.03, 0.12, 0.16, 0.12, 0.03], 7, 1.0, 2).c(DARK).box(Vector3(0, 0.74, 0), Vector3(0.28, 0.36, 0.3)).pop()
			f.c("#56c8b4", 0.2).crystal(Vector3(0.56, -0.92, 0.2), 0.62, 0.24, Vector3(0, 0, -6), 6).c("#82dccb", 0.25).crystal(Vector3(0.24, -0.9, 0.3), 0.4, 0.16, Vector3(0, 0, 22), 5)
		"pg_restoration":
			f.c("#e8e0cf").box(Vector3(0, -0.84, 0), Vector3(1.1, 0.22, 0.9)).lathe([Vector2(0.46, -0.74), Vector2(0.36, -0.62), Vector2(0.34, 0.3)], 12, false)
			for i in 8: f.at(Vector3.ZERO, Vector3(0, 45 * i + 10, 0)).c("#c9bfaa").box(Vector3(0, -0.16, 0.33), Vector3(0.07, 0.9, 0.05)).pop()
			f.c("#e8e0cf").lathe([Vector2(0.34, 0.3), Vector2(0.52, 0.44), Vector2(0.54, 0.6), Vector2(0, 0.6)], 12, false).c("#6fae48").sweep([Vector3(-0.3, -0.7, 0.34), Vector3(0.3, -0.34, 0.36), Vector3(-0.26, 0.04, 0.38), Vector3(0.24, 0.4, 0.5), Vector3(0.1, 0.76, 0.3)], [0.05, 0.04], 6, 1.0, 4)
			for p: Array in [[Vector3(0.34, -0.32, 0.42), -60], [Vector3(-0.32, 0.04, 0.44), 60], [Vector3(0.1, 0.74, 0.3), 24], [Vector3(0.08, 0.74, 0.3), -36]]: f.at(p[0], Vector3(0, 0, p[1])).c("#86c94f").plate([Vector2(0, 0), Vector2(-0.14, 0.2), Vector2(0, 0.46), Vector2(0.14, 0.2)], 0.06).pop()
		"pg_codex":
			f.at(Vector3(0, -0.2, 0), Vector3(-26, 0, 0))
			for q: int in [-1, 1]:
				f.at(Vector3(0.02 * q, 0, 0), Vector3(0, -16 * q, 0)).c("#8a4b9a").box(Vector3(0.46 * q, 0, -0.08), Vector3(0.94, 1.3, 0.08)).c(PAPER).box(Vector3(0.43 * q, 0, 0.02), Vector3(0.84, 1.18, 0.13)).c("#a08a6a")
				for i in 4: f.box(Vector3(0.45 * q, 0.34 - 0.2 * i, 0.1), Vector3(0.56, 0.06, 0.02))
				f.pop()
			f.pop()
			f.at(Vector3(0.36, 0.34, 0.5), Vector3(0, 0, 0)).c("#bfe6f4").plate(_round(18, 0.32), 0.05).c(GOLD).at(Vector3.ZERO, Vector3(90, 0, 0)).ring(Vector3.ZERO, 0.36, 0.075, 20, 6).pop().c(WOOD).rod(Vector3(0.26, -0.28, 0), Vector3(0.58, -0.66, 0), 0.09).pop()
		"pg_achievements":
			for q: int in [-1, 1]: f.at(Vector3(0.22 * q, 0.5, -0.06), Vector3(0, 0, 18 * q)).c(BLUE if q < 0 else "#64a8dc").plate([Vector2(-0.2, -0.5), Vector2(0.2, -0.5), Vector2(0.2, 0.5), Vector2(-0.2, 0.5)], 0.08).pop()
			f.at(Vector3(0, -0.32, 0.06), Vector3(90, 0, 0)).c(GOLD).lathe([Vector2(0, -0.1), Vector2(0.58, -0.1), Vector2(0.64, 0), Vector2(0.58, 0.1), Vector2(0.48, 0.1), Vector2(0.46, 0.06), Vector2(0, 0.06)], 24, false).pop().at(Vector3(0, -0.32, 0.17)).c("#fff0b0").plate(CastFighters.star(0.38, 0.17), 0.08).pop()
		"pg_profile":
			f.at(Vector3.ZERO, Vector3(0, -12, 0)).c(GOLD).box(Vector3.ZERO, Vector3(1.4, 1.66, 0.16)).c("#8ec3dc").box(Vector3(0, 0, 0.08), Vector3(1.14, 1.4, 0.08)).c("#e6b184").ball(Vector3(0, 0.2, 0.18), Vector3(0.3, 0.34, 0.12), 14, 9).c("#6a4128").ball(Vector3(0, 0.38, 0.17), Vector3(0.34, 0.24, 0.13), 14, 8).c("#4f9a4a").ball(Vector3(0, -0.62, 0.14), Vector3(0.5, 0.48, 0.13), 14, 8, 0.0).pop()
		"pg_statistics":
			f.at(Vector3(0, -0.1, 0), Vector3(8, -24, 0))
			for i in 4: f.c([BLUE, GREEN, GOLD, RED][i]).box(Vector3(-0.63 + 0.42 * i, -0.72 + [0.5, 0.78, 0.66, 1.6][i] * 0.5 + 0.02, 0), Vector3(0.34, [0.5, 0.78, 0.66, 1.6][i], 0.4))
			f.c(WOOD).box(Vector3(0, -0.78, 0), Vector3(1.84, 0.14, 0.62)).pop()
		"pg_themes":
			f.at(Vector3.ZERO, Vector3(0, 0, 8)).c("#d9a566").plate([Vector2(0.9, 0.1), Vector2(0.74, 0.5), Vector2(0.3, 0.74), Vector2(-0.3, 0.72), Vector2(-0.78, 0.4), Vector2(-0.92, -0.06), Vector2(-0.74, -0.46), Vector2(-0.3, -0.7), Vector2(0.06, -0.66), Vector2(0.14, -0.42), Vector2(0.34, -0.2), Vector2(0.7, -0.16)], 0.16)
			for p: Array in [[Vector2(-0.56, 0.12), RED], [Vector2(-0.22, 0.44), GOLD], [Vector2(0.24, 0.44), GREEN], [Vector2(0.58, 0.18), BLUE], [Vector2(-0.4, -0.32), "#8a5fc0"]]: f.c(p[1]).ball(Vector3(p[0].x, p[0].y, 0.1), Vector3(0.17, 0.16, 0.08), 10, 6)
			f.pop().at(Vector3(0.4, -0.3, 0.26), Vector3(0, 0, 38)).c(WOOD).rod(Vector3(0, -0.72, 0), Vector3(0, 0.2, 0), 0.05, 0.07, 7).c(STEEL).rod(Vector3(0, 0.2, 0), Vector3(0, 0.36, 0), 0.09, 0.09, 8).c(RED).rod(Vector3(0, 0.36, 0), Vector3(0, 0.72, 0), 0.11, 0.01, 8).pop()
		"pg_packs":
			f.at(Vector3(0, -0.16, 0), Vector3(14, -28, 0)).c("#3f8fbf").box(Vector3(0, -0.18, 0), Vector3(1.2, 0.96, 1.0)).c("#58a9d8").box(Vector3(0, 0.38, 0), Vector3(1.34, 0.28, 1.12)).c(GOLD).box(Vector3(0, -0.18, 0.5), Vector3(0.24, 0.96, 0.06)).box(Vector3(0, 0.38, 0), Vector3(0.26, 0.31, 1.17)).box(Vector3(0.6, -0.18, 0), Vector3(0.06, 0.96, 0.24)).box(Vector3(0, 0.38, 0), Vector3(1.38, 0.31, 0.26))
			for q: int in [-1, 1]: f.at(Vector3(0.26 * q, 0.72, 0), Vector3(90, 0, 0)).at(Vector3.ZERO, Vector3(0, 30 * q, 0), Vector3(1.0, 1.0, 0.7)).ring(Vector3.ZERO, 0.22, 0.08, 14, 6).pop().pop()
			f.pop()
		"pg_mods":
			f.at(Vector3(-0.1, -0.14, 0), Vector3(0, -14, -8)).c("#62b06a").box(Vector3.ZERO, Vector3(1.16, 1.16, 0.3)).ball(Vector3(0, 0.72, 0), Vector3(0.24, 0.24, 0.15), 14, 8).ball(Vector3(0.72, 0, 0), Vector3(0.24, 0.24, 0.15), 14, 8).c("#2f6a3c").ball(Vector3(-0.5, 0, 0.13), Vector3(0.22, 0.22, 0.05), 14, 5).ball(Vector3(0, -0.5, 0.13), Vector3(0.22, 0.22, 0.05), 14, 5).pop()
		"pg_practice":
			for i in 4: f.at(Vector3(-0.1, 0.12, 0.07 * i)).c(["#fbf1d6", RED, "#fbf1d6", RED][i]).plate(_round(24, [0.82, 0.62, 0.4, 0.19][i]), 0.1).pop()
			f.c(WOOD).rod(Vector3(-0.5, -0.4, -0.16), Vector3(-0.72, -1.0, -0.1), 0.08).rod(Vector3(0.3, -0.4, -0.16), Vector3(0.52, -1.0, -0.1), 0.08)
			f.c("#7a4a2c").rod(Vector3(-0.1, 0.12, 0.2), Vector3(0.74, 0.74, 0.7), 0.05).c(GOLD).at(Vector3(0.74, 0.74, 0.7), Vector3(0, 0, -50)).plate([Vector2(-0.16, -0.24), Vector2(0, -0.1), Vector2(0.16, -0.24), Vector2(0.16, 0.1), Vector2(0, 0.24), Vector2(-0.16, 0.1)], 0.06).pop()
		"pg_updates":
			var ring := 15.0 * sin(phase * TAU)
			f.at(Vector3(0, 0.82, 0), Vector3(0, 0, ring)).at(Vector3(0, -0.82, 0)).at(Vector3.ZERO, Vector3(0, 0, 10)).c(GOLD).lathe([Vector2(0, 0.72), Vector2(0.24, 0.66), Vector2(0.44, 0.3), Vector2(0.52, -0.24), Vector2(0.78, -0.56), Vector2(0.74, -0.66), Vector2(0, -0.6)], 18).c("#c98a24").lathe([Vector2(0.55, -0.24), Vector2(0.6, -0.33)], 18).ball(Vector3(-0.26 * sin(phase * TAU + 0.9) + 0.26 * sin(0.9), -0.7, 0), 0.18, 10, 7).at(Vector3(0, 0.82, 0), Vector3(90, 0, 0)).ring(Vector3.ZERO, 0.14, 0.06, 14, 6).pop().pop().pop().pop()
		"pg_account":
			f.at(Vector3.ZERO, Vector3(0, 0, 40)).c(GOLD).at(Vector3(0, 0.56, 0), Vector3(90, 0, 0)).ring(Vector3.ZERO, 0.34, 0.12, 22, 8).pop().rod(Vector3(0, 0.2, 0), Vector3(0, -0.96, 0), 0.11, 0.11, 10).box(Vector3(0.22, -0.84, 0), Vector3(0.34, 0.15, 0.16)).box(Vector3(0.18, -0.56, 0), Vector3(0.26, 0.15, 0.16)).c(RED, 0.2).ball(Vector3(0, 0.56, 0), Vector3(0.16, 0.16, 0.1), 10, 7).pop()
		"pg_help":
			f.at(Vector3(0, 0.1 * absf(sin(phase * TAU)), 0), Vector3(0, 28.0 * sin(phase * TAU), 7.0 * sin(phase * TAU)))
			f.c("#4f9fd0").at(Vector3(0, 0.12, 0), Vector3(90, 0, 0)).lathe([Vector2(0, -0.12), Vector2(0.78, -0.12), Vector2(0.84, 0), Vector2(0.78, 0.12), Vector2(0, 0.12)], 28, false).pop().at(Vector3(-0.42, -0.62, 0)).plate([Vector2(-0.18, 0.3), Vector2(0.3, 0.1), Vector2(-0.3, -0.36)], 0.2).pop()
			f.c("#ffffff", 0.2).sweep([Vector3(-0.27, 0.34, 0.16), Vector3(-0.14, 0.58, 0.16), Vector3(0.16, 0.58, 0.16), Vector3(0.28, 0.34, 0.16), Vector3(0.02, 0.1, 0.16), Vector3(0, -0.1, 0.16)], [0.085, 0.085], 7, 1.0, 4).ball(Vector3(0, -0.34, 0.16), 0.11, 10, 7).pop()
		"pg_gate":
			f.c("#b3aa9b").box(Vector3(-0.66, -0.16, 0), Vector3(0.44, 1.5, 0.5), 0.9).box(Vector3(0.66, -0.16, 0), Vector3(0.44, 1.5, 0.5), 0.9).box(Vector3(0, 0.38, 0), Vector3(1.0, 0.34, 0.4)).c("#d2603a")
			for q: int in [-1, 1]: f.lathe([Vector2(0.38, 0.56), Vector2(0, 1.02)], 8, false, Vector3(0.66 * q, 0, 0))
			f.c(WOOD).box(Vector3(0, -0.36, 0.02), Vector3(0.92, 1.12, 0.2)).c(DARK).box(Vector3(0, -0.14, 0.14), Vector3(0.92, 0.1, 0.05)).box(Vector3(0, -0.6, 0.14), Vector3(0.92, 0.1, 0.05)).c(GOLD).ball(Vector3(0.12, -0.36, 0.16), 0.08, 8, 6)
		"pg_damage":
			f.c("#ffb13a", 0.3).plate(CastFighters.star(1.0, 0.56, 9), 0.12).at(Vector3(0, 0, 0.1)).c("#e2513a", 0.2).plate(CastFighters.star(0.72, 0.42, 9), 0.12).pop()
			f.at(Vector3(0, 0, 0.3), Vector3.ZERO, 0.72)
			_sword(f, -40.0, 0.0)
			f.pop()
	return f
