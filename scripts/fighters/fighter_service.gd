class_name FighterService
extends RefCounted
## Recruitment, levels, evolution, ascension (echoes), mastery, deployment and presets.

var game: Node
var state: PlayerState


func _init(g: Node) -> void:
	game = g
	state = g.state


func owned(id: String) -> bool:
	return state.fighters.has(id)


func inst(id: String) -> Dictionary:
	return state.fighters.get(id, {})


# --- recruitment --------------------------------------------------------------

func level_base(id: String) -> BigNum:
	return BigNum.from_log10(Waves.unlock_log(int(Content.fighters[id].wave))).mulf(Content.balance.fighter.cost_base)


## Direct price: Coins, or the currency of the mode a fighter comes from.
func recruit_cost(id: String) -> Dictionary:
	var src: Dictionary = Content.fighters[id].get("source", {})
	if not src.is_empty(): return {src.currency: BigNum.of(float(src.amount))}
	game.stats.refresh()
	var b: Dictionary = Content.balance.fighter
	var early := float(b.recruit_early) * exp(-(float(Content.fighters[id].wave) - 2.0) / float(b.recruit_early_waves))
	var c := level_base(id).mulf(float(b.recruit_mult) * (1.0 - early))
	return {"coins": c.mulf(game.stats.mods.discount("cost:recruit", 0.5)).ceilb()}


func recruit_unlocked(id: String) -> bool:
	return state.best_wave_ever + 1 >= int(Content.fighters[id].wave)


## Everyone who could be recruited now, by unlock wave.
var _offers: Array = []
var _offers_key := Vector2i(-1, -1)
var _cheapest: Array = []


## Called when packs bring new faces.
func forget_offers() -> void:
	_offers_key = Vector2i(-1, -1)


func offers() -> Array:
	var key := Vector2i(state.best_wave_ever, state.fighters.size())
	if key != _offers_key:
		_offers_key = key
		_offers.clear()
		_cheapest.clear()
		var seen := {}
		for id: String in Content.fighter_order:
			if int(Content.fighters[id].wave) > state.best_wave_ever + 1: break
			if state.fighters.has(id): continue
			_offers.append(id)
			var src: Dictionary = Content.fighters[id].get("source", {})
			var cur: String = src.get("currency", "coins")
			if not seen.has(cur) or int(src.get("amount", 0)) < int(Content.fighters[seen[cur]].get("source", {}).get("amount", 0)): seen[cur] = id
		_cheapest = seen.values()
	return _offers


func any_affordable() -> bool:
	offers()
	return _cheapest.any(func(id: String) -> bool: return game.economy.can_afford(recruit_cost(id)))


## Where a fighter stands: locked, next (joins within the coming tenth of the road), open, owned, deployed, away, mastered.
func status(id: String) -> String:
	if owned(id):
		if position_of(id).x >= 0: return "deployed"
		if on_expedition(id): return "away"
		return "mastered" if mastery_level(id) >= 10 else "owned"
	var w := int(Content.fighters[id].wave)
	if w <= state.best_wave_ever + 1: return "open"
	return "next" if w <= (state.best_wave_ever + 1) * 1.15 + 12 else "locked"


## Levels every fighter on the field, cheapest step first, and leaves locked ones alone. Returns the levels bought.
func level_team(step: int, reserve: float = 0.0) -> int:
	var team := deployed().filter(func(i: String) -> bool: return not inst(i).get("lock", false))
	var n := 0
	for turn in 200:
		var best := ""
		var low: BigNum = null
		for id: String in team:
			var c: BigNum = level_cost(id, step).coins
			if low == null or c.lt(low):
				low = c
				best = id
		if best.is_empty() or low.gt(game.economy.balance("coins").mulf(1.0 - reserve)): break
		n += level_up(best, step, "level all")
	return n


func evolve_ready() -> int:
	var n := 0
	for id: String in state.fighters.keys():
		if not inst(id).get("lock", false) and can_evolve(id) and evolve(id): n += 1
	return n


