class_name StatService
extends RefCounted
## Turns every owned bonus into final numbers. Order of operations:
##   base x growth(level, evolution, rank) x (1 + sum of additive group) x multiplier groups x prestige.

const ROWS := ["front", "front", "front", "mid", "mid", "mid", "back", "back", "back"]
const PHYSICAL := ["Physical", "Mechanical"]

var game: Node
var mods: ModifierSet = ModifierSet.new()
var cache: Dictionary = {}
var relic_power := 0.0
var active_synergies: Array[String] = []
var dirty := true
var _family_top := -1.0
var mode := "main"


func _init(g: Node) -> void:
	game = g


func refresh() -> void:
	if not dirty:
		return
	dirty = false
	mods = build(mode, false)
	cache.clear()
	_family_top = -1.0


func build(for_mode: String, track: bool) -> ModifierSet:
	var ms := ModifierSet.new()
	ms.track_sources = track
	var s: PlayerState = game.state
	game.upgrades.apply_all(ms, for_mode)
	for id: String in s.hq:
		ms.apply(Content.hq[id].mods, s.hq[id], 1.0, Content.hq[id].name)
	for id: String in s.research:
		if Content.research.has(id):
			ms.apply(Content.research[id].mods, s.research[id], 1.0, Content.research[id].name)
	for id: String in s.perks:
		if Content.perks.has(id):
			ms.apply(Content.perks[id].mods, s.perks[id], 1.0, Content.perks[id].name)
	for id: String in s.world:
		if Content.restoration.has(id):
			ms.apply(Content.restoration[id].mods, s.world[id], 1.0, Content.restoration[id].name)
	var store := 0.0
	var hours := 0.0
	for k: String in s.structures:
		var d: Dictionary = Content.structures.get(s.structures[k].type, {})
		if d.get("kind", "") == "store":
			var x := BuildService.craft_fx(d.id, s.structures[k].get("craft", ""), int(s.structures[k].level))
			store += BuildService.strength(d, int(s.structures[k].level)) * float(x.get("power", 1.0))
			hours = maxf(hours, float(x.get("hours", 0.0)))
	if hours > 0.0: ms.add("offline_cap", hours, "Resource Silo")
	if store > 0.0:
		ms.add("material_gain", store, "Resource Silo")
		ms.add("offline_materials", store, "Resource Silo")
	if game.build != null:
		for x: Array in game.build.bonds(): ms.apply(x[0].mods, 1.0, 1.0, x[0].name)
	game.plans.apply(ms)
	game.wayside.apply(ms)
	game.trips.apply(ms)
	relic_power = ms.sum("relic_power")		# before the sky: the Weather Vane grows with it
	game.skies.apply(ms)
	game.festivals.apply(ms)
	if game.packs != null: game.packs.apply(ms)
	for b: Dictionary in game.items.relic_bonds(): ms.apply(b.mods, 1.0, 1.0, b.name)
	var chair: float = game.items.relic_rule("chair")
	if chair > 0.0: ms.add("dmg:all", chair * clampi(game.fighters.deploy_limit() - game.fighters.deployed().size(), 0, 5), "Empty Chair")
	var rp := 1.0 + relic_power
	for id: String in s.relics_worn:
		if s.relics.has(id):
			var lv: int = s.relics[id]
			var r: Dictionary = Content.relics[id]
			for k: String in r.mods:
				var v := float(r.mods[k])
				if v > 0.0:
					v *= rp * (1.0 + float(Content.relic_data.per_level) * (lv - 1))
				ms.add(k, v, r.name)
	for c: Dictionary in Content.modes.challenge.challenges:
		if s.modes.get("challenge", {}).get("cleared", {}).has(c.id):
			ms.apply(c.bonus, 1.0, 1.0, c.name)
	var eb := int(s.modes.get("endless", {}).get("best", 0)) / 10
	if eb > 0:
		ms.add("dmg:all", eb * 0.03, "Endless milestones")
	active_synergies.clear()
	var sp := 1.0 + ms.sum("synergy_power")
	for syn: Dictionary in Content.synergies:
		if game.met(syn.cond):
			active_synergies.append(syn.id)
			ms.apply(syn.mods, 1.0, sp, syn.name)
	if active_synergies.size() > 0:
		s.flags["synergy"] = true
	return ms


# --- shared formulas ----------------------------------------------------------

