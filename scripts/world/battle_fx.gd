class_name BattleFx
extends Node3D
## Everything that flies, bursts, breaks and glows in battle: small signs that face the camera, missiles of the enemies with an
## arc and a landing, pieces that tumble over the ground, and the falling star. Drawn in a handful of calls, whatever happens.

## Signs of assets/shaders/glyph.gdshader
enum G { PLUS, FLARE, SLASH, CLAW, FLAME, SNOW, LEAF, SMOKE, BOLT, WISP, RUNE, UP, WAVE, IMPACT, DROP, GLOW, STAR }

const SIGNS := 420
const PIECES := 260
## What a hit of each element looks like: [sign, colour, how many, size, rises]
const HITS := {"Physical": [[G.IMPACT, "#fff1cf", 1, 0.8, 0.0]], "Nature": [[G.LEAF, "#8ed05a", 3, 0.34, 1.2], [G.IMPACT, "#d8f5a8", 1, 0.55, 0.0]],
	"Fire": [[G.FLAME, "#ff8a2e", 3, 0.62, 1.3], [G.GLOW, "#ffb44a", 1, 1.1, 0.0]], "Ice": [[G.SNOW, "#a5e4ff", 2, 0.6, 0.5], [G.IMPACT, "#d8f4ff", 1, 0.6, 0.0]],
	"Lightning": [[G.BOLT, "#ffe14a", 2, 0.95, 0.0], [G.FLARE, "#fff6b0", 1, 1.3, 0.0]], "Wind": [[G.SLASH, "#c9f2dc", 2, 1.15, 0.0]],
	"Earth": [[G.IMPACT, "#e0b070", 1, 1.0, 0.0], [G.SMOKE, "#b89a70", 2, 0.7, 0.6]], "Shadow": [[G.WISP, "#8a62d8", 2, 0.85, 0.6], [G.CLAW, "#c9a4ff", 1, 0.85, 0.0]],
	"Light": [[G.FLARE, "#ffe38a", 2, 1.3, 0.4], [G.WAVE, "#fff0b8", 1, 0.9, 0.0]], "Arcane": [[G.RUNE, "#c08cff", 1, 1.05, 0.0], [G.FLARE, "#e6c9ff", 1, 0.9, 0.0]],
	"Support": [[G.STAR, "#ffb7c9", 2, 0.4, 0.9]], "Mechanical": [[G.FLARE, "#ffc46a", 3, 0.6, 1.8], [G.IMPACT, "#ffdca0", 1, 0.6, 0.0]]}
## Blows of the enemies, by their element
const BLOWS := {"Physical": [G.SLASH, "#fff4dc", 1.3], "Nature": [G.CLAW, "#b4e07a", 1.1], "Fire": [G.FLAME, "#ff7a2a", 1.0], "Ice": [G.SNOW, "#b0e8ff", 0.9], "Lightning": [G.BOLT, "#ffe65a", 1.2], "Wind": [G.SLASH, "#d0f5e4", 1.3],
	"Earth": [G.IMPACT, "#d8a868", 1.3], "Shadow": [G.CLAW, "#a87cf0", 1.2], "Light": [G.FLARE, "#ffe9a0", 1.4], "Arcane": [G.RUNE, "#c08cff", 1.0], "Mechanical": [G.IMPACT, "#ffc878", 1.1], "Support": [G.STAR, "#ffc0d0", 0.9]}
## Missiles: element -> [model, trail sign, trail colour, sign where it lands, pieces]
const MISSILES := {"Physical": ["gold", G.FLARE, "#ffd45a", G.IMPACT, "gold"], "Nature": ["rock", G.LEAF, "#8ed05a", G.IMPACT, "rock"], "Fire": ["fire", G.FLAME, "#ff8a2e", G.FLAME, "ember"], "Ice": ["ice", G.SNOW, "#bfeaff", G.SNOW, "ice"],
	"Lightning": ["spark", G.BOLT, "#ffe65a", G.BOLT, "ember"], "Wind": ["spark", G.SLASH, "#d0f5e4", G.SLASH, "leaf"], "Earth": ["rock", G.SMOKE, "#b89a70", G.IMPACT, "rock"], "Shadow": ["dark", G.WISP, "#8a62d8", G.WISP, "dark"],
	"Light": ["sun", G.FLARE, "#ffe9a0", G.FLARE, "gold"], "Arcane": ["rune", G.RUNE, "#c08cff", G.RUNE, "dark"], "Mechanical": ["gear", G.FLARE, "#ffc46a", G.IMPACT, "gear"], "Support": ["sun", G.STAR, "#ffc0d0", G.STAR, "leaf"]}


