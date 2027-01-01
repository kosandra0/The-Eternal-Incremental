class_name GuideBook
extends RefCounted
## What the guide knows: the written topics of data/guide/guide.json, and an entry for every page, setting, resource, building,
## battle, fighter, enemy and relic, so that whatever a player types leads somewhere. Also finds the things the hand points at.

const GROUPS := ["First steps", "Battle", "Army", "Buildings", "Growth", "World", "Progress", "Comfort"]
const EMPTY := ["how", "do", "does", "to", "the", "a", "an", "what", "is", "are", "where", "can", "i", "my", "me", "of", "in", "on", "it", "and", "for", "you", "we", "find", "use", "with", "why", "when", "show", "get", "at", "be", "make"]

static var _index: Array = []
static var _stamp := ""


static func topics() -> Array:
	return Content.guide


static func topic(id: String) -> Dictionary:
	for t: Dictionary in Content.guide: if t.id == id: return t
	return {}


## Every entry: {title, kind, icon, text, wave, steps, words (title), keys, rest, weight}.
static func index() -> Array:
	var stamp := "%d %d" % [Content.fighters.size(), Content.packs_on.size()]
	if stamp == _stamp and not _index.is_empty(): return _index
	_stamp = stamp
	_index = []
	for t: Dictionary in Content.guide: _put(t.title, t.group, t.icon, t.text, t.steps, int(t.get("wave", 0)), t.keys, 6.0)
	for p: String in Pages.ALL:
		if p != "help": _put("%s page" % Pages.ALL[p][0], "Page", Pages.INFO[p][0], Pages.INFO[p][1], [{"page": p, "say": "This is %s. %s" % [Pages.ALL[p][0], Pages.INFO[p][1]]}], 0, "%s open menu %s" % [p, Pages.GROUPS[Pages.group_of(p)][0]], 4.0)
	for id: String in Content.currency_order:
		var c: Dictionary = Content.currencies[id]
		_put(c.name, "Resource", id, "%s\nComes from: %s.\nIs for: %s." % [c.text, ", ".join(c.sources), ", ".join(c.sinks)], [{"say": "The sheet of resources shows how much you have.", "at": "resources"}, {"say": "Press it to see where it comes from and what it is for.", "at": "tile_" + id}], 0, "resource currency amount", 3.5)
	var texts: Dictionary = (load("res://scripts/ui/screens/settings_screen.gd") as GDScript).get_script_constant_map().TEXT
	for k: String in texts:
		if not Settings.DEFS.has(k): continue
		var cat := (k.get_slice(".", 0)).capitalize()
		_put(texts[k][0], "Setting", "nav_settings", "%s\nIn the settings under %s." % [texts[k][1], cat], [{"page": "settings", "tab": cat, "say": "Here it is.", "at": "head:" + str(texts[k][0])}], 0, "setting option " + cat, 2.5)
	for a: String in Settings.ACTIONS: _put("Key for %s" % (Settings.ACTIONS[a][0] as String).to_lower(), "Key", "nav_settings", "The key is %s. It can be changed in the settings." % Settings.key_name(a), [{"page": "settings", "tab": "Controls", "say": "Press the field, then the new key.", "at": "head:" + str(Settings.ACTIONS[a][0])}], 0, "key shortcut hotkey keyboard", 1.5)
	for id: String in Content.structures:
		var d: Dictionary = Content.structures[id]
		_put(d.name, "Building", "portraits/" + id, d.text, [{"page": "buildings", "say": "Press an empty plot, then choose the %s." % d.name, "at": "plot_empty", "else": "No plot is free right now."}], int(d.unlock), "building structure tower", 3.0)
	for x: Dictionary in Content.structure_data.bonds:
		_put("%s (bond)" % x.name, "Bond", "pg_synergies", "%s beside %s. %s." % [Content.structures[x.types[0]].name, Content.structures[x.types[1]].name, Content.text_mods(x.mods)], [{"page": "buildings", "say": "Put the two side by side on the board.", "at": "head:Neighbour bonds", "else": "Put the two side by side on the board."}], maxi(int(Content.structures[x.types[0]].unlock), int(Content.structures[x.types[1]].unlock)), "neighbour", 2.0)
	for id: String in Content.hq_order:
		var d: Dictionary = Content.hq[id]
		_put(d.name, "House of the outpost", "portraits/hq_" + id, d.text, [{"page": "headquarters", "say": "Here it is.", "at": "head:" + str(d.name)}], int(d.unlock), "house outpost headquarters building", 3.0)
	for id: String in Content.modes:
		if id in ["main", "expeditions", "mining", "festival", "tale"]: continue
		var d: Dictionary = Content.modes[id]
		_put(d.name, "Battle", "nav_modes", "Another battle with rules and prizes of its own.", [{"page": "modes", "tab": "Long road" if int(d.unlock) > 60 else ("Challenges" if id == "challenge" else "Battles"), "say": "Here it is.", "at": "head:" + str(d.name), "else": "It stands on this page."}], int(d.unlock), "mode battle", 3.0)
	for id: String in Content.plans: _put(Content.plans[id].name, "Battle plan", "pg_plans", Content.plans[id].text, [{"page": "plans", "say": "Here it is.", "at": "head:" + str(Content.plans[id].name), "else": "Plans open at wave 40."}], int(Content.plans[id].get("wave", 40)), "plan", 2.0)
	for id: String in Content.skies: _put(Content.skies[id].name, "Sky", "pg_realms", Content.skies[id].get("rule_text", ""), [{"page": "battle", "say": "The sky you are under and the next one stand here."}], 51, "sky weather", 2.0)
	for s: Dictionary in Content.synergies: _put(s.name, "Formation bonus", "pg_synergies", "%s: %s." % [s.text, Content.text_mods(s.mods)], [{"page": "synergies", "say": "Here it is.", "at": "head:" + str(s.name)}], 0, "synergy bonus", 2.0)
	for i in Content.realms.size():
		var r: Dictionary = Content.realms[i]
		if Game.state == null or Game.state.best_wave_ever >= i * Content.waves_per_realm: _put(r.name, "Realm", "pg_realms", str(r.motto), [{"page": "realms", "say": "Here it is.", "at": "head:" + str(r.name)}], i * Content.waves_per_realm + 1, "realm land", 2.0)
	var seen: Dictionary = Game.state.codex if Game.state != null else {}
	for pair: Array in [[Content.enemies, "Enemy", "Enemies"], [Content.bosses, "Boss", "Bosses"]]:
		for id: String in pair[0]:
			if seen.has(id): _put(pair[0][id].name, pair[1], "portraits/" + id, str(pair[0][id].get("teach", pair[0][id].get("counter", ""))), [{"page": "codex", "tab": pair[2], "say": "Everything known about it.", "at": "head:" + str(pair[0][id].name)}], 0, "enemy boss", 1.5)
	for id: String in Content.fighter_order:
		var d: Dictionary = Content.fighters[id]
		var mine: bool = Game.state != null and Game.state.fighters.has(id)
		if mine or not d.get("catalogue", false): _put(d.name, "Fighter", "face:" + id, "%s, %s row." % [d.role, {"front": "front", "mid": "middle", "back": "back"}[d.row]], [{"open": ["fighters", id]}] if mine else [{"page": "fighters", "tab": "Everyone", "say": "New fighters join along the road."}], int(d.wave), "fighter", 1.5)
	for id: String in Content.relics:
		_put(Content.relics[id].name, "Relic", id, Content.text_mods(Content.relics[id].mods), [{"page": "items", "tab": "Relics", "say": "Here it is.", "at": "head:" + str(Content.relics[id].name), "else": "You do not own it yet."}], 0, "relic", 1.5)
	return _index