static func milestones(level: int) -> int:
	var b: Dictionary = Content.balance.fighter
	var n := 0
	for m: float in b.milestones:
		if level >= int(m):
			n += 1
	var last := int(b.milestones[-1])
	if level > last:
		n += (level - last) / int(b.milestone_every)
	return n


static func next_milestone(level: int) -> int:
	var b: Dictionary = Content.balance.fighter
	for m: float in b.milestones:
		if level < int(m):
			return int(m)
	var step := int(b.milestone_every)
	return (level / step + 1) * step


static func level_mult(level: int) -> BigNum:
	var b: Dictionary = Content.balance.fighter
	return BigNum.powi(b.level_growth, level - 1).mulf(1.0 + float(b.level_linear) * (level - 1)) \
		.mul(BigNum.powi(b.milestone_mult, milestones(level)))


static func unlock_power(def: Dictionary) -> BigNum:
	var w := int(def.wave)
	return BigNum.from_log10((mini(w, int(Waves.data().legacy_until)) - 1) * log(float(Content.balance.fighter.power_growth)) / log(10.0) + Waves.beyond(w) * float(Waves.data().fighter_power_per_log) - Waves.settled(w, "fighter"))


## Smooth ceiling: linear up to `soft`, then approaches `hard`.
static func soft_cap(x: float, soft: float, hard: float) -> float:
	if x <= soft:
		return x
	var room := hard - soft
	return soft + room * (1.0 - exp(-(x - soft) / room))


static func mastery_level(xp: float) -> int:
	return int(pow(maxf(0.0, xp) / 40.0, 0.5))


static func mastery_xp_for(level: int) -> float:
	return 40.0 * level * level


# --- mastery paths --------------------------------------------------------------------------

## The mastery path of a fighter: the first one that fits their role.
static func mastery_path(d: Dictionary) -> Dictionary:
	for p: Dictionary in Content.mastery.paths:
		var m: Dictionary = p.match
		if m.is_empty(): return p
		if m.has("row") and d.row == m.row: return p
		if m.has("elemental") and not d.element in PHYSICAL: return p
		if m.has("families") and d.families.any(func(f: String) -> bool: return f in m.families): return p
	return Content.mastery.paths[-1]


func deep_mastery() -> bool:
	return game.state.best_wave_ever >= int(Content.mastery.deep_wave)


## How often the open-ended step after the last perk was reached.
static func mastery_beyond(d: Dictionary, level: int) -> int:
	var last := int(mastery_path(d).perks[-1].level)
	return maxi(0, level - last) / int(Content.mastery.beyond.every)


func _mastery_bonus(out: Dictionary, d: Dictionary, level: int) -> void:
	if level < 5: return
	var deep := deep_mastery()
	for p: Dictionary in mastery_path(d).perks:
		if level >= int(p.level) and (deep or int(p.level) <= int(Content.mastery.early)): ItemService.merge_bonus(out, p.mods)
	if deep:
		var n := mastery_beyond(d, level)
		for k: String in Content.mastery.beyond.mods:
			if n > 0: ItemService.merge_bonus(out, {k: pow(1.0 + float(Content.mastery.beyond.mods[k]), n) - 1.0})


## What was earned strengthens, spent or not: seeds since the last Ascension, sigils since the last Transcendence.
func prestige_mult() -> BigNum:
	var p: Dictionary = Content.balance.prestige
	var s: PlayerState = game.state
	var seeds: BigNum = game.prestige.earned("rebirth")
	var sig: BigNum = game.prestige.earned("ascension")
	var ete: BigNum = game.prestige.earned("transcendence")
	var per := float(p.seed_dmg) * (1.0 + mods.sum("seed_power"))
	return seeds.mulf(per).add(BigNum.ONE).mul(sig.mulf(p.sigil_dmg).add(BigNum.ONE)).mul(ete.mulf(p.eternal_dmg).add(BigNum.ONE))


## The furthest any damage family was trained, in log10.
func _best_family() -> float:
	if _family_top < 0.0:
		_family_top = 0.0
		for f: String in Content.families:
			var p: String = Content.families[f].primary
			if p.begins_with("dmg:") and p != "dmg:all": _family_top = maxf(_family_top, mods.total(p).log10f())
	return _family_top


