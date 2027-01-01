class_name CombatSim
extends RefCounted
## Fixed-step combat. Knows nothing about rendering, UI or saving; the game drains its results.
##
## Damage pipeline (one place, `hit_enemy`): base -> stat multipliers (already in FighterStats) -> critical ->
## conditional bonuses -> status amplification -> armour or resistance -> guards -> shield -> health -> events.

const TICK := 0.05
const EVENT_LIMIT := 600
const St := SimUnits.St

enum Phase { IDLE, FIGHT, CLEARED, FAILED }
## Presentation events: [kind, ...]
enum Ev { SHOT, HIT, DEATH, FDOWN, FREVIVE, ABILITY, HEAL, GATE_HIT, SPAWN, AOE, SUMMON, SUMMON_END, TELL, BOSS_PHASE, ZONE, ZONE_END,
	FHIT, CHAIN, SHIELD, BOSS_IN, MELEE, STATUS, PORTAL, TEXT, SHOT_POS,
	STRIKE,			# [enemy, fighter or null for the gate]: an ordinary blow of an enemy lands
	CAST,			# [enemy, type of ability]: the body shows that it does something
	SKILL }			# [id, place, radius, seconds until it lands]: a skill of the commander

var stats: StatService
var rng := RandomNumberGenerator.new()
var time := 0.0
var wave_time := 0.0
var phase: int = Phase.IDLE
var wave: WaveDef
var routes: Array[Route] = []
var fighters: Array[SimUnits.Fighter] = []
var enemies: Array[SimUnits.Enemy] = []
var structures: Array[SimUnits.Structure] = []
var summons: Array[SimUnits.Summon] = []
var fields: Array = []			# friendly ground fields: [pos, radius, life, coef per second, status, power, owner, tick]
var _elements := 1				# different elements on the field
var zones: Array[SimUnits.Zone] = []
var pending: Array[SimUnits.Pending] = []
var events: Array = []
var gate_hp: BigNum = BigNum.ONE
var gate_max: BigNum = BigNum.ONE
var marked: SimUnits.Enemy = null
var captains: Array[SimUnits.Enemy] = []		# elites that protect the others on a led wave
var rules: Dictionary = {}
var plan: Dictionary = {}				# rule of the battle plan: {type, ...}
var sky: Dictionary = {}				# rule of the sky: {type, every, ...}
var relic: Dictionary = {}				# rules of the worn relics: type -> strength
var _sky_t := 0.0
var _plan_t := 0.0
var _falls := 0						# enemies that fell this wave, for the Masked Ball
var _kettle_t := 0.0
var _rung := false						# the Second Bell was heard this wave
var _drum := PackedInt32Array([0, 0, 0])	# enemies defeated per lane (Drummer's Thumb)
var _twin := 0.0
var _anchor := 0.0
var _stood := false						# the plan already helped someone up this wave
var _trail := 0							# enemies defeated since the last boss (The Stag Hunt)
var _casts := 0
var _quiet := 0.0						# bonus from lanes without enemies (Three Gates)
var _busy: Array[bool] = []				# lanes with enemies

# drained by the game each frame
var coins: BigNum = BigNum.ZERO
var xp: BigNum = BigNum.ZERO
var killed: Dictionary = {}				# enemy id -> count
var bosses_killed: Array[String] = []
var elites_killed := 0
var crits := 0
var purse := 1.0						# share of the boss bonus left (Gilded Devourer)

# telemetry
var total_damage: BigNum = BigNum.ZERO
var boss_damage: BigNum = BigNum.ZERO
var best_hit: BigNum = BigNum.ZERO
var struct_damage: BigNum = BigNum.ZERO
var _dps_buckets: Array[BigNum] = []	# one per second
var _dps_acc: BigNum = BigNum.ZERO
var _dps_t := 0.0

var _uid := 0
var _spawn_i := 0
var _dirty_dead := false
var _enrage := 0.0
var _last_ability: Array = []			# [fighter, ability] for echoes
var _aim_t := 0.0
var _observe := 0.0
var covers: Array[SimUnits.Enemy] = []		# those who keep damage off others near them
var fallen: Array = []					# [id, lane, s] of the last ones to fall, for the Grave Gardener
var titled_killed := 0
var lore: Dictionary = {}				# id -> extra damage against that kind, from field notes
var lane_fx: Array = []				# per lane: [reach, critical chance, recharge, coins, quicker return, less harm, damage to elites and bosses] from structures


func _init(s: StatService) -> void:
	stats = s


# --- setup --------------------------------------------------------------------

func setup(realm: int, lanes: int, seed_value: int, rule_set: Dictionary = {}) -> void:
	rng.seed = seed_value
	rules = rule_set
	routes = Route.for_realm(realm, lanes)
	_clear_field()
	summons.clear()
	zones.clear()
	fields.clear()
	pending.clear()
	marked = null
	phase = Phase.IDLE


## Rebuilds fighters and structures from player state, keeping combat progress of units that stay.
func sync_units(formation: Array, structs: Dictionary) -> void:
	var old := {}
	for f in fighters:
		old[f.id] = f
	fighters.clear()
	plan = stats.game.plans.rule()
	sky = stats.game.skies.current().get("rule", {})
	relic = stats.game.items.relic_rules()
	_twin = float(relic.get("twin", 0.0))
	_anchor = float(relic.get("anchor", 0.0))
	var placed := 0
	var cap := int(rules.get("max_fighters", 99))
	var element := ""
	for lane in mini(formation.size(), routes.size()):
		for slot in 9:
			var id: String = formation[lane][slot]
			if id.is_empty() or placed >= cap:
				continue
			var st := stats.fighter(id)
			if rules.has("one_element"):
				if element.is_empty():
					element = st.def.element
				elif st.def.element != element:
					continue
			placed += 1
			var f: SimUnits.Fighter = old.get(id)
			if f == null:
				f = SimUnits.Fighter.new()
				f.id = id
				f.hp = st.hp
				f.max_hp = st.hp
				f.cd = rng.randf() * 0.4
				f.ab = PackedFloat32Array([float(st.def.abilities[0].cd) * 0.4, float(st.def.abilities[1].cd) * 0.7])
			elif not f.max_hp.eq(st.hp):
				f.hp = st.hp.mulf(clampf(f.hp.ratio(f.max_hp), 0.0, 1.0))
				f.max_hp = st.hp
			f.st = st
			f.lane = lane
			f.slot = slot
			f.front = slot < 3
			f.ranged = st.def.shot != "melee"
			f.pos = routes[lane].slots[slot]
			f.path_s = routes[lane].slot_s[slot]
			fighters.append(f)
	_count_company()
	for f in fighters:
		f.aura_dmg = 0.0
		f.aura_guard = 0.0
		f.aura_cdr = 0.0
		for o in fighters:
			if o.lane == f.lane:
				f.aura_dmg += float(o.st.def.passive.get("aura_dmg", 0.0)) * (1.0 + o.st.buff)
				f.aura_guard += float(o.st.def.passive.get("aura_guard", 0.0))
				f.aura_cdr += float(o.st.def.passive.get("aura_cdr", 0.0))
	for e in enemies:
		if e.blocker != null and not e.blocker in fighters:
			e.blocker = null
	_sync_structures(structs)
	var g := stats.gate_hp()
	if not g.eq(gate_max):
		gate_hp = g.mulf(clampf(gate_hp.ratio(gate_max), 0.0, 1.0))
		gate_max = g


## Numbers that team passives read: comrades in the lane, of the same element, and different elements in all.
func _count_company() -> void:
	var by := {}
	var lanes := {}
	for f in fighters:
		by[f.st.def.element] = int(by.get(f.st.def.element, 0)) + 1
		lanes[f.lane] = int(lanes.get(f.lane, 0)) + 1
	_elements = maxi(1, by.size())
	for f in fighters:
		f.kin = int(by[f.st.def.element]) - 1
		f.company = int(lanes[f.lane]) - 1