class Sign:
	extends RefCounted
	var pos := Vector3.ZERO
	var vel := Vector3.ZERO
	var t := 0.0
	var life := 0.5
	var size := 0.5
	var grow := 0.0
	var kind := 0
	var turn := 0.0
	var spin := 0.0
	var k := Color.WHITE
	var w := 0.0
	var wait := 0.0


class Piece:
	extends RefCounted
	var kind := ""
	var pos := Vector3.ZERO
	var vel := Vector3.ZERO
	var axis := Vector3.UP
	var spin := 0.0
	var a := 0.0
	var t := 0.0
	var life := 1.6
	var size := 1.0


class Missile:
	extends RefCounted
	var kind := ""
	var a := Vector3.ZERO
	var b := Vector3.ZERO
	var t := 0.0
	var wait := 0.0
	var dur := 0.5
	var arc := 2.0
	var size := 1.0
	var look: Array = []
	var land := true
	var trail := 0.0


class Star:
	extends RefCounted
	var b := Vector3.ZERO
	var t := 0.0
	var dur := 0.7
	var r := 4.0
	var trail := 0.0


var share := 1.0					# how many signs and pieces the settings allow
var cap := 1.0
var marks: Callable				# (pos, size, colour, life, kind) draws on the ground
var shake: Callable
var _signs: Array[Sign] = []
var _pieces: Array[Piece] = []
var _missiles: Array[Missile] = []
var _stars: Array[Star] = []
var _sheet: Batch
var _models: Dictionary = {}
var landed: Array = []			# places where a star came down, for whoever draws the enemies: [pos, radius]


func _ready() -> void:
	var gm := ShaderMaterial.new()
	gm.shader = load("res://assets/shaders/glyph.gdshader")
	gm.render_priority = 6
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	_sheet = Batch.make(q, gm, SIGNS)
	add_child(_sheet)
	var um := StandardMaterial3D.new()
	um.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	um.vertex_color_use_as_albedo = true
	for id: String in ["rock", "ice", "fire", "gold", "gear", "dark", "sun", "rune", "spark", "plank", "ember", "leaf", "star", "stone"]:
		var b := Batch.make(_model(id).mesh(false), um, 12 if id == "star" else 90)
		_models[id] = b
		add_child(b)


