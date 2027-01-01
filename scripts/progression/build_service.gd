class_name BuildService
extends RefCounted
## Battlefield structures, the gate and headquarters buildings.

var game: Node
var state: PlayerState


func _init(g: Node) -> void:
	game = g
	state = g.state


func plots_open() -> int:
	var n := 0
	for w: float in Content.structure_data.plot_waves:
		if state.best_wave_ever + 1 >= int(w):
			n += 1
	return n + int(game.stats.mods.sum("extra_plot"))


func structure_at(lane: int, plot: int) -> Dictionary:
	return state.structures.get("%d:%d" % [lane, plot], {})


func count(type: String = "") -> int:
	var n := 0
	for k: String in state.structures:
		if type.is_empty() or state.structures[k].type == type:
			n += 1
	return n


func unlocked(type: String) -> bool:
	return state.best_wave_ever + 1 >= int(Content.structures[type].unlock)


## Strength of a structure whose value grows by a fixed step up to a limit.
static func strength(d: Dictionary, level: int) -> float:
	return minf(float(d.get("cap", 1.0e9)), float(d.amount) + float(d.get("per", 0.0)) * (level - 1))


## 0 below the first craft level, then 1, then 2 when the craft is mastered.
static func craft_tier(level: int) -> int:
	return Content.structure_data.craft_levels.filter(func(l: float) -> bool: return level >= int(l)).size()


static func craft(type: String, id: String) -> Dictionary:
	for c: Dictionary in Content.structure_data.crafts.get(type, []):
		if c.id == id: return c
	return {}


## The numbers of a craft at a level, empty when there is none (yet).
static func craft_fx(type: String, id: String, level: int) -> Dictionary:
	var t := craft_tier(level)
	var c := craft(type, id)
	var out := {}
	if t > 0 and not c.is_empty():
		for k: String in c.fx: out[k] = float(c.fx[k][t - 1])
	return out


const CRAFT_WORDS := {"twin": "+%d targets", "range": "range", "atk": "damage", "air": "damage to flying enemies", "splash": "impact width", "boss": "damage to elites and bosses",
	"vuln": "+%s damage taken", "burst": "%s m of cold", "chill": "chill", "pierce": "+%d enemies pierced", "power": "effect", "revive": "speed of return", "guard": "−%s damage taken", "rate": "speed",
	"second": "%s of the output as a second material", "reach": "+%s range for the lane", "mark": "strength of the mark", "crit": "critical chance", "weak": "extra damage", "hurt": "wounds of ×%s strength",
	"hours": "+%s h of time away", "count": "+%d ghosts", "bane": "+%s damage to elites and bosses"}


## The numbers of a craft in words, for the first craft level (0) or the mastered one (1).
static func craft_text(c: Dictionary, step: int) -> String:
	var out: Array[String] = []
	for k: String in c.fx:
		var v := float(c.fx[k][step])
		var w: String = CRAFT_WORDS[k]
		if "%d" in w: out.append((w % int(v)).replace("+1 targets", "+1 target").replace("+1 ghosts", "+1 ghost"))
		elif k in ["burst", "hurt", "hours"]: out.append(w % NumberFormat.f(v, 1))
		elif "%s" in w: out.append(w % NumberFormat.percent(v, 0))
		else: out.append("×%s %s" % [NumberFormat.f(v, 2), w])
	return ", ".join(out)


## Learning a craft costs as much as the next three levels.
func craft_cost(lane: int, plot: int) -> Dictionary:
	var s := structure_at(lane, plot)
	return cost(s.type, s.level, 3)


func choose_craft(lane: int, plot: int, id: String) -> String:
	var s := structure_at(lane, plot)
	if s.is_empty() or craft(s.type, id).is_empty(): return "There is no such craft."
	if craft_tier(s.level) == 0: return "Crafts open at level %d." % int(Content.structure_data.craft_levels[0])
	if s.get("craft", "") == id: return "This craft is already in use."
	if not game.economy.spend(craft_cost(lane, plot), "structure craft"): return "Not enough materials."
	s["craft"] = id
	state.bump("crafts")
	_changed()
	return ""


