class_name BossBrain
extends RefCounted
## Interprets the data-driven mechanics of one boss. Every major attack is announced before it lands.

const Ev := CombatSim.Ev
const St := SimUnits.St

var sim: CombatSim
var boss: SimUnits.Enemy
var phase := 0
var timers: PackedFloat32Array = []
var plates_open := true
var plate_dr := 0.0
var window := 0.0
var window_vuln := 0.0
var rods: Array = []
var rod_dr := 0.0
var cycle_el := ""
var status_text := ""
var oath := 0.0				# seconds left of a spoken oath
var oath_from: BigNum = BigNum.ZERO
var oath_need := 0.0


func _init(s: CombatSim, b: SimUnits.Enemy) -> void:
	sim = s
	boss = b
	boss.resist = boss.resist.duplicate()
	_enter(0)


func phases() -> Array:
	return boss.def.phases


func current() -> Dictionary:
	return phases()[phase]


func _enter(i: int) -> void:
	phase = i
	timers = PackedFloat32Array()
	plates_open = true
	plate_dr = 0.0
	if not cycle_el.is_empty():
		boss.resist = (boss.def.resist as Dictionary).duplicate()
		cycle_el = ""
	for m: Dictionary in current().mech:
		match m.type:
			"plates": timers.append(float(m.open))
			"cycle": timers.append(0.1)
			_: timers.append(float(m.cd) * 0.55)
	if i > 0:
		sim._emit([Ev.BOSS_PHASE, boss, i])
		sim._emit([Ev.AOE, boss.pos, 5.0, "phase"])


func damage_factor() -> float:
	var k := 1.0
	if not plates_open:
		k *= 1.0 - plate_dr
	if window > 0.0:
		k *= 1.0 + window_vuln
	if rods.size() > 0:
		k *= pow(1.0 - rod_dr, rods.size())
	return k


func tick(dt: float) -> void:
	var next := phase + 1
	if next < phases().size() and boss.frac <= float(phases()[next].at):
		_enter(next)
	window -= dt
	oath -= dt
	rods = rods.filter(func(r: SimUnits.Enemy) -> bool: return r.alive)
	if boss.st_t[St.SILENCE] > 0.0 or boss.tell > 0.0:
		return
	var ready := boss.s > sim.routes[boss.lane].length * 0.3
	var list: Array = current().mech
	for i in list.size():
		var m: Dictionary = list[i]
		if not ready and m.type not in ["plates", "cycle"]:
			continue
		timers[i] -= dt
		if timers[i] > 0.0:
			continue
		match m.type:
			"plates":
				plates_open = not plates_open
				plate_dr = float(m.dr)
				timers[i] = float(m.open) if plates_open else float(m.shut)
				sim._emit([Ev.STATUS, boss, "open" if plates_open else "plated"])
			"cycle":
				timers[i] = float(m.every)
				var opts: Array = m.set.filter(func(x: String) -> bool: return x != cycle_el)
				if not cycle_el.is_empty():
					boss.resist[cycle_el] = float(boss.def.resist.get(cycle_el, 0.0))
				cycle_el = opts[sim.rng.randi() % opts.size()]
				boss.resist[cycle_el] = float(m.amount)
				sim._emit([Ev.STATUS, boss, "resist:" + cycle_el])
			_:
				timers[i] = float(m.cd)
				_use(m)
				return


func _tell(m: Dictionary, pos: Vector2, radius: float, label: String, fn: Callable) -> void:
	var t := float(m.get("tell", 1.0))
	boss.tell = t
	sim._emit([Ev.TELL, pos, radius, t, boss, label])
	sim.after(t, func() -> void:
		if boss.alive:
			fn.call())


