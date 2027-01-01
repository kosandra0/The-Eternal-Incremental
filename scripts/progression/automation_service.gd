class_name AutomationService
extends RefCounted
## Opt-in automation. Respects reserves, family choices, locks and favourites, and logs what it did.

const LOG_SIZE := 40
const UPGRADE_MODES := ["off", "one", "batch", "max"]
## Currencies that are earned slowly and asked for in several places. Automation never touches them.
const RARE := ["renewal_seeds", "ancient_sigils", "eternal_essence", "contract_seals", "rift_shards", "relic_fragments", "chronal_marks", "star_charts", "eternal_sigils", "crucible_embers"]
const LEVEL_MODES := ["off", "even", "max"]

var game: Node
var state: PlayerState
var _cursor := 0
var _acc := 0.0
var _slow := 0.0


func _init(g: Node) -> void:
	game = g
	state = g.state


func has(feature: String) -> bool:
	return game.stats.mods.sum("auto_" + feature) > 0.0


func note(text: String) -> void:
	var l := state.auto_log
	if l.size() > 0 and l[-1][1] == text:
		l[-1][0] = int(Time.get_unix_time_from_system())
		l[-1][2] = int(l[-1][2]) + 1
		return
	l.append([int(Time.get_unix_time_from_system()), text, 1])
	if l.size() > LOG_SIZE:
		l.pop_front()


func process(dt: float) -> void:
	_acc += dt
	_slow += dt
	if _acc >= 0.25:
		_acc = 0.0
		if state.automation.upgrades != "off" and has("upgrades"):
			_upgrades()
	if _slow >= 1.0:
		_slow = 0.0
		if state.automation.levels != "off" and has("levels"):
			_levels()
		if Settings.get_value("game.auto_claim"):
			_claims()
		if state.automation.speeds:
			_speeds()
		if state.automation.expeditions and has("expeditions"):
			_expeditions()
		if state.automation.salvage and has("salvage"):
			_salvage()
		if state.automation.village and has("build"): _village()		# before the structures: both need Timber and Stone
		if state.automation.build and has("build"): _build()
		if state.automation.evolve and has("evolve"): _evolve()
		if state.automation.forge and has("forge"): _forge()
		if state.automation.research and has("research"): _research()


## Share of a currency that automation leaves alone. Standing Policy allows one value per currency.
func reserve_of(cur: String) -> float:
	var own: Dictionary = state.automation.reserves
	return float(own[cur]) if own.has(cur) and has("policy") else float(state.automation.reserve)


## Whether every part of a price fits into what the reserves leave.
func spare(cost: Dictionary) -> bool:
	for c: String in cost:
		if c in RARE or game.economy.balance(c).mulf(1.0 - reserve_of(c)).lt(cost[c]): return false
	return true


## Raises the lowest building of the village that can be paid; one that does not stand yet comes first.
func _village() -> void:
	var best := ""
	for id: String in Content.hq_order:
		if game.build.hq_unlocked(id) and game.build.hq_level(id) < int(Content.hq[id].max) and spare(game.build.hq_cost(id)) \
			and (best.is_empty() or game.build.hq_level(id) < game.build.hq_level(best)): best = id
	if not best.is_empty() and game.build.hq_upgrade(best): note("Raised " + str(Content.hq[best].name))


func _build() -> void:
	var g := mini(10, int(game.build.gate_affordable(reserve_of("coins"))))
	if g > 0 and game.build.gate_up(g, "auto gate"): note("Raised the gate")
	var best := Vector2i(-1, -1)
	var level := 1 << 40
	for k: String in state.structures:
		var at := Vector2i(int(k.get_slice(":", 0)), int(k.get_slice(":", 1)))
		var s: Dictionary = state.structures[k]
		if int(s.level) < level and at.x < game.fighters.lanes_open() and spare(game.build.cost(s.type, s.level)):
			level = int(s.level)
			best = at
	if best.x >= 0 and game.build.upgrade(best.x, best.y): note("Improved " + Content.structures[state.structures["%d:%d" % [best.x, best.y]].type].name)


func _evolve() -> void:
	for id: String in game.fighters.deployed():
		if state.fighters[id].get("lock", false): continue
		if game.fighters.can_evolve(id) and spare(game.fighters.evolve_cost(id)) and game.fighters.evolve(id):
			note("Evolved " + Content.fighters[id].name)
			return
		if game.fighters.can_ascend(id) and spare(game.fighters.ascend_cost(id)) and game.fighters.ascend(id):
			note("Ascended " + Content.fighters[id].name)
			return