## Recruited fighters who are not on the field, strongest first.
func reserve(limit: int = 0) -> Array:
	var out: Array = state.fighters.keys().filter(func(i: String) -> bool: return position_of(i).x < 0)
	var key := {}
	for i: String in out: key[i] = game.stats.fighter(i).theoretical_dps().log10f()
	out.sort_custom(func(a: String, b: String) -> bool: return key[a] > key[b])
	return out.slice(0, limit) if limit > 0 else out


func toggle(id: String, flag: String) -> bool:
	inst(id)[flag] = not inst(id).get(flag, false)
	Events.fighter_changed.emit(id)
	return inst(id)[flag]


func recruit(id: String) -> bool:
	if owned(id) or not recruit_unlocked(id) or not game.economy.spend(recruit_cost(id), "recruit"):
		return false
	add_fighter(id)
	return true


func add_fighter(id: String) -> void:
	state.fighters[id] = {"level": 1 + start_levels(), "evo": 0, "rank": 0, "echoes": 0, "mastery": 0.0, "equip": {},
		"policy": Targeting.from_name(Content.fighters[id].policy if Settings.get_value("game.default_target") == "recommended" else Settings.get_value("game.default_target")), "fav": false, "lock": false,
		"acquired": int(Time.get_unix_time_from_system()), "kills": 0, "damage": BigNum.ZERO, "last_used": 0}
	state.bump("recruits")
	game.discover(id)
	auto_place(id)
	game.mark_dirty()
	Events.fighter_recruited.emit(id)


func start_levels() -> int:
	return int(game.stats.mods.sum("start_levels"))


# --- levels -------------------------------------------------------------------

func _level_price(id: String) -> BigNum:
	game.stats.refresh()
	var disc: float = game.stats.mods.discount("cost:level", Content.balance.caps.cost_reduction)
	return level_base(id).mulf(disc)


func level_cost(id: String, count: int) -> Dictionary:
	return {"coins": CostCurve.total(_level_price(id), Content.balance.fighter.cost_growth, inst(id).level - 1, count).ceilb()}


func level_affordable(id: String, reserve: float = 0.0) -> int:
	var bal: BigNum = game.economy.balance("coins").mulf(1.0 - reserve)
	return CostCurve.max_affordable(bal, _level_price(id), Content.balance.fighter.cost_growth, inst(id).level - 1, 1000000)


func level_up(id: String, count: int, reason: String = "level") -> int:
	if not owned(id) or count <= 0 or not game.economy.spend(level_cost(id, count), reason):
		return 0
	inst(id).level += count
	state.bump("levels", count)
	game.mark_dirty()
	Events.fighter_changed.emit(id)
	return count


# --- evolution and ascension ----------------------------------------------------

func evolve_level(id: String) -> int:
	var lv: Array = Content.balance.fighter.evolve_levels
	var e: int = inst(id).evo
	return int(lv[e]) if e < lv.size() else int(lv[-1]) + 300 * (e - lv.size() + 1)


func evolve_cost(id: String) -> Dictionary:
	var e: int = inst(id).evo
	return {"fighter_xp": BigNum.of(120.0).mul(BigNum.powi(6.0, e)).ceilb(), "training_manuals": BigNum.of(1 + 2 * e + e * e)}


func can_evolve(id: String) -> bool:
	return owned(id) and inst(id).level >= evolve_level(id) and game.economy.can_afford(evolve_cost(id))


func evolve(id: String) -> bool:
	if not can_evolve(id) or not game.economy.spend(evolve_cost(id), "evolve"):
		return false
	inst(id).evo += 1
	state.bump("evolutions")
	game.mark_dirty()
	Events.fighter_evolved.emit(id)
	return true


## Echoes are what a duplicate becomes. Enough echoes and a few Boss Sigils raise the ascension rank.
func ascend_echoes(id: String) -> int:
	return 10 + 10 * int(inst(id).rank)


