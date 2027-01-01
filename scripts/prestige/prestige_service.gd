class_name PrestigeService
extends RefCounted
## Rebirth, Ascension and Transcendence. Preview is free of side effects; commit is atomic.

const LAYERS := ["rebirth", "ascension", "transcendence"]
const CURRENCY := {"rebirth": "renewal_seeds", "ascension": "ancient_sigils", "transcendence": "eternal_essence"}
const EARNED := {"rebirth": "cycle_seeds", "ascension": "cycle_sigils", "transcendence": "essence_earned"}
const TITLE := {"rebirth": "Rebirth", "ascension": "Ascension", "transcendence": "Transcendence"}

var game: Node
var state: PlayerState


func _init(g: Node) -> void:
	game = g
	state = g.state


func _b() -> Dictionary:
	return Content.balance.prestige


## Unmet requirements, empty when the layer can be performed.
func missing(layer: String) -> PackedStringArray:
	var out := PackedStringArray()
	match layer:
		"rebirth":
			if state.best_wave < int(_b().rebirth_wave):
				out.append("Clear wave %d in this run (best: %d)" % [int(_b().rebirth_wave), state.best_wave])
		"ascension":
			if state.rebirths < int(_b().ascension_rebirths):
				out.append("Perform %d Rebirths (now %d)" % [int(_b().ascension_rebirths), state.rebirths])
			if state.best_wave_ever < int(_b().ascension_wave):
				out.append("Clear wave %d (best: %d)" % [int(_b().ascension_wave), state.best_wave_ever])
		"transcendence":
			if state.ascensions < int(_b().transcend_ascensions):
				out.append("Perform %d Ascensions (now %d)" % [int(_b().transcend_ascensions), state.ascensions])
			if state.best_wave_ever < int(_b().transcend_wave):
				out.append("Clear wave %d (best: %d)" % [int(_b().transcend_wave), state.best_wave_ever])
	return out


func payout(layer: String) -> BigNum:
	match layer:
		"rebirth":
			return rebirth_payout(state.best_wave).mul(game.stats.mods.total("seed_gain")).floorb()
		"ascension":
			var seeds: BigNum = state.flags_big("cycle_seeds")
			if seeds.lt(BigNum.of(_b().ascension_seeds)):
				return BigNum.ONE if missing(layer).is_empty() else BigNum.ZERO
			return seeds.mulf(1.0 / float(_b().ascension_seeds)).powf(0.4).mulf(3.0).mul(game.stats.mods.total("sigil_gain")).floorb()
		"transcendence":
			var sig: BigNum = state.flags_big("cycle_sigils")
			if sig.lt(BigNum.of(_b().transcend_sigils)):
				return BigNum.ONE if missing(layer).is_empty() else BigNum.ZERO
			return sig.mulf(1.0 / float(_b().transcend_sigils)).powf(0.35).mulf(2.0).mul(game.stats.mods.total("eternal_gain")).floorb()
	return BigNum.ZERO


## Versioned, monotonic: 10 x (wave / 40)^2.6, with gentle exponential growth beyond wave 100
## that follows enemy strength past the measured road.
static func rebirth_payout(wave: int) -> BigNum:
	var b: Dictionary = Content.balance.prestige
	if wave < int(b.rebirth_wave):
		return BigNum.ZERO
	var v := BigNum.of(wave / float(b.rebirth_div)).powf(b.rebirth_pow).mulf(b.rebirth_base)
	if wave > 100:
		v = v.mul(BigNum.powi(1.03, mini(wave, int(Waves.data().legacy_until)) - 100))
	v = v.mul(BigNum.from_log10(Waves.beyond(wave) * float(Waves.data().seeds_per_log)))
	return v


## Everything a layer paid since it was last reset. Spending does not lower it.
func earned(layer: String) -> BigNum:
	return BigNum.maxb(state.flags_big(EARNED[layer]), game.economy.balance(CURRENCY[layer]))


## How many times stronger the pay of a layer makes every fighter, before anything is bought with it. 1 when it is not open.
func stronger(layer: String) -> float:
	if layer != "rebirth" or not missing(layer).is_empty(): return 1.0
	var per: float = float(_b().seed_dmg) * (1.0 + game.stats.mods.sum("seed_power"))
	var had: BigNum = earned(layer).mulf(per).add(BigNum.ONE)
	return had.add(payout(layer).mulf(per)).div(had).to_float()


## True when a Rebirth is the next good step: the road has stood still for minutes and beginning again makes everyone clearly stronger.
func worth_it() -> bool:
	return game.slow_for >= 180.0 and stronger("rebirth") >= 1.5


func resets(layer: String) -> Array[String]:
	var r: Array[String] = ["Current wave and this run's progress", "Coins", "Fighter levels (evolution is kept)", "What visitors left behind", "Upgrades bought with Coins", "Gate level"]
	if layer != "rebirth":
		r.append_array(["Renewal Seeds and the Renewal Grove", "Renewal Wisdom upgrades", "Fighter evolution"])
		if state.perks.get("PRK-T03", 0) < 1:
			r.append_array(["Research", "Headquarters levels"])
	if layer == "transcendence":
		r.append_array(["Ancient Sigils and the Ancient Halls", "Ancient Doctrine upgrades", "All other upgrades"])
	return r