func _forge() -> void:
	var best := {}
	var low: BigNum = null
	for id: String in game.fighters.deployed():
		for slot: String in state.fighters[id].equip:
			var it: Dictionary = game.items.get_item(state.fighters[id].equip[slot])
			if it.is_empty() or int(it.rank) >= int(Content.items.max_rank): continue
			var c: Dictionary = game.items.rank_cost(it)
			if spare(c) and (low == null or (c.essence as BigNum).lt(low)):
				low = c.essence
				best = it
	if not best.is_empty() and game.items.rank_up(best.uid): note("Improved " + str(best.name))


func _research() -> void:
	if state.research_queue.size() >= game.research.desks(): return
	var best := ""
	var low: BigNum = null
	for id: String in Content.research:
		if not game.research.lock_reason(id).is_empty() or not game.research.running(id).is_empty(): continue
		var c: Dictionary = game.research.cost(id)
		if spare(c) and (low == null or (c.arcane_dust as BigNum).lt(low)):
			low = c.arcane_dust
			best = id
	if not best.is_empty() and (game.research.start(best) as String).is_empty(): note("Research: " + str(Content.research[best].name))


func _upgrades() -> void:
	var fams: Array = Content.families.keys()
	for step in 3:
		_cursor = (_cursor + 1) % fams.size()
		var fam: String = fams[_cursor]
		if state.automation.families.get(fam, true) == false or not game.upgrades.family_unlocked(fam):
			continue
		if Content.families[fam].currency in RARE: continue
		var best := -1
		var best_cost: BigNum = null
		var cur: String = Content.families[fam].currency
		var reserve := reserve_of(cur)
		for b in range(1, 9):
			if not game.upgrades.exists(fam, b) or not game.upgrades.lock_reason(fam, b).is_empty() \
					or game.upgrades.rank(fam, b) >= game.upgrades.max_rank(fam, b):
				continue
			var c: BigNum = game.upgrades.cost(fam, b, 1)[cur]
			if best < 0 or c.lt(best_cost):
				best = b
				best_cost = c
		if best < 0:
			continue
		var n: int = game.upgrades.affordable(fam, best, reserve)
		match state.automation.upgrades:
			"one": n = mini(n, 1)
			"batch": n = mini(n, 10)
		if n > 0 and game.upgrades.buy(fam, best, n, "auto upgrade") > 0:
			state.bump("auto_buys", n)
			if reserve > 0.0:
				state.stats["reserve_buy"] = 1
			note("%s: %s" % [Content.families[fam].name, Content.branches[best].name])


func _levels() -> void:
	var ids: Array = game.fighters.deployed()
	if ids.is_empty():
		return
	var reserve := maxf(maxf(reserve_of("coins"), reserve_of("fighter_xp")), 0.05)
	ids.sort_custom(func(a: String, b: String) -> bool:
		return (game.fighters.level_cost(a, 1).coins as BigNum).lt(game.fighters.level_cost(b, 1).coins))
	for i in mini(3, ids.size()):
		var n: int = game.fighters.level_affordable(ids[i], reserve)
		if state.automation.levels == "even":
			n = mini(n, 5)
		if n > 0 and game.fighters.level_up(ids[i], n, "auto level") > 0:
			note("Levelled " + Content.fighters[ids[i]].name)


## Only when the player switched it on: buys the next battle speed once it costs less than what the reserve leaves.
func _speeds() -> void:
	for t: Dictionary in Content.speeds:
		var x := int(t.x)
		if game.speeds.owned(x): continue
		var left: BigNum = game.economy.balance("coins").mulf(1.0 - maxf(reserve_of("coins"), 0.5))
		if game.speeds.wave_met(x) and left.gte(game.speeds.cost(x).coins) and game.speeds.buy(x, "auto speed"):
			note("Bought battle speed %d×" % x)
		return


func _claims() -> void:
	if game.modes.mining_ready() >= 1.0:
		game.modes.collect_mining()
	for i in range(state.expeditions.size() - 1, -1, -1):
		if float(state.expeditions[i].left) <= 0.0 and game.trips.may_claim(state.expeditions[i]):
			var r: Dictionary = game.trips.collect(i)
			if not r.is_empty():
				note("Collected expedition: " + ExpeditionService.region(r.region).name)
				state.flags["last_team"] = {"region": r.region, "team": r.team, "pace": r.pace}


func _expeditions() -> void:
	var last: Dictionary = state.flags.get("last_team", {})
	if last.is_empty() or state.expeditions.size() >= game.trips.teams():
		return
	for f: String in last.team:
		if not game.trips.at_home(f) or game.fighters.position_of(f).x >= 0:
			return
	if game.trips.send(last.region, last.team, last.get("pace", "steady")).is_empty():
		note("Sent expedition: " + ExpeditionService.region(last.region).name)


func _salvage() -> void:
	var junk := []
	for it: Dictionary in state.items:
		if int(it.rarity) == 0 and not it.lock and (it.owner as String).is_empty():
			junk.append(it.uid)
	if junk.size() > 0:
		note("Salvaged %d Common items" % game.items.salvage(junk, "auto salvage"))