## Damage from the upgrade families of a fighter. The strongest one counts in full; every other adds at most
## `second_family_reach` orders of magnitude. Training spreads: nobody stays more than `family_lag` orders behind the
## best trained family, so that every fighter of the long roster is worth fielding.
func family_mult(d: Dictionary) -> BigNum:
	var logs: Array = d.families.map(func(f: String) -> float: return mods.total("dmg:" + f).log10f())
	if not d.element in PHYSICAL: logs.append(mods.total("dmg:elemental").log10f())
	logs.sort()
	var sum: float = logs.pop_back() if not logs.is_empty() else 0.0
	sum = maxf(sum, _best_family() - float(Waves.data().family_lag))
	var reach := float(Waves.data().second_family_reach)
	for x: float in logs: sum += minf(x, reach)
	return BigNum.from_log10(sum)


func fighter(id: String) -> FighterStats:
	refresh()
	if not cache.has(id):
		cache[id] = compute(id, game.state.fighters.get(id, {}))
	return cache[id]


func compute(id: String, inst: Dictionary) -> FighterStats:
	var d: Dictionary = Content.fighters[id]
	var b: Dictionary = Content.balance.fighter
	var caps: Dictionary = Content.balance.caps
	var st := FighterStats.new()
	st.id = id
	st.def = d
	st.when = d.passive.get("when", [])
	var level := int(inst.get("level", 1))
	st.evo = int(inst.get("evo", 0))
	st.policy = int(inst.get("policy", Targeting.from_name(d.policy)))
	st.physical = d.element in PHYSICAL
	var eq: Dictionary = game.items.equipped_stats(inst)
	var mastery := mastery_level(float(inst.get("mastery", 0.0)))
	_mastery_bonus(eq, d, mastery)
	var growth := level_mult(level).mul(unlock_power(d)).mul(BigNum.powi(b.evolve_mult, st.evo)) \
		.mul(BigNum.powi(b.ascend_mult, int(inst.get("rank", 0)))).mulf(1.0 + float(b.mastery_per_level) * mastery)
	var pm := prestige_mult()
	var dmg_mult := mods.total("dmg:all").mul(mods.total("lane_dmg")).mulf((1.0 + float(eq.get("dmg", 0.0))) * (1.0 + float(eq.get("x:dmg", 0.0))) * (1.0 + mods.sum("collection_power") * game.state.fighters.size() / 25.0))
	var hp_mult := mods.total("hp:all").mulf((1.0 + float(eq.get("hp", 0.0))) * (1.0 + float(eq.get("x:hp", 0.0))))
	if d.row == "front":
		hp_mult = hp_mult.mul(mods.total("hp:front"))
	var aspd := mods.sum("aspd:all") + float(eq.get("aspd", 0.0))
	var crit := float(d.crit) + mods.sum("crit:all") + float(eq.get("crit", 0.0))
	var guard := mods.sum("guard:all") + float(d.passive.get("guard", 0.0)) + float(eq.get("guard", 0.0))
	st.pen = float(d.passive.get("pen", 0.0)) + mods.sum("pen:all") + float(eq.get("pen", 0.0))
	st.critdmg = 1.6 + mods.sum("critdmg:all") + float(eq.get("critdmg", 0.0)) + float(d.passive.get("critdmg", 0.0))
	st.ability = 1.0 + mods.sum("ability:all") + float(d.passive.get("ability", 0.0)) + float(eq.get("ability", 0.0))
	st.splash = float(d.get("splash", 0.0))
	st.cdr = mods.sum("cdr:all") + float(eq.get("cdr", 0.0))
	dmg_mult = dmg_mult.mul(family_mult(d))
	for fam: String in d.families:
		hp_mult = hp_mult.mul(mods.total("hp:" + fam))
		aspd += mods.sum("aspd:" + fam)
		crit += mods.sum("crit:" + fam)
		guard += mods.sum("guard:" + fam)
		st.pen += mods.sum("pen:" + fam)
		st.critdmg += mods.sum("critdmg:" + fam)
		st.ability += mods.sum("ability:" + fam)
		st.cdr += mods.sum("cdr:" + fam)
		st.splash *= 1.0 + mods.sum("splash:" + fam)
	if mode != "main":
		dmg_mult = dmg_mult.mul(mods.total("dmg_mode:" + mode))
	st.dmg = BigNum.of(float(b.atk_base) * float(d.atk)).mul(growth).mul(dmg_mult).mul(pm).mulf(game.plans.factor(d) * game.skies.factor(d))
	var dp := mods.sum("dmg_power")
	if dp > 0.0:
		st.dmg = Waves.powered(st.dmg, dp)
	st.hp = BigNum.of(float(b.hp_base) * float(d.hp)).mul(growth).mul(hp_mult).mul(pm.powf(0.8))
	st.heal = st.dmg.mulf(float(d.get("heal", 1.0))).mul(mods.total("heal_power")).mulf((1.0 + float(eq.get("heal", 0.0))) * (1.0 + float(eq.get("x:heal", 0.0))))
	st.interval = float(d.interval) / soft_cap(1.0 + aspd, 2.0, caps.attack_speed)
	st.crit = soft_cap(crit, 0.5, caps.crit)
	st.guard = soft_cap(guard, 0.4, caps.damage_reduction)
	st.cdr = soft_cap(st.cdr, 0.35, caps.cdr)
	st.pen = minf(0.9, st.pen)
	st.range = float(d.range) * minf(1.0 + mods.sum("range:all") + float(eq.get("range", 0.0)), caps.range)
	st.armour = float(d.armour) + float(eq.get("armour", 0.0))
	st.crit_hit = mods.totalf("crit_hit")
	st.plain_hit = mods.totalf("plain_hit")
	st.vs_boss = float(d.passive.get("vs_boss", 0.0)) + float(eq.get("vs_boss", 0.0)) + mods.totalf("dmg_boss") - 1.0
	st.vs_mark = float(d.passive.get("vs_mark", 0.0)) + mods.sum("mark_power")
	st.opener = mods.sum("dmg_opener") + float(eq.get("opener", 0.0))
	st.finisher = mods.sum("dmg_finisher") + float(eq.get("finisher", 0.0))
	st.phase = mods.sum("dmg_phase")
	st.execute = mods.totalf("execute_power")
	st.burn = mods.totalf("burn_power")
	st.chill = mods.sum("chill_power")
	st.buff = mods.sum("buff_power") + float(eq.get("buff", 0.0))
	st.debuff = mods.sum("debuff_power")
	st.device = mods.totalf("device_power") + float(eq.get("device", 0.0))
	st.summon = mods.totalf("summon_power") + float(eq.get("summon", 0.0))
	st.companion = mods.totalf("companion_power") + float(eq.get("companion", 0.0))
	st.summon_life = mods.sum("summon_life") + float(d.passive.get("summon_life", 0.0)) + float(eq.get("summon_life", 0.0))
	st.resist_pen = mods.sum("resist_pen") + float(eq.get("resist_pen", 0.0))
	st.status_dur = mods.sum("status_dur") + float(eq.get("status_dur", 0.0))
	return st