## Whom an attacking structure shoots at first.
func aim(lane: int, plot: int) -> int:
	var s := structure_at(lane, plot)
	return int(s.get("aim", Targeting.from_name(Content.structures[s.type].get("policy", "first"))))


func set_aim(lane: int, plot: int, policy: int) -> bool:
	var s := structure_at(lane, plot)
	if s.is_empty() or not Content.structures[s.type].has("policy") or policy < 0 or policy >= Targeting.NAMES.size(): return false
	s["aim"] = policy
	_changed()
	return true


## What a structure does at a level, in numbers.
func effect(type: String, level: int, craft_id: String = "") -> String:
	var d: Dictionary = Content.structures[type]
	var x := craft_fx(type, craft_id, level)
	var pw := float(x.get("power", 1.0))
	var m: ModifierSet = game.stats.mods
	var pc := func(v: float) -> String: return NumberFormat.percent(v, 1)
	match d.kind:
		"attack", "trap":
			var hit: BigNum = game.stats.structure_base().mulf(float(d.atk) * float(x.get("atk", 1.0)) * 0.42 * StatService.structure_training(level, m.total("sdmg:all").mul(m.total("sdmg:" + type))))
			return "%s damage every %s s" % [NumberFormat.fmt(hit), NumberFormat.f(float(d.interval) / float(x.get("rate", 1.0)) / (1.0 + minf(2.0, m.sum("srate:all"))), 1)]
		"heal": return "Heals %s of health every %s s" % [pc.call(minf(0.5, (float(d.heal) + 0.004 * (level - 1)) * m.totalf("station_heal") * pw)), NumberFormat.f(d.interval, 0)]
		"banner": return "+%s damage" % pc.call((float(d.amount) + 0.015 * (level - 1)) * (1.0 + m.sum("banner_power")) * pw)
		"produce": return "%s per minute" % NumberFormat.f(float(d.per_min) * _output_growth(level) * pw * m.totalf("outpost_output") * m.totalf("material_gain"), 1)
		"relay": return "+%s speed for other structures" % pc.call((0.12 + 0.02 * (level - 1)) * pw)
		"observe": return "+%s critical chance" % pc.call((1 + level / 8) * 0.06 * pw)
		"watch": return "+%s range, +%s critical chance" % [pc.call(strength(d, level) * pw), pc.call(minf(0.2, float(d.crit) + float(d.crit_per) * (level - 1)) * float(x.get("crit", 1.0)))]
		"scout": return "+%s Coins, first enemy takes +%s damage" % [pc.call(strength(d, level) * pw), pc.call((float(d.weak) + 0.002 * (level - 1)) * float(x.get("weak", 1.0)))]
		"hold": return "Holds for %s s, every %s s" % [NumberFormat.f(strength(d, level) * pw, 1), NumberFormat.f(d.interval, 0)]
		"store": return "+%s materials" % pc.call(strength(d, level) * pw)
		"summon": return "Up to %d ghosts" % (int(d.amount) + mini(3, level / 15) + int(x.get("count", 0)))
		"beacon": return "Abilities recharge %s faster" % pc.call(strength(d, level) * pw)
		"anchor": return "Pulls back %s m, every %s s" % [NumberFormat.f(strength(d, level) * pw, 1), NumberFormat.f(d.interval, 0)]
	return ""


func cost(type: String, level: int, n: int = 1) -> Dictionary:
	game.stats.refresh()
	var d: Dictionary = Content.structures[type]
	var disc: float = game.stats.mods.discount("cost:structure", Content.balance.caps.cost_reduction)
	var out := {}
	for c: String in d.cost:
		out[c] = CostCurve.total(BigNum.of(float(d.cost[c]) * disc), d.growth, level, n).ceilb()
	return out


