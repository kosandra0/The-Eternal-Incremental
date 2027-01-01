class_name CastFighters
extends RefCounted
## Builds a playable fighter from its look (data/fighters/looks.json or the catalogue) with the figure kit.


static func build(id: String, evo: int = 0) -> Forge:
	return Figure.build(Content.looks[id], evo, hash(id))


static func star(r: float, q: float, n: int = 5) -> Array:
	return Figure.star(r, q, n)


static func _gear(f: Forge, r: float, teeth: int, depth: float) -> void:
	f.plate(Figure.gear(r, teeth), depth)
	f.c("#3a302c").at(Vector3.ZERO, Vector3(90, 0, 0)).lathe([Vector2(0, -depth * 0.6), Vector2(r * 0.25, -depth * 0.6), Vector2(r * 0.25, depth * 0.6), Vector2(0, depth * 0.6)], 7).pop()


static func _bow(f: Forge, h: float, k: Variant, tips: Variant) -> void:
	f.c(k).sweep([Vector3(0, -h, -0.16), Vector3(0, -h * 0.55, 0.06), Vector3(0, 0, 0.1), Vector3(0, h * 0.55, 0.06), Vector3(0, h, -0.16)], [0.02, 0.035, 0.035, 0.02], 7, 0.8, 3, Vector3.RIGHT)
	f.c(tips).ball(Vector3(0, h, -0.16), 0.04, 6, 4).ball(Vector3(0, -h, -0.16), 0.04, 6, 4)
	f.c("#f3ead2").rod(Vector3(0, h, -0.16), Vector3(0, 0, -0.24), 0.008, 0.008, 4).rod(Vector3(0, 0, -0.24), Vector3(0, -h, -0.16), 0.008, 0.008, 4)
	f.c("#d8c49a").rod(Vector3(0, 0, -0.26), Vector3(0, 0, 0.32), 0.014, 0.014, 5)
	f.c("#9aa3a8").at(Vector3(0, 0, 0.32), Vector3(90, 0, 0)).lathe([Vector2(0.04, 0), Vector2(0, 0.1)], 5).pop()


static func orbit_runes(f: Forge, n: int, r: float, y: float, k: Variant) -> void:
	f.on(Forge.P.SPIN_Y, Vector3(0, y, 0))
	for i in n:
		var a := TAU * i / n
		f.at(Vector3(sin(a) * r, y, cos(a) * r), Vector3(0, rad_to_deg(a), 0)).c(k, 0.8).plate([Vector2(0, 0.09), Vector2(-0.06, 0), Vector2(0, -0.09), Vector2(0.06, 0)], 0.025).pop()
