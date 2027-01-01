extends Node
## Immutable content loaded from data/. Nothing here changes during play.

var balance: Dictionary
var fighters: Dictionary = {}
var fighter_order: Array[String] = []
var factions: Dictionary = {}		# origin id -> {name, text, emblem}
var founders: Array[String] = []	# the 24 fighters with hand-set looks and four baked models each
var looks: Dictionary = {}			# fighter id -> look for the figure kit
var fighters_at: Dictionary = {}		# wave -> ids that become available there
var enemies: Dictionary = {}
var bosses: Dictionary = {}
var realms: Array = []
var waves_per_realm: int = 20
var structures: Dictionary = {}
var structure_data: Dictionary
var hq: Dictionary = {}
var hq_order: Array[String] = []
var catalogue: Dictionary
var families: Dictionary = {}
var branches: Dictionary = {}
var ranks: Array = []				# commander ranks by best wave
var gear_sets: Dictionary = {}		# set id -> set
var mastery: Dictionary = {}			# mastery paths and their perks
var rejected_nodes: Dictionary = {}
var research: Dictionary = {}
var research_branches: Array = []
var prestige: Dictionary = {}
var perks: Dictionary = {}
var currencies: Dictionary = {}
var currency_order: Array[String] = []
var modes: Dictionary = {}
var mode_data: Dictionary
var synergies: Array = []
var items: Dictionary
var relics: Dictionary = {}
var relic_data: Dictionary
var speeds: Array = []
var themes: Dictionary = {}		# id -> interface palette, light on the field, unlock condition
var wave_data: Dictionary = {}
var milestones: Array = []
var restoration: Dictionary = {}
var restoration_order: Array[String] = []
var shops: Dictionary = {}
var plan_data: Dictionary = {}
var journey_data: Dictionary = {}	# expeditions: paces, events, finds
var journey_events: Dictionary = {}
var journey_finds: Dictionary = {}
var order_data: Dictionary = {}
var order_whens: Dictionary = {}	# conditions and actions of standing orders
var order_thens: Dictionary = {}
var plans: Dictionary = {}			# battle plans, in the order they open
var wayside: Dictionary = {}
var sky_data: Dictionary = {}
var skies: Dictionary = {}			# weather over the road
var relic_bonds: Array = []			# pairs of relics that wake a further effect
var festival_data: Dictionary = {}	# events: the calendar and what is still being prepared
var festivals: Dictionary = {}
var pack_data: Dictionary = {}		# expansion packs on the shelf
var packs: Dictionary = {}
var packs_on: Array[String] = []		# packs whose content is in the lists now
var buttons: Dictionary = {}			# button styles
var sceneries: Dictionary = {}		# other worlds for the main road
var tracks: Dictionary = {}			# other music for the main road
var links: Dictionary = {}			# where the website is, once there is one
var _added: Array = []				# [dictionary, key] of everything that came with packs
var people: Dictionary = {}			# visitors along the road
var achievements: Array = []
var guide: Array = []				# topics of the guide
var patch_notes: Array = []
var load_errors: PackedStringArray = []


