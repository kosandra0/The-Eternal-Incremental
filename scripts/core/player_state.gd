class_name PlayerState
extends RefCounted
## Everything that belongs to one save. Plain data: rules live in services.

const SCHEMA := 2

var save_id := ""
var created_at := 0
var playtime := 0.0
var run_time := 0.0
var name := "Commander"
var title := ""
var titles: Array = []

var currencies: Dictionary = {}		# id -> BigNum
var lifetime: Dictionary = {}		# id -> BigNum earned in total
var spent: Dictionary = {}			# id -> BigNum
var fighters: Dictionary = {}		# id -> instance dictionary
var formation: Array = []			# lane -> Array of 9 fighter ids ("" = empty)
var presets: Array = []				# {name, lanes}
var structures: Dictionary = {}		# "lane:plot" -> {type, level}
var yards: Array = []				# saved layouts of the structures: {name, map: {"lane:plot": type}}
var gate_level := 1
var hq: Dictionary = {}				# id -> level
var upgrades: Dictionary = {}		# node id -> ranks
var research: Dictionary = {}		# id -> level
var research_queue: Array = []		# {id, left, total}
var perks: Dictionary = {}			# id -> rank
var items: Array = []				# item dictionaries
var next_item := 1
var relics: Dictionary = {}			# id -> level
var relics_worn: Array = []
var wave := 1
var best_wave := 0					# highest cleared this run
var best_wave_ever := 0
var rebirths := 0
var ascensions := 0
var transcendences := 0
var rebirths_total := 0
var modes: Dictionary = {}			# mode id -> progress dictionary
var expeditions: Array = []			# journeys under way, see ExpeditionService
var journeys: Dictionary = {}		# rest {fighter: seconds}, charts {region: journeys}, finds {id: how many}
var mining: Dictionary = {"workers": {}, "stored": {}}
var achievements: Dictionary = {}	# id -> unix time
var stats: Dictionary = {}			# counters: int / float / BigNum
var codex: Dictionary = {}			# id -> first seen unix time
var automation: Dictionary = {}
var auto_log: Array = []
var snapshot: Dictionary = {}
var claimed_snapshots: Array = []
var tutorial := 0
var tutorial_done := false
var seen_version := ""
var speeds: Array = []				# battle speeds bought (multipliers); 1x is always there
var speed_sel := 1					# last selected battle speed
var lane_sel := 0					# lane the player is working on
var milestones: Dictionary = {}		# wave milestone id -> unix time it was reached
var marks: Dictionary = {}			# fighter id -> 1, met but not recruited yet ("discovered")
var world: Dictionary = {}			# World Restoration: project id -> level
var plan := ""						# battle plan in use, "" = none
var plan_boss := ""					# another one for boss waves, "" = the same
var orders: Array = []				# standing orders, see OrderService
var plans: Dictionary = {}			# plan id -> waves held under it
var skies: Dictionary = {}			# sky id -> times held to the end
var wayside: Dictionary = {}		# visitors: next, offer, last, met, bonds [{id, choice, left}]
var notes: Dictionary = {}			# enemy or boss id -> defeats, see BestiaryService
var timeline: Array = []			# history points for the statistics page (StatTracker)
var timeline_step := 60.0			# seconds of play between two points
var runs: Array = []				# finished runs, best first
var analytics: Dictionary = {}		# the player's own records, see AnalyticsService
var festival: Dictionary = {}		# events: edition, base, done, battles, keepsakes, remind, see FestivalService
var packs: Dictionary = {}			# expansion packs of this save: id -> when it was unlocked
var tales: Dictionary = {}			# pack id -> chapters won
var flags: Dictionary = {}
var unknown: Dictionary = {}		# preserved fields from newer minor versions

const _PLAIN := ["save_id", "created_at", "playtime", "run_time", "name", "title", "titles", "formation", "presets", "structures", "yards",
	"gate_level", "hq", "upgrades", "research", "research_queue", "perks", "items", "next_item", "relics", "relics_worn", "wave",
	"best_wave", "best_wave_ever", "rebirths", "ascensions", "transcendences", "rebirths_total", "modes", "expeditions", "mining",
	"achievements", "codex", "automation", "auto_log", "claimed_snapshots", "tutorial", "tutorial_done", "seen_version",
	"speeds", "speed_sel", "lane_sel", "milestones", "marks", "world", "timeline", "timeline_step", "runs", "plan", "plan_boss", "plans", "wayside", "skies", "orders", "journeys", "notes", "analytics", "festival", "packs", "tales"]
const _BIG := ["currencies", "lifetime", "spent"]


static func fresh() -> PlayerState:
	var s := PlayerState.new()
	s.save_id = "%08x%08x" % [randi(), randi()]
	s.created_at = int(Time.get_unix_time_from_system())
	s.formation = [_empty_lane()]
	s.automation = fresh_automation()
	return s


static func _empty_lane() -> Array:
	return ["", "", "", "", "", "", "", "", ""]