func _use(m: Dictionary) -> void:
	match m.type:
		"slam":
			var t := boss.blocker if boss.blocker != null else _nearest()
			if t == null:
				return
			var at := t.pos
			_tell(m, at, float(m.radius), "Slam", func() -> void:
				for f in sim.fighters:
					if f.alive and f.pos.distance_to(at) <= float(m.radius):
						sim.hit_fighter(f, boss.dmg.mulf(m.coef), boss)
				sim._emit([Ev.AOE, at, float(m.radius), "slam"]))
		"zone":
			var t := sim._random_fighter()
			if t != null:
				boss.tell = float(m.tell) * 0.5
				sim.add_zone(t.pos, float(m.radius), float(m.dur), boss.dmg.mulf(m.coef), float(m.tell), boss)
		"pulse_window":
			_tell(m, boss.pos, 7.0, "Flame pulse", func() -> void:
				for f in sim.fighters:
					if f.alive and f.pos.distance_to(boss.pos) <= 7.0:
						sim.hit_fighter(f, boss.dmg.mulf(m.coef), boss)
				sim._emit([Ev.AOE, boss.pos, 7.0, "Fire"])
				_open_window(m))
		"chill":
			_tell(m, boss.pos, 9.0, "Frost pulse", func() -> void:
				for f in sim.fighters:
					if f.alive and f.pos.distance_to(boss.pos) <= 9.0:
						f.chill_t = float(m.dur)
						f.chill_a = float(m.amount)
						sim.hit_fighter(f, boss.dmg.mulf(0.5), boss)
				sim._emit([Ev.AOE, boss.pos, 9.0, "chill"])
				_open_window(m))
		"summon":
			_tell(m, boss.pos, 2.5, "Summons", func() -> void:
				for i in int(m.count):
					if boss.children < int(m.cap):
						sim.spawn_enemy(m.what, boss.lane, maxf(0.0, boss.s - 1.5 - i * 0.7), boss)
				sim._emit([Ev.AOE, boss.pos, 3.0, "summon"]))
		"shield":
			_tell(m, boss.pos, 2.5, "Shield", func() -> void:
				boss.shield = BigNum.maxb(boss.shield, boss.max_hp.mulf(m.amount))
				boss.shield_max = boss.max_hp.mulf(m.amount)
				sim._emit([Ev.AOE, boss.pos, 3.0, "arcane"]))
		"devour":
			_tell(m, boss.pos, 3.0, "Devour", func() -> void:
				sim.purse = maxf(0.4, sim.purse - float(m.amount))
				boss.hp = BigNum.minb(boss.max_hp, boss.hp.add(boss.max_hp.mulf(m.heal)))
				boss.frac = boss.hp.ratio(boss.max_hp)
				sim._emit([Ev.AOE, boss.pos, 3.0, "gold"])
				sim._emit([Ev.TEXT, boss.pos, "Bonus purse %d%%" % roundi(sim.purse * 100.0)]))
		"rods":
			_tell(m, boss.pos, 3.0, "Lightning rods", func() -> void:
				rod_dr = float(m.dr)
				for i in int(m.count):
					if rods.size() < int(m.count):
						var r := sim.spawn_enemy("ENM-004", boss.lane, maxf(0.0, boss.s - 0.5), boss)
						r.lat = 2.0 if i % 2 == 0 else -2.0
						r.speed = 0.0
						r.pos = sim.routes[boss.lane].at(r.s, r.lat)
						r.prev = r.pos
						rods.append(r))
		"root":
			var row := sim.rng.randi() % 3
			var at := sim.routes[boss.lane].slots[row * 3 + 1]
			_tell(m, at, 3.2, "Roots", func() -> void:
				for f in sim.fighters:
					if f.alive and f.lane == boss.lane and f.slot / 3 == row:
						f.root_t = float(m.dur)
				sim._emit([Ev.AOE, at, 3.2, "root"]))
		"weaken":
			_tell(m, boss.pos, 9.0, "Heavy ink", func() -> void:
				for f in sim.fighters:
					if f.alive:
						f.weaken_t = float(m.dur)
						f.weaken_a = float(m.amount)
				sim._emit([Ev.AOE, boss.pos, 9.0, "shadow"]))
		"charge":
			var t := boss.blocker if boss.blocker != null else _nearest()
			if t == null:
				return
			_tell(m, t.pos, 2.0, "Charge", func() -> void:
				if t.alive:
					sim.hit_fighter(t, boss.dmg.mulf(m.coef), boss)
				if boss.blocker == null and not boss.at_gate:
					boss.s = minf(sim.routes[boss.lane].length - 15.5, boss.s + 5.0) if boss.s < sim.routes[boss.lane].length - 15.5 else boss.s
					boss.pos = sim.routes[boss.lane].at(boss.s, boss.lat)
				sim._emit([Ev.AOE, t.pos, 2.4, "slam"]))
		"blink_back":
			_tell(m, boss.pos, 2.0, "Starleap", func() -> void:
				boss.s = maxf(0.0, boss.s - float(m.dist))
				boss.blocker = null
				boss.at_gate = false
				boss.pos = sim.routes[boss.lane].at(boss.s, boss.lat)
				boss.prev = boss.pos
				sim._emit([Ev.AOE, boss.pos, 3.0, "star"]))
		"cross":		# comes up on the next lane, as far along the road as before; on a single road it goes back a little
			var n := sim.routes.size()
			var to := (boss.lane + 1) % n
			var here := sim.routes[boss.lane]
			var s := boss.s / here.length * sim.routes[to].length if n > 1 else maxf(0.0, boss.s - 5.0)
			sim._emit([Ev.PORTAL, sim.routes[to].at(s), float(m.tell) + 1.0])
			_tell(m, sim.routes[to].at(s), 2.4, "Crosses over", func() -> void:
				boss.lane = to
				boss.s = s
				boss.blocker = null
				boss.at_gate = false
				boss.pos = sim.routes[to].at(s, boss.lat)
				boss.prev = boss.pos
				for f in sim.fighters: if f.target == boss: f.target = null
				sim._emit([Ev.AOE, boss.pos, 3.0, "star"]))
		"feast":		# eats its own helpers that still stand
			_tell(m, boss.pos, float(m.radius), "Feast", func() -> void:
				var eaten := 0
				for o in sim.enemies:
					if o.alive and o.parent == boss and o.pos.distance_to(boss.pos) <= float(m.radius):
						o.risen = true
						sim._kill(o, null)
						eaten += 1
				if eaten > 0:
					boss.hp = BigNum.minb(boss.max_hp, boss.hp.add(boss.max_hp.mulf(float(m.heal) * eaten)))
					boss.frac = boss.hp.ratio(boss.max_hp)
					sim._emit([Ev.TEXT, boss.pos, "Eats %d" % eaten])
				sim._emit([Ev.AOE, boss.pos, 3.0, "heal" if eaten > 0 else "root"]))
		"oath":			# five seconds to hurt it enough
			oath = float(m.tell)
			oath_from = boss.hp
			oath_need = float(m.need)
			_tell(m, boss.pos, 6.0, "Oath", func() -> void:
				oath = 0.0
				if oath_broken() >= 1.0:
					sim._emit([Ev.TEXT, boss.pos, "The oath breaks"])
					_open_window(m)
					return
				for f in sim.fighters: if f.alive: sim.hit_fighter(f, boss.dmg.mulf(m.coef), null)
				sim._emit([Ev.AOE, boss.pos, 12.0, "shadow"]))
		"portal":
			var lane := sim.rng.randi() % sim.routes.size()
			if sim.routes.size() > 1 and lane == boss.lane:
				lane = (lane + 1) % sim.routes.size()
			var r := sim.routes[lane]
			var s := r.length * 0.45
			sim._emit([Ev.PORTAL, r.at(s), float(m.tell) + 1.5])
			_tell(m, r.at(s), 2.2, "Portal", func() -> void:
				for i in int(m.count):
					if boss.children < 10:
						sim.spawn_enemy(m.what, lane, s - i * 0.6, boss))