func _enter_tree() -> void:
	balance = _json("res://data/balance/balance.json")
	wave_data = _json("res://data/waves/bands.json")
	milestones = _json("res://data/waves/milestones.json").get("milestones", [])
	for t: Dictionary in _json("res://data/settings/themes.json").get("themes", []): themes[t.id] = t
	for t: Dictionary in _json("res://data/settings/buttons.json").get("buttons", []): buttons[t.id] = t
	pack_data = _json("res://data/packs/packs.json")
	links = _json("res://data/settings/links.json")
	for p: Dictionary in pack_data.get("packs", []): packs[p.id] = p
	speeds = _json("res://data/balance/speeds.json").get("tiers", [])
	for f: Dictionary in _json("res://data/fighters/fighters.json").get("fighters", []):
		fighters[f.id] = f
		f["faction"] = "outpost"
		fighter_order.append(f.id)
	founders = fighter_order.duplicate()
	looks = _json("res://data/fighters/looks.json").get("looks", {})
	factions["outpost"] = {"id": "outpost", "name": "The Outpost", "text": "The first to answer the bell.", "emblem": "leaf"}
	var cat := _json("res://data/fighters/catalogue.json")
	for f: Dictionary in cat.get("factions", []): factions[f.id] = f
	for f: Dictionary in cat.get("fighters", []):
		f["catalogue"] = true
		fighters[f.id] = f
		looks[f.id] = f.look
		fighter_order.append(f.id)
	_sort_fighters()
	for f: Dictionary in _json("res://data/enemies/enemies.json").get("enemies", []):
		enemies[f.id] = f
	for f: Dictionary in _json("res://data/bosses/bosses.json").get("bosses", []):
		bosses[f.id] = f
	var r := _json("res://data/realms/realms.json")
	realms = r.get("realms", [])
	waves_per_realm = int(r.get("waves_per_realm", 20))
	structure_data = _json("res://data/realms/structures.json")
	for f: Dictionary in structure_data.get("structures", []):
		structures[f.id] = f
	for f: Dictionary in _json("res://data/realms/headquarters.json").get("buildings", []):
		hq[f.id] = f
		hq_order.append(f.id)
	catalogue = _json("res://data/upgrades/catalogue.json")
	for f: Dictionary in catalogue.get("families", []):
		families[f.id] = f
	for f: Dictionary in catalogue.get("branches", []):
		branches[int(f.id)] = f
	for f: Dictionary in catalogue.get("rejected", []):
		rejected_nodes[f.node] = f.reason
	research_branches = _json("res://data/research/research.json").get("branches", [])
	for b: Dictionary in research_branches:
		for n: Dictionary in b.nodes:
			n["branch"] = b.id
			research[n.id] = n
	for l: Dictionary in _json("res://data/research/prestige.json").get("layers", []):
		prestige[l.id] = l
		for p: Dictionary in l.perks:
			p["layer"] = l.id
			perks[p.id] = p
	for f: Dictionary in _json("res://data/currencies/currencies.json").get("currencies", []):
		currencies[f.id] = f
		currency_order.append(f.id)
	mode_data = _json("res://data/modes/modes.json")
	for f: Dictionary in mode_data.get("modes", []):
		modes[f.id] = f
	for l: Dictionary in _json("res://data/modes/shops.json").get("shops", []):
		shops[l.id] = l
		for p: Dictionary in l.perks:
			p["layer"] = "shop"
			perks[p.id] = p
	for p: Dictionary in _json("res://data/world/restoration.json").get("projects", []):
		restoration[p.id] = p
		restoration_order.append(p.id)
	journey_data = _json("res://data/world/journeys.json")
	for e: Dictionary in journey_data.get("events", []): journey_events[e.id] = e
	for f: Dictionary in journey_data.get("finds", []): journey_finds[f.id] = f
	order_data = _json("res://data/world/orders.json")
	for o: Dictionary in order_data.get("when", []): order_whens[o.id] = o
	for o: Dictionary in order_data.get("then", []): order_thens[o.id] = o
	plan_data = _json("res://data/world/plans.json")
	for p: Dictionary in plan_data.get("plans", []): plans[p.id] = p
	sky_data = _json("res://data/world/skies.json")
	for p: Dictionary in sky_data.get("skies", []): skies[p.id] = p
	festival_data = _json("res://data/world/festivals.json")
	for p: Dictionary in festival_data.get("festivals", []): festivals[p.id] = p
	wayside = _json("res://data/world/wayside.json")
	for p: Dictionary in wayside.get("people", []):
		people[p.id] = p
		looks["WAY-" + str(p.id)] = p.look
	synergies = _json("res://data/fighters/synergies.json").get("synergies", [])
	items = _json("res://data/items/items.json")
	for s: Dictionary in items.get("sets", []): gear_sets[s.id] = s
	mastery = _json("res://data/fighters/mastery.json")
	ranks = _json("res://data/world/ranks.json").get("ranks", [])
	relic_data = _json("res://data/items/relics.json")
	for f: Dictionary in relic_data.get("relics", []):
		relics[f.id] = f
	relic_bonds = relic_data.get("bonds", [])
	achievements = _json("res://data/achievements/achievements.json").get("achievements", [])
	guide = _json("res://data/guide/guide.json").get("topics", [])
	patch_notes = _json("res://data/patch_notes/patch_notes.json").get("entries", [])


