class_name PlanService
extends RefCounted
## Battle plans: ways to hold the road. One is in use at a time; a second one may take over for boss waves.
## A choice counts from the next wave on. Ranks are earned by clearing waves under a plan.

var game: Node
var state: PlayerState
var active := ""				# the plan the running wave is fought with


func _init(g: Node) -> void:
	game = g
	state = g.state
	active = wanted()


func known(id: String) -> bool:
	return Content.plans.has(id) and state.best_wave_ever + 1 >= int(Content.plans[id].wave)


func any_known() -> bool:
	return known(Content.plans.keys()[0])


func boss_open() -> bool:
	return state.best_wave_ever + 1 >= int(Content.plan_data.boss_wave)


## "" stands for no plan, or for "the usual plan" on boss waves.
func choose(id: String, for_boss: bool = false) -> bool:
	if not id.is_empty() and not known(id) or for_boss and not boss_open(): return false
	if for_boss: state.plan_boss = id
	else: state.plan = id
	Events.plan_changed.emit()
	return true


func wanted() -> String:
	if game.mode == "main" and game.orders != null and not game.orders.plan.is_empty(): return game.orders.plan
	if not state.plan_boss.is_empty() and game.mode == "main" and Waves.is_boss(state.wave) and boss_open(): return state.plan_boss
	return state.plan


## Called before a wave begins. True when another plan takes over and every number has to be worked out again.
func turn() -> bool:
	var w := wanted()
	if w == active: return false
	active = w
	game.stats.dirty = true
	Events.plan_changed.emit()
	return true


# --- ranks -------------------------------------------------------------------------------

## Only waves in the farther half of the road teach anything.
func credit(wave: int) -> void:
	if active.is_empty() or wave * 2 < state.best_wave_ever: return
	var before := rank(active)
	state.plans[active] = held(active) + 1
	var now := rank(active)
	if now == before: return
	state.stats["best_plan"] = maxi(state.stat_int("best_plan"), now)
	game.mark_dirty()
	Events.toast.emit("%s reaches rank %s" % [Content.plans[active].name, ROMAN[now - 1]], "unlock")


const ROMAN := ["I", "II", "III", "IV", "V"]


func held(id: String) -> int:
	return int(state.plans.get(id, 0))


func rank(id: String) -> int:
	return Content.plan_data.ranks.filter(func(n: float) -> bool: return held(id) >= int(n)).size()


## Waves needed for the next rank, 0 at the last one.
func next_at(id: String) -> int:
	var r := rank(id)
	return int(Content.plan_data.ranks[r]) if r < Content.plan_data.ranks.size() else 0


func growth(r: int) -> float:
	return 1.0 + float(Content.plan_data.per_rank) * (r - 1)


# --- numbers -----------------------------------------------------------------------------

func current() -> Dictionary:
	return Content.plans.get(active, {})


## The rule the battle follows, or {}.
func rule() -> Dictionary:
	return current().get("rule", {})


func good(p: Dictionary, r: int) -> Dictionary:
	var out := {}
	for k: String in p.mods: out[k] = float(p.mods[k]) * growth(r)
	return out


func apply(ms: ModifierSet) -> void:
	var p := current()
	if p.is_empty(): return
	ms.apply(good(p, rank(active)), 1.0, 1.0, p.name)
	ms.apply(p.price, 1.0, 1.0, p.name)


static func fits(p: Dictionary, d: Dictionary) -> bool:
	var f: Dictionary = p.get("for", {})
	if f.has("rows") and not d.row in f.rows: return false
	if f.has("elemental") and d.element in StatService.PHYSICAL: return false
	return true


func grown(p: Dictionary, r: int) -> float:
	return 1.0 + (float(p.dmg) - 1.0) * (growth(r) if float(p.dmg) > 1.0 else 1.0)


## What the plan does to the damage of one fighter.
func factor(d: Dictionary) -> float:
	var p := current()
	if p.is_empty(): return 1.0
	var r := rank(active)
	var k := grown(p, r) if fits(p, d) else float(p.others)
	if p.has("relic"):
		for id: String in state.relics_worn.slice(0, 3):
			if state.relics.has(id): k += (float(p.relic) + float(p.relic_level) * (int(state.relics[id]) - 1)) * growth(r)
	return k


# --- words -------------------------------------------------------------------------------

## [what it gives, what it costs] at a rank.
func words(id: String, r: int) -> Array[String]:
	var p: Dictionary = Content.plans[id]
	var plus := PackedStringArray()
	var minus := PackedStringArray()
	var k := grown(p, r)
	if not is_equal_approx(k, 1.0): (plus if k > 1.0 else minus).append("%s damage ×%s" % [p.who, NumberFormat.f(k, 2)])
	if not (p.for as Dictionary).is_empty(): minus.append("Everyone else's damage ×%s" % NumberFormat.f(float(p.others), 2))
	var g := good(p, r)
	for m: String in g: plus.append(StatNames.describe(m, g[m]))
	for m: String in p.price: minus.append(StatNames.describe(m, float(p.price[m])))
	return [", ".join(plus), ", ".join(minus)]