func build(lane: int, plot: int, type: String) -> String:
	if lane >= game.fighters.lanes_open() or plot >= plots_open():
		return "This plot is not open yet."
	if not structure_at(lane, plot).is_empty():
		return "Something is already built here."
	if not unlocked(type):
		return "Unlocks at wave %d." % int(Content.structures[type].unlock)
	if Content.structures[type].has("limit"):
		var n := 0
		for p in 9: if structure_at(lane, p).get("type", "") == type: n += 1
		if n >= int(Content.structures[type].limit): return "Only %d per lane." % int(Content.structures[type].limit)
	if not game.economy.spend(cost(type, 0), "build"):
		return "Not enough materials."
	state.structures["%d:%d" % [lane, plot]] = {"type": type, "level": 1}
	state.bump("built")
	game.discover(type)
	_changed()
	return ""


func upgrade(lane: int, plot: int, n: int = 1) -> bool:
	var s := structure_at(lane, plot)
	if s.is_empty() or not game.economy.spend(cost(s.type, s.level, n), "structure level"):
		return false
	s.level += n
	_changed()
	return true


## Materials returned when dismantling: a fixed share of everything spent at today's prices.
func refund(lane: int, plot: int) -> Dictionary:
	var s := structure_at(lane, plot)
	var out := {}
	if not s.is_empty():
		var full := cost(s.type, 0, s.level)
		for c: String in full:
			out[c] = (full[c] as BigNum).mulf(Content.structure_data.refund).floorb()
	return out


func dismantle(lane: int, plot: int) -> bool:
	var r := refund(lane, plot)
	if r.is_empty():
		return false
	state.structures.erase("%d:%d" % [lane, plot])
	for c: String in r:
		game.economy.grant(c, r[c], "dismantle")
	_changed()
	return true


# --- the yard: where the structures stand ---------------------------------------------

## Value of a kind in the three depths of a lane: by the gate, ahead of the line, far out.
const DEPTH := {"attack": [1, 3, 2], "trap": [0, 2, 3], "hold": [0, 2, 3], "anchor": [0, 2, 3], "heal": [2, 3, 0], "banner": [2, 3, 0], "summon": [1, 3, 2]}


static func depth(plot: int) -> int:
	return [1, 1, 2, 2, 0][clampi(plot, 0, 4)]


## The other plots of a lane that count as neighbours of this one.
static func beside(plot: int) -> Array:
	var out := []
	for n: Array in Content.structure_data.neighbours:
		if int(n[0]) == plot: out.append(int(n[1]))
		elif int(n[1]) == plot: out.append(int(n[0]))
	return out


static func bond_of(a: String, b: String) -> Dictionary:
	for x: Dictionary in Content.structure_data.bonds:
		if (x.types[0] == a and x.types[1] == b) or (x.types[0] == b and x.types[1] == a): return x
	return {}


## Moves a structure to another plot, free of charge. When something stands there the two change places.
func move(lane: int, plot: int, to_lane: int, to_plot: int) -> String:
	var a := structure_at(lane, plot)
	if a.is_empty(): return "There is nothing to move."
	if lane == to_lane and plot == to_plot: return ""
	if to_lane < 0 or to_plot < 0 or to_lane >= game.fighters.lanes_open() or to_plot >= plots_open(): return "This plot is not open yet."
	var b := structure_at(to_lane, to_plot)
	if lane != to_lane:
		for x: Array in [[a, to_lane, b], [b, lane, a]]:
			if (x[0] as Dictionary).is_empty() or not Content.structures[x[0].type].has("limit"): continue
			var n := 0
			for p in 9:
				var o := structure_at(x[1], p)
				if not o.is_empty() and o.type == x[0].type and not is_same(o, x[2]): n += 1
			if n >= int(Content.structures[x[0].type].limit): return "Only %d %s per lane." % [int(Content.structures[x[0].type].limit), Content.structures[x[0].type].name]
	state.structures["%d:%d" % [to_lane, to_plot]] = a
	if b.is_empty(): state.structures.erase("%d:%d" % [lane, plot])
	else: state.structures["%d:%d" % [lane, plot]] = b
	state.bump("yard_moves")
	_changed()
	return ""