func to_dict() -> Dictionary:
	var d := unknown.duplicate(true)
	for k: String in _PLAIN:
		d[k] = get(k)
	for k: String in _BIG:
		var o := {}
		var src: Dictionary = get(k)
		for c: String in src:
			o[c] = (src[c] as BigNum).to_save()
		d[k] = o
	d["fighters"] = _encode(fighters)
	d["stats"] = _encode(stats)
	d["snapshot"] = _encode(snapshot)
	d["flags"] = _encode(flags)
	return d


## Encodes nested BigNum values as {"$big": text}.
static func _encode(v: Variant) -> Variant:
	if v is BigNum:
		return {"$big": (v as BigNum).to_save()}
	if v is Dictionary:
		var o := {}
		for k: Variant in v:
			o[k] = _encode(v[k])
		return o
	if v is Array:
		return v.map(_encode)
	return v


static func _decode(v: Variant) -> Variant:
	if v is Dictionary:
		if v.has("$big"):
			var b := BigNum.parse_save(v["$big"])
			return b if b != null else BigNum.new()
		var o := {}
		for k: Variant in v:
			o[k] = _decode(v[k])
		return o
	if v is Array:
		return v.map(_decode)
	return v


## Returns null when required fields are missing or have the wrong type.
static func from_dict(d: Dictionary) -> PlayerState:
	if not (d.get("save_id") is String and d.get("currencies") is Dictionary and d.get("fighters") is Dictionary):
		return null
	var s := fresh()
	for k: String in _PLAIN:
		if not d.has(k):
			continue
		var cur: Variant = s.get(k)
		var v: Variant = d[k]
		if cur is int and (v is float or v is int):
			s.set(k, int(v))
		elif cur is float and (v is float or v is int):
			s.set(k, float(v))
		elif typeof(cur) == typeof(v):
			s.set(k, v)
	for k: String in _BIG:
		var o := {}
		var src: Variant = d.get(k, {})
		if src is Dictionary:
			for c: String in src:
				var b := BigNum.parse_save(src[c])
				if b == null:
					return null
				o[c] = b
		s.set(k, o)
	s.fighters = _decode(d.fighters)
	if d.get("stats") is Dictionary:
		s.stats = _decode(d.stats)
	if d.get("snapshot") is Dictionary:
		s.snapshot = _decode(d.snapshot)
	if d.get("flags") is Dictionary:
		s.flags = _decode(d.flags)
	for k: String in d:
		if not (k in _PLAIN or k in _BIG or k in ["fighters", "stats", "snapshot", "flags"]):
			s.unknown[k] = d[k]
	s._normalise()
	return s


## JSON turns integers into floats; put counters back.
func _normalise() -> void:
	speeds = speeds.map(func(v: Variant) -> int: return int(v))
	lane_sel = clampi(lane_sel, 0, 2)
	for d: Dictionary in [hq, upgrades, research, perks, relics, world, plans, skies]:
		for k: Variant in d:
			d[k] = int(d[k])
	for id: String in fighters:
		var f: Dictionary = fighters[id]
		for k: String in ["level", "evo", "rank", "echoes", "policy", "acquired", "kills"]:
			f[k] = int(f.get(k, 0))
		f.level = maxi(1, f.level)
	for k: String in structures:
		structures[k].level = int(structures[k].level)
		if structures[k].has("aim"): structures[k].aim = clampi(int(structures[k].aim), 0, Targeting.NAMES.size() - 1)
	for it: Dictionary in items:
		it.uid = int(it.uid)
		it.rarity = int(it.rarity)
		it.rank = int(it.rank)
	for id: String in fighters:
		var eq: Dictionary = fighters[id].get("equip", {})
		for slot: String in eq:
			eq[slot] = int(eq[slot])
	for o: Dictionary in orders:
		o.v = int(o.get("v", 0))
		o.n = int(o.get("n", 0))
		if not o.get("w") is String: o.w = int(o.get("w", -1))
	for id: String in packs.keys(): packs[id] = int(packs[id]) if packs[id] is float or packs[id] is int else 0
	for id: String in tales.keys(): tales[id] = clampi(int(tales[id]), 0, 5) if tales[id] is float or tales[id] is int else 0
	_set_aside_unknown()
	if formation.is_empty():
		formation = [_empty_lane()]
	automation.merge(fresh_automation(), false)


func _knows_plan(id: String) -> bool:
	return Content.plans.has(id) or PackFiles.brings("plans", id, packs)


## After packs came or went: what is known again returns from `unknown`, what is no longer known goes there.
func sort_out() -> void:
	var kept: Dictionary = unknown.get("set_aside", {})
	for key: String in kept.keys():
		var kind := key.get_slice("/", 0)
		var id := key.trim_prefix(kind + "/")
		if not kind in ["fighters", "relics", "plans"] or not (Content.get(kind) as Dictionary).has(id): continue
		if not get(kind).has(id): get(kind)[id] = _decode(kept[key])
		kept.erase(key)
	_normalise()


