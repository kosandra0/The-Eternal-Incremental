class_name UpgradeService
extends RefCounted
## Data-driven upgrade grammar. Nodes are materialised on demand from family x branch; ranks repeat the twelve
## catalogue ranks once per realm tier, so the catalogue scales without storing millions of records.

## Statistics with a safe ceiling. They stop at twelve ranks and always stack additively.
const BOUNDED := ["mark_power", "chill_power", "buff_power", "debuff_power", "tower_slow", "banner_power", "synergy_power",
	"offline_eff", "offline_cap", "critdmg", "aspd", "crit", "range", "guard", "pen", "cdr", "ability", "splash", "srate", "srange",
	"gate_regen", "drop_rate", "research_cost", "expedition_speed", "status_dur", "summon_life", "resist_pen", "cost",
	"trial_reward", "collection_power", "dmg_phase"]
const TIERED_BRANCHES := [1, 2, 5]
const TIER_VALUE := 2.1

var state: PlayerState
var game: Node
var _prefix: Array[float] = [0.0]
var _tier_sum := 0.0


func _init(g: Node) -> void:
	game = g
	state = g.state
	var growth: Array = Content.catalogue.rank_growth
	for i in 12:
		_tier_sum += pow(float(growth[i]), i)
		_prefix.append(_tier_sum)


static func is_bounded(key: String) -> bool:
	return key.split(":")[0] in BOUNDED


func exists(family: String, branch: int) -> bool:
	return Content.families.has(family) and Content.branches.has(branch) \
		and not Content.rejected_nodes.has(Content.node_id(family, branch))


func rank(family: String, branch: int) -> int:
	return state.upgrades.get(Content.node_id(family, branch), 0)


func tiers_open() -> int:
	return Waves.tiers(state.best_wave_ever)


func max_rank(family: String, branch: int) -> int:
	if branch in TIERED_BRANCHES and not is_bounded(Content.families[family].primary):
		return Waves.ranks_open(state.best_wave_ever)
	return 12


## Stable catalogue ID of one rank, e.g. UPG-ARC-B01-T03, or UPG-ARC-B01-R02-T03 in realm tier 2.
func rank_id(family: String, branch: int, r: int) -> String:
	var tier := (r - 1) / 12
	var step := (r - 1) % 12 + 1
	return "%s-T%02d" % [Content.node_id(family, branch), step] if tier == 0 \
		else "%s-R%02d-T%02d" % [Content.node_id(family, branch), tier + 1, step]


func family_unlocked(family: String) -> bool:
	return game.met(Content.families[family].unlock)


## Empty when the node can be bought, otherwise the reason shown to the player.
func lock_reason(family: String, branch: int) -> String:
	if not family_unlocked(family):
		return game.describe(Content.families[family].unlock)
	match branch:
		2:
			if rank(family, 1) < 3: return "Needs Foundation rank 3"
		3:
			if rank(family, 2) < 1: return "Needs Applied Practice"
		4:
			if rank(family, 3) < 1: return "Needs Focused Technique"
		5:
			if rank(family, 2) < 3: return "Needs Applied Practice rank 3"
			if state.stat_int("research") < 3: return "Needs 3 completed research levels"
		6:
			if rank(family, 1) < 3: return "Needs Foundation rank 3"
			if state.best_wave_ever < 24: return "Needs a side mode (clear wave 24)"
		7:
			if rank(family, 1) < 3: return "Needs Foundation rank 3"
			if not state.flags.has("synergy"): return "Needs any active formation bonus"
		8:
			if rank(family, 1) < 6: return "Needs Foundation rank 6"
			if state.stat_int("best_mastery") < 5: return "Needs a fighter with mastery 5"
	return ""


func _base(family: String, branch: int) -> BigNum:
	var f: Dictionary = Content.families[family]
	var v := float(f.base) * float(Content.balance.upgrade.branch_base[branch - 1])
	if f.currency != "coins":
		v = float(f.base) * sqrt(float(Content.balance.upgrade.branch_base[branch - 1]))
	var cut := 0.0 if branch == 4 else rank(family, 4) * float(Content.balance.upgrade.b04)
	return BigNum.of(v * (1.0 - minf(cut, Content.balance.caps.cost_reduction)))


func _tier_growth(family: String) -> float:
	return Content.balance.upgrade.tier_growth if Content.families[family].currency == "coins" else 5.0


## Sum of the first n rank prices divided by the base price. `far` is the price step of tiers past the measured road.
func _cumulative(n: int, g: float, far: BigNum) -> BigNum:
	var full := n / 12
	var part: float = _prefix[n % 12]
	if full == 0:
		return BigNum.of(part)
	var near := Waves.near_tiers()
	var a := mini(full, near)
	var gp := BigNum.powi(g, a)
	var out := gp.sub(BigNum.ONE).mulf(_tier_sum / (g - 1.0))		# whole tiers up to the end of the measured road
	if full <= near and (full < near or n % 12 == 0):
		return out.add(gp.mulf(part))
	# from here every tier costs `far` times the one before, starting at the last near price
	var base := BigNum.powi(g, near - 1)
	for t in range(1, full - near + 1): out = out.add(base.mul(_pow_big(far, t)).mulf(_tier_sum))
	return out.add(base.mul(_pow_big(far, full - near + 1)).mulf(part))