func ascend_cost(id: String) -> Dictionary:
	return {"boss_sigils": BigNum.of(2 + 2 * int(inst(id).rank))}


func can_ascend(id: String) -> bool:
	return owned(id) and inst(id).echoes >= ascend_echoes(id) and game.economy.can_afford(ascend_cost(id))


func ascend(id: String) -> bool:
	if not can_ascend(id) or not game.economy.spend(ascend_cost(id), "fighter ascension"):
		return false
	inst(id).echoes -= ascend_echoes(id)
	inst(id).rank += 1
	state.bump("fighter_ascensions")
	game.mark_dirty()
	Events.fighter_changed.emit(id)
	return true


func add_echoes(id: String, n: int) -> void:
	if owned(id):
		inst(id).echoes += n
		Events.fighter_changed.emit(id)


# --- mastery --------------------------------------------------------------------

func mastery_level(id: String) -> int:
	return StatService.mastery_level(float(inst(id).get("mastery", 0.0)))


func add_mastery(id: String, xp: float) -> void:
	var before := mastery_level(id)
	inst(id)["mastery"] = float(inst(id).get("mastery", 0.0)) + xp * game.stats.mods.totalf("mastery_gain")
	var after := mastery_level(id)
	if after > before:
		state.stats["best_mastery"] = maxi(state.stat_int("best_mastery"), after)
		game.mark_dirty()
		Events.fighter_changed.emit(id)


# --- deployment -----------------------------------------------------------------

func lanes_open() -> int:
	var n := 0
	for w: float in Content.balance.lanes.unlock_waves:
		if state.best_wave_ever + 1 >= int(w):
			n += 1
	return maxi(1, n)


func deploy_limit() -> int:
	var n := int(Content.balance.deploy.start)
	for w: float in Content.balance.deploy.waves:
		if state.best_wave_ever + 1 >= int(w):
			n += 1
	var hall: int = state.hq.get("formation_hall", 0)
	for t: int in [2, 5, 9]:
		if hall >= t:
			n += 1
	n += int(game.stats.mods.sum("deploy"))
	return clampi(n, 1, lanes_open() * 9)


func next_slot_wave() -> int:
	for w: float in Content.balance.deploy.waves:
		if state.best_wave_ever + 1 < int(w):
			return int(w)
	return 0


func deployed() -> Array[String]:
	var out: Array[String] = []
	for lane: Array in state.formation:
		for id: String in lane:
			if not id.is_empty():
				out.append(id)
	return out


func on_expedition(id: String) -> bool:
	for e: Dictionary in state.expeditions:
		if id in e.team:
			return true
	return false


func position_of(id: String) -> Vector2i:
	for l in state.formation.size():
		var i: int = state.formation[l].find(id)
		if i >= 0:
			return Vector2i(l, i)
	return Vector2i(-1, -1)


func _ensure_lanes(n: int) -> void:
	while state.formation.size() < n:
		state.formation.append(PlayerState._empty_lane())


## Places, moves or swaps. Returns an error text or "".
func place(id: String, lane: int, slot: int) -> String:
	if not owned(id):
		return "You have not recruited this fighter yet."
	if lane < 0 or lane >= lanes_open() or slot < 0 or slot > 8:
		return "That lane is not open yet."
	if on_expedition(id):
		return "%s is away on an expedition." % Content.fighters[id].name
	_ensure_lanes(lanes_open())
	var from := position_of(id)
	var other: String = state.formation[lane][slot]
	if other == id:
		return ""
	if from.x < 0 and other.is_empty() and deployed().size() >= deploy_limit():
		var nw := next_slot_wave()
		return "All %d deployment slots are in use.%s" % [deploy_limit(), (" The next opens at wave %d." % nw) if nw > 0 else ""]
	if from.x >= 0:
		state.formation[from.x][from.y] = other
	state.formation[lane][slot] = id
	_formation_changed()
	return ""


