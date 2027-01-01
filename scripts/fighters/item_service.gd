class_name ItemService
extends RefCounted
## Equipment: rolls, crafting, ranks, salvage and comparison. Locked and worn items are never consumed.

var game: Node
var state: PlayerState
var rng := RandomNumberGenerator.new()
var _index: Dictionary = {}


func _init(g: Node) -> void:
	game = g
	state = g.state
	rng.randomize()
	reindex()


func reindex() -> void:
	_index.clear()
	for it: Dictionary in state.items:
		_index[it.uid] = it


func get_item(uid: int) -> Dictionary:
	return _index.get(uid, {})


func capacity() -> int:
	return int(Content.items.inventory)


func roll_rarity(bonus: float = 0.0) -> int:
	var smithy: int = state.hq.get("smithy", 0)
	var total := 0.0
	var w: Array[float] = []
	for i in Content.items.rarities.size():
		var r: Dictionary = Content.items.rarities[i]
		var v: float = float(r.weight) * (1.0 + bonus * i) if smithy >= int(r.smithy) or i == 0 else 0.0
		w.append(v)
		total += v
	var x := rng.randf() * total
	for i in w.size():
		x -= w[i]
		if x < 0.0:
			return i
	return 0


## Creates an item; returns {} when the inventory is full (it is salvaged instead, never lost silently).
func create(level: int, rarity: int = -1, slot: String = "") -> Dictionary:
	if rarity < 0:
		rarity = roll_rarity()
	var bases: Array = Content.items.bases.filter(func(b: Dictionary) -> bool: return slot.is_empty() or b.slot == slot)
	var base: Dictionary = bases[rng.randi() % bases.size()]
	var pool: Array = Content.items.affixes.filter(func(a: Dictionary) -> bool: return a.stat != base.stat)
	var affixes := []
	for i in int(Content.items.rarities[rarity].affixes):
		var a: Dictionary = pool[rng.randi() % pool.size()]
		pool.erase(a)
		affixes.append({"id": a.id, "roll": snappedf(rng.randf_range(0.8, 1.2), 0.01)})
	var title: String = base.names[rng.randi() % base.names.size()]
	if affixes.size() > 0:
		title += " " + _affix(affixes[0].id).name
	var it := {"uid": state.next_item, "slot": base.slot, "name": title, "rarity": rarity, "level": level, "rank": 0,
		"affixes": affixes, "lock": false, "owner": ""}
	state.next_item += 1
	state.stats["best_rarity"] = maxi(state.stat_int("best_rarity"), rarity)
	if state.items.size() >= capacity():
		_salvage_reward(it, "inventory full")
		Events.toast.emit("Inventory full: %s was salvaged." % title, "warn")
		return {}
	state.items.append(it)
	_index[it.uid] = it
	Events.inventory_changed.emit()
	return it


func _affix(id: String) -> Dictionary:
	for a: Dictionary in Content.items.affixes:
		if a.id == id:
			return a
	return {}


func _base(slot: String) -> Dictionary:
	for b: Dictionary in Content.items.bases:
		if b.slot == slot:
			return b
	return {}


func power(it: Dictionary) -> float:
	var r: Dictionary = Content.items.rarities[it.rarity]
	return float(r.mult) * (1.0 + 0.012 * float(it.level)) * (1.0 + float(Content.items.rank_mult) * int(it.rank)) \
		* (1.0 + game.stats.mods.sum("item_power"))


## stat -> value for one item. Rate-like statistics grow slowly so they cannot run away.
func item_stats(it: Dictionary, families: Array = []) -> Dictionary:
	var out := {}
	var p := power(it)
	var b := _base(it.slot)
	_put(out, b.stat, float(b.value), p)
	for a: Dictionary in it.affixes:
		var d := _affix(a.id)
		if d.has("families") and not families.is_empty() and not d.families.any(func(f: String) -> bool: return f in families):
			continue
		_put(out, d.stat, float(d.value) * float(a.roll), p)
	return out