static func _put(title: String, kind: String, ic: String, text: String, steps: Array, wave: int, keys: String, weight: float) -> void:
	_index.append({"title": title, "kind": kind, "icon": ic, "text": text, "steps": steps, "wave": wave, "words": words(title), "keys": words(keys), "rest": words(text), "weight": weight})


static func words(t: String) -> PackedStringArray:
	var s := t.to_lower()
	for c: String in ".,;:!?()'\"/+-–—\n": s = s.replace(c, " ")
	return s.split(" ", false)


## Best entries for a question in the player's own words. Small slips of the finger are forgiven.
static func search(q: String, limit: int = 24) -> Array:
	var ask: Array = []
	for w in words(q): if not w in EMPTY: ask.append(w)
	if ask.is_empty():
		for w in words(q): ask.append(w)
	if ask.is_empty(): return []
	var out: Array = []
	for loose: bool in [false, true]:
		for e: Dictionary in index():
			var sum := 0.0
			var hits := 0
			for w: String in ask:
				var v := maxf(_hit(w, e.words, 10.0, loose), maxf(_hit(w, e.keys, 8.0, loose), _hit(w, e.rest, 3.0, false)))
				sum += v
				if v > 0.0: hits += 1
			if hits == 0: continue
			var share := hits / float(ask.size())
			out.append([sum * share * share + float(e.weight) + (2.0 if hits == ask.size() else 0.0) - e.words.size() * 0.08, e])
		if not out.is_empty(): break
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var top: float = out[0][0] if not out.is_empty() else 0.0
	return out.slice(0, limit).filter(func(x: Array) -> bool: return x[0] > top * 0.35).map(func(x: Array) -> Dictionary: return x[1])