## Content this version does not know (from another version or an edited file) is moved to `unknown`,
## so that it cannot break the game and is not lost either.
func _set_aside_unknown() -> void:
	var out := {}
	for pair: Array in [["fighters", Content.fighters], ["hq", Content.hq], ["research", Content.research], ["perks", Content.perks], ["relics", Content.relics], ["currencies", Content.currencies], ["modes", Content.modes], ["world", Content.restoration], ["plans", Content.plans], ["skies", Content.skies]]:
		var d: Dictionary = get(pair[0])
		for id: String in d.keys():
			if not (pair[1] as Dictionary).has(id) and not PackFiles.brings(pair[0], id, packs):
				out["%s/%s" % [pair[0], id]] = _encode(d[id])
				d.erase(id)
	for node: String in upgrades.keys():
		var p := node.split("-")
		if p.size() != 3 or not Content.families.has(p[1]) or not Content.branches.has(int(p[2].substr(1))):
			out["upgrades/" + node] = upgrades[node]
			upgrades.erase(node)
	for i in range(orders.size() - 1, -1, -1):
		if not Content.order_whens.has(orders[i].get("when", "")) or not Content.order_thens.has(orders[i].get("then", "")):
			out["orders/%d" % i] = orders[i]
			orders.remove_at(i)
	for key: String in structures.keys():
		if not Content.structures.has(structures[key].get("type", "")):
			out["structures/" + key] = structures[key]
			structures.erase(key)
	var slots: Array = Content.items.slots.map(func(s: Dictionary) -> String: return s.id)
	for i in range(items.size() - 1, -1, -1):
		var it: Dictionary = items[i]
		if not it.slot in slots or it.rarity < 0 or it.rarity >= Content.items.rarities.size():
			out["items/%d" % it.uid] = it
			items.remove_at(i)
	relics_worn = relics_worn.filter(func(id: Variant) -> bool: return relics.has(id))
	if not plans.has(plan) and not _knows_plan(plan): plan = ""
	if not plans.has(plan_boss) and not _knows_plan(plan_boss): plan_boss = ""
	if not Content.people.has(wayside.get("offer", "")): wayside.erase("offer")
	for i in range(expeditions.size() - 1, -1, -1):
		var e: Dictionary = expeditions[i]
		if ExpeditionService.region(e.get("region", "")).is_empty():
			out["expeditions/%d" % i] = e
			expeditions.remove_at(i)
		elif e.has("events"):
			e.events = e.events.filter(func(x: Dictionary) -> bool: return Content.journey_events.has(x.get("id", "")) and int(x.get("pick", -1)) < Content.journey_events[x.id].choices.size())
	for id: String in notes.keys():
		if not Content.enemies.has(id) and not Content.bosses.has(id):
			out["notes/" + id] = notes[id]
			notes.erase(id)
		else: notes[id] = maxi(0, int(notes[id]))
	var held: Dictionary = journeys.get("finds", {})
	for id: String in held.keys():
		if not Content.journey_finds.has(id):
			out["finds/" + id] = held[id]
			held.erase(id)
	if wayside.get("bonds") is Array:
		wayside.bonds = wayside.bonds.filter(func(b: Variant) -> bool: return b is Dictionary and Content.people.has(b.get("id", "")) and int(b.get("choice", 0)) < Content.people[b.id].choices.size())
		for b: Dictionary in wayside.bonds:
			b.choice = int(b.get("choice", 0))
			b.left = int(b.get("left", 1))
	else: wayside.erase("bonds")
	research_queue = research_queue.filter(func(q: Dictionary) -> bool: return Content.research.has(q.get("id", "")))
	var seen := {}
	for lane: Array in formation:
		for i in lane.size():
			if lane[i] != "" and (not fighters.has(lane[i]) or seen.has(lane[i])):
				lane[i] = ""
			seen[lane[i]] = true
	if out.size() > 0:
		var kept: Dictionary = unknown.get("set_aside", {})
		kept.merge(out, true)
		unknown["set_aside"] = kept


static func fresh_automation() -> Dictionary:
	return {"upgrades": "off", "levels": "off", "reserve": 0.1, "families": {}, "salvage": false, "expeditions": false, "retry": true, "speeds": false,
		"build": false, "village": false, "evolve": false, "forge": false, "research": false, "wayside": false, "reserves": {}}


func stat_int(id: String) -> int:
	var v: Variant = stats.get(id, 0)
	return int((v as BigNum).to_float()) if v is BigNum else int(v)


func stat_big(id: String) -> BigNum:
	var v: Variant = stats.get(id)
	if v is BigNum:
		return v
	return BigNum.of(float(v)) if v != null else BigNum.ZERO


func bump(id: String, by: int = 1) -> void:
	stats[id] = stat_int(id) + by


func bump_big(id: String, by: BigNum) -> void:
	stats[id] = stat_big(id).add(by)


func flags_big(id: String) -> BigNum:
	var v: Variant = flags.get(id)
	return v if v is BigNum else BigNum.ZERO