## Bonds of structures that stand side by side: [[bond, lane, plot, plot]]. A bond counts once in every lane.
func bonds() -> Array:
	var out := []
	for lane in 3:
		var seen := {}
		for n: Array in Content.structure_data.neighbours:
			var a := structure_at(lane, int(n[0]))
			var b := structure_at(lane, int(n[1]))
			if a.is_empty() or b.is_empty(): continue
			var x := bond_of(a.type, b.type)
			if not x.is_empty() and not seen.has(x.id):
				seen[x.id] = true
				out.append([x, lane, int(n[0]), int(n[1])])
	return out


func _worth(types: Array) -> float:
	var v := 0.0
	for p in types.size():
		if types[p] != "": v += float((DEPTH.get(Content.structures[types[p]].kind, [3, 1, 0]) as Array)[depth(p)]) + (0.1 if p < 2 else 0.0)
	var seen := {}
	for n: Array in Content.structure_data.neighbours:
		if int(n[1]) < types.size() and int(n[0]) < types.size() and types[int(n[0])] != "" and types[int(n[1])] != "":
			var x := bond_of(types[int(n[0])], types[int(n[1])])
			if not x.is_empty() and not seen.has(x.id):
				seen[x.id] = true
				v += 5.0
	return v


## Finds the best places inside one lane: bonds first, then what suits each depth. Returns false when nothing changed.
func arrange(lane: int) -> bool:
	var n := plots_open()
	var now: Array = range(n).map(func(p: int) -> Dictionary: return structure_at(lane, p))
	var best := range(n)
	var top := _worth(now.map(func(s: Dictionary) -> String: return s.get("type", "")))
	for order: Array in _orders(range(n)):
		var v := _worth(order.map(func(i: int) -> String: return now[i].get("type", "")))
		if v > top + 0.001:
			top = v
			best = order
	if best == range(n): return false
	for p in n:
		var s: Dictionary = now[best[p]]
		if s.is_empty(): state.structures.erase("%d:%d" % [lane, p])
		else: state.structures["%d:%d" % [lane, p]] = s
	state.bump("yard_moves")
	_changed()
	return true


static func _orders(list: Array) -> Array:
	if list.size() <= 1: return [list]
	var out := []
	for i in list.size():
		var rest := list.duplicate()
		rest.remove_at(i)
		for o: Array in _orders(rest): out.append([list[i]] + o)
	return out


func yard_slots() -> int:
	return int(Content.structure_data.yards)


func save_yard(name_: String) -> bool:
	if state.yards.size() >= yard_slots() or state.structures.is_empty(): return false
	var m := {}
	for k: String in state.structures: m[k] = state.structures[k].type
	state.yards.append({"name": name_, "map": m})
	return true


## Puts the structures back where a saved layout has them. What the layout does not know keeps its place or takes a free one.
func load_yard(i: int) -> void:
	var m: Dictionary = state.yards[i].map
	var pool := state.structures.duplicate()
	var out := {}
	var keys := pool.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return pool[a].level > pool[b].level if pool[a].level != pool[b].level else a < b)
	for k: String in m:
		if not _open_key(k): continue
		if pool.has(k) and pool[k].type == m[k]:
			out[k] = pool[k]
			pool.erase(k)
	for k: String in m:
		if out.has(k) or not _open_key(k): continue
		for o: String in keys:
			if pool.has(o) and pool[o].type == m[k]:
				out[k] = pool[o]
				pool.erase(o)
				break
	for o: String in pool:
		var at := o
		if out.has(at):
			for lane in game.fighters.lanes_open():
				for p in plots_open():
					if out.has(at) and not out.has("%d:%d" % [lane, p]): at = "%d:%d" % [lane, p]
		out[at] = pool[o]
	state.structures = out
	_changed()


## Structures of a saved layout that do not stand yet: [[lane, plot, type]].
func yard_missing(i: int) -> Array:
	var out := []
	var m: Dictionary = state.yards[i].map
	for k: String in m:
		if _open_key(k) and not state.structures.has(k) and Content.structures.has(m[k]) and unlocked(m[k]): out.append([int(k.get_slice(":", 0)), int(k.get_slice(":", 1)), m[k]])
	return out