static func _hit(w: String, list: PackedStringArray, full: float, loose: bool) -> float:
	var best := 0.0
	for x in list:
		if x == w: return full
		if w.length() >= 2 and x.begins_with(w): best = maxf(best, full * 0.75)
		elif w.length() >= 4 and x.length() >= 4 and w.begins_with(x): best = maxf(best, full * 0.7)
		elif w.length() >= 4 and x.contains(w): best = maxf(best, full * 0.4)
		elif loose and w.length() >= 4 and absi(x.length() - w.length()) <= 2 and x.similarity(w) > 0.5: best = maxf(best, full * 0.5 * x.similarity(w))
	return best


# --- finding things on the screen -------------------------------------------------------

static func locate(hud: Hud, name_: String) -> Control:
	if name_.begins_with("text:"): return _button(hud._dock, name_.trim_prefix("text:"))
	if name_.begins_with("head:"): return _line(hud._dock, name_.trim_prefix("head:"))
	return _marked(hud, name_)


static func _marked(n: Node, id: String) -> Control:
	for c in n.get_children():
		if c is GuideHand or (c is Control and not (c as Control).visible): continue
		if c is Control and c.get_meta("guide", "") == id: return c
		var x := _marked(c, id)
		if x != null: return x
	return null


## The first usable button whose words begin like this; one that cannot be pressed now only when there is no other.
## The button with just these words, else the first that begins with them. One that can be pressed goes first.
static func _button(root: Node, text: String) -> Control:
	var best: Control = null
	var rank := 0
	for n: Node in root.find_children("*", "BaseButton", true, false):
		var b := n as Button
		if b == null or not b.is_visible_in_tree() or not b.text.begins_with(text): continue
		var r := (2 if b.text == text else 1) + (2 if not b.disabled else 0)
		if r > rank:
			best = b
			rank = r
	return best


static func _line(root: Node, text: String) -> Control:
	for l: Node in root.find_children("*", "Label", true, false):
		if (l as Label).is_visible_in_tree() and (l as Label).text.begins_with(text): return l
	return null


## A place of the battlefield as a rectangle on the screen.
static func world_rect(hud: Hud, place: String) -> Rect2:
	var f := hud.field
	var p := Vector3(-17.5, 1.5, 0)
	var r := 74.0
	match place:
		"palace":
			p = Vector3(-26.0, 3.5, 0)
			r = 110.0
		"squad":
			var mine := Game.sim.fighters.filter(func(x: SimUnits.Fighter) -> bool: return x.alive)
			if not mine.is_empty(): p = Vector3(mine[0].pos.x, 0.8, mine[0].pos.y)
			r = 46.0
		"road": p = Vector3(6, 0, 0)
		"plot":
			if Game.sim.routes.size() > 0: p = Vector3(Game.sim.routes[0].plots[0].x, 0.5, Game.sim.routes[0].plots[0].y)
			r = 50.0
	var at := f.cam.on_screen(p)
	return Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0)


## What the hand shows for a lesson of the corner card.
static func lesson_steps(i: int, c: Dictionary) -> Array:
	match i:
		0: return [{"say": "These are your fighters. They fight without orders.", "at": "world:squad"}, {"say": "Every fallen enemy drops Coins.", "at": "res_coins", "look": true}]
		1: return [{"page": "fighters", "say": "Press this to buy a level.", "at": "text:Level", "else": "You need a few more Coins. Let them fight for a moment."}]
		2: return [{"say": "The wave you are on. When the bar is full, it is beaten.", "at": "wave", "look": true}, {"say": "Press this to go on.", "at": "next"}]
		3: return [{"page": "fighters", "say": "Press this to hire the archer.", "at": "text:Recruit", "else": "You need a few more Coins for the archer."}]
		4: return [{"say": "Press this while enemies are on the road.", "at": "skill_star"}]
		5: return [{"page": "upgrades", "say": "Buy any upgrade.", "at": "text:Buy", "else": "You need a few more Coins."}]
		6: return [{"say": "Switch it on here.", "at": "auto"}]
		7: return topic("build").steps if Game.build.plots_open() > 0 else [{"page": "fighters", "say": "Until the first plot opens, spend your Coins on levels.", "at": "text:Level", "else": "You need a few more Coins."}]
		8: return [{"say": "The boss stands on wave 10. Its name and health appear here.", "at": "wave", "look": true}, {"say": "Keep Falling Star ready for it.", "at": "skill_star", "look": true}]
	return [{"page": c.screen, "say": c.text}] if not str(c.get("screen", "")).is_empty() else []