func gate_hp() -> BigNum:
	refresh()
	var g: Dictionary = Content.balance.gate
	var extra := 0.0
	for id: String in game.fighters.deployed():
		extra += float(Content.fighters[id].passive.get("gate_hp", 0.0))
	return BigNum.of(g.hp_base).mul(BigNum.powi(1.16, game.state.gate_level - 1)).mul(mods.total("gate_hp")) \
		.mulf(1.0 + extra).mul(prestige_mult().powf(0.8)) \
		.mul(BigNum.from_log10(Waves.beyond(game.state.best_wave_ever) * float(Waves.data().gate_per_log)))


## How much level and upgrades multiply a structure. The first `structure_full` count in full, every further order of
## magnitude adds `structure_step` of that: structures already share in the strength of the best fighter.
static func structure_training(level: int, upgrades: BigNum) -> float:
	var x := log(1.0 + 0.16 * (level - 1)) / log(10.0) + upgrades.log10f()
	var full := float(Waves.data().structure_full)
	var over := x - log(full) / log(10.0)
	return pow(10.0, x) if over <= 0.0 else full * (1.0 + float(Waves.data().structure_step) * over)


## Structures draw on the strongest deployed fighter, so they stay relevant at every scale. Far along the road most damage
## comes from burning, helpers and abilities, so a share of everything a fighter does counts when it is more than the plain hits.
func structure_base() -> BigNum:
	refresh()
	var best := BigNum.ONE
	for id: String in game.fighters.deployed():
		var st := fighter(id)
		best = BigNum.maxb(best, BigNum.maxb(st.dmg.mulf(1.0 / st.interval), st.theoretical_dps().mulf(float(Waves.data().structure_share))))
	return best


func squad_dps() -> BigNum:
	var t := BigNum.ZERO
	for id: String in game.fighters.deployed():
		t = t.add(fighter(id).theoretical_dps())
	return t