static func _model(id: String) -> Forge:
	var f := Forge.new(hash(id))
	f.jitter = 0.05
	match id:
		"rock": f.c("#a58c6c").rock(Vector3.ZERO, Vector3(0.5, 0.44, 0.48), 0.22, 7).c("#7fa84e").ball(Vector3(0.05, 0.3, 0), Vector3(0.32, 0.16, 0.3), 7, 4)
		"stone": f.c("#b3aa98").box(Vector3.ZERO, Vector3(0.5, 0.32, 0.36), 0.9)
		"ice":
			for i in 5: f.c(["#c9f0ff", "#9fd8f4", "#e6f9ff"][i % 3]).crystal(Vector3.ZERO, 0.62, 0.2, Vector3(72 * i, 47 * i, 35 * i), 5)
		"fire": f.c("#ff7a24").rock(Vector3.ZERO, Vector3.ONE * 0.4, 0.12, 8).c("#ffd25a").ball(Vector3(0, 0.03, 0.12), 0.31, 8, 5).c("#fff3c0").ball(Vector3(0, 0.05, 0.27), 0.18, 7, 4)
		"gold": f.at(Vector3.ZERO, Vector3(90, 0, 0)).c("#f0b93c").lathe([Vector2(0, -0.1), Vector2(0.42, -0.1), Vector2(0.46, 0), Vector2(0.42, 0.1), Vector2(0, 0.1)], 12, false).pop().c("#fff0b0").plate(Figure.star(0.28, 0.12), 0.24)
		"gear": Mason.gear(f, 0.42, 9, 0.2, "#c98a46")
		"dark": f.c("#4b2f80").ball(Vector3.ZERO, 0.4, 9, 6).c("#9a6cf0").ball(Vector3(0.05, 0.1, 0.16), 0.25, 8, 5)
		"sun": f.c("#ffd75e").ball(Vector3.ZERO, 0.34, 9, 6).c("#fff8d8").ball(Vector3(0, 0.05, 0.1), 0.27, 8, 5)
		"rune": f.c("#b37cff").plate(Figure.star(0.46, 0.2, 4), 0.12).c("#f0e0ff").plate(Figure.star(0.28, 0.12, 4), 0.2)
		"spark": f.c("#fff0a0").plate(Figure.star(0.42, 0.13, 6), 0.1).c("#ffffff").ball(Vector3.ZERO, 0.16, 6, 4)
		"plank": f.c("#a87c4c").box(Vector3.ZERO, Vector3(0.24, 0.9, 0.09), 0.92).c("#77563a").box(Vector3(0, -0.2, 0.05), Vector3(0.24, 0.05, 0.02))
		"ember": f.c("#ffa23c").lathe([Vector2(0, -0.2), Vector2(0.15, 0), Vector2(0, 0.24)], 4, false)
		"leaf": f.c("#8cc356").at(Vector3.ZERO, Vector3(70, 0, 0)).leaf(0.42, 0.24, 0.3, 3).pop()
		"star":
			f.c("#ffc938").plate(Figure.star(1.0, 0.46), 0.42)
			f.c("#fff3b8").plate(Figure.star(0.66, 0.3), 0.56)
			f.c("#ffffff").ball(Vector3.ZERO, 0.36, 8, 5)
	return f


func clear() -> void:
	_signs.clear()
	_pieces.clear()
	_missiles.clear()
	_stars.clear()
	landed.clear()


# --- making -----------------------------------------------------------------------------------

func sign_at(kind: int, p: Vector3, k: Variant, size: float, life: float = 0.5, vel: Vector3 = Vector3.ZERO, turn: float = 0.0, spin: float = 0.0, grow: float = 0.0, wait: float = 0.0) -> void:
	if share <= 0.0 or _signs.size() >= int(SIGNS * minf(1.0, cap)): return
	var s := Sign.new()
	s.kind = kind
	s.pos = p
	s.k = k if k is Color else Color(str(k))
	s.size = size
	s.life = life
	s.vel = vel
	s.turn = turn
	s.spin = spin
	s.grow = grow
	s.w = randf()
	s.wait = wait
	_signs.append(s)


## How many of `n` small things the particle setting lets through; at least one while particles are on.
func some(n: int) -> int:
	return 0 if share <= 0.0 else maxi(1, roundi(n * share))


func pieces(kind: String, p: Vector3, n: int, speed: float, size: float = 0.5, life: float = 1.5) -> void:
	for i in some(n):
		if _pieces.size() >= PIECES: return
		var x := Piece.new()
		x.kind = kind
		x.pos = p + Vector3(randf_range(-0.3, 0.3), randf_range(-0.1, 0.4), randf_range(-0.3, 0.3))
		x.vel = Vector3(randf_range(-1, 1), randf_range(0.7, 1.7), randf_range(-1, 1)) * speed
		x.axis = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized() if randf() > 0.001 else Vector3.RIGHT
		if x.axis.length_squared() < 0.5: x.axis = Vector3.RIGHT
		x.spin = randf_range(-11, 11)
		x.size = size * randf_range(0.6, 1.3)
		x.life = life * randf_range(0.7, 1.2)
		_pieces.append(x)