## Builds what is missing for a layout, as far as the materials reach. Returns how many were built.
func build_missing(i: int) -> int:
	var n := 0
	for x: Array in yard_missing(i):
		if build(x[0], x[1], x[2]).is_empty(): n += 1
	return n


func _open_key(k: String) -> bool:
	return int(k.get_slice(":", 0)) < game.fighters.lanes_open() and int(k.get_slice(":", 1)) < plots_open()


# --- the gate ------------------------------------------------------------------------

func gate_cost(n: int = 1) -> Dictionary:
	return {"coins": CostCurve.total(BigNum.of(20.0), 1.24, state.gate_level - 1, n).ceilb()}


func gate_affordable(reserve: float = 0.0) -> int:
	return CostCurve.max_affordable(game.economy.balance("coins").mulf(1.0 - reserve), BigNum.of(20.0), 1.24, state.gate_level - 1, 100000)


func gate_up(n: int = 1, reason: String = "gate") -> bool:
	if n < 1 or not game.economy.spend(gate_cost(n), reason):
		return false
	state.gate_level += n
	_changed()
	return true


## Output of an outpost level; stops growing where the product with the bonuses would leave the range of a float.
static func _output_growth(level: int) -> float:
	return pow(1.18, mini(level - 1, 1800))


func outpost_per_minute() -> Dictionary:
	var out := {}
	var mult: float = game.stats.mods.totalf("outpost_output") * game.stats.mods.totalf("material_gain")
	for k: String in state.structures:
		var s: Dictionary = state.structures[k]
		if s.type == "resource_outpost":
			var m: String = Content.realm_for(maxi(1, state.wave)).material
			var x := craft_fx(s.type, s.get("craft", ""), s.level)
			var v := float(Content.structures.resource_outpost.per_min) * _output_growth(s.level) * mult * float(x.get("power", 1.0))
			if x.has("second"):
				var o := "stone" if m == "timber" else "timber"
				out[o] = float(out.get(o, 0.0)) + v * float(x.second)
			if m in ["arcane_dust", "essence"]:
				v *= 0.25
			out[m] = float(out.get(m, 0.0)) + v
	return out


func _changed() -> void:
	game.mark_dirty()
	Events.structures_changed.emit()


# --- headquarters -----------------------------------------------------------------

func hq_level(id: String) -> int:
	return state.hq.get(id, 0)


func hq_unlocked(id: String) -> bool:
	return state.best_wave_ever + 1 >= int(Content.hq[id].unlock)


## A building without which the company stops growing is raised by the village at its `gift` wave when nobody has built it.
## Its price is small, but cheaper things kept using up the Timber and Stone, and such games came to a halt near wave 80.
func gift(wave: int) -> void:
	for id: String in Content.hq:
		if Content.hq[id].has("gift") and wave >= int(Content.hq[id].gift) and hq_level(id) == 0:
			state.hq[id] = 1
			state.stats["best_hq"] = maxi(state.stat_int("best_hq"), 1)
			game.discover(id)
			_changed()
			Events.headquarters_changed.emit(id)
			Events.unlock_reached.emit("The village has built you a %s" % Content.hq[id].name, "headquarters")


func hq_cost(id: String) -> Dictionary:
	var d: Dictionary = Content.hq[id]
	var out := {}
	for c: String in d.cost:
		out[c] = CostCurve.total(BigNum.of(float(d.cost[c])), d.growth, hq_level(id), 1).ceilb()
	return out


func hq_upgrade(id: String) -> bool:
	if not hq_unlocked(id) or hq_level(id) >= int(Content.hq[id].max) or not game.economy.spend(hq_cost(id), "headquarters"):
		return false
	state.hq[id] = hq_level(id) + 1
	state.stats["best_hq"] = maxi(state.stat_int("best_hq"), state.hq[id])
	game.discover(id)
	game.mark_dirty()
	Events.headquarters_changed.emit(id)
	return true
