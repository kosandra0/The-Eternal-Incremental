class_name CastIcons
extends RefCounted
## Small models rendered to interface icons: currencies, navigation, skills, equipment slots and relics.
## Every icon has its own silhouette, so none of them depends on colour alone.

const GOLD := "#e2ad3c"
const WOOD := "#8a6242"
const STEEL := "#b4bec4"
const PAPER := "#f6ead0"
const INK := "#4a372b"

static func ids() -> Array:
	return ["coins", "gems", "fighter_xp", "training_manuals", "timber", "stone", "iron", "arcane_dust", "essence", "boss_sigils", "relic_fragments", "endless_tokens",
		"survival_marks", "challenge_tokens", "renewal_seeds", "ancient_sigils", "eternal_essence", "contract_seals", "rift_shards", "chronal_marks", "star_charts", "eternal_sigils", "crucible_embers", "festival_ribbons",
		"nav_fighters", "nav_formation", "nav_upgrades", "nav_buildings", "nav_headquarters", "nav_research", "nav_items", "nav_modes", "nav_prestige", "nav_journal", "nav_settings",
		"skill_rally", "skill_star", "skill_mend", "slot_weapon", "slot_armour", "slot_helmet", "slot_gloves", "slot_ring", "slot_amulet",
		"REL-01", "REL-02", "REL-03", "REL-04", "REL-05", "REL-06", "REL-07", "REL-08", "REL-09", "REL-10", "REL-11", "REL-12",
		"REL-13", "REL-14", "REL-15", "REL-16", "REL-17", "REL-18", "REL-19", "REL-20", "REL-21", "REL-22", "REL-23", "REL-24"]


static func _coin(f: Forge, p: Vector3, r: float, k: Variant, mark: Array) -> void:
	f.at(p, Vector3(90, 0, 0)).c(k).lathe([Vector2(0, -0.1), Vector2(r * 0.92, -0.1), Vector2(r, 0), Vector2(r * 0.92, 0.1), Vector2(r * 0.8, 0.1), Vector2(r * 0.78, 0.06), Vector2(0, 0.06)], 18, false).pop()
	f.at(p + Vector3(0, 0, 0.1)).c(Color(k).lightened(0.35)).plate(mark, 0.08).pop()


static func _book(f: Forge, k: Variant, mark: Variant) -> void:
	f.at(Vector3.ZERO, Vector3(0, -22, 8))
	f.c(PAPER).box(Vector3(0.04, 0, 0), Vector3(1.12, 1.5, 0.3)).c(k).box(Vector3(0, 0, 0.18), Vector3(1.24, 1.64, 0.09)).box(Vector3(0, 0, -0.18), Vector3(1.24, 1.64, 0.09)).box(Vector3(-0.6, 0, 0), Vector3(0.1, 1.64, 0.42))
	f.at(Vector3(0.05, 0.05, 0.26)).c(mark).plate(CastFighters.star(0.36, 0.16), 0.06).pop().pop()


static func _ring(f: Forge, k: Variant, gem: Variant) -> void:
	f.at(Vector3(0, -0.15, 0), Vector3(80, 0, 0)).c(k).ring(Vector3.ZERO, 0.56, 0.13, 20, 6).pop()
	f.c(gem, 0.15).at(Vector3(0, 0.62, 0)).lathe([Vector2(0, -0.26), Vector2(0.3, 0.05), Vector2(0.18, 0.24), Vector2(0, 0.24)], 6, false).pop()