## The hit of a fighter or a structure.
func hit(element: String, p: Vector3, size: float, crit: bool) -> void:
	for h: Array in HITS.get(element, HITS.Physical):
		for i in some(h[2]):
			var side := Vector3(randf_range(-0.35, 0.35), randf_range(-0.2, 0.4), randf_range(-0.1, 0.35)) * size
			sign_at(h[0], p + side, h[1], float(h[3]) * size * (1.35 if crit else 1.0), randf_range(0.28, 0.42), Vector3(randf_range(-0.6, 0.6), float(h[4]) + randf_range(0.0, 0.5) * signf(h[4]), 0), randf_range(-0.9, 0.9) if h[0] not in [G.FLAME, G.BOLT] else randf_range(-0.25, 0.25), randf_range(-2, 2) if h[0] in [G.LEAF, G.SNOW] else 0.0)
	if crit: sign_at(G.STAR, p + Vector3(0, 0.3, 0), "#ffe066", 0.5 * size, 0.35, Vector3(0, 1.4, 0), 0.0, 3.0)


## The blade of a fighter in close combat.
func swing(p: Vector3, element: String, size: float) -> void:
	var k := Color(HITS.get(element, HITS.Physical)[0][1]).lerp(Color.WHITE, 0.45)
	sign_at(G.SLASH, p, k, size, 0.3, Vector3.ZERO, randf_range(-0.7, 0.7))


## An ordinary blow of an enemy.
func blow(element: String, p: Vector3, size: float) -> void:
	var b: Array = BLOWS.get(element, BLOWS.Physical)
	sign_at(b[0], p, b[1], float(b[2]) * size, 0.34, Vector3.ZERO, randf_range(-0.5, 0.5))
	sign_at(G.IMPACT, p + Vector3(0, -0.1, 0.1), Color(str(b[1])).lightened(0.35), 0.5 * size, 0.22, Vector3.ZERO, 0.0, 0.0, 0.0, 0.05)


## Something an enemy throws. It lands after `dur` seconds, exactly when the simulation counts the hit.
func throw(element: String, a: Vector3, b: Vector3, wait: float, dur: float, size: float, arc: float, land: bool = true) -> void:
	if _missiles.size() > 60: return
	var m := Missile.new()
	m.look = MISSILES.get(element, MISSILES.Earth)
	m.kind = m.look[0]
	m.a = a
	m.b = b
	m.wait = wait
	m.dur = maxf(0.08, dur)
	m.size = size
	m.arc = arc
	m.land = land
	_missiles.append(m)


func _land(m: Missile) -> void:
	var k := Color(str(m.look[2]))
	sign_at(m.look[3], m.b + Vector3(0, 0.5 * m.size, 0), k, 1.5 * m.size, 0.45, Vector3(0, 0.4, 0))
	sign_at(G.IMPACT, m.b + Vector3(0, 0.3, 0), k.lightened(0.5), 1.3 * m.size, 0.3)
	if not m.land: return
	for i in some(5):
		var a := TAU * i / 5.0
		sign_at(G.SMOKE, m.b + Vector3(cos(a), 0.25, sin(a)) * 0.6 * m.size, Color("#c9b491").lerp(k, 0.25), 0.8 * m.size, 0.7, Vector3(cos(a), 0.35, sin(a)) * 1.9 * m.size, 0.0, 0.5, 0.7)
	if m.look[3] == G.FLAME:
		for i in some(5): sign_at(G.FLAME, m.b + Vector3(randf_range(-1, 1), 0.4, randf_range(-1, 1)) * m.size, k, 0.7 * m.size, randf_range(0.5, 0.9), Vector3(0, 0.8, 0))
	pieces(m.look[4], m.b + Vector3(0, 0.3, 0), 7, 3.2, 0.42 * m.size)
	if m.size > 0.8:
		marks.call(m.b, 1.7 * m.size, Color("#3d2c20", 0.75), 2.4, 6)
		shake.call(0.3)


# --- the commander's skills -----------------------------------------------------------------------