func remove(id: String) -> void:
	var p := position_of(id)
	if p.x >= 0:
		state.formation[p.x][p.y] = ""
		_formation_changed()


## `prefer`: the lane to fill first (-1 = the emptiest).
func auto_place(id: String, prefer: int = -1) -> bool:
	if position_of(id).x >= 0 or on_expedition(id) or deployed().size() >= deploy_limit():
		return false
	_ensure_lanes(lanes_open())
	var row: String = Content.fighters[id].row
	var order: Array = {"front": [1, 0, 2, 4, 3, 5, 7, 6, 8], "mid": [4, 3, 5, 7, 6, 8, 1, 0, 2], "back": [7, 6, 8, 4, 3, 5, 1, 0, 2]}[row]
	var lanes := range(state.formation.size())
	lanes.sort_custom(func(a: int, b: int) -> bool: return _count(a) < _count(b))
	if prefer >= 0 and prefer < state.formation.size():
		for slot: int in order:
			if (state.formation[prefer][slot] as String).is_empty():
				state.formation[prefer][slot] = id
				_formation_changed()
				return true
	for slot: int in order:
		for lane: int in lanes:
			if (state.formation[lane][slot] as String).is_empty():
				state.formation[lane][slot] = id
				_formation_changed()
				return true
	return false


func _count(lane: int) -> int:
	return state.formation[lane].filter(func(x: String) -> bool: return not x.is_empty()).size()


## log10 of the damage a fighter would reach if the purse, or what the last wave pays in a few minutes, went into their
## levels. After a Rebirth this keeps strong newcomers, whose next level costs a fortune, from pushing out the rest.
func prospect(id: String) -> float:
	var purse := BigNum.maxb(game.economy.balance("coins"), EncounterDirector.coin_unit(maxi(1, state.best_wave)).mulf(300.0).mul(game.stats.mods.total("coin_gain")))
	var lv: int = inst(id).level
	var n := CostCurve.max_affordable(purse, _level_price(id), Content.balance.fighter.cost_growth, lv - 1, 1000000)
	return game.stats.fighter(id).theoretical_dps().log10f() + StatService.level_mult(lv + n).log10f() - StatService.level_mult(lv).log10f()


## Fills the field with the most promising available fighters, respecting preferred rows.
func auto_formation() -> void:
	state.formation = []
	_ensure_lanes(lanes_open())
	var ids: Array = state.fighters.keys().filter(func(i: String) -> bool: return not on_expedition(i))
	var worth := {}
	for i: String in ids: worth[i] = prospect(i)
	ids.sort_custom(func(a: String, b: String) -> bool: return worth[a] > worth[b])
	var picked: Array = []
	var fronts := ids.filter(func(i: String) -> bool: return Content.fighters[i].row == "front")
	var healers := ids.filter(func(i: String) -> bool: return "healer" in Content.fighters[i].families)
	for i in mini(lanes_open(), fronts.size()):
		picked.append(fronts[i])
	if healers.size() > 0 and deploy_limit() >= 4:
		picked.append(healers[0])
	for id: String in ids:
		if not id in picked:
			picked.append(id)
	for i in mini(deploy_limit(), picked.size()):
		auto_place(picked[i])
	_formation_changed()


func lane_ids(lane: int) -> Array:
	return state.formation[lane].filter(func(x: String) -> bool: return not x.is_empty()) if lane < state.formation.size() else []


## Orders only this lane: everyone already here moves to a preferred row, then free slots are filled from the reserve.
func arrange_lane(lane: int) -> int:
	if lane < 0 or lane >= lanes_open(): return 0
	_ensure_lanes(lanes_open())
	var here := lane_ids(lane)
	state.formation[lane] = PlayerState._empty_lane()
	var spare: Array = state.fighters.keys().filter(func(i: String) -> bool: return position_of(i).x < 0 and not i in here and not on_expedition(i))
	spare.sort_custom(func(a: String, b: String) -> bool: return game.stats.fighter(a).theoretical_dps().gt(game.stats.fighter(b).theoretical_dps()))
	if not here.any(func(i: String) -> bool: return Content.fighters[i].row == "front"):
		for i: String in spare:
			if Content.fighters[i].row == "front":
				spare.erase(i)
				spare.push_front(i)
				break
	for id: String in here + spare:
		if lane_ids(lane).size() >= 9: break
		auto_place(id, lane)
	_formation_changed()
	return lane_ids(lane).size()