func _put(out: Dictionary, stat: String, v: float, p: float) -> void:
	if stat in ["crit", "aspd", "ability", "armour"]:
		p = pow(p, 0.5)
	out[stat] = float(out.get(stat, 0.0)) + v * p


func equipped_stats(inst: Dictionary) -> Dictionary:
	var out := {}
	var eq: Dictionary = inst.get("equip", {})
	for slot: String in eq:
		var it := get_item(eq[slot])
		if it.is_empty():
			continue
		var s := item_stats(it)
		for k: String in s:
			out[k] = float(out.get(k, 0.0)) + s[k]
	if sets_awake():
		var worn := worn_sets(inst)
		for id: String in worn:
			for b: Dictionary in Content.gear_sets[id].bonus:
				if worn[id] >= int(b.n): merge_bonus(out, b.mods)
	return out


## Adds bonuses to a statistics table. Keys that start with "x:" multiply, all others add.
static func merge_bonus(out: Dictionary, mods: Dictionary) -> void:
	for k: String in mods:
		if k.begins_with("x:"): out[k] = (1.0 + float(out.get(k, 0.0))) * (1.0 + float(mods[k])) - 1.0
		else: out[k] = float(out.get(k, 0.0)) + float(mods[k])


# --- sets -----------------------------------------------------------------------------------

## Gear sets awaken with the wave 15,000 milestone, for gear made before it as well.
func sets_awake() -> bool:
	return state.best_wave_ever >= int(Content.items.set_wave)


## Set of an item, or "". Rare and better gear belongs to one from the day it is made.
func set_of(it: Dictionary) -> String:
	if int(it.rarity) < int(Content.items.set_rarity): return ""
	var own: String = it.get("set", "")
	if Content.gear_sets.has(own): return own
	var ids: Array = Content.gear_sets.keys()
	return ids[absi(hash(int(it.uid) * 7919 + 13)) % ids.size()]


## Pieces of each set a fighter wears.
func worn_sets(inst: Dictionary) -> Dictionary:
	var out := {}
	for slot: String in inst.get("equip", {}):
		var it := get_item(inst.equip[slot])
		var s := set_of(it) if not it.is_empty() else ""
		if not s.is_empty(): out[s] = int(out.get(s, 0)) + 1
	return out


func retune_cost(it: Dictionary) -> Dictionary:
	return EconomyService.costs(Content.items.retune, BigNum.of(1.0 + 0.5 * maxi(0, int(it.rarity) - 2)))


## Moves an item to another set.
func retune(uid: int, to: String) -> bool:
	var it := get_item(uid)
	if it.is_empty() or not sets_awake() or not Content.gear_sets.has(to) or set_of(it) in ["", to]: return false
	if not game.economy.spend(retune_cost(it), "retune"): return false
	it["set"] = to
	_changed(it.owner)
	return true


## The free gear that serves a fighter best: the strongest piece in every place, or a set when its bonus is worth more.
func best_outfit(fighter: String) -> Dictionary:
	var inst: Dictionary = state.fighters[fighter]
	var top := {}
	var by_set := {}
	for it: Dictionary in state.items:
		var keep := get_item(inst.equip.get(it.slot, 0))
		if not keep.is_empty() and keep.lock and keep.uid != it.uid: continue
		if not (it.owner as String).is_empty() and it.owner != fighter: continue
		var p := power(it)
		if not top.has(it.slot) or p > power(get_item(top[it.slot])): top[it.slot] = it.uid
		var s := set_of(it) if sets_awake() else ""
		if s.is_empty(): continue
		if not by_set.has(s): by_set[s] = {}
		if not by_set[s].has(it.slot) or p > power(get_item(by_set[s][it.slot])): by_set[s][it.slot] = it.uid
	if by_set.is_empty(): return top
	var best := top
	var score := _worth(fighter, top)
	for s: String in by_set:
		if by_set[s].size() < 2: continue
		var o := top.duplicate()
		o.merge(by_set[s], true)
		var v := _worth(fighter, o)
		if v > score:
			score = v
			best = o
	return best