func star(p: Vector3, r: float, secs: float) -> void:
	var s := Star.new()
	s.b = p
	s.r = r
	s.dur = secs
	_stars.append(s)
	marks.call(p, r, Color("#ffd45a"), secs, 7)
	sign_at(G.WAVE, p + Vector3(9, 19, -6), "#fff3c0", 5.0, 0.5)


func _star_down(s: Star) -> void:
	landed.append([s.b, s.r])
	sign_at(G.GLOW, s.b + Vector3(0, 1.0, 0), "#fff0b0", s.r * 2.1, 0.55)
	sign_at(G.IMPACT, s.b + Vector3(0, 0.8, 0), "#ffd84a", s.r * 1.25, 0.5)
	sign_at(G.WAVE, s.b + Vector3(0, 0.6, 0), "#fff6cf", s.r * 1.5, 0.6)
	sign_at(G.STAR, s.b + Vector3(0, 1.2, 0), "#ffe066", s.r * 0.5, 0.5, Vector3(0, 1.5, 0), 0.0, 4.0, 0.6)
	for i in some(14):
		var a := TAU * i / 14.0
		var d := Vector3(cos(a), 0, sin(a))
		sign_at(G.SMOKE, s.b + d * 1.2 + Vector3(0, 0.3, 0), "#d8c49a", 1.3, 0.95, d * s.r * 1.15 + Vector3(0, 0.5, 0), 0.0, 0.4, 0.8)
		sign_at(G.FLARE, s.b + d * 0.6 + Vector3(0, 0.6, 0), ["#ffe066", "#ffb347", "#fff8d8"][i % 3], randf_range(0.5, 1.1), randf_range(0.5, 1.0), d * randf_range(2.5, 6.0) + Vector3(0, randf_range(2.0, 6.0), 0))
	for i in some(8): sign_at(G.FLAME, s.b + Vector3(randf_range(-1, 1), 0.0, randf_range(-1, 1)) * s.r * 0.6 + Vector3(0, 0.5, 0), "#ff9a3c", randf_range(0.6, 1.0), randf_range(0.7, 1.3), Vector3(0, 0.7, 0), 0.0, 0.0, 0.0, randf() * 0.2)
	pieces("rock", s.b + Vector3(0, 0.3, 0), 10, 5.2, 0.55, 1.8)
	pieces("gold", s.b + Vector3(0, 0.5, 0), 6, 5.8, 0.4, 1.8)
	pieces("ember", s.b + Vector3(0, 0.5, 0), 8, 5.5, 0.9, 1.2)
	marks.call(s.b, s.r * 0.95, Color("#3a2a1c", 0.9), 3.6, 6)
	marks.call(s.b, s.r * 0.8, Color("#5a3a20", 0.6), 3.2, 8)
	marks.call(s.b, s.r * 1.35, Color("#ffe08a"), 0.7, 0)
	shake.call(0.9)


## Light plus signs rise around somebody who is healed.
func mend(p: Vector3, n: int, wide: float, tall: float, size: float = 0.36) -> void:
	for i in some(n):
		sign_at(G.PLUS, p + Vector3(randf_range(-wide, wide), randf_range(0.0, tall * 0.6), randf_range(-wide, wide)), ["#7ee06a", "#a6f08a", "#d2ffb4"][i % 3], size * randf_range(0.7, 1.35), randf_range(0.8, 1.4),
			Vector3(randf_range(-0.25, 0.25), randf_range(1.1, 2.0), 0), randf_range(-0.15, 0.15), 0.0, 0.0, 0.09 * i * (0.35 if n > 12 else 1.0))


# --- drawing -----------------------------------------------------------------------------------------