func _sync_structures(structs: Dictionary) -> void:
	var old := {}
	for s in structures:
		old[s.key] = s
	structures.clear()
	lane_fx.clear()
	for i in routes.size(): lane_fx.append([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	if rules.has("no_structures"):
		return
	var base := stats.structure_base()
	var m := stats.mods
	var relay := {}
	var mirror := {}
	for k: String in structs:
		if structs[k].type == "relay_structure":
			var ln := int(k.split(":")[0])
			var x := BuildService.craft_fx("relay_structure", structs[k].get("craft", ""), int(structs[k].level))
			relay[ln] = float(relay.get(ln, 0.0)) + (0.12 + 0.02 * (int(structs[k].level) - 1)) * float(x.get("power", 1.0))
			mirror[ln] = maxf(float(mirror.get(ln, 0.0)), float(x.get("reach", 0.0)))
	for k: String in structs:
		var kp := k.split(":")
		var lane := int(kp[0])
		if lane >= routes.size():
			continue
		var s: SimUnits.Structure = old.get(k)
		if s == null or s.def.id != structs[k].type:
			s = SimUnits.Structure.new()
			s.key = k
		s.def = Content.structures[structs[k].type]
		s.level = int(structs[k].level)
		s.fx = BuildService.craft_fx(s.def.id, structs[k].get("craft", ""), s.level)
		s.power = float(s.fx.get("power", 1.0))
		s.policy = int(structs[k].get("aim", Targeting.from_name(s.def.get("policy", "first"))))
		s.lane = lane
		s.plot = int(kp[1])
		s.pos = routes[lane].plots[s.plot]
		s.dmg = base.mulf(float(s.def.get("atk", s.fx.get("hurt", 0.0))) * float(s.fx.get("atk", 1.0)) * 0.42 * StatService.structure_training(s.level, m.total("sdmg:all").mul(m.total("sdmg:" + s.def.id))) * m.totalf("tower_dmg"))
		s.interval = float(s.def.get("interval", 1.0)) / float(s.fx.get("rate", 1.0)) / (1.0 + minf(2.0, m.sum("srate:all") + float(relay.get(lane, 0.0))))
		s.range = float(s.def.get("range", 10.0)) * (1.0 + minf(0.6, m.sum("srange:all"))) * float(s.fx.get("range", 1.0)) * (1.0 + float(mirror.get(lane, 0.0)))
		s.splash = float(s.def.get("splash", 0.0)) * (1.0 + minf(1.0, m.sum("splash:structure"))) * float(s.fx.get("splash", 1.0))
		structures.append(s)
		lane_fx[lane][4] = maxf(lane_fx[lane][4], float(s.fx.get("revive", 1.0)) - 1.0)
		lane_fx[lane][5] = maxf(lane_fx[lane][5], float(s.fx.get("guard", 0.0)))
		lane_fx[lane][6] = maxf(lane_fx[lane][6], float(s.fx.get("bane", 0.0)))
		match s.def.kind:
			"watch":
				lane_fx[lane][0] = maxf(lane_fx[lane][0], BuildService.strength(s.def, s.level) * s.power)
				lane_fx[lane][1] = maxf(lane_fx[lane][1], minf(0.2, float(s.def.crit) + float(s.def.crit_per) * (s.level - 1)) * float(s.fx.get("crit", 1.0)))
			"beacon": lane_fx[lane][2] = maxf(lane_fx[lane][2], BuildService.strength(s.def, s.level) * s.power)
			"scout": lane_fx[lane][3] = maxf(lane_fx[lane][3], BuildService.strength(s.def, s.level) * s.power)


func start_wave(w: WaveDef) -> void:
	wave = w
	wave_time = 0.0
	_spawn_i = 0
	_enrage = 0.0
	purse = 1.0
	phase = Phase.FIGHT
	_clear_field()
	zones.clear()
	pending.clear()
	marked = null
	captains.clear()
	covers.clear()
	fallen.clear()
	_stood = false
	_rung = false
	_drum.fill(0)
	_sky_t = float(sky.get("every", 0.0)) * 0.5
	_kettle_t = 3.0
	_plan_t = float(plan.get("every", 0.0)) * 0.5
	_falls = 0
	gate_hp = gate_max
	for f in fighters:
		if not f.alive:
			f.alive = true
			_emit([Ev.FREVIVE, f])
		f.hp = f.max_hp
		f.blocking = 0
		f.target = null
		f.streak = 0.0
		f.ramp = 0.0
		f.swings = 0
		f.saved = false
		if relic.has("early"):
			for i in 2: f.ab[i] -= float(f.st.def.abilities[i].cd) * float(relic.early)
		if f.st.def.passive.has("start"): _trigger(f, f.st.def.passive.start, null)
	for i in w.bosses.size():
		_spawn_boss(w.bosses[i], i % routes.size(), i)


## Breaks reference cycles so finished enemies are freed.
func _release(e: SimUnits.Enemy) -> void:
	e.brain = null
	e.blocker = null
	e.parent = null
	e.dot_src = null


func _clear_field() -> void:
	for e in enemies:
		_release(e)
	enemies.clear()
	for f in fighters:
		f.target = null


## Call before dropping the simulation.
func dispose() -> void:
	_clear_field()
	pending.clear()
	summons.clear()
	zones.clear()
	events.clear()
	structures.clear()
	fighters.clear()
	captains.clear()
	covers.clear()
	_last_ability.clear()
	marked = null


func _emit(ev: Array) -> void:
	if events.size() < EVENT_LIMIT:
		events.append(ev)


# --- main step ----------------------------------------------------------------

func tick() -> void:
	time += TICK
	_dps_t += TICK
	if _dps_t >= 1.0:
		_dps_t -= 1.0
		_dps_buckets.append(_dps_acc)
		_dps_acc = BigNum.ZERO
		if _dps_buckets.size() > 60:
			_dps_buckets.pop_front()
	if phase != Phase.FIGHT:
		_idle_recover()
		return
	wave_time += TICK
	var sp := wave.spawns
	while _spawn_i < sp.size() and sp[_spawn_i][0] <= wave_time:
		if enemies.size() >= int(Content.balance.wave.max_alive):
			break
		spawn_enemy(sp[_spawn_i][1], sp[_spawn_i][2])
		_spawn_i += 1
	var i := 0
	while i < pending.size():
		pending[i].t -= TICK
		if pending[i].t <= 0.0:
			var fn := pending[i].fn
			pending.remove_at(i)
			fn.call()
		else:
			i += 1
	_tick_enemies()
	if plan.get("type", "") == "quiet": _count_quiet()
	if not sky.is_empty() or relic.has("kettle"): _tick_weather()
	if plan.has("every") and plan.get("type", "") in ["tide", "sandglass"]: _tick_plan()
	_tick_fighters()
	_tick_structures()
	_tick_summons()
	_tick_fields()
	_tick_zones()
	if _dirty_dead:
		_dirty_dead = false
		for e in enemies:
			if not e.alive:
				_release(e)
		enemies = enemies.filter(func(e: SimUnits.Enemy) -> bool: return e.alive)
		if marked != null and not marked.alive:
			marked = null
	var gr := stats.mods.sum("gate_regen_pct")
	for f in fighters:
		if f.alive:
			gr += float(f.st.def.passive.get("gate_regen", 0.0))
	if gr > 0.0 and gate_hp.lt(gate_max):
		gate_hp = BigNum.minb(gate_max, gate_hp.add(gate_max.mulf(gr * (1.0 + stats.mods.sum("gate_regen")) * TICK)))
	if gate_hp.signum() <= 0:
		gate_hp = BigNum.ZERO
		phase = Phase.FAILED
	elif _spawn_i >= sp.size() and enemies.is_empty() and pending.is_empty():
		phase = Phase.CLEARED


## Three Gates: every open lane without enemies strengthens the others.
func _count_quiet() -> void:
	_busy.resize(routes.size())
	_busy.fill(false)
	for e in enemies: _busy[e.lane] = true
	_quiet = float(plan.per) * _busy.count(false)


## Plans that act by the clock: the Tide Table and the Sandglass.
func _tick_plan() -> void:
	if enemies.is_empty(): return
	_plan_t -= TICK
	if _plan_t > 0.0: return
	_plan_t = float(plan.every)
	if plan.type == "tide":
		_emit([Ev.AOE, Route.gate_pos() + Vector2(8.0, 0.0), 6.0, "phase"])
		for e: SimUnits.Enemy in enemies.duplicate():
			if not e.alive: continue
			if not e.boss: knock(e, float(plan.push))
			_from_above(e, float(plan.secs))
	else:
		for e in enemies:
			if e.alive: _hold(e, float(plan.hold))


## Holds an enemy in place; a boss only slows down.
func _hold(e: SimUnits.Enemy, secs: float) -> void:
	if e.boss: apply_status(e, "chill", 0.3, secs, null)
	else: apply_status(e, "freeze", 1.0, secs, null)


## What falls from the sky by itself: gusts, rime, lightning, stars, and the Storm Kettle.
func _tick_weather() -> void:
	if relic.has("kettle"):
		_kettle_t -= TICK
		if _kettle_t <= 0.0 and _strike(float(relic.kettle)): _kettle_t = 6.0
	if sky.is_empty() or enemies.is_empty(): return
	_sky_t -= TICK
	if _sky_t > 0.0: return
	_sky_t = float(sky.every)
	match sky.type:
		"gust":
			for e in enemies:
				if e.alive and not e.boss: knock(e, float(sky.push))
			_emit([Ev.AOE, Route.gate_pos() + Vector2(8.0, 0.0), 6.0, "phase"])
		"rime":
			for e in enemies:
				if e.alive: apply_status(e, "chill", float(sky.power), float(sky.dur), null)
		"bolt":
			if not _strike(float(sky.secs)): _sky_t = 0.5
		"stars":
			var best: SimUnits.Enemy = null
			var most := 0
			for e in enemies:
				if not e.alive or not e.targetable(): continue
				var n := near(e.pos, float(sky.radius), 12).size()
				if n > most:
					most = n
					best = e
			if best == null: return
			var at := best.pos
			_emit([Ev.TELL, at, float(sky.radius), 0.7, null, ""])
			after(0.7, func() -> void:
				_emit([Ev.AOE, at, float(sky.get("radius", 3.0)), "star"])
				for e in near(at, float(sky.get("radius", 3.0)), 40): _from_above(e, float(sky.get("secs", 0.0))))


## Lightning into the toughest enemy, worth `secs` seconds of the squad's strength. False when nobody can be struck.
func _strike(secs: float) -> bool:
	var t := pick_target(Route.gate_pos(), 200.0, Targeting.STRONGEST, true)
	if t == null: return false
	_emit([Ev.CHAIN, t.pos + Vector2(1.5, -9.0), t.pos])
	_emit([Ev.AOE, t.pos, 1.4, "shock"])
	_from_above(t, secs)
	return true


func _from_above(e: SimUnits.Enemy, secs: float) -> void:
	_damage(e, stats.squad_dps().mulf(secs * _enemy_guard(e)), null, false, false)


func _idle_recover() -> void:
	for f in fighters:
		if f.alive and f.hp.lt(f.max_hp):
			f.hp = BigNum.minb(f.max_hp, f.hp.add(f.max_hp.mulf(0.5 * TICK)))
	for j in range(summons.size() - 1, -1, -1):
		summons[j].life -= TICK
		if summons[j].life <= 0.0:
			_emit([Ev.SUMMON_END, summons[j].uid])
			summons.remove_at(j)


## Damage per second over the last `window` seconds of simulation time.
func observed_dps(window: int) -> BigNum:
	var n := mini(window, _dps_buckets.size())
	if n == 0:
		return BigNum.ZERO
	var t := BigNum.ZERO
	for k in range(_dps_buckets.size() - n, _dps_buckets.size()):
		t = t.add(_dps_buckets[k])
	return t.mulf(1.0 / n)


# --- enemies ------------------------------------------------------------------

func _base_enemy(def: Dictionary, lane: int) -> SimUnits.Enemy:
	var e := SimUnits.Enemy.new()
	_uid += 1
	e.uid = _uid
	e.def = def
	e.id = def.id
	e.lane = clampi(lane, 0, routes.size() - 1)
	e.st_t.resize(St.COUNT)
	e.st_p.resize(St.COUNT)
	e.resist = def.resist
	if not wave.attuned.is_empty():
		e.resist = def.resist.duplicate()
		e.resist[wave.attuned[0]] = minf(0.75, float(e.resist.get(wave.attuned[0], 0.0)) + 0.4)
		e.resist[wave.attuned[1]] = float(e.resist.get(wave.attuned[1], 0.0)) - 0.4
	e.armour = float(def.armour) + wave.armour_add
	e.speed = float(def.speed) * float(Route.data().speed_scale) * wave.speed_mult
	e.interval = float(def.interval)
	e.scale = float(def.scale)
	e.lat = rng.randf_range(-1.2, 1.2)
	e.pos = routes[e.lane].at(0.0, e.lat)
	e.prev = e.pos
	return e


## Enemies of this wave that have not come yet.
func waiting_enemies() -> int:
	return 0 if wave == null or phase != Phase.FIGHT else maxi(0, wave.spawns.size() - _spawn_i)


func spawn_enemy(id: String, lane: int, at_s: float = 0.0, parent: SimUnits.Enemy = null) -> SimUnits.Enemy:
	var def: Dictionary = Content.enemies[id]
	var e := _base_enemy(def, lane)
	e.elite = def.get("elite", false)
	e.air = def.get("air", false)
	e.support = def.get("support", false)
	e.max_hp = wave.hp.mulf(float(def.hp))
	e.hp = e.max_hp
	e.dmg = wave.dmg.mulf(float(def.dmg))
	e.reward = float(def.reward)
	_gifts(e, def)
	if e.elite and not wave.title.is_empty(): _entitle(e, wave.title)
	e.s = at_s
	e.pos = routes[e.lane].at(e.s, e.lat)
	e.prev = e.pos
	if def.has("shield") or wave.ward > 0.0 or (e.title != "" and wave.title.has("shield")):
		e.shield = e.max_hp.mulf(float(def.get("shield", 0.0)) + wave.ward + (float(wave.title.get("shield", 0.0)) if e.title != "" else 0.0))
		e.shield_max = e.shield
	if e.elite and wave.led > 0.0: captains.append(e)
	if def.has("ability"):
		e.ab_cd = float(def.ability.cd) * rng.randf_range(0.5, 1.0)
	if parent != null:
		e.minion = true
		e.parent = parent
		e.reward *= 0.25
		parent.children += 1
	enemies.append(e)
	_emit([Ev.SPAWN, e])
	if e.title != "": _emit([Ev.TEXT, routes[e.lane].at(e.s + 3.0, e.lat), "%s %s" % [e.title, def.name]])
	_mark_in(e)
	return e


## What a kind can do beside its ability.
func _gifts(e: SimUnits.Enemy, def: Dictionary) -> void:
	e.lore = 1.0 + float(lore.get(e.id, 0.0))
	e.rise = float(def.get("rise", 0.0))
	e.facet = float(def.get("facet", 0.0))
	e.adapt = float(def.get("adapt", 0.0))
	if e.adapt > 0.0: e.resist = e.resist.duplicate()
	if def.has("cover"):
		e.cover = def.cover
		covers.append(e)


## A title makes an elite stronger in one way (data/waves/bands.json, "titles").
func _entitle(e: SimUnits.Enemy, t: Dictionary) -> void:
	e.title = t.name
	e.max_hp = e.max_hp.mulf(float(t.get("hp", 1.0)))
	e.hp = e.max_hp
	e.dmg = e.dmg.mulf(float(t.get("dmg", 1.0)))
	e.speed *= float(t.get("pace", 1.0))
	e.interval /= float(t.get("pace", 1.0))
	e.armour += float(t.get("armour", 0.0))
	e.reward *= float(t.get("reward", 1.0))
	e.rise = maxf(e.rise, float(t.get("rise", 0.0)))
	e.burst = float(t.get("burst", 0.0))
	e.leech = float(t.get("leech", 0.0))
	e.steady = t.has("steady")
	if t.has("cover"):
		e.cover = t.cover
		covers.append(e)


## The Long Watch: whoever steps onto the road is seen.
func _mark_in(e: SimUnits.Enemy) -> void:
	match plan.get("type", ""):
		"mark_in": apply_status(e, "mark", float(plan.power), float(plan.dur), null)
		"frost_in":
			if not e.boss: _hold(e, float(plan.hold))
			apply_status(e, "chill", float(plan.power), float(plan.dur), null)


func _spawn_boss(id: String, lane: int, order: int) -> void:
	var def: Dictionary = Content.bosses[id]
	var e := _base_enemy(def, lane)
	var b: Dictionary = Content.balance.enemy
	e.boss = true
	e.lat = 0.0
	e.max_hp = wave.hp.mulf(float(def.hp) * float(b.boss_hp) * (1.0 - float(relic.get("crown", 0.0))))
	e.hp = e.max_hp
	e.dmg = wave.dmg.mulf(float(def.dmg))
	e.reward = float(b.boss_coin)
	e.lore = 1.0 + float(lore.get(id, 0.0))
	e.s = -2.0 * order
	e.brain = BossBrain.new(self, e)
	enemies.append(e)
	_emit([Ev.SPAWN, e])
	_emit([Ev.BOSS_IN, e])
	_mark_in(e)


func _tick_enemies() -> void:
	var en := enemies
	for idx in en.size():
		var e: SimUnits.Enemy = en[idx]
		if not e.alive:
			continue
		e.prev = e.pos
		var tt := e.st_t
		if tt[St.BURN] > 0.0 or tt[St.POISON] > 0.0:
			_tick_dots(e)
			if not e.alive:
				continue
		elif wave.regrowth > 0.0 and e.frac < 1.0 and not e.boss:
			e.hp = BigNum.minb(e.max_hp, e.hp.add(e.max_hp.mulf(wave.regrowth * TICK)))
			e.frac = e.hp.ratio(e.max_hp)
		for k in St.COUNT:
			if tt[k] > 0.0:
				tt[k] -= TICK
		e.st_t = tt
		if e.haste_t > 0.0:
			e.haste_t -= TICK
			if e.haste_t <= 0.0:
				e.haste = 0.0
		if e.dummy:
			continue
		if e.brain != null:
			e.brain.tick(TICK)
			if not e.alive:
				continue
		elif e.def.has("ability") and tt[St.SILENCE] <= 0.0 and tt[St.FREEZE] <= 0.0:
			_tick_ability(e)
		if tt[St.FREEZE] > 0.0:
			e.moving = false
			continue
		var slow := 1.0 - (e.st_p[St.CHILL] if tt[St.CHILL] > 0.0 else 0.0) * (0.5 if e.boss else 1.0)
		if relic.has("moth") and (tt[St.BURN] > 0.0 or tt[St.POISON] > 0.0): slow *= 1.0 - float(relic.moth) * (0.5 if e.boss else 1.0)
		var rate := slow * (1.0 + e.haste + (wave.frenzy if e.frac < 0.5 else 0.0))
		if e.tell > 0.0:
			e.tell -= TICK
			e.moving = false
			continue
		if e.blocker != null and not e.blocker.alive:
			e.blocker = null
		if e.blocker == null and not e.at_gate:
			if tt[St.ROOT] <= 0.0:
				e.s += e.speed * rate * TICK
				if not e.air:
					_try_block(e)
				if e.s >= routes[e.lane].length - 0.6 - e.scale * 0.4:
					e.s = routes[e.lane].length - 0.6 - e.scale * 0.4
					e.at_gate = true
				e.pos = routes[e.lane].at(e.s, e.lat)
				e.moving = true
			else:
				e.moving = false
			continue
		e.moving = false
		e.cd -= TICK * rate
		if e.cd <= 0.0:
			e.cd = e.interval
			var d := e.dmg
			if tt[St.WEAKEN] > 0.0:
				d = d.mulf(1.0 - minf(0.7, e.st_p[St.WEAKEN]))
			if _enrage_mult() > 1.0:
				d = d.mulf(_enrage_mult())
			if e.at_gate:
				_emit([Ev.STRIKE, e, null])
				hit_gate(d, e)
			else:
				var f := e.blocker
				_emit([Ev.STRIKE, e, f])
				hit_fighter(f, d, e)
				if e.alive and e.def.has("on_hit") and f.alive:
					f.weaken_a = maxf(float(e.def.on_hit.weaken), f.weaken_a if f.weaken_t > 0.0 else 0.0)
					f.weaken_t = maxf(f.weaken_t, float(e.def.on_hit.dur))
			if e.leech > 0.0 and e.alive:
				e.hp = BigNum.minb(e.max_hp, e.hp.add(e.max_hp.mulf(e.leech)))
				e.frac = e.hp.ratio(e.max_hp)


func _enrage_mult() -> float:
	var w: Dictionary = Content.balance.wave
	return 1.0 + maxf(0.0, wave_time - float(w.enrage_at)) * float(w.enrage_per_sec)


func enraged() -> bool:
	return phase == Phase.FIGHT and wave_time > float(Content.balance.wave.enrage_at)


func _try_block(e: SimUnits.Enemy) -> void:
	for f in fighters:
		if f.front and f.alive and f.lane == e.lane:
			var gap := 1.0 + e.scale * 0.45
			if e.s >= f.path_s - gap and e.s < f.path_s + 0.5:
				var cap := 3 if not e.boss else 99
				var n := 0
				for o in enemies:
					if o.blocker == f:
						n += 1
				if n < cap:
					e.blocker = f
					e.s = minf(e.s, f.path_s - gap * 0.9)
					return


func _tick_dots(e: SimUnits.Enemy) -> void:
	var d := BigNum.ZERO
	if e.st_t[St.BURN] > 0.0:
		d = d.add(e.burn_dps.mulf(1.0 - _resist(e, "Fire", 0.0)))
	if e.st_t[St.POISON] > 0.0:
		d = d.add(e.poison_dps)
	_damage(e, d.mulf(TICK), e.dot_src, false, true)


func _tick_ability(e: SimUnits.Enemy) -> void:
	var a: Dictionary = e.def.ability
	if e.special_t > 0.0:
		e.special_t -= TICK
		if e.special_t <= 0.0:
			_emit([Ev.STATUS, e, ""])
	e.ab_cd -= TICK
	if e.ab_cd > 0.0:
		return
	e.ab_cd = float(a.cd)
	if a.type not in ["lob", "charge", "zone"]: _emit([Ev.CAST, e, a.type])		# those announce themselves
	match a.type:
		"heal_pulse":
			var r2 := float(a.radius) * float(a.radius)
			var used := false
			for o in enemies:
				if o.alive and o.pos.distance_squared_to(e.pos) <= r2:
					if o.hp.lt(o.max_hp):
						o.hp = BigNum.minb(o.max_hp, o.hp.add(o.max_hp.mulf(float(a.amount) * (0.2 if o.boss else 1.0))))
						o.frac = o.hp.ratio(o.max_hp)
						used = true
					if a.has("haste") and o != e:
						o.haste = float(a.haste)
						o.haste_t = 3.0
						used = true
			if used:
				_emit([Ev.AOE, e.pos, float(a.radius), "heal"])
		"summon":
			if e.children < int(a.cap):
				for i in int(a.count): if e.children < int(a.cap): spawn_enemy(a.what, e.lane, maxf(0.0, e.s - 1.0 - 0.7 * i), e)
				_emit([Ev.AOE, e.pos, 1.5, "summon"])
			if a.has("haste"): _hurry(e, 6.0, float(a.haste), 3.0)
		"march":
			if _hurry(e, float(a.radius), float(a.amount), float(a.dur)): _emit([Ev.AOE, e.pos, float(a.radius), "gold"])
		"lob":
			var far: SimUnits.Fighter = null		# whoever stands farthest back within reach
			for f in fighters:
				if f.alive and f.pos.distance_to(e.pos) <= float(a.range) and (far == null or f.pos.distance_squared_to(e.pos) > far.pos.distance_squared_to(e.pos)): far = f
			if far == null:
				e.ab_cd = 0.5
				return
			var at := far.pos
			_emit([Ev.TELL, at, float(a.radius), float(a.tell), e, "Hot stone"])
			after(float(a.tell), func() -> void:
				for f in fighters: if f.alive and f.pos.distance_to(at) <= float(a.radius): hit_fighter(f, e.dmg.mulf(a.coef), null)
				_emit([Ev.AOE, at, float(a.radius), "slam"]))
		"blot":
			var close: SimUnits.Fighter = null
			for f in fighters:
				if f.alive and f.pos.distance_to(e.pos) <= float(a.range) and (close == null or f.pos.distance_squared_to(e.pos) < close.pos.distance_squared_to(e.pos)): close = f
			if close != null:
				for i in 2: close.ab[i] = maxf(0.0, close.ab[i]) + float(a.delay)
				_emit([Ev.CHAIN, e.pos, close.pos])
				_emit([Ev.AOE, close.pos, 1.4, "shadow"])
		"raise":
			if e.children < int(a.cap) and not fallen.is_empty():
				var g: Array = fallen.pop_back()
				var up := spawn_enemy(g[0], g[1], g[2], e)
				up.risen = true
				up.hp = up.max_hp.mulf(float(a.share))
				up.frac = float(a.share)
				_emit([Ev.AOE, up.pos, 1.6, "root"])
		"reflect", "evade", "burrow", "shell":
			if a.type == "burrow" and (e.blocker != null or e.at_gate):
				return
			e.special_t = float(a.dur)
			_emit([Ev.STATUS, e, a.type])
		"disrupt":
			var pool := structures.filter(func(s: SimUnits.Structure) -> bool: return s.pos.distance_to(e.pos) < 14.0)
			if pool.size() > 0:
				var s: SimUnits.Structure = pool[rng.randi() % pool.size()]
				s.slow_t = float(a.dur)
				s.slow_a = float(a.amount)
				_emit([Ev.AOE, s.pos, 1.8, "disrupt"])
		"charge":
			if e.blocker != null:
				var t := e.blocker
				e.tell = float(a.tell)
				_emit([Ev.TELL, t.pos, 1.6, float(a.tell), e, "Charge"])
				after(float(a.tell), func() -> void:
					if e.alive and t.alive:
						hit_fighter(t, e.dmg.mulf(a.coef), e)
						_emit([Ev.AOE, t.pos, 1.8, "slam"]))
		"zone":
			var t := _random_fighter()
			if t != null:
				add_zone(t.pos, float(a.radius), float(a.dur), e.dmg.mulf(a.coef), 1.0, e)
		"chill_pulse":
			for f in fighters:
				if f.alive and f.pos.distance_to(e.pos) <= float(a.radius):
					f.chill_t = float(a.dur)
					f.chill_a = float(a.amount)
			_emit([Ev.AOE, e.pos, float(a.radius), "chill"])
		"chain_strike":
			var live := fighters.filter(func(f: SimUnits.Fighter) -> bool: return f.alive and f.pos.distance_to(e.pos) < 12.0)
			if live.size() > 0:
				live.sort_custom(func(x: SimUnits.Fighter, y: SimUnits.Fighter) -> bool: return x.pos.distance_squared_to(e.pos) < y.pos.distance_squared_to(e.pos))
				var from := e.pos
				var amount := e.dmg.mulf(a.coef)
				for i in mini(int(a.jumps), live.size()):
					_emit([Ev.CHAIN, from, live[i].pos])
					hit_fighter(live[i], amount, e)
					from = live[i].pos
					amount = amount.mulf(0.8)
		"leap_weakest":
			var weak: SimUnits.Fighter = null
			for f in fighters:
				if f.alive and f.pos.distance_to(e.pos) < 11.0 and (weak == null or f.hp.lt(weak.hp)):
					weak = f
			if weak != null:
				_emit([Ev.CHAIN, e.pos, weak.pos])
				hit_fighter(weak, e.dmg.mulf(a.coef), e)


## Hurries the others near an enemy. True when there was anyone.
func _hurry(e: SimUnits.Enemy, radius: float, amount: float, dur: float) -> bool:
	var any := false
	for o in enemies:
		if o.alive and o != e and o.pos.distance_to(e.pos) <= radius:
			o.haste = maxf(amount, o.haste if o.haste_t > 0.0 else 0.0)
			o.haste_t = maxf(o.haste_t, dur)
			any = true
	return any


func after(t: float, fn: Callable) -> void:
	var p := SimUnits.Pending.new()
	p.t = t
	p.fn = fn
	pending.append(p)


func _random_fighter() -> SimUnits.Fighter:
	var live := fighters.filter(func(f: SimUnits.Fighter) -> bool: return f.alive)
	return live[rng.randi() % live.size()] if live.size() > 0 else null


func add_zone(pos: Vector2, radius: float, life: float, dps: BigNum, tell: float, src: SimUnits.Enemy) -> void:
	_emit([Ev.TELL, pos, radius, tell, src, "Ember"])
	after(tell, func() -> void:
		var z := SimUnits.Zone.new()
		_uid += 1
		z.uid = _uid
		z.pos = pos
		z.radius = radius
		z.life = life
		z.dps = dps
		zones.append(z)
		_emit([Ev.ZONE, z]))


func _tick_zones() -> void:
	for i in range(zones.size() - 1, -1, -1):
		var z := zones[i]
		z.life -= TICK
		z.tick -= TICK
		if z.tick <= 0.0:
			z.tick = 0.5
			for f in fighters:
				if f.alive and f.pos.distance_to(z.pos) <= z.radius:
					hit_fighter(f, z.dps.mulf(0.5), null)
		if z.life <= 0.0:
			_emit([Ev.ZONE_END, z.uid])
			zones.remove_at(i)


# --- damage to our side ---------------------------------------------------------

func hit_fighter(f: SimUnits.Fighter, amount: BigNum, src: SimUnits.Enemy) -> void:
	if not f.alive:
		return
	var g := (1.0 - f.st.guard) * (60.0 / (60.0 + f.st.armour)) * (1.0 - minf(0.5, f.aura_guard)) * (1.0 - float(lane_fx[f.lane][5]))
	if f.guard_t > 0.0:
		g *= 1.0 - f.guard_a
	var d := amount.mulf(g)
	if f.shield_t > 0.0 and f.shield.signum() > 0:
		if f.shield.gte(d):
			f.shield = f.shield.sub(d)
			d = BigNum.ZERO
		else:
			d = d.sub(f.shield)
			f.shield = BigNum.ZERO
	if f.ward > 0:
		f.ward -= 1
		d = BigNum.ZERO
		_emit([Ev.SHIELD, f])
	f.hp = f.hp.sub(d)
	f.taken = f.taken.add(d)
	_emit([Ev.FHIT, f])
	if src != null and src.alive and src.targetable():
		var thorns := float(f.st.def.passive.get("thorns", 0.0))
		if f.riposte_t > 0.0 and f.riposte_cd <= 0.0:
			f.riposte_cd = 0.4
			thorns += f.riposte_c * f.st.ability
			_emit([Ev.MELEE, f, src])
		if thorns > 0.0 and f.hp.signum() > 0:
			hit_enemy(f, src, thorns)
	if f.hp.signum() <= 0 and not f.saved and f.st.def.passive.has("last_stand"):
		f.saved = true
		f.hp = f.max_hp.mulf(float(f.st.def.passive.last_stand))
		f.ward = 2
		_emit([Ev.SHIELD, f])
	if f.hp.signum() <= 0 and not _stood and plan.get("type", "") == "stand_up":
		_stood = true
		f.hp = f.max_hp.mulf(float(plan.share))
		f.ward = 1
		_emit([Ev.FREVIVE, f])
	if f.hp.signum() <= 0:
		if f.st.def.passive.has("on_down"): _trigger(f, f.st.def.passive.on_down, src)
		f.hp = BigNum.ZERO
		f.alive = false
		f.shield = BigNum.ZERO
		f.revive = float(Content.balance.fighter.revive) / (1.0 + stats.mods.sum("revive_speed"))
		_emit([Ev.FDOWN, f])
		if relic.has("thread"):
			for o in fighters: if o.alive and o.lane == f.lane: _trigger(o, {"type": "damage", "amount": relic.thread, "dur": 10.0}, null)


func hit_gate(amount: BigNum, _src: SimUnits.Enemy) -> void:
	var guard := 1.0
	for f in fighters:
		if f.alive and f.guard_t > 0.0:
			guard = minf(guard, 1.0 - f.guard_a * 0.5)
	guard *= 1.0 - minf(0.5, _gate_guard())
	gate_hp = gate_hp.sub(amount.mulf(guard))
	if not _rung and relic.has("bell") and gate_hp.lt(gate_max.mulf(0.5)) and gate_hp.signum() > 0:
		_rung = true
		for e in enemies: knock(e, float(relic.bell))
		_emit([Ev.AOE, Route.gate_pos(), 7.0, "gold"])
	_emit([Ev.GATE_HIT])


func _gate_guard() -> float:
	var g := 0.0
	for f in fighters:
		if f.alive: g += float(f.st.def.passive.get("gate_guard", 0.0))
	return g


func heal_fighter(f: SimUnits.Fighter, amount: BigNum, src: SimUnits.Fighter) -> void:
	var h := float(rules.get("healing", 1.0))
	if not f.alive or h <= 0.0:
		return
	var before := f.hp
	f.hp = f.hp.add(amount.mulf(h))
	if f.hp.gt(f.max_hp):
		if plan.get("type", "") == "stand_up":		# what is too much becomes a shield
			var top := f.max_hp.mulf(float(plan.shield))
			var had := f.shield if f.shield_t > 0.0 else BigNum.ZERO
			if had.lt(top): f.shield = BigNum.minb(top, had.add(f.hp.sub(f.max_hp)))
			f.shield_t = maxf(f.shield_t, 5.0)
		f.hp = f.max_hp
	if src != null:
		src.healed = src.healed.add(f.hp.sub(before))
	_emit([Ev.HEAL, f])


# --- damage to enemies ------------------------------------------------------------

func _resist(e: SimUnits.Enemy, element: String, pen: float) -> float:
	var r := float(e.resist.get(element, 0.0))
	return r - pen if r > pen else (0.0 if r > 0.0 else r)


## Every point of damage from a fighter passes through here.
func hit_enemy(f: SimUnits.Fighter, e: SimUnits.Enemy, coef: float, vs_mark: float = 0.0, dot: bool = false) -> void:
	if not e.alive or not e.targetable():
		return
	var st := f.st
	var k := coef * float(rules.get("fighter_dmg", 1.0)) * (1.0 + f.aura_dmg + _banner(f.lane, f.pos))
	var cc: float = st.crit + (f.crit_a if f.crit_t > 0.0 else 0.0) + _observe * 0.06 + lane_fx[f.lane][1]
	var crit := rng.randf() < cc
	if not crit: k *= st.plain_hit
	else:
		k *= st.critdmg * st.crit_hit
		crits += 1
		if f.st.def.passive.has("on_crit") and not dot and f.crit_cd <= 0.0:
			f.crit_cd = 0.5
			_trigger(f, f.st.def.passive.on_crit, e)
	if f.dmgbuff_t > 0.0:
		k *= 1.0 + f.dmgbuff_a
	if not st.when.is_empty():
		k *= 1.0 + _when(f, e)
	if f.weaken_t > 0.0:
		k *= 1.0 - f.weaken_a
	if _quiet > 0.0 and _busy[f.lane]: k *= 1.0 + _quiet
	if _trail > 0 and not wave.bosses.is_empty() and plan.has("max"): k *= 1.0 + minf(float(plan.get("max", 0.0)), float(plan.get("per", 0.0)) * _trail)
	if e.boss or e.elite:
		k *= (1.0 + st.vs_boss) * (1.0 + lane_fx[f.lane][6])
		if e.frac < 0.5: k *= 1.0 + st.phase
	if e.st_t[St.MARK] > 0.0 or e == marked:
		k *= 1.0 + e.st_p[St.MARK] + st.vs_mark + vs_mark
	if e.frac > 0.8:
		k *= 1.0 + st.opener
	elif e.frac < 0.3:
		k *= 1.0 + st.finisher
	if st.physical:
		var a := e.armour * (1.0 - st.pen)
		if e.st_t[St.ARMOUR_BREAK] > 0.0:
			a *= 1.0 - minf(0.9, e.st_p[St.ARMOUR_BREAK])
		k *= 100.0 / (100.0 + maxf(0.0, a))
	k *= 1.0 - _resist(e, st.def.element, st.resist_pen)
	k *= _enemy_guard(e) * e.lore
	if _anchor > 0.0 and e.blocker != null: k *= 1.0 + _anchor
	if _twin > 0.0 and not dot and rng.randf() < _twin: k *= 2.0
	if k <= 0.0:
		_emit([Ev.TEXT, e.pos, "Evaded"])
		return
	var amount := st.dmg.mulf(k)
	if e.special_t > 0.0 and e.def.ability.type == "reflect" and not dot:
		f.hp = BigNum.maxb(f.max_hp.mulf(0.05), f.hp.sub(BigNum.minb(amount.mulf(float(e.def.ability.amount)), f.max_hp.mulf(0.08))))
	if e.facet > 0.0 and not dot: amount = BigNum.minb(amount, e.max_hp.mulf(e.facet))
	_damage(e, amount, f, crit, dot)
	if e.adapt > 0.0 and e.alive and not dot and e.adapt_to != st.def.element:
		if e.adapt_to != "": e.resist[e.adapt_to] -= e.adapt		# what the wave itself gave stays
		e.adapt_to = st.def.element
		e.resist[e.adapt_to] = float(e.resist.get(e.adapt_to, 0.0)) + e.adapt
	if crit and not e.alive and plan.get("type", "") == "sharpen":
		f.ab[0] -= float(plan.ready)
		f.ab[1] -= float(plan.ready)


## Bonus from the conditions in a fighter's passive (data: "when": [[condition, amount, limit], ...]).
func _when(f: SimUnits.Fighter, e: SimUnits.Enemy) -> float:
	var b := 0.0
	for w: Array in f.st.when:
		var a: float = w[1]
		match w[0]:
			"slowed": if e.st_t[St.CHILL] > 0.0 or e.st_t[St.ROOT] > 0.0 or e.st_t[St.FREEZE] > 0.0: b += a
			"burning": if e.st_t[St.BURN] > 0.0: b += a
			"poisoned": if e.st_t[St.POISON] > 0.0: b += a
			"shocked": if e.st_t[St.SHOCK] > 0.0: b += a
			"broken": if e.st_t[St.ARMOUR_BREAK] > 0.0 or e.st_t[St.VULN] > 0.0: b += a
			"air": if e.air: b += a
			"armoured": if e.armour >= 20.0: b += a
			"support": if e.support: b += a
			"fresh": if e.frac > 0.8: b += a
			"wounded": if e.frac < 0.35: b += a
			"crowded": b += minf(w[2], a * near(e.pos, 3.0, 6, e).size())
			"lonely": if near(e.pos, 3.0, 1, e).is_empty(): b += a
			"far": b += minf(w[2], a * f.pos.distance_to(e.pos))
			"hurt": if f.hp.lt(f.max_hp.mulf(0.5)): b += a
			"healthy": if f.hp.gt(f.max_hp.mulf(0.9)): b += a
			"alone": if f.company <= 1: b += a
			"company": b += minf(w[2], a * f.company)
			"kin": b += minf(w[2], a * f.kin)
			"elements": b += minf(w[2], a * _elements)
			"early": if wave_time < 12.0: b += a
			"late": b += minf(w[2], a * wave_time / 10.0)
			"streak": b += minf(w[2], a * f.streak)
			"shielded": if f.shield_t > 0.0 and f.shield.signum() > 0: b += a
	return b


## A small effect set off by a kill, a critical hit, an ability, the start of a wave or a fall.
func _trigger(f: SimUnits.Fighter, t: Dictionary, e: SimUnits.Enemy) -> void:
	var a := float(t.get("amount", 0.0))
	var d := float(t.get("dur", 3.0))
	match t.type:
		"haste":
			f.haste_a = maxf(a, f.haste_a if f.haste_t > 0.0 else 0.0)
			f.haste_t = maxf(f.haste_t, d)
		"damage":
			f.dmgbuff_a = maxf(a, f.dmgbuff_a if f.dmgbuff_t > 0.0 else 0.0)
			f.dmgbuff_t = maxf(f.dmgbuff_t, d)
		"heal": heal_fighter(f, f.max_hp.mulf(a), f)
		"heal_team":
			for o in fighters: if o.alive and o != f: heal_fighter(o, o.max_hp.mulf(a), f)
		"shield", "shield_team":
			for o in fighters:
				if o.alive and (o == f or t.type == "shield_team"):
					o.shield = BigNum.maxb(o.shield if o.shield_t > 0.0 else BigNum.ZERO, f.max_hp.mulf(a))
					o.shield_t = d
					_emit([Ev.SHIELD, o])
		"ready":
			f.ab[0] -= a
			f.ab[1] -= a
		"ready_team":
			for o in fighters: if o != f: o.ab[0] -= a; o.ab[1] -= a
		"ward": f.ward = maxi(f.ward, int(a))
		"burst", "status":
			var at := e.pos if e != null else f.pos
			_emit([Ev.AOE, at, float(t.radius), t.get("id", f.st.def.element)])
			for o in near(at, float(t.radius), 6, e if t.type == "burst" else null):
				if t.type == "burst": hit_enemy(f, o, a * f.st.ability, 0.0, true)
				else: apply_status(o, t.id, a, d, f)


## Friendly ground field: damages (and may weaken) everything that stands in it.
func add_field(pos: Vector2, radius: float, life: float, coef: float, status: String, power: float, f: SimUnits.Fighter) -> void:
	if fields.size() >= 24: fields.pop_front()
	fields.append([pos, radius, life, coef, status, power, f, 0.0])


func _tick_fields() -> void:
	for i in range(fields.size() - 1, -1, -1):
		var z: Array = fields[i]
		z[2] -= TICK
		z[7] -= TICK
		if z[7] <= 0.0:
			z[7] = 0.5
			_emit([Ev.AOE, z[0], z[1], z[4] if z[4] != "" else z[6].st.def.element])
			for e in near(z[0], z[1], 10):
				if z[3] > 0.0: hit_enemy(z[6], e, z[3] * 0.5, 0.0, true)
				if z[4] != "": apply_status(e, z[4], z[5], 1.5, z[6])
		if z[2] <= 0.0 or not z[6] in fighters: fields.remove_at(i)


## Throws an enemy back along its road. Bosses only stagger a little.
func knock(e: SimUnits.Enemy, metres: float) -> void:
	if not e.alive or e.dummy or e.steady: return
	e.s = maxf(0.0, e.s - metres * (0.15 if e.boss else (0.5 if e.elite else 1.0)))
	if not e.boss: e.blocker = null
	e.at_gate = false
	e.pos = routes[e.lane].at(e.s, e.lat)


func _enemy_guard(e: SimUnits.Enemy) -> float:
	var k := 1.0
	if e.st_t[St.VULN] > 0.0:
		k += e.st_p[St.VULN]
	if e.st_t[St.SHOCK] > 0.0:
		k += e.st_p[St.SHOCK]
	if e.special_t > 0.0 and e.def.ability.type == "evade" and e.st_t[St.MARK] <= 0.0 and e.st_t[St.CHILL] <= 0.0:
		return 0.0
	if e.brain != null:
		k *= e.brain.damage_factor()
	if e.special_t > 0.0 and e.def.ability.type == "shell": k *= 1.0 - float(e.def.ability.amount)
	if not covers.is_empty() and e.cover.is_empty():
		for c in covers:
			if c.alive and c.pos.distance_to(e.pos) <= float(c.cover.radius):
				k *= 1.0 - float(c.cover.amount)
				break
	if not captains.is_empty() and not e.elite and captains.any(func(c: SimUnits.Enemy) -> bool: return c.alive):
		k *= 1.0 - wave.led
	return k


func _damage(e: SimUnits.Enemy, amount: BigNum, f: SimUnits.Fighter, crit: bool, dot: bool) -> void:
	if e.shield.signum() > 0:
		var twice := wave.ward > 0.0 and f != null and not f.st.physical		# the elements break a ward twice as fast
		if twice: amount = amount.mulf(2.0)
		if e.shield.gt(amount):
			e.shield = e.shield.sub(amount)
			_record(amount, e, f, dot)
			_emit([Ev.HIT, e, amount, crit, dot, true, f])
			return
		var rest := amount.sub(e.shield)
		_record(e.shield, e, f, dot)
		e.shield = BigNum.ZERO
		amount = rest.mulf(0.5) if twice else rest
	_record(BigNum.minb(amount, e.hp) if not e.dummy else amount, e, f, dot)
	if amount.gt(best_hit) and not e.dummy:
		best_hit = amount
	_emit([Ev.HIT, e, amount, crit, dot, false, f])
	if e.dummy:
		return
	e.hp = e.hp.sub(amount)
	e.frac = e.hp.ratio(e.max_hp)
	if e.hp.signum() <= 0:
		if e.rise > 0.0 and not e.risen and e.st_t[St.BURN] <= 0.0 and e.st_t[St.POISON] <= 0.0: _rise(e)
		else: _kill(e, f)
	elif e.def.has("rewind") and not e.risen and e.frac <= float(e.def.rewind.at):		# the Hourglass Knight, once
		e.risen = true
		e.hp = e.max_hp.mulf(float(e.def.rewind.to))
		e.frac = float(e.def.rewind.to)
		e.s = maxf(0.0, e.s - float(e.def.rewind.back))
		e.blocker = null
		e.at_gate = false
		e.pos = routes[e.lane].at(e.s, e.lat)
		_emit([Ev.AOE, e.pos, 2.5, "arcane"])
		_emit([Ev.TEXT, e.pos, "Turns back time"])


## Gets up once with part of its health.
func _rise(e: SimUnits.Enemy) -> void:
	e.risen = true
	e.hp = e.max_hp.mulf(e.rise)
	e.frac = e.rise
	_emit([Ev.AOE, e.pos, 1.8, "shadow"])
	_emit([Ev.TEXT, e.pos, "Rises again"])


func _record(amount: BigNum, e: SimUnits.Enemy, f: SimUnits.Fighter, _dot: bool) -> void:
	total_damage = total_damage.add(amount)
	_dps_acc = _dps_acc.add(amount)
	if e.boss:
		boss_damage = boss_damage.add(amount)
	if f != null:
		f.dealt = f.dealt.add(amount)


func _kill(e: SimUnits.Enemy, f: SimUnits.Fighter) -> void:
	e.alive = false
	e.hp = BigNum.ZERO
	_dirty_dead = true
	if e.parent != null:
		e.parent.children -= 1
	match plan.get("type", ""):
		"trail": _trail = 0 if e.boss else _trail + 1
		"spread": _spread(e)
		"pyre":
			if f != null:
				for o in near(e.pos, float(plan.radius), int(plan.count), e): apply_status(o, "burn", float(plan.power), float(plan.dur), f)
		"masque":
			_falls += 1
			if f != null and _falls % int(plan.every) == 0: _summon(f, {"kind": "ghost", "coef": plan.coef, "interval": 1.0, "range": 8.0, "life": plan.life, "cap": 2})
	if relic.has("drum") and e.lane < _drum.size():
		_drum[e.lane] += 1
		if _drum[e.lane] % 10 == 0:
			for o in fighters: if o.alive and o.lane == e.lane: _trigger(o, {"type": "haste", "amount": relic.drum, "dur": 3.0}, null)
	if f != null:
		f.kills += 1
		f.streak += 1.0
		if f.st.def.passive.has("on_kill"): _trigger(f, f.st.def.passive.on_kill, e)
	var r := e.reward * (purse if e.boss else 1.0)
	coins = coins.add(wave.coins.mulf(r * (1.0 + lane_fx[e.lane][3])))
	xp = xp.add(wave.xp.mulf(e.reward))
	killed[e.id] = killed.get(e.id, 0) + 1
	if e.boss:
		bosses_killed.append(e.id)
		for o in enemies:
			if o.alive and o.parent == e:
				_kill(o, null)
	if e.elite:
		elites_killed += 1
		if e.title != "": titled_killed += 1
	elif not e.boss and not e.minion:
		fallen.append([e.id, e.lane, maxf(0.0, e.s - 1.0)])
		if fallen.size() > 6: fallen.pop_front()
	_emit([Ev.DEATH, e])
	if e.def.has("split") and not e.minion:
		for i in int(e.def.split.count):
			var c := spawn_enemy(e.def.split.into, e.lane, maxf(0.0, e.s - 0.5 * i), null)
			c.minion = true
			c.reward *= 0.5
			c.lat = clampf(e.lat + (i * 2 - 1) * 0.6, -1.3, 1.3)
	if e.burst > 0.0:
		for o in fighters: if o.alive and o.pos.distance_to(e.pos) < 3.0: hit_fighter(o, e.dmg.mulf(e.burst), null)
		_emit([Ev.AOE, e.pos, 3.0, "Fire"])
	if e.def.has("death_chill"):
		var c: Dictionary = e.def.death_chill
		for o in fighters:
			if o.alive and o.pos.distance_to(e.pos) <= float(c.radius):
				o.chill_a = maxf(o.chill_a if o.chill_t > 0.0 else 0.0, float(c.amount))
				o.chill_t = maxf(o.chill_t, float(c.dur))
		_emit([Ev.AOE, e.pos, float(c.radius), "chill"])
	if e.def.has("death_burst"):
		for o in fighters:
			if o.alive and o.pos.distance_to(e.pos) < 2.2:
				hit_fighter(o, e.dmg.mulf(e.def.death_burst), null)
		_emit([Ev.AOE, e.pos, 2.0, "ember"])


## Slow Fire: burn and poison of a fallen enemy jump to others near it, as strong as they were.
func _spread(e: SimUnits.Enemy) -> void:
	if e.dot_src == null or (e.st_t[St.BURN] <= 0.0 and e.st_t[St.POISON] <= 0.0): return
	for o in near(e.pos, float(plan.radius), int(plan.count), e):
		for k: int in [St.BURN, St.POISON]:
			if e.st_t[k] <= 0.0: continue
			if o.st_t[k] <= 0.0: _emit([Ev.STATUS, o, SimUnits.ST_NAMES[k]])
			if k == St.BURN: o.burn_dps = BigNum.maxb(e.burn_dps, o.burn_dps) if o.st_t[k] > 0.0 else e.burn_dps
			else: o.poison_dps = BigNum.maxb(e.poison_dps, o.poison_dps) if o.st_t[k] > 0.0 else e.poison_dps
			o.st_p[k] = maxf(o.st_p[k], e.st_p[k]) if o.st_t[k] > 0.0 else e.st_p[k]
			o.st_t[k] = maxf(o.st_t[k], maxf(3.0, e.st_t[k]))
			o.dot_src = e.dot_src


func apply_status(e: SimUnits.Enemy, id: String, power: float, dur: float, f: SimUnits.Fighter) -> void:
	var k := SimUnits.st_index(id)
	if k < 0 or not e.alive or (e.steady and k in [St.CHILL, St.FREEZE, St.ROOT]):
		return
	var st := f.st if f != null else null
	if st != null:
		dur *= 1.0 + st.status_dur
		if id == "chill":
			power = power * (1.0 + st.chill)
		elif id in ["armour_break", "weaken", "vulnerability", "shock"]:
			power *= 1.0 + st.debuff
	match k:
		St.FREEZE:
			if e.boss:
				k = St.CHILL
				power = 0.3
			elif e.elite:
				dur *= 0.5
		St.CHILL:
			power = minf(power, Content.balance.caps.chill)
		St.ROOT:
			if e.boss:
				return
		St.BURN, St.POISON:
			var dps := st.dmg.mulf(power * st.burn)
			if k == St.BURN:
				e.burn_dps = BigNum.maxb(dps, e.burn_dps) if e.st_t[k] > 0.0 else dps
			else:
				e.poison_dps = BigNum.maxb(dps, e.poison_dps) if e.st_t[k] > 0.0 else dps
			e.dot_src = f
	if e.st_t[k] <= 0.0:
		_emit([Ev.STATUS, e, id])
		e.st_p[k] = power
	else:
		e.st_p[k] = maxf(e.st_p[k], power)
	e.st_t[k] = maxf(e.st_t[k], dur)


func _banner(lane: int, pos: Vector2) -> float:
	var b := 0.0
	for s in structures:
		if s.def.kind == "banner" and (s.lane == lane or s.pos.distance_to(pos) <= s.range):
			b = maxf(b, (float(s.def.amount) + 0.015 * (s.level - 1)) * (1.0 + stats.mods.sum("banner_power")) * s.power)
	return b


# --- fighters -------------------------------------------------------------------

func _tick_fighters() -> void:
	var silent := rules.has("silence")
	for f in fighters:
		if not f.alive:
			if rules.has("no_revive"):
				continue
			f.revive -= TICK * (1.0 + lane_fx[f.lane][4])
			if f.revive <= 0.0:
				f.alive = true
				f.hp = f.max_hp
				_emit([Ev.FREVIVE, f])
			continue
		f.haste_t -= TICK
		f.dmgbuff_t -= TICK
		f.crit_t -= TICK
		f.guard_t -= TICK
		f.shield_t -= TICK
		f.riposte_t -= TICK
		f.riposte_cd -= TICK
		f.crit_cd -= TICK
		if f.st.def.passive.has("regen"): f.hp = BigNum.minb(f.max_hp, f.hp.add(f.max_hp.mulf(float(f.st.def.passive.regen) * TICK * float(rules.get("healing", 1.0)))))
		f.chill_t -= TICK
		f.weaken_t -= TICK
		if f.root_t > 0.0:
			f.root_t -= TICK
			continue
		var rate := 1.0
		if f.haste_t > 0.0:
			rate += f.haste_a
		if f.chill_t > 0.0:
			rate *= 1.0 - f.chill_a
		f.retarget -= TICK
		if f.target == null or not f.target.alive or not f.target.targetable() or f.retarget <= 0.0:
			f.target = pick_target(f.pos, f.st.range * (1.0 + lane_fx[f.lane][0]), f.st.policy, f.ranged)
			f.retarget = 0.45
		if not silent:
			var cr := TICK / ((1.0 - f.st.cdr) * (1.0 - minf(0.4, f.aura_cdr + lane_fx[f.lane][2])))
			for i in 2:
				f.ab[i] -= cr
				if f.ab[i] <= 0.0 and _can_cast(f, i):
					f.ab[i] = float(f.st.def.abilities[i].cd)
					cast(f, f.st.def.abilities[i], 1.0)
					if f.st.def.passive.has("on_cast"): _trigger(f, f.st.def.passive.on_cast, f.target)
					_last_ability = [f, f.st.def.abilities[i]]
					_casts += 1
					if plan.get("type", "") == "overwind":
						for s in structures: if s.def.kind == "attack": s.cd -= float(plan.secs)
					if plan.get("type", "") == "again" and _casts % int(plan.every) == 0: after(0.5, _again.bind(f, f.st.def.abilities[i]))
		if f.st.def.has("companion"):
			f.comp_cd -= TICK * rate
			if f.comp_cd <= 0.0 and f.target != null:
				f.comp_cd = float(f.st.def.companion.interval)
				_emit([Ev.MELEE, f, f.target, "fox"])
				hit_enemy(f, f.target, float(f.st.def.companion.coef) * f.st.companion)
		f.cd -= TICK * rate
		if f.cd <= 0.0:
			if f.target == null:
				f.cd = 0.0
				if f.st.def.has("heal"):
					_heal_tick(f)
				continue
			f.cd += f.st.interval
			_basic(f, f.target)


func _heal_tick(f: SimUnits.Fighter) -> void:
	var t := _lowest()
	if t != null:
		f.cd = f.st.interval
		heal_fighter(t, f.st.heal, f)


func _lowest() -> SimUnits.Fighter:
	var best: SimUnits.Fighter = null
	var bf := 0.995
	for o in fighters:
		if o.alive:
			var r := o.hp.ratio(o.max_hp)
			if r < bf:
				bf = r
				best = o
	return best


func pick_target(pos: Vector2, reach: float, policy: int, can_air: bool) -> SimUnits.Enemy:
	var best: SimUnits.Enemy = null
	var bs := -INF
	var r2 := reach * reach
	if marked != null and marked.targetable() and pos.distance_squared_to(marked.pos) <= r2 and (can_air or not marked.air):
		return marked
	for e in enemies:
		if not e.alive or (e.air and not can_air) or not e.targetable():
			continue
		var d2 := pos.distance_squared_to(e.pos)
		if d2 > r2:
			continue
		var v := 0.0
		match policy:
			Targeting.FIRST: v = e.s - routes[e.lane].length
			Targeting.LAST: v = -e.s
			Targeting.STRONGEST: v = e.hp.log10f()
			Targeting.WEAKEST: v = -e.hp.log10f()
			Targeting.NEAREST: v = -d2
			Targeting.BOSS: v = (1.0e6 if e.boss else (1.0e5 if e.elite else 0.0)) + e.s
			Targeting.ARMOURED: v = e.armour * 100.0 + e.s
			Targeting.SUPPORT: v = (1.0e5 if e.support else 0.0) + e.s
			Targeting.MARKED: v = (1.0e5 if e.st_t[St.MARK] > 0.0 else 0.0) + e.s
		if v > bs:
			bs = v
			best = e
	return best


func _basic(f: SimUnits.Fighter, t: SimUnits.Enemy) -> void:
	var d := f.st.def
	if f.ranged:
		var dly := clampf(f.pos.distance_to(t.pos) / 26.0, 0.05, 0.6)
		_emit([Ev.SHOT, f, t, dly, d.shot])
		after(dly, func() -> void: _land(f, t))
	else:
		_emit([Ev.MELEE, f, t])
		_land(f, t)
	if d.has("heal"):
		var h := _lowest()
		if h != null:
			heal_fighter(h, f.st.heal, f)


func _land(f: SimUnits.Fighter, t: SimUnits.Enemy) -> void:
	var at := t.pos
	var atk: Dictionary = f.st.def.get("attack", {})
	if atk.is_empty(): hit_enemy(f, t, 1.0)
	else: _pattern(f, t, atk)
	var oh: Dictionary = f.st.def.passive.get("on_hit", {})
	if not oh.is_empty():
		apply_status(t, oh.id, float(oh.power), float(oh.dur), f)
	if f.st.splash > 0.0:
		for e in near(at, f.st.splash, 6, t):
			hit_enemy(f, e, 0.5)
	var ch := int(f.st.def.get("chain", 0))
	if ch > 0:
		_chain(f, t, 0.6, ch, 0.8)


## Basic attacks with a pattern of their own.
func _pattern(f: SimUnits.Fighter, t: SimUnits.Enemy, a: Dictionary) -> void:
	f.swings += 1
	var at := t.pos
	match a.kind:
		"cleave":
			hit_enemy(f, t, 1.0)
			for e in near(at, 2.6, int(a.n), t): hit_enemy(f, e, float(a.coef))
		"pierce":
			hit_enemy(f, t, 1.0)
			var dir := (at - f.pos).normalized()
			var n := 0
			for e in enemies:
				if n >= int(a.n): break
				if e == t or not e.alive: continue
				var rel := e.pos - f.pos
				if rel.dot(dir) > 0.0 and rel.length() < f.st.range + 3.0 and absf(rel.cross(dir)) < 1.0 + e.scale * 0.3:
					hit_enemy(f, e, float(a.coef))
					n += 1
		"multi":
			hit_enemy(f, t, 1.0)
			var left := int(a.n)
			for e in enemies:
				if left <= 0: break
				if e != t and e.alive and e.targetable() and (f.ranged or not e.air) and e.pos.distance_to(f.pos) <= f.st.range:
					left -= 1
					if f.ranged: _emit([Ev.SHOT, f, e, 0.1, f.st.def.shot])
					hit_enemy(f, e, float(a.coef))
		"burst":
			for i in int(a.n): after(i * 0.07, func() -> void: hit_enemy(f, t, float(a.coef)))
		"ramp":
			f.ramp = minf(float(a.max), f.ramp + float(a.step)) if f.last_hit == t.uid else 0.0
			f.last_hit = t.uid
			hit_enemy(f, t, 1.0 + f.ramp)
		"heavy":
			if f.swings % int(a.every) == 0:
				_emit([Ev.AOE, at, 1.2, f.st.def.element])
				hit_enemy(f, t, float(a.coef))
				if a.has("id"): apply_status(t, a.id, float(a.power), float(a.dur), f)
				if a.has("knock"): knock(t, float(a.knock))
			else: hit_enemy(f, t, 1.0)
		"field":
			hit_enemy(f, t, 1.0)
			if f.swings % int(a.every) == 0: add_field(at, float(a.radius), float(a.dur), float(a.coef), a.get("id", ""), float(a.get("power", 0.0)), f)
		"drain":
			hit_enemy(f, t, 1.0)
			f.hp = BigNum.minb(f.max_hp, f.hp.add(f.max_hp.mulf(float(a.share) * float(rules.get("healing", 1.0)))))
		"bounce":		# goes back and forth between two enemies
			hit_enemy(f, t, 1.0)
			var o := near(at, 4.5, 1, t)
			if o.is_empty(): hit_enemy(f, t, float(a.coef) * 0.6)
			else:
				_emit([Ev.CHAIN, at, o[0].pos])
				hit_enemy(f, o[0], float(a.coef))
				after(0.12, func() -> void: hit_enemy(f, t, float(a.coef)))
		_: hit_enemy(f, t, 1.0)


func near(pos: Vector2, radius: float, limit: int, skip: SimUnits.Enemy = null) -> Array[SimUnits.Enemy]:
	var out: Array[SimUnits.Enemy] = []
	var r2 := radius * radius
	for e in enemies:
		if e != skip and e.alive and e.targetable() and e.pos.distance_squared_to(pos) <= r2:
			out.append(e)
			if out.size() >= limit:
				break
	return out


func _chain(f: SimUnits.Fighter, from: SimUnits.Enemy, coef: float, jumps: int, falloff: float) -> void:
	var seen := {from: true}
	var cur := from
	for i in jumps:
		var best: SimUnits.Enemy = null
		var bd := 25.0
		for e in enemies:
			if e.alive and e.targetable() and not seen.has(e):
				var d := e.pos.distance_squared_to(cur.pos)
				if d < bd:
					bd = d
					best = e
		if best == null:
			return
		seen[best] = true
		_emit([Ev.CHAIN, cur.pos, best.pos])
		hit_enemy(f, best, coef)
		coef *= falloff
		cur = best


func _can_cast(f: SimUnits.Fighter, i: int) -> bool:
	for fx: Dictionary in f.st.def.abilities[i].fx:
		match fx.type:
			"heal":
				return _lowest() != null
			"repair":
				if gate_hp.lt(gate_max.mulf(0.97)):
					return true
			"guard", "shield", "riposte":
				if f.target != null or enemies.any(func(e: SimUnits.Enemy) -> bool: return e.blocker != null):
					return true
			"echo":
				return not _last_ability.is_empty() and _last_ability[0] != f
			"revive":
				if fighters.any(func(o: SimUnits.Fighter) -> bool: return not o.alive): return true
			"cleanse", "ward":
				if fighters.any(func(o: SimUnits.Fighter) -> bool: return o.alive and o.hp.lt(o.max_hp)): return true
			"consume":
				if enemies.any(func(e: SimUnits.Enemy) -> bool: return e.st_t[SimUnits.st_index(fx.id)] > 0.0): return true
			"summonbuff":
				return summons.size() > 0
			"detonate", "amplify":
				return enemies.any(func(e: SimUnits.Enemy) -> bool: return e.st_t[St.BURN] > 0.0 or e.st_t[St.POISON] > 0.0)
			_:
				if f.target != null:
					return true
	return false


func _scope(f: SimUnits.Fighter, scope: String) -> Array[SimUnits.Fighter]:
	var out: Array[SimUnits.Fighter] = []
	for o in fighters:
		if not o.alive:
			continue
		match scope:
			"self":
				if o == f: out.append(o)
			"lane":
				if o.lane == f.lane: out.append(o)
			"front":
				if o.front: out.append(o)
			_:
				out.append(o)
	return out


## Resolves an ability. `echo` scales strength; an echo can never trigger another echo.
## The Quiet Vault: an ability that happens a second time.
func _again(f: SimUnits.Fighter, ab: Dictionary) -> void:
	if f.alive and f in fighters: cast(f, ab, float(plan.get("coef", 0.5)))


func cast(f: SimUnits.Fighter, ab: Dictionary, echo: float) -> void:
	_emit([Ev.ABILITY, f, ab.name])
	var p := f.st.ability * echo
	var bp := (1.0 + f.st.buff) * echo
	var t := f.target
	for fx: Dictionary in ab.fx:
		match fx.type:
			"hit":
				if t != null:
					var n := int(fx.get("count", 1))
					for i in n:
						after(0.08 + i * 0.12, func() -> void: hit_enemy(f, t, float(fx.coef) * p, float(fx.get("vs_mark", 0.0))))
					if f.ranged:
						_emit([Ev.SHOT, f, t, 0.12, f.st.def.shot])
					else:
						_emit([Ev.MELEE, f, t])
			"line":
				if t != null:
					var dir := (t.pos - f.pos).normalized()
					var n := 0
					_emit([Ev.SHOT_POS, f, f.pos + dir * (f.st.range + 3.0), 0.35, f.st.def.shot])
					for e in enemies:
						if e.alive and n < int(fx.max):
							var rel := e.pos - f.pos
							var along := rel.dot(dir)
							if along > 0.0 and along < f.st.range + 4.0 and absf(rel.cross(dir)) < 1.1 + e.scale * 0.3:
								hit_enemy(f, e, float(fx.coef) * p)
								n += 1
			"aoe":
				if t != null:
					var at := t.pos
					_emit([Ev.AOE, at, float(fx.radius), f.st.def.element])
					for e in near(at, float(fx.radius), int(fx.max)):
						hit_enemy(f, e, float(fx.coef) * p, float(fx.get("vs_mark", 0.0)))
			"chain":
				if t != null:
					_emit([Ev.CHAIN, f.pos, t.pos])
					hit_enemy(f, t, float(fx.coef) * p)
					_chain(f, t, float(fx.coef) * p * float(fx.falloff), int(fx.jumps), fx.falloff)
			"execute":
				if t != null:
					var c := float(fx.coef) * p
					if t.frac < float(fx.threshold):
						c *= 1.0 + float(fx.bonus) * f.st.execute
					_emit([Ev.MELEE, f, t])
					hit_enemy(f, t, c)
			"pounce":
				if t != null:
					_emit([Ev.MELEE, f, t, "fox"])
					hit_enemy(f, t, float(fx.coef) * p * f.st.companion)
			"status":
				var tg: Array[SimUnits.Enemy] = []
				if fx.get("pick", "") == "strongest":
					var s := pick_target(f.pos, 30.0, Targeting.STRONGEST, true)
					if s != null:
						tg.append(s)
				elif t != null:
					tg = near(t.pos, float(fx.get("radius", 0.1)), int(fx.get("max", 1)))
					if tg.is_empty() and t.alive:
						tg.append(t)
				for e in tg:
					apply_status(e, fx.id, float(fx.power) * echo, float(fx.dur), f)
				if t != null and fx.has("radius"):
					_emit([Ev.AOE, t.pos, float(fx.radius), fx.id])
			"detonate":
				var n := 0
				for e in enemies:
					if e.alive and e.st_t[St.BURN] > 0.0 and n < int(fx.max):
						n += 1
						e.st_t[St.BURN] = 0.0
						_emit([Ev.AOE, e.pos, 1.6, "Fire"])
						hit_enemy(f, e, float(fx.coef) * p * f.st.burn)
			"amplify":
				for e in enemies:
					if e.alive:
						if e.st_t[St.BURN] > 0.0:
							e.burn_dps = e.burn_dps.mulf(1.0 + float(fx.amount) * echo)
							e.st_t[St.BURN] = maxf(e.st_t[St.BURN], fx.dur)
						if e.st_t[St.POISON] > 0.0:
							e.poison_dps = e.poison_dps.mulf(1.0 + float(fx.amount) * echo)
							e.st_t[St.POISON] = maxf(e.st_t[St.POISON], fx.dur)
			"guard":
				for o in _scope(f, fx.scope):
					o.guard_a = minf(0.75, float(fx.amount) * bp)
					o.guard_t = float(fx.dur)
					_emit([Ev.SHIELD, o])
			"shield":
				for o in _scope(f, fx.scope):
					o.shield = BigNum.maxb(o.shield if o.shield_t > 0.0 else BigNum.ZERO, f.max_hp.mulf(float(fx.coef) * bp))
					o.shield_t = float(fx.dur)
					_emit([Ev.SHIELD, o])
			"heal":
				if fx.scope == "lowest":
					var o := _lowest()
					if o != null:
						heal_fighter(o, f.st.heal.mulf(float(fx.coef) * p), f)
				else:
					for o in _scope(f, fx.scope):
						heal_fighter(o, f.st.heal.mulf(float(fx.coef) * p), f)
			"haste":
				for o in _scope(f, fx.scope):
					o.haste_a = maxf(float(fx.amount) * bp, o.haste_a if o.haste_t > 0.0 else 0.0)
					o.haste_t = maxf(o.haste_t, fx.dur)
			"dmgbuff":
				for o in _scope(f, fx.scope):
					o.dmgbuff_a = maxf(float(fx.amount) * bp, o.dmgbuff_a if o.dmgbuff_t > 0.0 else 0.0)
					o.dmgbuff_t = maxf(o.dmgbuff_t, fx.dur)
			"critbuff":
				f.crit_a = float(fx.amount) * echo
				f.crit_t = float(fx.dur)
			"riposte":
				f.riposte_c = float(fx.coef) * echo
				f.riposte_t = float(fx.dur)
			"summon":
				_summon(f, fx)
			"summonbuff":
				for s in summons:
					s.coef *= 1.0 + float(fx.amount) * 0.5 * echo
					s.life += 2.0
			"repair":
				gate_hp = BigNum.minb(gate_max, gate_hp.add(gate_max.mulf(float(fx.amount) * echo * float(rules.get("healing", 1.0)))))
				_emit([Ev.AOE, Route.gate_pos(), 2.5, "heal"])
			"refund":
				for o in fighters:
					if o.alive and o != f:
						o.ab[0] -= float(fx.seconds) * echo
						o.ab[1] -= float(fx.seconds) * echo
			"field":
				if t != null: add_field(t.pos, float(fx.radius), float(fx.dur), float(fx.coef) * p, fx.get("id", ""), float(fx.get("power", 0.0)) * echo, f)
			"knock":
				if t != null:
					_emit([Ev.AOE, t.pos, float(fx.radius), "Wind"])
					for e in near(t.pos, float(fx.radius), int(fx.max)): knock(e, float(fx.metres) * echo)
			"volley":
				var pool := enemies.filter(func(e: SimUnits.Enemy) -> bool: return e.alive and e.targetable() and e.pos.distance_to(f.pos) <= f.st.range + 4.0)
				if not pool.is_empty():
					for i in int(fx.count):
						var e: SimUnits.Enemy = pool[rng.randi() % pool.size()]
						after(0.05 + i * 0.09, func() -> void:
							_emit([Ev.SHOT, f, e, 0.1, f.st.def.shot])
							hit_enemy(f, e, float(fx.coef) * p))
			"rain":
				if t != null:
					var at := t.pos
					for i in int(fx.count):
						var o := Vector2.from_angle(rng.randf() * TAU) * rng.randf() * float(fx.spread)
						after(0.15 + i * 0.28, func() -> void:
							_emit([Ev.AOE, at + o, float(fx.radius), f.st.def.element])
							for e in near(at + o, float(fx.radius), 6): hit_enemy(f, e, float(fx.coef) * p))
			"consume":
				var k := SimUnits.st_index(fx.id)
				var n := 0
				for e in enemies:
					if e.alive and e.st_t[k] > 0.0 and n < int(fx.max):
						n += 1
						e.st_t[k] = 0.0
						_emit([Ev.AOE, e.pos, 1.5, fx.id])
						hit_enemy(f, e, float(fx.coef) * p)
			"spread":
				if t != null:
					for k: int in [St.BURN, St.POISON, St.CHILL, St.SHOCK, St.MARK, St.WEAKEN, St.VULN, St.ARMOUR_BREAK]:
						if t.st_t[k] <= 0.0: continue
						for e in near(t.pos, float(fx.radius), int(fx.max), t):
							if k == St.BURN: e.burn_dps = BigNum.maxb(e.burn_dps, t.burn_dps)
							elif k == St.POISON: e.poison_dps = BigNum.maxb(e.poison_dps, t.poison_dps)
							e.dot_src = f
							e.st_p[k] = maxf(e.st_p[k], t.st_p[k])
							e.st_t[k] = maxf(e.st_t[k], t.st_t[k])
					_emit([Ev.AOE, t.pos, float(fx.radius), f.st.def.element])
			"lifestrike":
				if t != null:
					_emit([Ev.MELEE, f, t] if not f.ranged else [Ev.SHOT, f, t, 0.1, f.st.def.shot])
					hit_enemy(f, t, float(fx.coef) * p)
					heal_fighter(f, f.max_hp.mulf(float(fx.share) * echo), f)
			"sacrifice":
				if t != null:
					f.hp = BigNum.maxb(f.max_hp.mulf(0.1), f.hp.sub(f.max_hp.mulf(float(fx.share))))
					_emit([Ev.AOE, t.pos, float(fx.radius), f.st.def.element])
					for e in near(t.pos, float(fx.radius), int(fx.max)): hit_enemy(f, e, float(fx.coef) * p)
			"ward":
				for o in _scope(f, fx.scope):
					o.ward = maxi(o.ward, int(fx.count))
					_emit([Ev.SHIELD, o])
			"cleanse":
				for o in _scope(f, fx.scope):
					o.chill_t = 0.0
					o.root_t = 0.0
					o.weaken_t = 0.0
					heal_fighter(o, o.max_hp.mulf(float(fx.share) * echo), f)
			"revive":
				for o in fighters:
					if not o.alive:
						o.alive = true
						o.hp = o.max_hp.mulf(minf(1.0, float(fx.share) * echo))
						_emit([Ev.FREVIVE, o])
						break
			"snipe":
				var s := pick_target(f.pos, f.st.range + 6.0, Targeting.from_name(fx.pick), true)
				if s != null:
					_emit([Ev.SHOT, f, s, 0.12, f.st.def.shot])
					hit_enemy(f, s, float(fx.coef) * p)
			"judge":
				if t != null:
					var n := 0
					for k in St.COUNT: if t.st_t[k] > 0.0: n += 1
					_emit([Ev.AOE, t.pos, 1.6, f.st.def.element])
					hit_enemy(f, t, (float(fx.coef) + float(fx.each) * n) * p)
			"boomerang":
				if t != null:
					var dir := (t.pos - f.pos).normalized()
					_emit([Ev.SHOT_POS, f, f.pos + dir * (f.st.range + 2.0), 0.4, f.st.def.shot])
					for e in enemies:
						if not e.alive: continue
						var rel := e.pos - f.pos
						if rel.dot(dir) > 0.0 and rel.length() < f.st.range + 3.0 and absf(rel.cross(dir)) < 1.2 + e.scale * 0.3:
							hit_enemy(f, e, float(fx.coef) * p)
							after(0.5, func() -> void: hit_enemy(f, e, float(fx.coef) * p))
			"echo":
				if not _last_ability.is_empty() and _last_ability[0] != f and _last_ability[0].alive:
					var src: Dictionary = _last_ability[1]
					if not src.fx.any(func(x: Dictionary) -> bool: return x.type == "echo"):
						cast(_last_ability[0], src, float(fx.coef) * f.st.ability)


func _summon(f: SimUnits.Fighter, fx: Dictionary) -> void:
	var mine := summons.filter(func(s: SimUnits.Summon) -> bool: return s.owner == f)
	if mine.size() >= int(fx.cap):
		mine[0].life = 0.0
	var s := SimUnits.Summon.new()
	_uid += 1
	s.uid = _uid
	s.kind = fx.kind
	s.owner = f
	s.coef = float(fx.coef) * (f.st.device if fx.kind == "turret" else f.st.summon)
	s.interval = float(fx.interval)
	s.range = float(fx.range)
	s.life = float(fx.life) * (1.0 + f.st.summon_life)
	var r := routes[f.lane]
	s.pos = r.at(r.length - rng.randf_range(12.0, 17.0), (1.0 if rng.randf() < 0.5 else -1.0) * rng.randf_range(2.4, 3.2))
	summons.append(s)
	_emit([Ev.SUMMON, s])
	if relic.has("calling"): _trigger(f, {"type": "damage", "amount": relic.calling, "dur": 4.0}, null)


func _tick_summons() -> void:
	for i in range(summons.size() - 1, -1, -1):
		var s := summons[i]
		s.life -= TICK
		if s.life <= 0.0 or (s.home == null and not s.owner in fighters) or (s.home != null and not s.home in structures):
			_emit([Ev.SUMMON_END, s.uid])
			summons.remove_at(i)
			if s.home == null and s.owner in fighters and plan.get("type", "") == "farewell": _farewell(s)
			continue
		s.cd -= TICK
		if s.cd <= 0.0:
			var t := pick_target(s.pos, s.range, Targeting.NEAREST, true)
			if t == null:
				s.cd = 0.2
				continue
			s.cd = s.interval
			_emit([Ev.SHOT_POS, s, t.pos, 0.18, "bolt" if s.kind == "turret" else "leaf"])
			if s.home != null: hit_from_structure(s.home, t, s.coef)
			else: hit_enemy(s.owner, t, s.coef)


## The Open Door: a helper that leaves strikes once more.
func _farewell(s: SimUnits.Summon) -> void:
	var t := pick_target(s.pos, s.range, Targeting.NEAREST, true)
	if t == null: return
	_emit([Ev.AOE, t.pos, float(plan.radius), "summon"])
	for o in near(t.pos, float(plan.radius), 8): hit_enemy(s.owner, o, s.coef * float(plan.coef), 0.0, true)


# --- structures -------------------------------------------------------------------

func hit_from_structure(s: SimUnits.Structure, e: SimUnits.Enemy, coef: float) -> void:
	if not e.alive or not e.targetable():
		return
	var k := coef * _enemy_guard(e)
	if e.boss or e.elite: k *= float(s.fx.get("boss", 1.0))
	if e.air: k *= float(s.fx.get("air", 1.0))
	if s.def.element in StatService.PHYSICAL:
		k *= 100.0 / (100.0 + e.armour * (1.0 - (minf(0.9, e.st_p[St.ARMOUR_BREAK]) if e.st_t[St.ARMOUR_BREAK] > 0.0 else 0.0)))
	k *= 1.0 - _resist(e, s.def.element, 0.0)
	if k <= 0.0:
		return
	var amount := s.dmg.mulf(k)
	s.dealt = s.dealt.add(amount)
	struct_damage = struct_damage.add(amount)
	_damage(e, amount, null, false, false)


func _tick_structures() -> void:
	_observe = 0.0
	var busy: bool = plan.get("type", "") == "busy" and wave_time < float(plan.time)
	for s in structures:
		var rate := 1.0
		if s.slow_t > 0.0:
			s.slow_t -= TICK
			rate = 1.0 - s.slow_a
		if busy and s.def.kind == "attack": rate *= 1.0 + float(plan.rate)
		s.cd -= TICK * rate
		match s.def.kind:
			"observe":
				_observe = maxf(_observe, (1 + s.level / 8) * s.power)
				if s.cd <= 0.0:
					s.cd = 2.0
					var t := pick_target(s.pos, 40.0, Targeting.STRONGEST, true)
					if t != null:
						apply_status(t, "mark", (0.12 + 0.01 * s.level) * float(s.fx.get("mark", 1.0)), 2.5, null)
			"heal":
				if s.cd <= 0.0:
					s.cd = s.interval
					var amount := (float(s.def.heal) + 0.004 * (s.level - 1)) * stats.mods.totalf("station_heal") * s.power
					var used := false
					for f in fighters:
						if f.alive and f.hp.lt(f.max_hp) and f.pos.distance_to(s.pos) <= s.range:
							heal_fighter(f, f.max_hp.mulf(minf(0.5, amount)), null)
							used = true
					if used:
						_emit([Ev.AOE, s.pos, 1.6, "heal"])
			"attack":
				if s.cd <= 0.0:
					var t := pick_target(s.pos, s.range, s.policy, not s.def.get("ground_only", false))
					if t == null:
						s.cd = 0.15
						continue
					s.cd = s.interval
					s.target = t
					var dly := clampf(s.pos.distance_to(t.pos) / 24.0, 0.08, 0.6)
					_emit([Ev.SHOT, s, t, dly, s.def.shot])
					after(dly, func() -> void: _structure_land(s, t))
					var more := int(s.fx.get("twin", 0))
					for o in near(s.pos, s.range, 12, t) if more > 0 else []:
						if more == 0: break
						if o.air and s.def.get("ground_only", false): continue
						more -= 1
						_emit([Ev.SHOT, s, o, dly, s.def.shot])
						after(dly, func() -> void: _structure_land(s, o, 0.6))
					for i in more: after(dly + 0.1 * (i + 1), func() -> void: _structure_land(s, t, 0.3))		# nobody else in reach
			"scout":
				if s.cd <= 0.0:
					s.cd = 1.5
					var first: SimUnits.Enemy = null
					for e in enemies:
						if e.alive and e.lane == s.lane and e.targetable() and (first == null or e.s > first.s): first = e
					if first != null: apply_status(first, "vulnerability", (float(s.def.weak) + 0.002 * (s.level - 1)) * float(s.fx.get("weak", 1.0)), 2.0, null)
			"hold", "anchor":
				if s.cd <= 0.0:
					var pull: bool = s.def.kind == "anchor"
					var tg := near(s.pos, s.range, 14).filter(func(e: SimUnits.Enemy) -> bool: return e.lane == s.lane and (pull or not e.air))
					if tg.is_empty():
						s.cd = 0.25
						continue
					s.cd = s.interval
					_emit([Ev.AOE, s.pos, s.range * 0.6, "arcane" if pull else "stone"])
					for e: SimUnits.Enemy in tg:
						if pull:
							knock(e, BuildService.strength(s.def, s.level) * s.power)
							apply_status(e, "chill", 0.3, 2.0, null)
							hit_from_structure(s, e, 1.0)
						else:
							knock(e, 1.2)
							apply_status(e, "root", 1.0, BuildService.strength(s.def, s.level) * s.power * (0.5 if e.elite else 1.0), null)
							if s.fx.has("hurt"): hit_from_structure(s, e, 1.0)
			"summon":
				if s.cd <= 0.0:
					s.cd = s.interval
					var mine := summons.filter(func(x: SimUnits.Summon) -> bool: return x.home == s)
					if mine.size() >= int(s.def.amount) + mini(3, s.level / 15) + int(s.fx.get("count", 0)): mine[0].life = 0.0
					var g := SimUnits.Summon.new()
					_uid += 1
					g.uid = _uid
					g.kind = "ghost"
					g.home = s
					g.coef = 1.0
					g.interval = 1.1
					g.range = s.range
					g.life = 22.0
					var r := routes[s.lane]
					g.pos = r.at(r.length - rng.randf_range(12.0, 18.0), (1.0 if rng.randf() < 0.5 else -1.0) * rng.randf_range(2.4, 3.2))
					summons.append(g)
					_emit([Ev.SUMMON, g])
			"trap":
				if s.cd <= 0.0:
					var r := routes[s.lane]
					var c := r.at(maxf(0.0, r.length - float(Route.data().plots[s.plot][0]) - s.range))		# up the road, where enemies still stand
					var wide := 2.6 * float(s.fx.get("splash", 1.0))
					var tg := near(c, wide, 8).filter(func(e: SimUnits.Enemy) -> bool: return not e.air)
					if tg.is_empty():
						s.cd = 0.15
						continue
					s.cd = s.interval
					_emit([Ev.AOE, c, wide - 0.2, "trap"])
					for e: SimUnits.Enemy in tg:
						hit_from_structure(s, e, 1.0)


func _structure_chill(s: SimUnits.Structure, t: SimUnits.Enemy) -> void:
	if not t.alive: return
	var p := minf(0.7, float(s.def.chill) * float(s.fx.get("chill", 1.0)) * (1.0 + stats.mods.sum("tower_slow")))
	if t.st_t[St.CHILL] <= 0.0:
		_emit([Ev.STATUS, t, "chill"])
		t.st_p[St.CHILL] = p
	t.st_p[St.CHILL] = maxf(t.st_p[St.CHILL], p)
	t.st_t[St.CHILL] = 1.8


## A shot of a structure arrives. `share` is less than 1 for the further targets of a split shot.
func _structure_land(s: SimUnits.Structure, t: SimUnits.Enemy, share: float = 1.0) -> void:
	var at := t.pos
	hit_from_structure(s, t, share)
	if s.fx.has("vuln"): apply_status(t, "vulnerability", s.fx.vuln, 3.0, null)
	if s.def.has("chill"): _structure_chill(s, t)
	if s.fx.has("burst"):
		_emit([Ev.AOE, at, s.fx.burst, "frost"])
		for e in near(at, s.fx.burst, 10, t):
			hit_from_structure(s, e, 0.5)
			_structure_chill(s, e)
	if s.splash > 0.0:
		_emit([Ev.AOE, at, s.splash, "stone"])
		for e in near(at, s.splash, 10, t):
			if not e.air:
				hit_from_structure(s, e, 0.6 * share)
	if s.def.has("pierce"):
		var dir := (at - s.pos).normalized()
		var n := 1
		for e in enemies:
			if e != t and e.alive and n < int(s.def.pierce) + int(s.fx.get("pierce", 0)):
				var rel := e.pos - s.pos
				if rel.dot(dir) > 0.0 and rel.length() < s.range + 2.0 and absf(rel.cross(dir)) < 1.0:
					hit_from_structure(s, e, 0.8)
					n += 1


# --- commander abilities -------------------------------------------------------------

func commander_rally(amount: float, dur: float) -> void:
	for f in fighters:
		if f.alive:
			f.haste_a = maxf(amount, f.haste_a if f.haste_t > 0.0 else 0.0)
			f.haste_t = maxf(f.haste_t, dur)
			_emit([Ev.SHIELD, f])
	_emit([Ev.SKILL, "rally", Route.gate_pos(), 9.0, 0.0])


func commander_star(pos: Vector2, seconds_of_dps: float, radius: float) -> void:
	_emit([Ev.TELL, pos, radius, 0.7, null, ""])
	_emit([Ev.SKILL, "star", pos, radius, 0.7])
	after(0.7, func() -> void:
		_emit([Ev.AOE, pos, radius, "star"])
		var d := BigNum.ZERO
		for f in fighters:
			d = d.add(f.st.dmg.mulf(1.0 / f.st.interval))
		for e in near(pos, radius, 40):
			_damage(e, d.mulf(seconds_of_dps * _enemy_guard(e)), null, false, false))


func commander_mend(share: float) -> void:
	gate_hp = BigNum.minb(gate_max, gate_hp.add(gate_max.mulf(share)))
	for f in fighters:
		if f.alive:
			heal_fighter(f, f.max_hp.mulf(share), null)
	_emit([Ev.SKILL, "mend", Route.gate_pos(), 3.0, 0.0])
	_emit([Ev.AOE, Route.gate_pos(), 3.0, "heal"])


# --- training arena -------------------------------------------------------------------

func add_dummies(count: int, armour: float) -> void:
	for i in count:
		var e := spawn_enemy("ENM-001", 0, routes[0].length - 16.5 - (i % 3) * 1.3)
		e.dummy = true
		e.lat = ((i / 3) - 1) * 1.3 if count > 3 else (i - (count - 1) * 0.5) * 1.3
		e.pos = routes[0].at(e.s, e.lat)
		e.prev = e.pos
		e.armour = armour
		e.moving = false
