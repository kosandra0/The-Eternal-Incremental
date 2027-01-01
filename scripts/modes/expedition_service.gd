class_name ExpeditionService
extends RefCounted
## Journeys of fighters who are not on the field: pace, meetings on the way, tired travellers, charts of the regions and
## the finds of the cabinet. A journey is {region, team, left, total, power, pace, seed, haul, find, tired, more, wait, events};
## an event is {id, at, met, pick, good}. What will happen is fixed when the team leaves, so loading a save changes nothing.

const MATERIALS := ["timber", "stone", "iron", "arcane_dust", "essence"]

var game: Node
var state: PlayerState


func _init(g: Node) -> void:
	game = g
	state = g.state


static func data() -> Dictionary: return Content.journey_data


static func region(id: String) -> Dictionary:
	for r: Dictionary in Content.mode_data.regions:
		if r.id == id: return r
	return {}


static func pace(id: String) -> Dictionary:
	for p: Dictionary in data().paces:
		if p.id == id: return p
	return data().paces[1]


static func event(id: String) -> Dictionary:
	return Content.journey_events.get(id, {})


func _own(key: String) -> Dictionary:
	return state.journeys.get_or_add(key, {})


# --- teams ---------------------------------------------------------------------------------

func teams() -> int:
	var g: int = state.hq.get("expedition_gate", 0)
	return (1 if g > 0 else 0) + (1 if g >= 5 else 0) + (1 if g >= 12 else 0) + int(game.stats.mods.sum("expedition_teams"))


func team_size() -> int:
	var g: int = state.hq.get("expedition_gate", 0)
	return mini(int(data().team_most), int(data().team) + data().team_gate.filter(func(x: float) -> bool: return g >= int(x)).size() + int(game.stats.mods.sum("expedition_size")))


## Seconds a traveller still rests; resting fighters may fight, but not travel.
func rests(id: String) -> float:
	return float(_own("rest").get(id, 0.0))


func at_home(id: String) -> bool:
	return game.fighters.owned(id) and not game.fighters.on_expedition(id) and rests(id) <= 0.0


func suits(r: Dictionary, f: String) -> bool:
	return Content.fighters[f].role == r.role or (r.role as String).to_lower().replace(" ", "_") in Content.fighters[f].families


## Those who stay behind learn from the squad: nobody travels with less than a share of its average level.
func mentor_level() -> float:
	var sum := 0.0
	var squad: Array = game.fighters.deployed()
	for id: String in squad: sum += float(state.fighters[id].level)
	return sum / maxf(1.0, squad.size()) * float(data().mentor)


func fighter_power(r: Dictionary, f: String, floor_level: float) -> float:
	var i: Dictionary = game.fighters.inst(f)
	var wave := float(Content.fighters[f].wave)
	var p: float = maxf(float(i.level), floor_level) + 15.0 * int(i.evo) + 8.0 * int(i.rank) + 2.0 * game.fighters.mastery_level(f) + minf(wave, 200.0) * 0.2 + sqrt(maxf(0.0, wave - 200.0))
	return p * (1.5 if suits(r, f) else 1.0)


## 100% meets the region's threat.
func team_power(id: String, team: Array) -> float:
	var r := region(id)
	var base := mentor_level()
	var v := 0.0
	for f: String in team: v += fighter_power(r, f, base)
	return clampf(v / float(r.threat), 0.0, 3.0)


## The strongest team of those who have nothing else to do.
func best_team(id: String) -> Array:
	var r := region(id)
	var base := mentor_level()
	var list: Array = state.fighters.keys().filter(func(f: String) -> bool: return at_home(f) and game.fighters.position_of(f).x < 0)
	var worth := {}
	for f: String in list: worth[f] = fighter_power(r, f, base)
	list.sort_custom(func(a: String, b: String) -> bool: return worth[a] > worth[b])
	return list.slice(0, team_size())


# --- charts ----------------------------------------------------------------------------------