static func build(id: String) -> Forge:
	var f := Forge.new(hash(id))
	f.jitter = 0.02
	match id:
		"coins":
			_coin(f, Vector3(0.28, -0.22, -0.25), 0.62, "#c98f2c", CastFighters.star(0.3, 0.14))
			_coin(f, Vector3(-0.14, 0.12, 0.1), 0.76, GOLD, CastFighters.star(0.4, 0.18))
		"gems":
			f.at(Vector3.ZERO, Vector3(10, 20, 0)).c("#5fc0a8", 0.12).lathe([Vector2(0, -0.85), Vector2(0.78, 0.18), Vector2(0.5, 0.58), Vector2(0, 0.58)], 8, false).pop()
		"fighter_xp":
			f.c("#e0a83c").plate(CastFighters.star(0.95, 0.42), 0.3)
			f.at(Vector3(0, 0, 0.2)).c("#fff0b8").plate(CastFighters.star(0.5, 0.22), 0.1).pop()
		"contract_seals":
			f.at(Vector3(0, 0.12, 0), Vector3(0, -14, 6)).c(PAPER).plate([Vector2(-0.52, -0.5), Vector2(0.52, -0.5), Vector2(0.52, 0.8), Vector2(-0.52, 0.8)], 0.1).c(INK)
			for i in 3: f.box(Vector3(0, 0.56 - 0.2 * i, 0.07), Vector3(0.72 - 0.16 * i, 0.06, 0.03))
			f.pop().at(Vector3(0.18, -0.42, 0.2)).c("#b23f36").at(Vector3.ZERO, Vector3(90, 0, 0)).lathe([Vector2(0, -0.1), Vector2(0.44, -0.08), Vector2(0.47, 0.02), Vector2(0.36, 0.08), Vector2(0.33, 0.05), Vector2(0, 0.05)], 14).pop()
			f.at(Vector3(0, 0, 0.1)).c("#e8776a").plate(Figure.star(0.27, 0.12), 0.08).pop().pop()
		"festival_ribbons":
			for q: int in [-1, 1]: f.at(Vector3(0.2 * q, -0.5, -0.06), Vector3(0, 0, 14 * q)).c("#b8452f" if q < 0 else "#d8683f").plate([Vector2(-0.19, 0.4), Vector2(-0.19, -0.42), Vector2(0, -0.26), Vector2(0.19, -0.42), Vector2(0.19, 0.4)], 0.07).pop()
			for i in 14: f.at(Vector3(0, 0.2, 0), Vector3(0, 0, i * 360.0 / 14)).at(Vector3(0, 0.44, 0), Vector3(16, 0, 0)).c("#d8573a" if i % 2 == 0 else "#f0c25a").plate([Vector2(-0.13, -0.16), Vector2(0.13, -0.16), Vector2(0.17, 0.16), Vector2(0, 0.24), Vector2(-0.17, 0.16)], 0.08).pop().pop()
			f.at(Vector3(0, 0.2, 0.08), Vector3(90, 0, 0)).c(PAPER).lathe([Vector2(0, -0.08), Vector2(0.38, -0.08), Vector2(0.42, 0), Vector2(0.36, 0.07), Vector2(0, 0.07)], 18, false).pop()
			f.at(Vector3(0, 0.2, 0.17)).c(GOLD).plate(CastFighters.star(0.27, 0.12), 0.06).pop()
		"rift_shards":
			f.c("#8b5fd0", 0.3).crystal(Vector3(-0.1, -0.85, 0), 1.7, 0.36, Vector3(0, 0, -8), 6).c("#b892f0", 0.4).crystal(Vector3(0.34, -0.8, 0.14), 1.05, 0.24, Vector3(0, 0, 26), 5).crystal(Vector3(-0.46, -0.78, 0.12), 0.85, 0.2, Vector3(0, 0, -34), 5)
		"chronal_marks":
			f.at(Vector3.ZERO, Vector3(90, 0, 0)).c("#58a8a8").lathe([Vector2(0, -0.12), Vector2(0.8, -0.12), Vector2(0.88, 0), Vector2(0.8, 0.1), Vector2(0, 0.1)], 24, false).c(GOLD).ring(Vector3(0, 0.04, 0), 0.8, 0.09, 26, 6).pop().c(PAPER)
			for i in 12: f.at(Vector3.ZERO, Vector3(0, 0, 30 * i)).box(Vector3(0, 0.6, 0.12), Vector3(0.06, 0.16 if i % 3 == 0 else 0.08, 0.05)).pop()
			f.c("#fff6dc").rod(Vector3(0, 0, 0.16), Vector3(0, 0.46, 0.16), 0.055, 0.02).rod(Vector3(0, 0, 0.16), Vector3(0.32, -0.12, 0.16), 0.055, 0.02).c(GOLD).ball(Vector3(0, 0, 0.18), 0.09, 8, 5)
		"star_charts":
			f.at(Vector3.ZERO, Vector3(0, -12, 7)).c("#3a4478").plate([Vector2(-0.8, -0.56), Vector2(0.8, -0.56), Vector2(0.8, 0.56), Vector2(-0.8, 0.56)], 0.08).c("#e8d8a8")
			for q: int in [-1, 1]: f.rod(Vector3(0.82 * q, -0.68, 0.04), Vector3(0.82 * q, 0.68, 0.04), 0.13, 0.13, 10).c(GOLD).ball(Vector3(0.82 * q, 0.72, 0.04), 0.1, 7, 5).ball(Vector3(0.82 * q, -0.72, 0.04), 0.1, 7, 5).c("#e8d8a8")
			var pts := [Vector3(-0.5, -0.28, 0.08), Vector3(-0.2, 0.26, 0.08), Vector3(0.16, -0.06, 0.08), Vector3(0.5, 0.3, 0.08)]
			f.c("#9fb4ec", 0.3).sweep(pts, [0.02, 0.02], 4)
			for p: Vector3 in pts: f.at(p + Vector3(0, 0, 0.03)).c("#ffe59a", 0.4).plate(Figure.star(0.17, 0.07), 0.06).pop()
			f.pop()
		"eternal_sigils":
			f.at(Vector3.ZERO, Vector3(90, 0, 0)).c(GOLD).ring(Vector3.ZERO, 0.8, 0.1, 28, 6).pop().c("#f3e3ff", 0.35)
			var loop: Array = []
			for i in 25: loop.append(Vector3(sin(TAU * i / 24.0) * 0.56, sin(TAU * i / 12.0) * 0.27, 0.06 * cos(TAU * i / 24.0)))
			f.c("#b08ae8", 0.3).sweep(loop, [0.1, 0.1], 7)
			for i in 4: f.at(Vector3.ZERO, Vector3(0, 0, 90 * i)).at(Vector3(0, 0.8, 0.08)).c("#fff0b8").plate([Vector2(0, 0.17), Vector2(-0.11, 0), Vector2(0, -0.17), Vector2(0.11, 0)], 0.1).pop().pop()
		"crucible_embers":
			f.c("#6b5a50").lathe([Vector2(0, -0.8), Vector2(0.38, -0.78), Vector2(0.62, -0.3), Vector2(0.68, 0.0), Vector2(0.76, 0.02), Vector2(0.76, 0.14), Vector2(0.6, 0.14), Vector2(0.5, 0.0), Vector2(0, 0.0)], 14).c("#ff8a3a", 0.8).lathe([Vector2(0.58, 0.06), Vector2(0, 0.12)], 12).c("#ffc45a", 0.9)
			for i in 3: f.sweep([Vector3(-0.3 + 0.3 * i, 0.04, 0.08), Vector3(-0.38 + 0.36 * i, 0.4, 0.08), Vector3(-0.22 + 0.24 * i, 0.72 + 0.16 * (i % 2), 0.04)], [0.12, 0.17, 0.01], 8, 0.8, 3)
		"training_manuals": _book(f, "#a8483a", GOLD)
		"nav_journal": _book(f, "#4f7d58", PAPER)
		"timber":
			for i in 3:
				var p: Vector3 = [Vector3(-0.36, -0.36, 0), Vector3(0.36, -0.36, 0), Vector3(0, 0.26, 0)][i]
				f.at(p, Vector3(82, 24, 0)).c(WOOD).lathe([Vector2(0.36, -0.7), Vector2(0.36, 0.7)], 9).c("#e4c48e").lathe([Vector2(0.36, 0.7), Vector2(0.2, 0.71), Vector2(0, 0.71)], 9, false).c("#b98a58").lathe([Vector2(0.2, 0.72), Vector2(0.13, 0.72)], 9, false).pop()
		"stone":
			f.c("#a49c8e").rock(Vector3(-0.2, -0.1, 0), Vector3(0.68, 0.56, 0.5), 0.16, 7).c("#8d8578").rock(Vector3(0.5, -0.36, 0.2), Vector3(0.4, 0.34, 0.36), 0.16, 6)
		"iron":
			for i in 3:
				var p: Vector3 = [Vector3(-0.42, -0.36, 0), Vector3(0.44, -0.36, 0), Vector3(0, 0.16, 0)][i]
				f.at(p, Vector3(16, 28, 0)).c("#8794a0" if i < 2 else "#a4b0ba").box(Vector3.ZERO, Vector3(0.74, 0.42, 1.0), 0.72).pop()
		"arcane_dust":
			f.c("#8a6fc0").lathe([Vector2(0, -0.8), Vector2(0.62, -0.7), Vector2(0.7, -0.2), Vector2(0.34, 0.3), Vector2(0.44, 0.52)], 10).c(GOLD).ring(Vector3(0, 0.27, 0), 0.36, 0.08, 14, 5)
			f.at(Vector3(0.1, 0.8, 0.1)).c("#f3e0ff", 0.6).plate(CastFighters.star(0.32, 0.1, 4), 0.1).pop().at(Vector3(-0.5, 0.5, 0.2)).plate(CastFighters.star(0.2, 0.06, 4), 0.08).pop()
		"essence":
			f.c("#d8e8dc").lathe([Vector2(0, -0.8), Vector2(0.62, -0.62), Vector2(0.7, -0.1), Vector2(0.24, 0.42), Vector2(0.24, 0.66)], 11).c("#7fcf9a", 0.3).lathe([Vector2(0.72, -0.5), Vector2(0.74, -0.08), Vector2(0.5, 0.12)], 11).c(WOOD).lathe([Vector2(0.27, 0.6), Vector2(0.24, 0.9), Vector2(0, 0.92)], 8, false)
		"boss_sigils":
			f.c("#a8433a").plate([Vector2(-0.7, 0.75), Vector2(0, 0.95), Vector2(0.7, 0.75), Vector2(0.62, -0.25), Vector2(0, -0.95), Vector2(-0.62, -0.25)], 0.22)
			f.at(Vector3(0, 0.12, 0.16)).c("#f7e6c4").ball(Vector3(0, 0.08, 0), Vector3(0.36, 0.34, 0.14), 9, 6).box(Vector3(0, -0.24, 0), Vector3(0.34, 0.22, 0.16)).c(INK).ball(Vector3(-0.14, 0.05, 0.12), Vector3(0.1, 0.11, 0.05), 6, 4).ball(Vector3(0.14, 0.05, 0.12), Vector3(0.1, 0.11, 0.05), 6, 4).pop()
		"relic_fragments":
			f.c("#c98f5a").plate([Vector2(-0.8, 0.1), Vector2(-0.3, 0.8), Vector2(0.1, 0.35), Vector2(-0.08, 0), Vector2(-0.3, -0.5)], 0.24)
			f.at(Vector3(0.2, -0.05, 0)).c("#b87e4c").plate([Vector2(0.0, 0.1), Vector2(0.14, 0.42), Vector2(0.68, 0.3), Vector2(0.5, -0.6), Vector2(-0.24, -0.7)], 0.24).pop()
			f.c("#5fb8a8", 0.4).at(Vector3(-0.28, 0.2, 0.14)).plate(CastFighters.star(0.17, 0.08, 4), 0.06).pop().at(Vector3(0.44, -0.12, 0.14)).plate(CastFighters.star(0.17, 0.08, 4), 0.06).pop()
		"endless_tokens":
			f.c("#4f86a8")
			for q in [-1, 1]: f.at(Vector3(0.44 * q, 0, 0), Vector3(90, 0, 0)).ring(Vector3.ZERO, 0.42, 0.15, 18, 6).pop()
		"survival_marks":
			f.c("#c4623a").plate([Vector2(-0.72, 0.78), Vector2(0.72, 0.78), Vector2(0.72, 0), Vector2(0, -0.92), Vector2(-0.72, 0)], 0.2)
			f.at(Vector3(0, 0.12, 0.14)).c("#fff0d0").ring(Vector3.ZERO, 0.02, 0.02, 3, 3).at(Vector3.ZERO, Vector3(90, 0, 0)).ring(Vector3.ZERO, 0.42, 0.07, 16, 5).pop().rod(Vector3.ZERO, Vector3(0, 0.3, 0.02), 0.05).rod(Vector3.ZERO, Vector3(0.2, -0.1, 0.02), 0.05).pop()
		"challenge_tokens":
			_coin(f, Vector3.ZERO, 0.88, "#7a6cae", [Vector2(-0.12, 0.5), Vector2(0.12, 0.5), Vector2(0.12, 0.12), Vector2(0.5, 0.12), Vector2(0.5, -0.12), Vector2(0.12, -0.12), Vector2(0.12, -0.5), Vector2(-0.12, -0.5), Vector2(-0.12, -0.12), Vector2(-0.5, -0.12), Vector2(-0.5, 0.12), Vector2(-0.12, 0.12)])
		"renewal_seeds":
			f.c("#a8703e").ball(Vector3(0, -0.35, 0), Vector3(0.5, 0.56, 0.42), 10, 8).c("#c8925a").ball(Vector3(-0.12, -0.25, 0.25), Vector3(0.2, 0.28, 0.2), 7, 5)
			f.c("#6aa04a").rod(Vector3(0, 0.1, 0), Vector3(0, 0.5, 0), 0.07)
			for q in [-1, 1]: f.at(Vector3(0, 0.45, 0), Vector3(0, 90, 0)).at(Vector3.ZERO, Vector3(38 * q, 0, 0)).leaf(0.75, 0.46, 0.2, 5).pop().pop()
		"nav_prestige":
			f.c("#7a5c3e").rod(Vector3(0, -0.9, 0), Vector3(0, 0, 0), 0.17, 0.12).c("#eba7b0").ball(Vector3(0, 0.3, 0), Vector3(0.72, 0.56, 0.5), 9, 7).c("#f6c4c8").ball(Vector3(-0.38, 0.12, 0.2), Vector3(0.36, 0.32, 0.3), 8, 5).ball(Vector3(0.4, 0.2, 0.2), Vector3(0.34, 0.32, 0.3), 8, 5).c("#6aa04a").ball(Vector3(0, -0.92, 0), Vector3(0.62, 0.14, 0.4), 8, 4)
		"ancient_sigils":
			f.c("#8f9a90").rock(Vector3.ZERO, Vector3(0.74, 0.92, 0.24), 0.08, 8)
			f.at(Vector3(0, 0, 0.27)).c("#7fe0c0", 0.6).plate(CastFighters.star(0.5, 0.17, 6), 0.06).pop()
		"eternal_essence":
			f.c("#f7dc8a", 0.45).ball(Vector3.ZERO, 0.42, 12, 9).c("#fff6da", 0.7).ball(Vector3(0, 0.06, 0.24), 0.24, 9, 6)
			for a: float in [25.0, -35.0]: f.at(Vector3.ZERO, Vector3(18, 0, a)).c(GOLD, 0.2).ring(Vector3.ZERO, 0.84, 0.055, 26, 5).pop()
		"nav_fighters", "slot_helmet":
			var k := "#8fa0ac" if id == "slot_helmet" else "#5f8f5a"
			f.at(Vector3(0, -0.15, 0), Vector3(0, -24, 0)).c(k).ball(Vector3(0, 0.1, 0), Vector3(0.68, 0.74, 0.7), 11, 8, -0.4).c(GOLD).ring(Vector3(0, -0.14, 0), 0.69, 0.08, 16, 5).c(INK).box(Vector3(0, -0.12, 0.64), Vector3(0.68, 0.2, 0.12)).c(k).box(Vector3(0, -0.24, 0.72), Vector3(0.16, 0.54, 0.1))
			f.c("#c8553a").tube([Vector3(0, 0.8, 0.3), Vector3(0, 1.04, -0.1), Vector3(0, 0.82, -0.6), Vector3(0, 0.3, -0.86)], 0.17, 0.08, 6).pop()
		"nav_formation":
			for i in 9:
				f.c(["#c8653a", "#e7d6b2", "#5c8a4a"][(i * 2 + i / 3) % 3]).box(Vector3((i % 3 - 1) * 0.58, (1 - i / 3) * 0.58, 0), Vector3(0.48, 0.48, 0.2), 0.94)
		"nav_upgrades":
			f.c("#5c8a4a").plate([Vector2(0, 0.95), Vector2(0.8, 0.1), Vector2(0.34, 0.1), Vector2(0.34, -0.28), Vector2(-0.34, -0.28), Vector2(-0.34, 0.1), Vector2(-0.8, 0.1)], 0.28).c(GOLD).box(Vector3(0, -0.55, 0), Vector3(0.68, 0.2, 0.28)).box(Vector3(0, -0.86, 0), Vector3(0.68, 0.16, 0.28))
		"nav_buildings":
			f.at(Vector3(0, -0.95, 0), Vector3(12, 20, 0), 0.72).c("#a49c8e").lathe([Vector2(0.86, 0), Vector2(0.64, 0.3), Vector2(0.58, 1.5), Vector2(0.8, 1.7), Vector2(0.8, 1.95), Vector2(0, 1.95)], 9, false)
			for i in 5: f.at(Vector3(sin(TAU * i / 5.0) * 0.66, 2.08, cos(TAU * i / 5.0) * 0.66), Vector3(0, 72 * i, 0)).box(Vector3.ZERO, Vector3(0.34, 0.3, 0.22)).pop()
			f.c(INK).box(Vector3(0, 0.95, 0.6), Vector3(0.16, 0.5, 0.1)).c("#c8553a").rod(Vector3(0, 1.9, 0), Vector3(0, 2.95, 0), 0.05).at(Vector3(0, 2.72, 0)).plate([Vector2(0, 0.22), Vector2(0.6, 0.02), Vector2(0, -0.2)], 0.05).pop().pop()
		"nav_headquarters":
			f.at(Vector3(0, -0.8, 0), Vector3(10, -28, 0)).c("#f1e2c0").box(Vector3(0, 0.45, 0), Vector3(1.2, 0.9, 1.0)).c(INK).box(Vector3(0, 0.3, 0.5), Vector3(0.32, 0.6, 0.06)).c("#c8653a").at(Vector3(0, 0.9, 0), Vector3(0, 0, 0)).plate([Vector2(-0.82, 0), Vector2(0, 0.76), Vector2(0.82, 0)], 1.3).pop().c("#8d8578").box(Vector3(0.36, 1.45, -0.2), Vector3(0.22, 0.6, 0.22)).pop()
		"nav_research":
			f.c("#dbe7e6").lathe([Vector2(0, -0.86), Vector2(0.78, -0.8), Vector2(0.74, -0.6), Vector2(0.24, 0.18), Vector2(0.24, 0.72), Vector2(0.34, 0.8)], 11, false).c("#6f86c8", 0.25).lathe([Vector2(0.8, -0.78), Vector2(0.76, -0.58), Vector2(0.44, -0.08)], 11, false)
			f.c("#c4a4f4", 0.6).ball(Vector3(0.3, 1.0, 0.1), 0.13, 7, 5).ball(Vector3(-0.1, 0.98, 0.1), 0.09, 6, 4)
		"nav_items":
			f.at(Vector3(0, -0.6, 0), Vector3(14, -28, 0)).c(WOOD).box(Vector3(0, 0.35, 0), Vector3(1.4, 0.7, 0.9)).c("#a2744c").at(Vector3(0, 0.72, 0), Vector3(0, 0, 90)).lathe([Vector2(0, -0.7), Vector2(0.45, -0.7), Vector2(0.45, 0.7), Vector2(0, 0.7)], 12, false).pop().c(GOLD).box(Vector3(0, 0.7, 0.47), Vector3(1.44, 0.13, 0.05)).box(Vector3(0, 0.6, 0.5), Vector3(0.28, 0.36, 0.1))
			for q in [-1, 1]: f.box(Vector3(0.6 * q, 0.35, 0.46), Vector3(0.12, 0.72, 0.05))
			f.pop()
		"nav_modes":
			f.at(Vector3(0, -0.1, 0), Vector3(0, -18, 0)).c("#a49c8e")
			for i in 9:
				var a := PI * i / 8.0
				f.at(Vector3(cos(a) * 0.7, sin(a) * 0.72, 0), Vector3(0, 0, rad_to_deg(a))).box(Vector3.ZERO, Vector3(0.32, 0.3, 0.4)).pop()
			for q in [-1, 1]: f.box(Vector3(0.7 * q, -0.45, 0), Vector3(0.34, 0.8, 0.42))
			f.c("#6fb8d0", 0.4).at(Vector3(0, -0.08, -0.02)).plate([Vector2(-0.54, -0.76), Vector2(0.54, -0.76), Vector2(0.54, 0.1), Vector2(0.36, 0.44), Vector2(0, 0.6), Vector2(-0.36, 0.44), Vector2(-0.54, 0.1)], 0.06).pop().pop()
		"nav_settings":
			f.at(Vector3.ZERO, Vector3(0, 0, -45.0 * CastPages.phase)).c("#8d8578")
			CastFighters._gear(f, 0.95, 8, 0.3)
			f.c(PAPER).at(Vector3(0, 0, 0.1), Vector3(90, 0, 0)).lathe([Vector2(0, 0.1), Vector2(0.3, 0.1), Vector2(0.3, 0)], 12, false).pop().pop()
		"skill_rally":
			f.c(WOOD).rod(Vector3(-0.55, -0.95, 0), Vector3(-0.55, 1.0, 0), 0.075).c(GOLD).ball(Vector3(-0.55, 1.02, 0), 0.13, 8, 5)
			f.at(Vector3(-0.5, 0.3, 0)).c("#c8453a").plate([Vector2(0, 0.55), Vector2(1.2, 0.42), Vector2(0.95, 0.05), Vector2(1.2, -0.36), Vector2(0, -0.45)], 0.12).at(Vector3(0.45, 0.04, 0.1)).c("#ffe9a8").plate(CastFighters.star(0.3, 0.13), 0.06).pop().pop()
		"skill_star":
			f.at(Vector3(-0.24, -0.28, 0.1), Vector3(0, 0, 18)).c("#ffdc6a", 0.35).plate(CastFighters.star(0.66, 0.3), 0.26).pop()
			f.c("#ffb04a", 0.4)
			for i in 3: f.rod(Vector3(0.0 + 0.24 * i, 0.12 - 0.24 * (i - 1), -0.1), Vector3(0.66 + 0.16 * i, 0.94 - 0.24 * i, -0.2), 0.12, 0.01, 5)
		"skill_mend":
			f.c("#6fae52").plate([Vector2(0, -0.9), Vector2(-0.86, 0.12), Vector2(-0.78, 0.58), Vector2(-0.4, 0.78), Vector2(0, 0.46), Vector2(0.4, 0.78), Vector2(0.78, 0.58), Vector2(0.86, 0.12)], 0.3)
			f.at(Vector3(0, 0, 0.2)).c("#fff6e2").box(Vector3.ZERO, Vector3(0.24, 0.74, 0.08)).box(Vector3.ZERO, Vector3(0.74, 0.24, 0.08)).pop()
		"slot_weapon":
			f.at(Vector3.ZERO, Vector3(0, 0, -42)).c(STEEL).plate([Vector2(-0.16, -0.3), Vector2(0.16, -0.3), Vector2(0.14, 0.8), Vector2(0, 1.08), Vector2(-0.14, 0.8)], 0.1).c(GOLD).box(Vector3(0, -0.36, 0), Vector3(0.72, 0.14, 0.2)).c(WOOD).box(Vector3(0, -0.64, 0), Vector3(0.15, 0.46, 0.15)).c(GOLD).ball(Vector3(0, -0.93, 0), 0.14, 8, 5).pop()
		"slot_armour":
			f.c("#7a8f9c").plate([Vector2(-0.4, 0.8), Vector2(-0.9, 0.56), Vector2(-0.82, 0.1), Vector2(-0.56, 0.16), Vector2(-0.52, -0.8), Vector2(0.52, -0.8), Vector2(0.56, 0.16), Vector2(0.82, 0.1), Vector2(0.9, 0.56), Vector2(0.4, 0.8), Vector2(0, 0.52)], 0.34)
			f.c(GOLD).box(Vector3(0, -0.5, 0.18), Vector3(1.04, 0.14, 0.06)).at(Vector3(0, 0.08, 0.2)).plate(CastFighters.star(0.24, 0.1), 0.06).pop()
		"slot_gloves":
			f.at(Vector3(0, -0.1, 0), Vector3(0, 0, 8)).c("#a8703e").box(Vector3(0, 0, 0), Vector3(0.84, 0.76, 0.36))
			for i in 4: f.limb(Vector3(-0.31 + 0.21 * i, 0.32, 0), Vector3(-0.33 + 0.22 * i, 0.82 - 0.09 * absf(i - 1.4), 0), 0.13)
			f.limb(Vector3(0.4, -0.12, 0), Vector3(0.74, 0.3, 0), 0.15).c("#e0c090").box(Vector3(0, -0.55, 0), Vector3(0.96, 0.34, 0.46)).pop()
		"slot_ring": _ring(f, GOLD, "#d8584a")
		"slot_amulet":
			f.at(Vector3(0, 0.36, 0), Vector3(90, 0, 0)).c(GOLD).ring(Vector3.ZERO, 0.56, 0.055, 20, 5).pop().at(Vector3(0, -0.5, 0.05), Vector3(90, 0, 0)).lathe([Vector2(0, -0.1), Vector2(0.44, -0.1), Vector2(0.44, 0.08), Vector2(0, 0.08)], 14, false).pop().c("#6f86d8", 0.25).ball(Vector3(0, -0.5, 0.14), Vector3(0.28, 0.28, 0.16), 9, 6)
		"REL-01":
			f.c("#b98a3e").lathe([Vector2(0.86, -0.6), Vector2(0.7, -0.44), Vector2(0.5, 0.3), Vector2(0.24, 0.6), Vector2(0, 0.64)], 12).c(INK).ball(Vector3(0.12, -0.72, 0), 0.19, 8, 5).c("#8f6a2c").at(Vector3(0, 0.76, 0), Vector3(90, 0, 0)).ring(Vector3.ZERO, 0.17, 0.06, 10, 5).pop()
		"REL-02": f.c("#9a948a").rock(Vector3.ZERO, Vector3(0.8, 0.62, 0.6), 0.12, 8).c("#7aa04e").ball(Vector3(-0.1, 0.44, 0), Vector3(0.5, 0.2, 0.42), 8, 4, 0.0).c("#ffe08a", 0.8).ball(Vector3(0.2, -0.02, 0.56), 0.13, 7, 5)
		"REL-03": f.at(Vector3(0, 0.15, 0), Vector3(90, 0, 0)).c(GOLD).ring(Vector3.ZERO, 0.62, 0.11, 20, 6).c("#ff9a4a", 0.5).lathe([Vector2(0, -0.08), Vector2(0.56, -0.02), Vector2(0, 0.1)], 14, false).pop().c(WOOD).rod(Vector3(0.38, -0.36, 0), Vector3(0.78, -0.95, 0), 0.1)
		"REL-04": f.at(Vector3(-0.3, -0.9, 0), Vector3(0, 0, -24)).c("#e8f0f4").plate([Vector2(0, 0), Vector2(0.32, 0.5), Vector2(0.36, 1.2), Vector2(0.06, 1.95), Vector2(-0.24, 1.3), Vector2(-0.28, 0.6)], 0.07).c("#7f9cb4").rod(Vector3(0, -0.25, 0.05), Vector3(0.05, 1.8, 0.05), 0.045, 0.02).pop()
		"REL-05":
			f.c("#c49a62")
			for a: float in [0.0, 60.0, 120.0]: f.at(Vector3.ZERO, Vector3(62, a, 0)).ring(Vector3.ZERO, 0.5, 0.13, 16, 6).pop()
			f.rod(Vector3(0.2, -0.4, 0), Vector3(0.6, -0.95, 0), 0.1, 0.07)
		"REL-06": f.c("#9c5a3e").lathe([Vector2(0, -0.82), Vector2(0.72, -0.66), Vector2(0.76, -0.1), Vector2(0.3, 0.42), Vector2(0.52, 0.76)], 11).c(GOLD).ring(Vector3(0, 0.42, 0), 0.32, 0.08, 14, 5).at(Vector3(0, -0.24, 0.74)).plate(CastFighters.star(0.26, 0.11), 0.06).pop()
		"REL-07":
			for i in 4: f.at(Vector3(-0.66 + 0.44 * i, 0.4 - 0.28 * i, 0), Vector3(90 if i % 2 == 0 else 20, 0, -32)).c(STEEL).ring(Vector3.ZERO, 0.27, 0.085, 12, 5).pop()
		"REL-08":
			_coin(f, Vector3.ZERO, 0.86, "#a8783e", CastFighters.star(0.1, 0.05))
			f.at(Vector3(0, 0, 0.18), Vector3(0, 0, -32)).c("#c8453a").plate([Vector2(-0.14, 0), Vector2(0, 0.62), Vector2(0.14, 0)], 0.05).c("#eef2f4").plate([Vector2(-0.14, 0), Vector2(0.14, 0), Vector2(0, -0.62)], 0.05).pop()
		"REL-09": f.c(WOOD).box(Vector3(0, 0.86, 0), Vector3(1.1, 0.16, 0.8)).box(Vector3(0, -0.86, 0), Vector3(1.1, 0.16, 0.8)).c("#d8e8ea").lathe([Vector2(0.46, 0.78), Vector2(0.42, 0.4), Vector2(0.08, 0), Vector2(0.42, -0.4), Vector2(0.46, -0.78)], 10).c("#e8b85a").lathe([Vector2(0.48, -0.78), Vector2(0.44, -0.5), Vector2(0, -0.3)], 10).c(WOOD).rod(Vector3(-0.48, -0.8, 0.1), Vector3(-0.48, 0.8, 0.1), 0.05).rod(Vector3(0.48, -0.8, 0.1), Vector3(0.48, 0.8, 0.1), 0.05)
		"REL-10":
			for i in 7: f.at(Vector3(0, -0.2, 0), Vector3(0, 0, -78 + 26 * i)).c(Color("#5c8a4a").lightened(0.05 * (i % 2))).at(Vector3.ZERO, Vector3(0, 0, 0)).plate([Vector2(0, 0), Vector2(0.17, 0.5), Vector2(0, 1.1), Vector2(-0.17, 0.5)], 0.08).pop().pop()
			f.c("#7a5c3e").rod(Vector3(0, -0.2, 0), Vector3(0, -0.95, 0), 0.06)
		"REL-11": f.c("#8a5f9c").at(Vector3(0, 0.3, 0), Vector3(90, 0, 0)).ring(Vector3.ZERO, 0.4, 0.13, 14, 5).pop().plate([Vector2(-0.1, 0.0), Vector2(0.18, 0.0), Vector2(-0.3, -0.95), Vector2(-0.44, -0.66), Vector2(-0.74, -0.74)], 0.09).at(Vector3(0, 0, 0.08)).plate([Vector2(0.1, 0.0), Vector2(-0.18, 0.0), Vector2(0.3, -0.95), Vector2(0.44, -0.66), Vector2(0.74, -0.74)], 0.09).pop()
		"REL-13":		# a hand mirror with a crack through it
			f.at(Vector3(0, 0.26, 0), Vector3(90, 0, 0)).c(GOLD).ring(Vector3.ZERO, 0.6, 0.11, 22, 6).c("#bfe0ea", 0.2).lathe([Vector2(0, -0.06), Vector2(0.56, -0.03), Vector2(0.54, 0.05), Vector2(0, 0.05)], 20, false).pop()
			f.c(INK).rod(Vector3(-0.3, 0.72, 0.08), Vector3(0.02, 0.34, 0.08), 0.03).rod(Vector3(0.02, 0.34, 0.08), Vector3(-0.1, 0.08, 0.08), 0.03).rod(Vector3(-0.1, 0.08, 0.08), Vector3(0.3, -0.18, 0.08), 0.03).rod(Vector3(0.02, 0.34, 0.08), Vector3(0.42, 0.46, 0.08), 0.022)
			f.c(GOLD).rod(Vector3(0, -0.34, 0), Vector3(0, -0.98, 0), 0.1, 0.13)
		"REL-14":		# a small drum with two sticks
			f.c("#b5533c").lathe([Vector2(0.62, -0.62), Vector2(0.7, -0.1), Vector2(0.62, 0.3)], 14).c(PAPER).lathe([Vector2(0.64, 0.28), Vector2(0.62, 0.38), Vector2(0, 0.38)], 14, false).c(GOLD).ring(Vector3(0, 0.3, 0), 0.65, 0.07, 18, 5).ring(Vector3(0, -0.6, 0), 0.63, 0.07, 18, 5).c(PAPER)
			for i in 7: f.rod(Vector3(0.66 * sin(i * 0.9), 0.26, 0.66 * cos(i * 0.9)), Vector3(0.66 * sin(i * 0.9 + 0.45), -0.56, 0.66 * cos(i * 0.9 + 0.45)), 0.025)
			f.c(WOOD).rod(Vector3(-0.72, 0.92, 0.3), Vector3(0.16, 0.44, 0.2), 0.05).rod(Vector3(0.76, 0.86, 0.36), Vector3(-0.1, 0.46, 0.3), 0.05).ball(Vector3(0.18, 0.44, 0.2), 0.09, 7, 5).ball(Vector3(-0.12, 0.46, 0.3), 0.09, 7, 5)
		"REL-15":		# a round bird that is already awake
			f.c("#e8b04a").ball(Vector3(0, -0.12, 0), Vector3(0.68, 0.62, 0.56), 12, 8).ball(Vector3(-0.1, 0.42, 0.1), Vector3(0.42, 0.4, 0.4), 10, 7).c("#f8e0a0").ball(Vector3(-0.06, -0.2, 0.26), Vector3(0.46, 0.46, 0.36), 10, 7)
			f.c("#c8653a").rod(Vector3(-0.42, 0.42, 0.3), Vector3(-0.72, 0.36, 0.42), 0.12, 0.01).c(INK).ball(Vector3(-0.3, 0.52, 0.4), 0.075, 7, 5).ball(Vector3(0.08, 0.52, 0.47), 0.075, 7, 5)
			f.c("#c48a34").at(Vector3(0.44, -0.04, 0.2), Vector3(0, 30, -28)).ball(Vector3.ZERO, Vector3(0.4, 0.24, 0.14), 9, 6).pop().rod(Vector3(0.5, -0.2, -0.1), Vector3(0.96, 0.1, -0.2), 0.14, 0.05).c("#c8653a").rod(Vector3(-0.16, -0.66, 0.1), Vector3(-0.16, -0.94, 0.16), 0.045).rod(Vector3(0.16, -0.66, 0.1), Vector3(0.16, -0.94, 0.16), 0.045)
		"REL-16":		# a sleigh bell on a red collar
			f.at(Vector3(0, 0.42, 0), Vector3(66, 0, 0)).c("#b8402f").ring(Vector3.ZERO, 0.6, 0.14, 20, 6).pop().c(GOLD).ball(Vector3(0, -0.36, 0.24), 0.46, 14, 10).c("#c08a2a").ring(Vector3(0, -0.36, 0.24), 0.46, 0.05, 18, 5).c(INK).box(Vector3(0, -0.62, 0.62), Vector3(0.36, 0.07, 0.14)).ball(Vector3(-0.2, -0.56, 0.63), 0.08, 7, 5).ball(Vector3(0.2, -0.56, 0.63), 0.08, 7, 5)
		"REL-17":		# a crown with nobody in it
			f.c("#8d8a98").lathe([Vector2(0.66, -0.56), Vector2(0.72, -0.2)], 14).lathe([Vector2(0.6, -0.2), Vector2(0.56, -0.56)], 14).c("#a8a4b4")
			for i in 7: f.at(Vector3.ZERO, Vector3(0, 360.0 / 7 * i, 0)).at(Vector3(0, -0.24, 0.68), Vector3(8, 0, 0)).plate([Vector2(-0.24, 0), Vector2(0.24, 0), Vector2(0, 0.72 if i % 2 == 0 else 0.46)], 0.08).pop().pop()
			f.c("#6a3f86", 0.3).ball(Vector3(0, -0.38, 0.72), 0.13, 8, 6).ball(Vector3(-0.52, -0.38, 0.5), 0.1, 8, 6).ball(Vector3(0.52, -0.38, 0.5), 0.1, 8, 6)
		"REL-18":		# a kettle with weather inside
			f.c("#4f5a66").lathe([Vector2(0, -0.78), Vector2(0.52, -0.7), Vector2(0.7, -0.28), Vector2(0.56, 0.12), Vector2(0.3, 0.24)], 14).c("#6a7682").lathe([Vector2(0.32, 0.2), Vector2(0.3, 0.3), Vector2(0, 0.36)], 12).tube([Vector3(0.6, -0.36, 0), Vector3(0.84, -0.1, 0), Vector3(0.96, 0.2, 0)], 0.13, 0.08, 7)
			f.at(Vector3(0, 0.1, 0)).ring(Vector3.ZERO, 0.01, 0.01, 3, 3).pop().c(WOOD).tube([Vector3(-0.46, 0.12, 0), Vector3(-0.4, 0.62, 0), Vector3(0, 0.82, 0), Vector3(0.4, 0.62, 0), Vector3(0.46, 0.12, 0)], 0.06, 0.06, 6)
			f.at(Vector3(-0.04, -0.3, 0.7)).c("#ffe07a", 0.8).plate([Vector2(0.14, 0.44), Vector2(-0.2, -0.04), Vector2(0.0, -0.04), Vector2(-0.12, -0.42), Vector2(0.24, 0.1), Vector2(0.04, 0.1)], 0.08).pop()
		"REL-19":		# a spool of thread and its needle
			f.c(WOOD).lathe([Vector2(0, 0.62), Vector2(0.5, 0.62), Vector2(0.52, 0.44), Vector2(0.2, 0.42)], 14, false).lathe([Vector2(0.2, -0.42), Vector2(0.52, -0.44), Vector2(0.5, -0.62), Vector2(0, -0.62)], 14, false).c("#3f3550")
			for i in 6: f.ring(Vector3(0, -0.35 + 0.14 * i, 0), 0.32, 0.085, 14, 5)
			f.tube([Vector3(0.38, -0.3, 0.1), Vector3(0.62, -0.5, 0.2), Vector3(0.74, -0.1, 0.24), Vector3(0.66, 0.5, 0.24)], 0.03, 0.03, 5).c("#e4eaee").rod(Vector3(0.6, 0.86, 0.24), Vector3(0.9, -0.8, 0.24), 0.045, 0.008)
		"REL-20":		# an anchor of rough salt
			f.c("#e6eef0").rod(Vector3(0, 0.5, 0), Vector3(0, -0.72, 0), 0.12, 0.14, 6, false).rod(Vector3(-0.42, 0.3, 0), Vector3(0.42, 0.3, 0), 0.09, 0.09, 6, false).at(Vector3(0, 0.7, 0), Vector3(90, 0, 0)).ring(Vector3.ZERO, 0.2, 0.075, 12, 5).pop()
			f.tube([Vector3(-0.74, -0.18, 0), Vector3(-0.6, -0.62, 0), Vector3(0, -0.86, 0), Vector3(0.6, -0.62, 0), Vector3(0.74, -0.18, 0)], 0.11, 0.11, 6).crystal(Vector3(-0.74, -0.3, 0), 0.4, 0.17, Vector3(0, 0, 10), 5).crystal(Vector3(0.74, -0.3, 0), 0.4, 0.17, Vector3(0, 0, -10), 5).c("#c4dce4").crystal(Vector3(0.1, -0.3, 0.08), 0.36, 0.1, Vector3(20, 0, -24), 5)
		"REL-21":		# a lantern with a moth on the glass
			f.c("#5a4636").lathe([Vector2(0, 0.62), Vector2(0.46, 0.4), Vector2(0.44, 0.32)], 8, false).box(Vector3(0, -0.72, 0), Vector3(0.86, 0.14, 0.86)).c("#ffd070", 0.8).lathe([Vector2(0.36, 0.32), Vector2(0.38, -0.64)], 8).c("#5a4636")
			for x: float in [-0.36, 0.36]: for z: float in [-0.36, 0.36]: f.rod(Vector3(x, 0.36, z), Vector3(x, -0.66, z), 0.045)
			f.at(Vector3(0, 0.76, 0), Vector3(90, 0, 0)).ring(Vector3.ZERO, 0.16, 0.04, 12, 5).pop().at(Vector3(0.04, -0.12, 0.5), Vector3(0, 0, 14)).c("#e8dcc4").plate([Vector2(0, 0.06), Vector2(0.46, 0.34), Vector2(0.4, -0.04), Vector2(0.2, -0.3), Vector2(0, -0.08), Vector2(-0.2, -0.3), Vector2(-0.4, -0.04), Vector2(-0.46, 0.34)], 0.05).c("#7a5f48").rod(Vector3(0, 0.16, 0.05), Vector3(0, -0.2, 0.05), 0.06).pop()
		"REL-22":		# two bells on one beam
			f.c(WOOD).rod(Vector3(-0.86, 0.66, 0), Vector3(0.86, 0.66, 0), 0.09)
			for x: float in [-0.42, 0.44]:
				var big: float = 1.0 if x < 0.0 else 0.78
				f.at(Vector3(x, 0.58, 0), Vector3(0, 0, -10 if x < 0.0 else 12), big).c("#c8963e" if x < 0.0 else "#a9b4bc").lathe([Vector2(0.48, -0.96), Vector2(0.38, -0.8), Vector2(0.28, -0.34), Vector2(0.14, -0.1), Vector2(0, -0.08)], 12).c(INK).ball(Vector3(0, -1.0, 0), 0.11, 7, 5).pop()
		"REL-23":		# a cockerel on a weather vane
			f.c(INK).rod(Vector3(0, -0.95, 0), Vector3(0, 0.1, 0), 0.055).c(STEEL).rod(Vector3(-0.78, -0.3, 0), Vector3(0.62, -0.3, 0), 0.045).at(Vector3(0.62, -0.3, 0)).plate([Vector2(0, 0.17), Vector2(0.34, 0), Vector2(0, -0.17)], 0.07).pop().rod(Vector3(0, -0.3, -0.5), Vector3(0, -0.3, 0.5), 0.045)
			f.at(Vector3(0, 0.36, 0)).c(GOLD).plate([Vector2(0.3, 0.42), Vector2(0.5, 0.3), Vector2(0.36, 0.22), Vector2(0.34, -0.1), Vector2(0.08, -0.32), Vector2(-0.24, -0.28), Vector2(-0.46, 0.0), Vector2(-0.78, 0.2), Vector2(-0.7, 0.46), Vector2(-0.4, 0.42), Vector2(-0.14, 0.08), Vector2(0.06, 0.08), Vector2(0.12, 0.38)], 0.12).c("#c8453a").plate([Vector2(0.1, 0.4), Vector2(0.32, 0.42), Vector2(0.34, 0.6), Vector2(0.24, 0.52), Vector2(0.18, 0.64), Vector2(0.1, 0.54)], 0.09).pop()
		"REL-24":		# a chair nobody sits on
			f.at(Vector3(0, -0.1, 0), Vector3(0, -28, 0)).c("#9a6a42").box(Vector3(0, 0, 0), Vector3(0.96, 0.12, 0.86)).c("#b8453a").box(Vector3(0, 0.09, 0.02), Vector3(0.8, 0.09, 0.7)).c("#7f5534")
			for x: float in [-0.4, 0.4]:
				f.rod(Vector3(x, 0, 0.35), Vector3(x, -0.8, 0.38), 0.06).rod(Vector3(x, 0.98, -0.42), Vector3(x, -0.8, -0.38), 0.06).ball(Vector3(x, 1.02, -0.42), 0.09, 7, 5)
			f.box(Vector3(0, 0.8, -0.41), Vector3(0.8, 0.2, 0.07)).box(Vector3(0, 0.44, -0.4), Vector3(0.8, 0.12, 0.06)).pop()
		"REL-12":
			f.c("#ff9a3a", 0.5).lathe([Vector2(0, -0.8), Vector2(0.56, -0.44), Vector2(0.48, 0.1), Vector2(0.16, 0.6), Vector2(0, 1.0)], 8, false).c("#ffe08a", 0.8).at(Vector3(0, -0.1, 0.32)).lathe([Vector2(0, -0.5), Vector2(0.3, -0.24), Vector2(0.2, 0.14), Vector2(0, 0.5)], 7, false).pop()
	return f
