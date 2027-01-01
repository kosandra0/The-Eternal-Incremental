class_name Critters
extends RefCounted
## Animals that live beside the road. They belong to the picture only: they look for food, walk about, and run from monsters.

## Who lives where: on the ground, in the air.
const HOMES := {
	"meadow": [["hare", "hare", "deer", "sheep", "sheep", "sheep", "fox", "hedgehog", "squirrel"], ["bird", "butterfly"]],
	"wood": [["deer", "deer", "fox", "squirrel", "squirrel", "hare", "hedgehog", "snail", "badger"], ["bird", "butterfly"]],
	"coast": [["crab", "crab", "crab", "turtle", "turtle", "cat", "hare"], ["gull", "butterfly"]],
	"highlands": [["snowhare", "snowhare", "snowfox", "reindeer", "reindeer", "reindeer"], ["bird", ""]],
	"emberfen": [["frog", "frog", "boar", "boar", "fox", "snail"], ["bird", "glowmoth"]],
	"cloudstep": [["sheep", "sheep", "sheep", "hare", "hare", "paledeer"], ["bird", "butterfly"]],
	"rootworks": [["badger", "squirrel", "squirrel", "beetle", "beetle", "snail", "deer"], ["bird", "butterfly"]],
	"starfall": [["starhare", "starhare", "fox", "beetle"], ["bird", "glowmoth"]],
	"archive": [["cat", "cat", "squirrel", "hedgehog"], ["bird", "glowmoth"]],
	"quiet": [["paledeer", "paledeer", "starhare", "starhare"], ["bird", "glowmoth"]]}
const OTHER := [["hare", "cat", "squirrel"], ["bird", "butterfly"]]
## Steps per second of walking, how far a jump goes up, room it needs.
const WAYS := {"hare": [1.5, 0.2], "snowhare": [1.5, 0.2], "starhare": [1.5, 0.2], "frog": [1.1, 0.22], "squirrel": [1.5, 0.07], "deer": [0.9, 0.0], "paledeer": [0.9, 0.0], "reindeer": [0.8, 0.0], "fox": [1.0, 0.0], "snowfox": [1.0, 0.0],
	"sheep": [0.45, 0.0], "boar": [0.7, 0.0], "badger": [0.6, 0.0], "cat": [0.9, 0.0], "crab": [0.6, 0.0], "turtle": [0.2, 0.0], "snail": [0.05, 0.0], "beetle": [0.3, 0.0], "hedgehog": [0.35, 0.0]}
const WINGS := ["#f2a03c", "#f6e27a", "#e8708a", "#8fb8f0", "#ffffff"]

class Animal:
	var kind := ""
	var pos := Vector2.ZERO
	var goal := Vector2.ZERO
	var home := Vector2.ZERO
	var y := 0.0
	var yaw := 0.0
	var wait := 0.0
	var step := 0.0
	var speed := 0.0		# now
	var fear := 0.0
	var seed := 0.0

var ground: Array[Animal] = []
var air: Array[Animal] = []
var flock := Vector2.ZERO
var _bird := ""
var _fly := ""
var _land: ForgeEnv
var _rng := RandomNumberGenerator.new()
var _look := 0
var _t := 0.0


## `solid`: trees and stones (x, z, radius), written down when the realm was baked.
func _init(land: ForgeEnv, solid: PackedVector3Array, many: int) -> void:
	_land = land
	_rng.seed = 77 + land.index
	for v in solid: land.taken.append([Vector2(v.x, v.y), v.z])
	var who: Array = HOMES.get(land.kit, OTHER)
	_bird = who[1][0]
	_fly = who[1][1]
	var list: Array = who[0]
	var herd := {}			# animals of one kind stay near each other
	for i in many if not list.is_empty() else 0:
		var a := Animal.new()
		a.kind = list[i % list.size()]
		var at := Vector2(NAN, 0)
		for n in 60:
			var p: Vector2 = herd[a.kind] + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(1.0, 3.5) if herd.has(a.kind) and n < 40 else Vector2(_rng.randf_range(-11, 17), _rng.randf_range(-11, 11))
			if _free(p):
				at = p
				break
		if is_nan(at.x): continue
		herd[a.kind] = at
		a.pos = at
		a.goal = at
		a.home = at
		a.y = _land.height(at, _land.road(at))
		a.yaw = _rng.randf() * TAU
		a.wait = _rng.randf_range(0.5, 6.0)
		a.seed = _rng.randf() * 50.0
		ground.append(a)
	for i in mini(many, 9) if not _fly.is_empty() else 0:
		var a := Animal.new()
		a.kind = _fly
		a.home = Vector2(_rng.randf_range(-12, 22), _rng.randf_range(-12, 12))
		a.seed = i * 1.7
		air.append(a)


func _free(p: Vector2) -> bool: return not is_nan(_land.free_spot(p, 0.25, 2.5))