static func _pow_big(b: BigNum, n: int) -> BigNum:
	return BigNum.from_log10(b.log10f() * n)


func _far(family: String) -> BigNum:
	return BigNum.from_log10(Waves.tier_step_log()) if Content.families[family].currency == "coins" else BigNum.of(float(Waves.data().material_tier_growth))


func cost(family: String, branch: int, count: int = 1) -> Dictionary:
	var r := rank(family, branch)
	var g := _tier_growth(family)
	var far := _far(family)
	var c := _cumulative(r + count, g, far).sub(_cumulative(r, g, far)).mul(_base(family, branch))
	return {Content.families[family].currency: c.ceilb()}


## Largest affordable number of ranks: a bounded monotonic search over the closed-form price.
func affordable(family: String, branch: int, reserve: float = 0.0) -> int:
	var left := max_rank(family, branch) - rank(family, branch)
	if left <= 0:
		return 0
	var cur: String = Content.families[family].currency
	var bal: BigNum = game.economy.balance(cur).mulf(1.0 - reserve)
	if bal.lt(cost(family, branch, 1)[cur]):
		return 0
	var lo := 1
	var hi := 1
	while hi < left and bal.gte(cost(family, branch, mini(hi * 2, left))[cur]):
		hi = mini(hi * 2, left)
	lo = hi
	hi = mini(hi * 2, left)
	while lo < hi:
		var mid := (lo + hi + 1) / 2
		if bal.gte(cost(family, branch, mid)[cur]):
			lo = mid
		else:
			hi = mid - 1
	return lo


func buy(family: String, branch: int, count: int, reason: String = "upgrade") -> int:
	if not exists(family, branch) or not lock_reason(family, branch).is_empty():
		return 0
	count = mini(count, max_rank(family, branch) - rank(family, branch))
	if count <= 0 or not game.economy.spend(cost(family, branch, count), reason):
		return 0
	var id := Content.node_id(family, branch)
	state.upgrades[id] = rank(family, branch) + count
	state.bump("upgrades", count)
	game.mark_dirty()
	Events.upgrade_purchased.emit(id, count)
	return count


# --- effects ----------------------------------------------------------------

## Additive value of n ranks at `per` each, growing by TIER_VALUE for every completed realm tier.
static func tiered(per: float, n: int) -> float:
	var full := n / 12
	var g := TIER_VALUE
	if full > 900: return ModifierSet.SUM_LIMIT		# pow() would leave the range of a float
	return minf(ModifierSet.SUM_LIMIT, per * (12.0 * (pow(g, full) - 1.0) / (g - 1.0) + pow(g, full) * (n % 12)))


## Modifiers granted by a node at a rank. `mode` is the running game mode; `synergy` whether the condition holds.
func effect(family: String, branch: int, r: int, mode: String = "main", synergy: bool = true) -> Dictionary:
	if r <= 0:
		return {}
	var f: Dictionary = Content.families[family]
	var p: String = f.primary
	var pr := float(f.primary_rank)
	var b := is_bounded(p)
	match branch:
		1:
			return {p: tiered(pr, r)}
		2:
			return {p: tiered(pr * 0.75, r) * pow(1.03, r % 12)}
		3:
			return {f.secondary: float(f.secondary_rank) * r / (1.0 + 0.03 * r)}
		4:
			return {"node_cost:" + family: r * float(Content.balance.upgrade.b04)}
		5:
			if b:
				return {p: pr * 0.6 * r}
			var step := float(Content.balance.upgrade.b05)
			return {"x:" + p: minf(ModifierSet.SUM_LIMIT, pow(1.0 + 12.0 * step, r / 12) * (1.0 + step * (r % 12)) - 1.0)}
		6:
			if mode == "main":
				return {}
			return {p: pr * 0.8 * r} if b else {"x:" + p: 0.06 * r}
		7:
			if not synergy:
				return {}
			return {p: pr * 0.6 * r} if b else {"x:" + p: 0.05 * r}
		8:
			if b:
				return {p: pr * 0.4 * r + pr * 1.5 * (r / 4)}
			return {"x:" + p: (1.0 + float(Content.balance.upgrade.b08_step) * r) * pow(float(Content.balance.upgrade.b08_milestone), r / 4) - 1.0}
	return {}


func apply_all(ms: ModifierSet, mode: String) -> void:
	for id: String in state.upgrades:
		var parts := id.split("-")
		if parts.size() != 3 or not Content.families.has(parts[1]):
			continue
		var fam := parts[1]
		var br := int(parts[2].substr(1))
		var on := true
		if br == 7:
			on = game.met(Content.families[fam].synergy)
		var fx := effect(fam, br, state.upgrades[id], mode, on)
		var src: String = "%s: %s" % [Content.families[fam].name, Content.branches[br].name]
		ms.apply(fx, 1.0, 1.0, src)


func effect_text(family: String, branch: int, r: int) -> String:
	if r <= 0:
		return "—"
	var fx := effect(family, branch, r, "endless", true)
	var out := PackedStringArray()
	for k: String in fx:
		if k.begins_with("node_cost:"):
			out.append("Costs in this family −%s" % NumberFormat.percent(fx[k], 0))
		else:
			out.append(StatNames.describe(k, fx[k]))
	return ", ".join(out)