func walked(id: String) -> int:
	return int(_own("charts").get(id, 0))


func chart(id: String) -> int:
	return data().charts.filter(func(n: float) -> bool: return walked(id) >= int(n)).size()


## Journeys needed for the next step of a chart, 0 at the last one.
func chart_next(id: String) -> int:
	var c := chart(id)
	return 0 if c >= data().charts.size() else int(data().charts[c])


# --- what a journey gives --------------------------------------------------------------------

func seconds(id: String, how: String = "steady") -> float:
	return float(region(id).minutes) * 60.0 * float(pace(how).time) / (1.0 + game.stats.mods.sum("expedition_speed"))


func rewards(id: String, power: float, how: String = "steady", haul: float = 0.0) -> Dictionary:
	var r := region(id)
	var out := {}
	var gain: float = game.stats.mods.totalf("expedition_reward")
	var scale: float = (0.4 + 0.6 * minf(power, 1.0) + 0.25 * maxf(0.0, power - 1.0)) * (1.0 + state.best_wave_ever / 60.0)
	scale *= float(pace(how).reward) * (1.0 + float(data().chart_reward) * chart(id)) * maxf(0.2, 1.0 + haul)
	for k: String in r.rewards:
		# upgrades of far waves multiply by billions: right for materials, which grow like that everywhere, but not for rare things
		out[k] = BigNum.of(float(r.rewards[k]) * scale).mulf(gain * game.stats.mods.totalf("material_gain") if k in MATERIALS else rare_gain(gain)).ceilb()
	var ex: float = game.stats.mods.sum("expedition_xp")
	if ex > 0.0:
		out["fighter_xp"] = EncounterDirector.xp_unit(maxi(1, state.best_wave_ever)).mulf(float(r.minutes) * 4.0 * ex).ceilb()
	return out


## Bonuses count in full up to double, then with the number of their digits.
static func rare_gain(m: float) -> float:
	return m if m <= 2.0 else 2.0 + log(m * 0.5) / log(10.0)


## Chance that a journey brings home something for the cabinet.
func find_chance(id: String, how: String = "steady", more: float = 0.0) -> float:
	return clampf((0.08 + 0.12 * sqrt(float(region(id).minutes) / 60.0) + more) * float(pace(how).find) * (1.0 + game.stats.mods.sum("expedition_finds")), 0.0, 0.95)


## Who of a team fits a choice, or "".
func helper(team: Array, choice: Dictionary) -> String:
	for f: String in team:
		for w: String in choice.get("want", []):
			if w in Content.fighters[f].families: return f
	return ""


## Chance that a choice ends well.
func chance(e: Dictionary, choice: Dictionary) -> float:
	var fail := 1.0 - float(choice.base)
	if fail <= 0.0: return 1.0
	fail *= float(pace(e.get("pace", "steady")).danger) * clampf(1.6 - 0.6 * float(e.power), 0.6, 1.6)
	fail *= maxf(0.4, 1.0 - float(data().chart_safety) * chart(e.region)) * (1.0 - clampf(game.stats.mods.sum("expedition_safety"), 0.0, 0.6))
	if not helper(e.team, choice).is_empty(): fail *= 0.5
	return clampf(1.0 - fail, 0.05, 0.98)


# --- on the way ------------------------------------------------------------------------------

func send(id: String, team: Array, how: String = "steady") -> String:
	if state.expeditions.size() >= teams(): return "Every expedition team is away."
	if team.is_empty() or team.size() > team_size(): return "Choose 1 to %d fighters." % team_size()
	if state.best_wave_ever + 1 < int(region(id).wave): return "Reach wave %d first." % int(region(id).wave)
	for f: String in team:
		if game.fighters.owned(f) and rests(f) > 0.0: return "%s is still resting." % Content.fighters[f].name
		if not at_home(f): return "A chosen fighter is not available."
	var power := team_power(id, team)
	for f: String in team: game.fighters.remove(f)
	var t := seconds(id, how)
	var e := {"region": id, "team": team.duplicate(), "left": t, "total": t, "power": power, "pace": how, "seed": randi(), "haul": 0.0, "find": 0.0, "tired": 0, "more": 0, "wait": 0.0, "events": []}
	e.events = _plan(e)
	state.expeditions.append(e)
	Events.formation_changed.emit()
	return ""