## log10 of damage and staying power with an outfit.
func _worth(fighter: String, outfit: Dictionary) -> float:
	var inst: Dictionary = state.fighters[fighter].duplicate()
	inst["equip"] = outfit
	var st: FighterStats = game.stats.compute(fighter, inst)
	return st.theoretical_dps().add(st.heal).log10f() + 0.5 * st.hp.log10f()


static func stat_text(stat: String, v: float) -> String:
	var n: String = {"dmg": "Damage", "hp": "Health", "aspd": "Attack speed", "crit": "Critical chance", "critdmg": "Critical damage",
		"ability": "Ability power", "armour": "Armour", "vs_boss": "Boss damage", "heal": "Healing", "pen": "Armour ignored", "guard": "Damage reduction",
		"cdr": "Ability recharge", "range": "Range", "opener": "Damage to healthy enemies", "finisher": "Damage to wounded enemies", "device": "Device power",
		"summon": "Summon power", "summon_life": "Summon duration", "companion": "Companion power", "buff": "Buff strength", "status_dur": "Status duration",
		"resist_pen": "Resistance ignored"}.get(stat.trim_prefix("x:"), stat)
	if stat.begins_with("x:"): return "%s ×%s" % [n, NumberFormat.f(1.0 + v, 2)]
	if v >= 10.0 and stat != "armour": return "%s ×%s" % [n, NumberFormat.f(1.0 + v, 1)]		# "+2.9K%" is hard to read
	return "%s +%s" % [n, NumberFormat.f(v, 1) if stat == "armour" else NumberFormat.percent(v)]


func equip(fighter: String, uid: int) -> bool:
	var it := get_item(uid)
	if it.is_empty() or not state.fighters.has(fighter):
		return false
	if not (it.owner as String).is_empty() and state.fighters.has(it.owner):
		state.fighters[it.owner].equip.erase(it.slot)
	unequip(fighter, it.slot)
	it.owner = fighter
	state.fighters[fighter].equip[it.slot] = uid
	_changed(fighter)
	return true


func unequip(fighter: String, slot: String) -> void:
	var eq: Dictionary = state.fighters[fighter].equip
	if eq.has(slot):
		var old := get_item(eq[slot])
		if not old.is_empty():
			old.owner = ""
		eq.erase(slot)
		_changed(fighter)


## Fills empty slots and replaces weaker unlocked gear. Never touches items worn by others.
func quick_equip(fighter: String) -> int:
	var n := 0
	var fit := best_outfit(fighter)
	for slot: String in fit:
		if get_item(fit[slot]).owner != fighter and equip(fighter, fit[slot]): n += 1
	return n


func rank_cost(it: Dictionary) -> Dictionary:
	var c := float(Content.items.rank_cost) * (1.0 + 0.6 * int(it.rarity))
	return {"essence": BigNum.powi(Content.items.rank_growth, int(it.rank)).mulf(c).ceilb()}


func rank_up(uid: int) -> bool:
	var it := get_item(uid)
	if it.is_empty() or it.rank >= int(Content.items.max_rank) or not game.economy.spend(rank_cost(it), "item rank"):
		return false
	it.rank += 1
	_changed(it.owner)
	return true


func item_level() -> int:
	return maxi(1, state.best_wave_ever)


func craft_cost() -> Dictionary:
	var m := BigNum.powi(Content.items.craft_growth, mini(item_level(), 200))
	return EconomyService.costs(Content.items.craft, m)


func can_craft() -> bool:
	return state.hq.get("smithy", 0) > 0 and state.items.size() < capacity()


func craft(slot: String = "") -> Dictionary:
	if not can_craft() or not game.economy.spend(craft_cost(), "craft"):
		return {}
	state.bump("crafted")
	return create(item_level(), -1, slot)