## Puts everyone where a saved arrangement had them. Whoever is away or gone leaves a gap that the best of the others fill.
## Changes nothing and returns false when nobody of it can stand.
func set_lanes(lanes: Array) -> bool:
	var had := state.formation
	state.formation = []
	_ensure_lanes(lanes_open())
	for l in mini(lanes.size(), state.formation.size()):
		for s in 9:
			var id: String = lanes[l][s]
			if not id.is_empty() and owned(id): place(id, l, s)
	if deployed().is_empty():
		state.formation = had
		return false
	var before := 0
	for lane: Array in had: before += lane.filter(func(x: String) -> bool: return not x.is_empty()).size()
	var spare: Array = state.fighters.keys().filter(func(i: String) -> bool: return position_of(i).x < 0 and not on_expedition(i))
	spare.sort_custom(func(a: String, b: String) -> bool: return game.stats.fighter(a).theoretical_dps().gt(game.stats.fighter(b).theoretical_dps()))
	for id: String in spare:
		if deployed().size() >= before: break
		auto_place(id)
	_formation_changed()
	return true


## A lane that has just opened would stand empty and lose the next wave: its share of the squad walks over, always the
## second best of the fullest lane, a front fighter first. Returns how many came.
func man_lane(lane: int) -> int:
	_ensure_lanes(lanes_open())
	if lane >= state.formation.size() or _count(lane) > 0: return 0
	var came := 0
	for n in deployed().size() / lanes_open():
		var full := 0
		for l in state.formation.size(): if _count(l) > _count(full): full = l
		var who := lane_ids(full)
		if who.size() < 2 or full == lane: break
		who.sort_custom(func(a: String, b: String) -> bool: return game.stats.fighter(a).theoretical_dps().gt(game.stats.fighter(b).theoretical_dps()))
		var go: String = who[1]
		var fronts := who.filter(func(i: String) -> bool: return Content.fighters[i].row == "front")
		if came == 0 and fronts.size() > 1: go = fronts[1]
		remove(go)
		if auto_place(go, lane): came += 1
	return came


func clear_lane(lane: int) -> void:
	if lane < state.formation.size():
		state.formation[lane] = PlayerState._empty_lane()
		_formation_changed()


func save_preset(preset_name: String) -> bool:
	if state.presets.size() >= preset_slots():
		return false
	state.presets.append({"name": preset_name, "lanes": state.formation.duplicate(true), "plan": state.plan, "plan_boss": state.plan_boss})
	state.bump("presets_saved")
	return true


func preset_slots() -> int:
	return 3 + (1 if state.achievements.has("ACH-ACC-001") else 0)


func load_preset(i: int) -> int:
	var skipped := 0
	state.formation = []
	_ensure_lanes(lanes_open())
	var lanes: Array = state.presets[i].lanes
	for l in lanes.size():
		for s in 9:
			var id: String = lanes[l][s]
			if id.is_empty():
				continue
			if not place(id, l, s).is_empty():
				skipped += 1
	if state.presets[i].has("plan"):		# older formations were saved without one and leave it alone
		game.plans.choose(state.presets[i].plan)
		game.plans.choose(state.presets[i].get("plan_boss", ""), true)
	_formation_changed()
	return skipped


func set_policy(id: String, policy: int) -> void:
	inst(id).policy = policy
	game.mark_dirty()
	Events.fighter_changed.emit(id)


func _formation_changed() -> void:
	game.mark_dirty()
	Events.formation_changed.emit()
