class_name OrderService
extends RefCounted
## Standing orders: "when this, then that". Orders are read from the top; for each kind of action the first one that holds
## counts. Plans, formations, speed, falling back and Rebirth are decided before a wave, commander abilities during it.
## An order is {when, v, then, w, on, n}: condition and its value, action and its value, switched on, how often it acted.

var game: Node
var state: PlayerState
var plan := ""					# the plan an order asks for now, "" when none does
var renew := false				# a Rebirth was ordered; the game does it at the next quiet moment
var beaten := 0					# defeats since the last new best wave
var _mark := {"beaten": 0.0, "still": 0.0}		# where the last fall back happened
var _best := 0
var _acc := 0


func _init(g: Node) -> void:
	game = g
	state = g.state
	_best = state.best_wave


static func when(id: String) -> Dictionary: return Content.order_whens.get(id, {})
static func then(id: String) -> Dictionary: return Content.order_thens.get(id, {})


func open() -> bool:
	return slots() > 0


func slots() -> int:
	return Content.order_data.slot_waves.filter(func(w: float) -> bool: return state.best_wave_ever + 1 >= int(w)).size()


func next_slot_wave() -> int:
	for w: float in Content.order_data.slot_waves:
		if state.best_wave_ever + 1 < int(w): return int(w)
	return 0


# --- writing orders ----------------------------------------------------------------------

func add() -> bool:
	if state.orders.size() >= slots(): return false
	state.orders.append({"when": "boss", "v": 0, "then": "skill", "w": "rally", "on": true, "n": 0})
	return true


func remove(i: int) -> void:
	state.orders.remove_at(i)


## Moves an order one place up (-1) or down (1).
func move(i: int, by: int) -> void:
	var to := i + by
	if to < 0 or to >= state.orders.size(): return
	var o: Dictionary = state.orders[i]
	state.orders[i] = state.orders[to]
	state.orders[to] = o


## Changes one part of an order; the parts that no longer fit fall back to the first choice that does.
func edit(i: int, part: String, value: Variant) -> void:
	var o: Dictionary = state.orders[i]
	o[part] = value
	if part == "when":
		o.v = int(when(value).get("values", [0])[0])
		if not value in then(o.then).with:
			for t: String in Content.order_thens:
				if value in Content.order_thens[t].with:
					o.then = t
					break
			o.w = choices(o.then).front()[1] if not choices(o.then).is_empty() else -1
	elif part == "then":
		if not o.when in then(value).with:
			o.when = then(value).with[0]
			o.v = int(when(o.when).get("values", [0])[0])
		o.w = choices(value).front()[1] if not choices(value).is_empty() else -1
	o.n = 0


## [[label, value]] an action can be given.
func choices(id: String) -> Array:
	match id:
		"skill": return Game.SKILLS.keys().map(func(k: String) -> Array: return [Game.SKILLS[k].name, k])
		"plan": return Content.plans.keys().filter(game.plans.known).map(func(p: String) -> Array: return [Content.plans[p].name, p])
		"formation": return range(state.presets.size()).map(func(i: int) -> Array: return [state.presets[i].name, i])
		"speed": return Content.speeds.filter(func(t: Dictionary) -> bool: return game.speeds.owned(int(t.x))).map(func(t: Dictionary) -> Array: return ["%d×" % int(t.x), int(t.x)])
		"back": return then(id).values.map(func(n: float) -> Array: return ["%d waves" % int(n), int(n)])
	return []


## Why an order cannot act at all, or "".
func trouble(o: Dictionary) -> String:
	if o.then == "rebirth": return "" if state.rebirths_total >= int(Content.order_data.rebirths) else "Do %d Rebirths by hand first (now %d)." % [int(Content.order_data.rebirths), state.rebirths_total]
	if choices(o.then).any(func(c: Array) -> bool: return typeof(c[1]) == typeof(o.w) and c[1] == o.w): return ""
	if o.then == "formation": return "Save a formation first (Battle, Formation)."
	if o.then == "plan": return "This plan is not known yet."
	return "This choice is not available."


## A saved formation was deleted: orders for it lose their target, later ones move up.
func preset_gone(i: int) -> void:
	for o: Dictionary in state.orders:
		if o.then != "formation": continue
		if int(o.w) == i: o.w = -1
		elif int(o.w) > i: o.w = int(o.w) - 1


# --- carrying them out ---------------------------------------------------------------------

func holds(o: Dictionary) -> bool:
	var sim: CombatSim = game.sim
	var main: bool = game.mode == "main"
	match o.when:
		"always": return true
		"boss": return Waves.is_boss(state.wave) if main else game.boss() != null
		"rule": return main and not Waves.rule(state.wave).is_empty()
		"fresh": return main and state.wave > state.best_wave
		"beaten": return beaten >= int(o.v)
		"still": return game.slow_for >= float(o.v) * 60.0
		"gate": return sim.gate_max.signum() > 0 and sim.gate_hp.lt(sim.gate_max.mulf(float(o.v) / 100.0))
		"foe":
			var b: SimUnits.Enemy = game.boss()
			return b != null and b.frac * 100.0 < float(o.v)
		"fallen": return sim.fighters.filter(func(f: SimUnits.Fighter) -> bool: return not f.alive).size() >= int(o.v)
		"crowd": return sim.enemies.filter(func(e: SimUnits.Enemy) -> bool: return e.alive).size() >= int(o.v)
	return false