func keeps(layer: String) -> Array[String]:
	var r: Array[String] = ["Every recruited fighter, with mastery and ascension rank", "Equipment and relics", "Structures and materials", "Gems, sigils, tokens and Fighter XP",
		"Achievements, codex, statistics and settings", "Side-mode records and challenge bonuses", "Battle plans and their ranks", "Teams on the road, charts and the cabinet of finds", "Field notes about enemies"]
	if layer == "rebirth":
		r.append_array(["Research and headquarters", "Upgrades bought with anything other than Coins", "Fighter evolution"])
	elif state.perks.get("PRK-T03", 0) > 0:
		r.append("Research and headquarters (Eternal Memory)")
	if layer == "ascension":
		r.append("Upgrades bought with materials and tokens")
	return r


func commit(layer: String) -> bool:
	if not missing(layer).is_empty():
		return false
	var gain := payout(layer)
	if gain.signum() <= 0:
		return false
	game.saves.write(state, "before " + layer, true)
	game.tracker.close_run(layer)
	game.analytics.close_run()
	var depth := LAYERS.find(layer)
	_reset_run()
	if depth >= 1:
		state.flags["cycle_seeds"] = BigNum.ZERO
		_reset_layer("rebirth", "renewal_seeds")
		state.rebirths = 0
		for id: String in state.fighters:
			state.fighters[id].evo = 0
		if state.perks.get("PRK-T03", 0) < 1:
			state.research = {}
			state.research_queue = []
			state.hq = {}
	if depth >= 2:
		state.flags["cycle_sigils"] = BigNum.ZERO
		_reset_layer("ascension", "ancient_sigils")
		state.ascensions = 0
		for node: String in state.upgrades.keys():
			if Content.families[node.split("-")[1]].currency != "eternal_essence":
				state.upgrades.erase(node)
	match layer:
		"rebirth":
			state.rebirths += 1
			state.rebirths_total += 1
			state.flags["cycle_seeds"] = state.flags_big("cycle_seeds").add(gain)
			state.bump("rebirths")
		"ascension":
			state.ascensions += 1
			state.flags["cycle_sigils"] = state.flags_big("cycle_sigils").add(gain)
			state.bump("ascensions")
		"transcendence":
			state.transcendences += 1
			state.flags["essence_earned"] = earned(layer).add(gain)
			state.bump("transcendences")
	game.economy.grant(CURRENCY[layer], gain, layer)
	game.mark_dirty()
	game.stats.refresh()
	var start := 1 + int(game.stats.mods.sum("start_wave"))
	state.wave = clampi(start, 1, maxi(1, state.best_wave_ever - 10))
	state.best_wave = state.wave - 1
	var lv: int = 1 + game.fighters.start_levels()
	for id: String in state.fighters:
		state.fighters[id].level = lv
	# A few coins matching the starting wave, so the first purchases are immediate.
	game.economy.grant("coins", EncounterDirector.coin_unit(state.wave).mulf(40.0), layer)
	game.mark_dirty()
	game.saves.write(state, "after " + layer, false)
	game.enter_mode("main")
	Events.prestige_committed.emit(layer)
	return true


func _reset_run() -> void:
	var keep := minf(1.0, float(game.stats.mods.sum("keep_upgrades")))
	game.economy.reset("coins")
	for node: String in state.upgrades.keys():
		if Content.families[node.split("-")[1]].currency == "coins":
			var left := int(state.upgrades[node] * keep)
			if left > 0:
				state.upgrades[node] = left
			else:
				state.upgrades.erase(node)
	state.gate_level = 1
	state.best_wave = 0
	state.wave = 1
	state.run_time = 0.0
	state.snapshot = {}
	game.wayside.reset()


func _reset_layer(layer: String, currency: String) -> void:
	game.economy.reset(currency)
	for p: Dictionary in Content.prestige[layer].perks:
		state.perks.erase(p.id)
	for node: String in state.upgrades.keys():
		if Content.families[node.split("-")[1]].currency == currency:
			state.upgrades.erase(node)


# --- permanent perks --------------------------------------------------------------

func perk_rank(id: String) -> int:
	return state.perks.get(id, 0)


func perk_cost(id: String) -> Dictionary:
	var p: Dictionary = Content.perks[id]
	return {p.get("currency", "") if p.layer == "shop" else Content.prestige[p.layer].currency: BigNum.powi(p.growth, perk_rank(id)).mulf(p.cost).ceilb()}


func perk_maxed(id: String) -> bool:
	var m := int(Content.perks[id].max)
	return m > 0 and perk_rank(id) >= m


func perk_buy(id: String) -> bool:
	if perk_maxed(id) or not game.economy.spend(perk_cost(id), "perk"):
		return false
	state.perks[id] = perk_rank(id) + 1
	game.mark_dirty()
	return true
