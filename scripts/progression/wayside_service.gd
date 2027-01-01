class_name WaysideService
extends RefCounted
## People met along the road. Every few new waves of a run someone offers a choice. The battle never waits for it:
## the visitor stays until somebody else comes by. What they leave behind lasts for a number of waves.

var game: Node
var state: PlayerState
var rng := RandomNumberGenerator.new()


func _init(g: Node) -> void:
	game = g
	state = g.state
	rng.randomize()


func open() -> bool:
	return state.best_wave_ever + 1 >= int(Content.wayside.first)


## Waves between two visits.
func distance() -> int:
	return maxi(int(Content.wayside.every), int(state.best_wave_ever * float(Content.wayside.share)))


func offer() -> Dictionary:
	return Content.people.get(state.wayside.get("offer", ""), {})


func bonds() -> Array:
	return state.wayside.get_or_add("bonds", [])


## A wave was cleared: bonds grow shorter, and on new ground of this run somebody may be waiting.
func pass_wave(wave: int, new_ground: bool) -> void:
	var list := bonds()
	for i in range(list.size() - 1, -1, -1):
		list[i].left = int(list[i].left) - 1
		if list[i].left <= 0:
			var c := choice_of(list[i])
			list.remove_at(i)
			game.mark_dirty()
			Events.wayside_changed.emit()
			if not c.is_empty(): Events.toast.emit("%s has worn off" % c.name, "info")
	if not new_ground or not open(): return
	if not state.wayside.has("next"): state.wayside["next"] = maxi(int(Content.wayside.first), wave)
	if wave >= int(state.wayside.next): _arrive(wave)


func _arrive(wave: int) -> void:
	state.wayside["next"] = wave + distance() + rng.randi_range(0, 3)
	var last: String = state.wayside.get("last", "")
	var may := Content.people.keys().filter(func(id: String) -> bool: return id != last and int(Content.people[id].wave) <= state.best_wave_ever + 1)
	if may.is_empty(): return
	var id: String = may[rng.randi() % may.size()]
	state.wayside["offer"] = id
	state.wayside["last"] = id
	if state.automation.get("wayside", false):
		for i in Content.people[id].choices.size():
			if Content.people[id].choices[i].get("safe", false): take(i)
		return
	Events.wayside_changed.emit()
	Events.toast.emit("%s is waiting by the gate" % Content.people[id].name, "unlock")


# --- a choice ----------------------------------------------------------------------------

## Price and gain in real amounts, for the page and for the deal itself.
func amounts(what: Dictionary) -> Dictionary:
	var out := {}
	var w := maxi(1, state.best_wave)
	for k: String in what:
		var n := float(what[k])
		match k:
			"materials":
				for m: String in ["timber", "stone", "iron", "arcane_dust"]: out[m] = _stuff(n * (1.0 if m in ["timber", "stone"] else 0.4))
			"iron": out[k] = _stuff(n)
			"manuals": out["training_manuals"] = BigNum.of(ceilf(n * (1.0 + w / 200.0)))
			"gems": out[k] = BigNum.of(n)
			"xp": out["fighter_xp"] = EncounterDirector.xp_unit(w).mulf(30.0 * n).mul(game.stats.mods.total("xp_gain")).ceilb()
	return out


func _stuff(n: float) -> BigNum:
	return BigNum.of(n * (1.0 + 0.035 * maxi(1, state.best_wave))).mul(game.stats.mods.total("material_gain")).mulf(0.5).ceilb()


## What a choice asks for. Shares of the purse are worked out now.
func price(c: Dictionary) -> Dictionary:
	var pay: Dictionary = c.get("pay", {})
	var out := amounts(pay)
	# never less than some minutes of income, so that emptying the purse first saves nothing
	if pay.has("coins"): out["coins"] = BigNum.maxb(game.economy.balance("coins"), game.idle.coins_per_second().mulf(1200.0)).mulf(float(pay.coins)).ceilb()
	return out


func gain(c: Dictionary) -> Dictionary:
	var g: Dictionary = c.get("gain", {})
	var out := amounts(g)
	if g.has("coins"): out["coins"] = game.idle.coins_per_second().mulf(60.0 * float(g.coins)).ceilb()
	if g.has("back"): out["coins"] = (price(c).coins as BigNum).mulf(float(g.back)).ceilb()
	return out


func lasts(c: Dictionary) -> int:
	return maxi(5, roundi(distance() * float(c.get("dur", 0.0))))


## Takes choice `i` of the visitor. Returns false when the price cannot be paid.
func take(i: int) -> bool:
	var p := offer()
	if p.is_empty() or i < 0 or i >= p.choices.size(): return false
	var c: Dictionary = p.choices[i]
	var got := gain(c)
	var cost := price(c)
	if not cost.is_empty() and not game.economy.spend(cost, "wayside"): return false
	state.wayside["offer"] = ""
	var met: Dictionary = state.wayside.get_or_add("met", {})
	met[p.id] = int(met.get(p.id, 0)) + 1
	state.stats["people_met"] = met.size()
	state.bump("wayside")
	if c.has("chance") and rng.randf() >= float(c.chance):
		Events.toast.emit("%s: not this time" % p.name, "warn")
	else:
		for k: String in got: game.economy.grant(k, got[k], "wayside")
		var g: Dictionary = c.get("gain", {})
		if g.has("item"): game.items.create(maxi(1, state.best_wave), int(g.item))
		if g.has("echoes"):
			for id: String in game.fighters.deployed(): game.fighters.add_echoes(id, int(g.echoes))
		if c.has("chance"): Events.toast.emit("%s: you win" % p.name, "unlock")
	if c.has("mods"):
		bonds().append({"id": p.id, "choice": i, "left": lasts(c)})
		if bonds().size() > 3: bonds().pop_front()
	game.mark_dirty()
	Events.wayside_changed.emit()
	return true


func choice_of(b: Dictionary) -> Dictionary:
	var p: Dictionary = Content.people.get(b.get("id", ""), {})
	return p.choices[int(b.choice)] if not p.is_empty() and int(b.choice) < p.choices.size() else {}


func apply(ms: ModifierSet) -> void:
	for b: Dictionary in bonds():
		var c := choice_of(b)
		if c.has("mods"): ms.apply(c.mods, 1.0, 1.0, c.name)


## A new run begins without old bonds and without a visitor; who was met stays known.
func reset() -> void:
	state.wayside = {"met": state.wayside.get("met", {}), "last": state.wayside.get("last", "")}
	Events.wayside_changed.emit()


## In words what a choice does, apart from its price.
func words(c: Dictionary) -> String:
	var out := PackedStringArray()
	if c.has("chance"): out.append("%s chance" % NumberFormat.percent(float(c.chance), 0))
	if c.has("mods"): out.append("%s for %d waves" % [Content.text_mods(c.mods), lasts(c)])
	var g: Dictionary = c.get("gain", {})
	if g.has("item"): out.append("One %s item" % Content.items.rarities[int(g.item)].name)
	if g.has("echoes"): out.append("%d echoes for everyone on the field" % int(g.echoes))
	return ". ".join(out)