## The first order of one kind that holds, or {}.
func _first(kind: String) -> Dictionary:
	for i in mini(state.orders.size(), slots()):
		var o: Dictionary = state.orders[i]
		if o.on and o.then == kind and trouble(o).is_empty() and holds(o): return o
	return {}


func _acted(o: Dictionary, text: String) -> void:
	o.n = int(o.n) + 1
	state.bump("orders")
	game.automation.note("Order: " + text)


func on_failed() -> void:
	beaten += 1


## Before a wave of the main road begins. May change the wave. True when the squad has to be placed again.
func before_wave() -> bool:
	if state.best_wave != _best:
		_best = state.best_wave
		beaten = 0
		_mark = {"beaten": 0.0, "still": 0.0}
	if state.orders.is_empty() and plan.is_empty() and not state.flags.has("order_before"): return false
	var o := _first("rebirth")
	if not o.is_empty() and _worth():
		renew = true
		_acted(o, "Rebirth")
		return false
	_fall_back()
	o = _first("plan")
	var want: String = o.w if not o.is_empty() else ""
	if want != plan:
		plan = want
		if not want.is_empty(): _acted(o, Content.plans[want].name)
	_speed(_first("speed"))
	return _formation(_first("formation"))


func _worth() -> bool:
	return game.prestige.missing("rebirth").is_empty() and game.prestige.stronger("rebirth") >= 1.5


func _fall_back() -> void:
	for i in mini(state.orders.size(), slots()):
		var o: Dictionary = state.orders[i]
		if not o.on or o.then != "back" or not trouble(o).is_empty(): continue
		var now: float = float(beaten) if o.when == "beaten" else game.slow_for / 60.0
		if now - float(_mark[o.when]) < float(o.v): continue
		_mark = {"beaten": float(beaten), "still": game.slow_for / 60.0}
		state.wave = maxi(1, state.wave - int(o.w))
		game.hold = false
		_acted(o, "fell back to wave %d" % state.wave)
		return


## What the player had chosen before an order took over; kept in the save so that closing the game loses nothing.
func _before() -> Dictionary:
	return state.flags.get_or_add("order_before", {})


func _tidy() -> void:
	if _before().is_empty(): state.flags.erase("order_before")


func _speed(o: Dictionary) -> void:
	var b := _before()
	if b.has("speed") and int(b.speed[1]) != game.speed: b.erase("speed")		# the player chose another one meanwhile
	if not o.is_empty():
		if int(o.w) != game.speed:
			if not b.has("speed"): b["speed"] = [game.speed, 0]
			game.set_speed(int(o.w))
			b.speed[1] = int(o.w)
			_acted(o, "speed %d×" % int(o.w))
	elif b.has("speed"):
		game.set_speed(int(b.speed[0]))
		b.erase("speed")
	_tidy()


func _formation(o: Dictionary) -> bool:
	var b := _before()
	var now := JSON.stringify(state.formation)
	if b.has("formation") and b.formation[1] != now: b.erase("formation")
	var did := false
	if not o.is_empty():
		if not b.has("formation") or int(b.formation[2]) != int(o.w):
			var mine: Array = b.formation[0] if b.has("formation") else state.formation.duplicate(true)
			if game.fighters.set_lanes(state.presets[int(o.w)].lanes):
				b["formation"] = [mine, JSON.stringify(state.formation), int(o.w)]
				_acted(o, str(state.presets[int(o.w)].name))
				did = true
	elif b.has("formation"):
		did = game.fighters.set_lanes(b.formation[0])
		b.erase("formation")
	_tidy()
	return did


## During a fight, four times per second of battle time.
func in_fight() -> void:
	_acc += 1
	if _acc < 5 or state.orders.is_empty(): return
	_acc = 0
	for i in mini(state.orders.size(), slots()):
		var o: Dictionary = state.orders[i]
		if not o.on or o.then != "skill" or not o.w is String or game.skill_cd.get(o.w, 1.0) > 0.0 or not holds(o): continue
		if o.w == "mend" and not _hurt(): continue
		if game.use_skill(o.w): _acted(o, Game.SKILLS[o.w].name)


## Mending is not wasted on a sound gate and healthy fighters.
func _hurt() -> bool:
	return game.sim.gate_hp.lt(game.sim.gate_max.mulf(0.9)) or game.sim.fighters.any(func(f: SimUnits.Fighter) -> bool: return f.alive and f.hp.lt(f.max_hp.mulf(0.7)))