func salvage_value(it: Dictionary) -> Dictionary:
	var v := float(Content.items.rarities[it.rarity].salvage)
	return {"iron": BigNum.of(ceilf(v * 3.0 * (1.0 + it.level * 0.02))), "essence": BigNum.of(ceilf(v * (1.0 + int(it.rank) * 0.5)))}


func salvage(uids: Array, reason: String = "salvage") -> int:
	var n := 0
	for uid: int in uids:
		var it := get_item(uid)
		if it.is_empty() or it.lock or not (it.owner as String).is_empty():
			continue
		state.items.erase(it)
		_index.erase(uid)
		_salvage_reward(it, reason)
		n += 1
	if n > 0:
		Events.inventory_changed.emit()
	return n


func _salvage_reward(it: Dictionary, reason: String) -> void:
	var v := salvage_value(it)
	for c: String in v:
		game.economy.grant(c, v[c], reason)


func toggle_lock(uid: int) -> void:
	var it := get_item(uid)
	if not it.is_empty():
		it.lock = not it.lock
		Events.inventory_changed.emit()


func _changed(fighter: String) -> void:
	game.mark_dirty()
	Events.inventory_changed.emit()
	if not fighter.is_empty():
		Events.fighter_changed.emit(fighter)


# --- relics ---------------------------------------------------------------------

func relic_slots() -> int:
	var far: int = Content.relic_data.slot_waves.filter(func(w: float) -> bool: return state.best_wave_ever + 1 >= int(w)).size()
	return int(Content.relic_data.slots) + (1 if state.hq.get("relic_archive", 0) >= 6 else 0) + far


func relic_known(id: String) -> bool:
	return state.best_wave_ever + 1 >= int(Content.relics[id].get("wave", 0))


## How much a level strengthens the good side of a relic.
func relic_growth(id: String) -> float:
	return (1.0 + game.stats.relic_power) * (1.0 + float(Content.relic_data.per_level) * (int(state.relics.get(id, 1)) - 1))


## Strength of a battle rule among the worn relics, 0 when nobody wears it.
func relic_rule(type: String) -> float:
	return float(relic_rules().get(type, 0.0))


func relic_rules() -> Dictionary:
	var out := {}
	for id: String in state.relics_worn:
		var r: Dictionary = Content.relics.get(id, {}).get("rule", {})
		if not r.is_empty() and state.relics.has(id): out[r.type] = minf(float(r.cap), float(r.amount) * relic_growth(id))
	return out


## Pairs of worn relics that know each other.
func relic_bonds() -> Array:
	return Content.relic_bonds.filter(func(b: Dictionary) -> bool: return b.relics.all(func(id: String) -> bool: return id in state.relics_worn))


func relic_cost(id: String) -> Dictionary:
	var lv: int = state.relics.get(id, 0)
	return {"relic_fragments": BigNum.powi(Content.relic_data.cost_growth, lv).mulf(Content.relic_data.cost).ceilb()}


func relic_upgrade(id: String) -> bool:
	if state.hq.get("relic_archive", 0) < 1 or not relic_known(id) or state.relics.get(id, 0) >= int(Content.relic_data.max):
		return false
	if not game.economy.spend(relic_cost(id), "relic"):
		return false
	state.relics[id] = state.relics.get(id, 0) + 1
	game.discover(id)
	_changed("")
	return true


func relic_wear(id: String) -> String:
	if id in state.relics_worn:
		state.relics_worn.erase(id)
	elif state.relics_worn.size() >= relic_slots():
		return "All relic slots are in use. Take one off first."
	elif state.relics.has(id):
		state.relics_worn.append(id)
		var met: Dictionary = state.flags.get_or_add("bonds_met", {})
		for b: Dictionary in relic_bonds(): met[b.id] = true
		state.stats["relic_bonds"] = met.size()
	_changed("")
	return ""