## How much of the needed damage was done since the oath began, 0 to 1.
func oath_broken() -> float:
	return clampf(oath_from.sub(boss.hp).ratio(boss.max_hp) / oath_need, 0.0, 1.0) if oath_need > 0.0 else 0.0


func _open_window(m: Dictionary) -> void:
	window = float(m.window)
	window_vuln = float(m.vuln)
	sim._emit([Ev.STATUS, boss, "exposed"])


func _nearest() -> SimUnits.Fighter:
	var best: SimUnits.Fighter = null
	var bd := INF
	for f in sim.fighters:
		if f.alive:
			var d := f.pos.distance_squared_to(boss.pos)
			if d < bd:
				bd = d
				best = f
	return best


## Short state line for the boss bar.
func describe() -> String:
	var out := PackedStringArray()
	if oath > 0.0: out.append("Oath: %d%% broken, %d s" % [floori(oath_broken() * 100.0), ceili(oath)])
	if not plates_open:
		out.append("Plated: takes %d%% less" % roundi(plate_dr * 100.0))
	elif plate_dr > 0.0:
		out.append("Exposed")
	if window > 0.0:
		out.append("Vulnerable +%d%%" % roundi(window_vuln * 100.0))
	if not cycle_el.is_empty():
		out.append("Resists " + cycle_el)
	if rods.size() > 0:
		out.append("%d rods protect it" % rods.size())
	if boss.shield.signum() > 0:
		out.append("Shielded")
	return " · ".join(out)