## `dt` follows the speed of the battle; `slow` is the same but never faster than the eye can follow.
func draw(dt: float, slow: float) -> void:
	_sheet.begin()
	for b: Batch in _models.values(): b.begin()
	for i in range(_signs.size() - 1, -1, -1):
		var s := _signs[i]
		if s.wait > 0.0:
			s.wait -= slow
			continue
		s.t += slow / s.life
		if s.t >= 1.0:
			_signs.remove_at(i)
			continue
		s.pos += s.vel * slow
		s.vel *= 1.0 - minf(1.0, slow * 1.8)
		s.turn += s.spin * slow
		_sheet.put(Transform3D(Basis.from_scale(Vector3.ONE * s.size * (1.0 + s.grow * s.t)), s.pos), s.k, Color(s.t, s.kind, s.turn, s.w))
	for i in range(_missiles.size() - 1, -1, -1):
		var m := _missiles[i]
		if m.wait > 0.0:
			m.wait -= dt
			continue
		m.t += dt / m.dur
		if m.t >= 1.0:
			_land(m)
			_missiles.remove_at(i)
			continue
		var p := m.a.lerp(m.b, m.t)
		p.y += sin(PI * m.t) * m.arc
		_models[m.kind].put(Transform3D(Basis(Vector3(0.6, 0.7, 0.3).normalized(), m.t * 9.0).scaled(Vector3.ONE * m.size * 1.5), p), Color.WHITE, Color(0, 0, 0, 0))
		marks.call(Vector3(p.x, 0, p.z), 0.55 * m.size, Color(0.1, 0.07, 0.05, 0.8), 0.0, 4)
		m.trail -= slow
		if m.trail <= 0.0:
			m.trail = 0.045 / maxf(0.3, share)
			sign_at(m.look[1], p, m.look[2], 0.62 * m.size, 0.38, Vector3(randf_range(-0.4, 0.4), 0.3, 0), randf_range(-3, 3) if m.look[1] not in [G.FLAME, G.BOLT] else 0.0)
	for i in range(_stars.size() - 1, -1, -1):
		var s := _stars[i]
		s.t += dt / s.dur
		if s.t >= 1.0:
			_star_down(s)
			_stars.remove_at(i)
			continue
		var k := s.t * s.t * 0.5 + s.t * 0.5
		var p := (s.b + Vector3(11, 24, -8)).lerp(s.b + Vector3(0, 0.4, 0), k)
		_models["star"].put(Transform3D(Basis(Vector3.UP, 0.35) * Basis(Vector3.RIGHT, -0.5) * Basis(Vector3.BACK, s.t * 9.0).scaled(Vector3.ONE * 1.25), p), Color.WHITE, Color(0, 0, 0, 0))
		_sheet.put(Transform3D(Basis.from_scale(Vector3.ONE * 3.0), p), Color("#ffdf7a", 0.85), Color(0.0, G.GLOW, 0, 0))
		s.trail -= slow
		if s.trail <= 0.0:
			s.trail = 0.014
			for q in 2: sign_at([G.FLARE, G.FLAME, G.GLOW][randi() % 3], p + Vector3(randf_range(-0.5, 0.5), randf_range(-0.2, 0.7), randf_range(-0.5, 0.5)), ["#ffd45a", "#ffa03c", "#fff2c0"][randi() % 3], randf_range(0.6, 1.5), randf_range(0.35, 0.7), Vector3(1.2, 2.4, -0.8))
	for i in range(_pieces.size() - 1, -1, -1):
		var x := _pieces[i]
		x.t += slow
		if x.t >= x.life:
			_pieces.remove_at(i)
			continue
		x.vel.y -= 13.0 * slow
		x.pos += x.vel * slow
		if x.pos.y < 0.08 and x.vel.y < 0.0:		# bounces, rolls on and lies still
			x.pos.y = 0.08
			x.vel = Vector3(x.vel.x * 0.55, -x.vel.y * 0.34 if x.vel.y < -1.0 else 0.0, x.vel.z * 0.55)
			x.spin *= 0.45
		x.a += x.spin * slow
		var left := minf(1.0, (x.life - x.t) * 3.0)
		_models[x.kind].put(Transform3D(Basis(x.axis, x.a).scaled(Vector3.ONE * x.size * left), x.pos), Color.WHITE, Color(0, 0, 0, 0))
	_sheet.finish()
	for b: Batch in _models.values(): b.finish()