## Chooses what a team will meet: things of that land and things that happen anywhere, never one twice.
func _plan(e: Dictionary) -> Array:
	var r := region(e.region)
	var n := 0
	for x: Array in data().events_at:
		if n == 0 and float(r.minutes) <= float(x[0]): n = int(x[1])
	var rng := RandomNumberGenerator.new()
	rng.seed = int(e.seed)
	var here: Array = data().events.filter(func(x: Dictionary) -> bool: return r.land in x.get("lands", []))
	var any: Array = data().events.filter(func(x: Dictionary) -> bool: return not x.has("lands"))
	var out := []
	for i in n:
		var from: Array = here if not here.is_empty() and (i % 2 == 1 or n == 1 and rng.randf() < 0.5) else any
		var x: Dictionary = from.pop_at(rng.randi_range(0, from.size() - 1))
		out.append({"id": x.id, "at": (i + 1.0) / (n + 1.0), "met": false, "pick": -1, "good": false})
	return out


## Meetings that wait for an answer.
func open_events(e: Dictionary) -> Array:
	return e.get("events", []).filter(func(x: Dictionary) -> bool: return x.met and int(x.pick) < 0)


func waiting() -> int:
	return state.expeditions.reduce(func(n: int, e: Dictionary) -> int: return n + open_events(e).size(), 0)


## The player, or the team itself, decides. Returns the outcome {text, fx, good}.
func answer(e: Dictionary, x: Dictionary, pick: int) -> Dictionary:
	var choices: Array = event(x.id).get("choices", [])
	if not x.met or int(x.pick) >= 0 or pick < 0 or pick >= choices.size(): return {}
	var c: Dictionary = choices[pick]
	var roll := (absi(hash("%d:%s:%d" % [int(e.seed), x.id, pick])) % 10000) / 10000.0
	x.good = roll < chance(e, c)
	x.pick = pick
	var o: Dictionary = c.good if x.good else c.bad
	var fx: Dictionary = o.get("fx", {})
	e.haul = float(e.haul) + float(fx.get("haul", 0.0))
	e.find = float(e.find) + float(fx.get("find", 0.0))
	e.tired = int(e.tired) + int(fx.get("tired", 0))
	e.more = int(e.more) + int(fx.get("chart", 0))
	state.bump("journey_events")
	if x.good and float(c.base) < 1.0: state.bump("journey_wins")
	return {"text": o.text, "fx": fx, "good": x.good}


static func outcome(x: Dictionary) -> Dictionary:
	var c: Dictionary = event(x.id).choices[int(x.pick)]
	return c.good if x.good else c.bad


## Left alone, a team takes the way that is most likely to end well.
func decide(e: Dictionary) -> void:
	for x: Dictionary in open_events(e):
		var choices: Array = event(x.id).get("choices", [])
		var best := 0
		for i in choices.size(): if chance(e, choices[i]) > chance(e, choices[best]): best = i
		answer(e, x, best)


func advance(secs: float, tell: bool = true) -> void:
	var rest := _own("rest")
	for f: String in rest.keys():
		rest[f] = float(rest[f]) - secs
		if rest[f] <= 0.0: rest.erase(f)
	for e: Dictionary in state.expeditions:
		if e.left <= 0.0:
			e.wait = float(e.get("wait", 0.0)) + secs
			continue
		e.left = maxf(0.0, float(e.left) - secs)
		var gone := 1.0 - float(e.left) / maxf(1.0, float(e.total))
		for x: Dictionary in e.get("events", []):
			if not x.met and gone >= float(x.at):
				x.met = true
				if tell: Events.toast.emit("%s: %s" % [region(e.region).name, event(x.id).name], "info")