func _sort_fighters() -> void:
	fighter_order.sort_custom(func(a: String, b: String) -> bool: return fighters[a].wave < fighters[b].wave if fighters[a].wave != fighters[b].wave else a < b)
	fighters_at.clear()
	for id in fighter_order:
		var w := int(fighters[id].wave)
		if not fighters_at.has(w): fighters_at[w] = []
		fighters_at[w].append(id)


## Switches on the content of these packs, as far as their files are here, and everything else that came with packs off.
func use(ids: Array) -> void:
	var on: Array[String] = []
	for id: String in packs: if id in ids and PackFiles.mounted.has(id): on.append(id)
	if on == packs_on: return
	ModelLib.finish()		# no model may be under work while the looks change
	packs_on = on
	for a: Array in _added: a[0].erase(a[1])
	_added.clear()
	synergies = synergies.filter(func(s: Dictionary) -> bool: return not s.has("extra"))
	fighter_order = fighter_order.filter(func(id: String) -> bool: return fighters.has(id))
	for id in on: _add(PackFiles.mounted[id])
	_sort_fighters()


func _add(b: Dictionary) -> void:
	for pair: Array in [["themes", themes], ["buttons", buttons], ["sceneries", sceneries], ["tracks", tracks], ["factions", factions], ["fighters", fighters], ["relics", relics], ["plans", plans]]:
		for x: Dictionary in b.get(pair[0], []):
			if pair[1].has(x.id): continue		# nothing of the game itself is ever replaced
			pair[1][x.id] = x
			_added.append([pair[1], x.id])
			if pair[0] == "fighters":
				looks[x.id] = x.look
				_added.append([looks, x.id])
				fighter_order.append(x.id)
	for x: Dictionary in b.get("synergies", []):
		var s := x.duplicate()
		s["extra"] = true
		synergies.append(s)


func _json(path: String) -> Dictionary:
	var txt := FileAccess.get_file_as_string(path)
	var v: Variant = JSON.parse_string(txt) if not txt.is_empty() else null
	if v is Dictionary:
		return v
	load_errors.append(path)
	push_error("Content file missing or invalid: " + path)
	return {}


func realm_index(wave: int) -> int:
	return Waves.realm(maxi(1, wave))


func realm_for(wave: int) -> Dictionary:
	return realms[realm_index(wave)]


## Boss on this wave, or "" when it is an ordinary wave.
func boss_for(wave: int) -> String:
	if not Waves.is_boss(wave):
		return ""
	var r := realm_for(wave)
	for id: String in bosses:		# a boss that is new on the road comes in person first
		if bosses[id].has("from") and Waves.next_boss(int(bosses[id].from)) == wave: return id
	var list: Array = r.bosses.filter(func(id: String) -> bool: return wave >= int(bosses[id].get("from", 1)))
	if wave <= waves_per_realm * realms.size():
		return list[(wave / 10 - 1) % list.size()]
	# Later every boss may come back; the realm's own ones do so more often.
	var h := absi(hash(wave * 13))
	return list[h % list.size()] if h % 100 < 55 else bosses_known(wave)[(h / 7) % bosses_known(wave).size()]


## Every boss that may appear up to a wave.
func bosses_known(wave: int) -> Array:
	return bosses.keys().filter(func(id: String) -> bool: return wave >= int(bosses[id].get("from", 1)))


## `shown` is the printed amount: "1" gives the singular ("1 Gem", "2 Gems").
func currency_name(id: String, shown: String = "") -> String:
	var n: String = currencies[id].name if currencies.has(id) else id.capitalize()
	return n.trim_suffix("s") if shown == "1" else n


func node_id(family: String, branch: int) -> String:
	return "UPG-%s-B%02d" % [family, branch]


func text_mods(mods: Dictionary) -> String:
	var out := PackedStringArray()
	for k: String in mods:
		out.append(StatNames.describe(k, float(mods[k])))
	return ", ".join(out)