## A walk is fine when nothing stands in the way.
func _clear(a: Vector2, b: Vector2) -> bool:
	var n := maxi(1, ceili(a.distance_to(b) / 0.6))
	for i in range(1, n + 1): if not _free(a.lerp(b, float(i) / n)): return false
	return true


func _choose(a: Animal, away: Vector2 = Vector2.ZERO) -> void:
	for n in 5:
		var d := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.8, 3.2)
		if away != Vector2.ZERO: d = away.rotated(_rng.randf_range(-0.9, 0.9)) * _rng.randf_range(2.0, 4.0)
		elif a.pos.distance_to(a.home) > 5.0: d = (a.home - a.pos).limit_length(3.0).rotated(_rng.randf_range(-0.6, 0.6))
		if _clear(a.pos, a.pos + d):
			a.goal = a.pos + d
			return
	a.wait = _rng.randf_range(0.6, 2.0)


func update(dt: float, enemies: Array) -> void:
	_t += dt
	if dt <= 0.0: return
	if not ground.is_empty():		# one animal a frame looks around
		_look = (_look + 1) % ground.size()
		var a := ground[_look]
		if a.fear <= 0.0:
			for e in enemies:
				if e.alive and (e.pos as Vector2).distance_squared_to(a.pos) < 9.0:
					a.fear = 1.6
					a.wait = 0.0
					_choose(a, (a.pos - e.pos).normalized())
					break
	for a in ground:
		a.fear = maxf(0.0, a.fear - dt)
		var way: Array = WAYS[a.kind]
		var to := a.goal - a.pos
		var left := to.length()
		if left < 0.05:
			a.speed = move_toward(a.speed, 0.0, dt * 6.0)
			a.wait -= dt
			if a.wait <= 0.0:
				a.wait = _rng.randf_range(1.5, 7.0)
				_choose(a)
			continue
		var v: float = way[0] * (2.3 if a.fear > 0.0 else 1.0)
		a.speed = move_toward(a.speed, v, dt * 5.0)
		var want := atan2(to.x, to.y) + (PI * 0.5 if a.kind == "crab" else 0.0)
		a.yaw = lerp_angle(a.yaw, want, 1.0 - exp(-dt * 8.0))
		a.pos += to / left * minf(left, a.speed * dt)
		a.step += dt * a.speed * (11.0 if way[1] == 0.0 else 7.0)
		a.y = _land.height(a.pos, _land.road(a.pos))


func draw(batch: Callable, shade: Callable) -> void:
	for a in ground:
		var way: Array = WAYS[a.kind]
		var go := clampf(a.speed / maxf(0.2, way[0]), 0.0, 1.0)
		var hop: float = way[1] * absf(sin(a.step * 0.5)) * go
		var nose := 0.0
		if go < 0.1 and way[1] == 0.0: nose = 0.16 * clampf(sin(_t * 0.5 + a.seed) * 3.0 - 1.0, 0.0, 1.0)		# grazing
		var b := Basis(Vector3.UP, a.yaw) * Basis(Vector3.RIGHT, nose - 0.5 * hop * cos(a.step * 0.5))
		(batch.call("ANI-" + a.kind) as Batch).put(Transform3D(b, Vector3(a.pos.x, a.y + hop - nose * 0.1, a.pos.y)), Color.WHITE, Color(a.step, go, 0, 0))
		shade.call(Vector3(a.pos.x, a.y, a.pos.y), 0.3)
	for i in air.size():
		var a := air[i]
		var t := _t * 0.55 + a.seed * 3.0
		var p := Vector3(a.home.x + 1.9 * sin(t) + 0.5 * sin(t * 2.7), 0.95 + 0.35 * sin(t * 1.9 + a.seed), a.home.y + 1.6 * sin(t * 1.3 + 1.0))
		var d := Vector2(1.9 * cos(t) + 1.35 * cos(t * 2.7), 2.1 * cos(t * 1.3 + 1.0))
		(batch.call("ANI-" + a.kind) as Batch).put(Transform3D(Basis(Vector3.UP, atan2(d.x, d.y)).scaled(Vector3.ONE * 1.25), p), Color(WINGS[i % WINGS.size()]), Color(0, 0, 0, 0))
	if _bird.is_empty(): return
	for i in 5:		# a small flock that comes by now and then
		var t := fposmod(_t * 0.035 + 0.3, 1.0) * 2.6 - 0.15
		if t > 1.3: return
		var row := Vector2(-(absi(i - 2)) * 0.9, (i - 2) * 0.85 + 0.3 * sin(_t * 1.1 + i))
		var x := lerpf(-32.0, 40.0, t) + row.x
		var z := -5.0 + 7.0 * sin(t * 4.0 + _land.index) + row.y
		var dz := 28.0 * cos(t * 4.0 + _land.index)
		(batch.call("ANI-" + _bird) as Batch).put(Transform3D(Basis(Vector3.UP, atan2(72.0, dz)), Vector3(x, 4.6 + 0.3 * sin(_t * 1.7 + i * 2.0), z)), Color.WHITE, Color(0, 0, 0, 0))