## Automatic collecting leaves the player some minutes for an open question, unless journeys repeat by themselves.
func may_claim(e: Dictionary) -> bool:
	return open_events(e).is_empty() or (state.automation.expeditions and game.automation.has("expeditions")) or float(e.get("wait", 0.0)) >= float(data().wait)


func recall(i: int) -> void:
	state.expeditions.remove_at(i)
	Events.formation_changed.emit()


## Collects a finished journey exactly once.
func collect(i: int) -> Dictionary:
	if i >= state.expeditions.size() or float(state.expeditions[i].left) > 0.0: return {}
	var e: Dictionary = state.expeditions[i]
	e.merge({"pace": "steady", "seed": 1, "haul": 0.0, "find": 0.0, "tired": 0, "more": 0, "events": []}, false)		# journeys of older versions
	decide(e)
	state.expeditions.remove_at(i)
	var rw := rewards(e.region, e.power, e.pace, e.haul)
	for k: String in rw: game.economy.grant(k, rw[k], "expedition")
	var gear := {}
	if state.hq.get("smithy", 0) > 0 and randf() < float(region(e.region).item) * (1.0 + game.stats.mods.sum("drop_rate")):
		gear = game.items.create(game.items.item_level(), game.items.roll_rarity(0.5))
	for f: String in e.team: game.fighters.add_mastery(f, float(e.total) / 60.0)
	var weary := []
	for f: String in e.team:
		if weary.size() >= int(e.tired): break
		weary.append(f)
		_own("rest")[f] = maxf(float(data().rest_least) * 60.0, float(e.total) * float(data().rest_share))
	var before := chart(e.region)
	_own("charts")[e.region] = walked(e.region) + 1 + int(e.more)
	state.bump("expeditions")
	state.stats["best_chart"] = maxi(state.stat_int("best_chart"), chart(e.region))
	var got := _find(e)
	return {"region": e.region, "team": e.team, "pace": e.pace, "rewards": rw, "item": gear, "events": e.events, "weary": weary, "chart": chart(e.region) if chart(e.region) > before else 0, "find": got}


# --- the cabinet -----------------------------------------------------------------------------

func finds_of(id: String) -> Array:
	return data().finds.filter(func(x: Dictionary) -> bool: return x.region == id)


func held(find: String) -> int:
	return int(_own("finds").get(find, 0))


func total_finds() -> int:
	return _own("finds").size()


## Missing pieces come first; a piece that is there already is traded for Relic Fragments.
func _find(e: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:find" % int(e.seed))
	if rng.randf() >= find_chance(e.region, e.pace, e.find): return {}
	var list := finds_of(e.region)
	if list.is_empty(): return {}
	var missing := list.filter(func(x: Dictionary) -> bool: return held(x.id) == 0)
	var from: Array = missing if not missing.is_empty() else list
	var x: Dictionary = from[rng.randi_range(0, from.size() - 1)]
	_own("finds")[x.id] = held(x.id) + 1
	var out := {"id": x.id, "fresh": held(x.id) == 1}
	if out.fresh:
		state.stats["finds"] = total_finds()
		game.mark_dirty()
	else:
		out["trade"] = BigNum.of(ceilf(2.0 + float(region(e.region).minutes) / 60.0 * (1.0 + state.best_wave_ever / 200.0)))
		game.economy.grant("relic_fragments", out.trade, "expedition")
	return out


func land_finds(land: String) -> Array:
	return data().finds.filter(func(x: Dictionary) -> bool: return region(x.region).land == land)


func land_held(land: String) -> int:
	return land_finds(land).filter(func(x: Dictionary) -> bool: return held(x.id) > 0).size()


func apply(ms: ModifierSet) -> void:
	if total_finds() == 0: return
	for l: Dictionary in data().lands:
		var n := land_held(l.id)
		for i in data().steps.size():
			if n >= int(data().steps[i]): ms.apply(l.bonus[i], 1.0, 1.0, l.name)
