extends Screen
## Turning points, achievements, codex and help.

static var kind := "Enemies"


func _init() -> void:
	setup("Journal", "nav_journal")


func start() -> void:
	watch(Events.achievement_unlocked, 1)
	watch(Events.milestone_reached, 1)
	if not only.is_empty(): setup_title({"Goals": "Achievements"}.get(only, only))


func build() -> void:
	match only if not only.is_empty() else "Journal":
		"Journal": _road()
		"Goals": _goals()
		"Codex": _codex()
		"Help": _help()


## The turning points of the road: what was reached, what it opened and what comes next.
func _road() -> void:
	var s := Game.state
	var nx := Game.milestones.next()
	note("Best wave: %s. %d of %d turning points reached." % [NumberFormat.group(s.best_wave_ever), s.milestones.size(), Content.milestones.size()])
	if not nx.is_empty():
		var p := UI.bar(UI.GOLD, 12)
		p.value = s.best_wave_ever / float(nx.wave)
		body.add_child(p)
	for m: Dictionary in Content.milestones:
		var got := s.milestones.has(m.id)
		var c := UI.card(UI.GOOD if got else (UI.CARD if m == nx else UI.DEEP), UI.GREEN if got else (UI.TERRA if m == nx else UI.LINE), 10)
		body.add_child(c)
		var h := UI.hbox(12)
		c.add_child(h)
		var w := UI.head(NumberFormat.group(int(m.wave)), 24)
		w.custom_minimum_size.x = 92
		h.add_child(w)
		var v := UI.vbox(1)
		h.add_child(v)
		v.add_child(UI.label(m.name, 20, null, true))
		v.add_child(UI.para(m.text, 18, UI.soft()))
		var r := PackedStringArray()
		for k: String in m.rewards: r.append("%s %s" % [NumberFormat.group(int(m.rewards[k])), Content.currency_name(k, str(int(m.rewards[k])))])
		v.add_child(UI.para(("Received: " if got else "Reward: ") + ", ".join(r), 17, UI.GREEN if got else UI.soft()))


func _goals() -> void:
	var s := Game.state
	bar.add_child(UI.label("%d of %d achieved" % [s.achievements.size(), Content.achievements.size()], 18, UI.soft()))
	if s.titles.size() > 0:
		var h := UI.hbox(8)
		h.add_child(UI.label("Title", 19, UI.soft()))
		var o := OptionButton.new()
		o.add_item("None")
		for t: String in s.titles: o.add_item(t)
		o.selected = s.titles.find(s.title) + 1
		o.item_selected.connect(func(i: int) -> void: s.title = "" if i == 0 else s.titles[i - 1])
		h.add_child(o)
		body.add_child(h)
	var list := Content.achievements.duplicate()
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var da := s.achievements.has(a.id)
		var db := s.achievements.has(b.id)
		return Game.achievements.progress(a) > Game.achievements.progress(b) if da == db else db)
	for a: Dictionary in list:
		var got := s.achievements.has(a.id)
		var c := UI.card(UI.GOOD if got else UI.CARD, UI.GREEN if got else UI.LINE, 9)
		body.add_child(c)
		var h := UI.hbox(10)
		c.add_child(h)
		h.add_child(UI.icon("g_star", 30, UI.GOLD if got else UI.LINE))
		var v := UI.vbox(1)
		h.add_child(v)
		v.add_child(UI.label(a.name, 20, null, true))
		v.add_child(UI.para(a.text, 18, UI.soft()))
		if not got:
			var p := UI.bar(UI.GOLD, 9)
			v.add_child(p)
			live(func() -> void: p.value = Game.achievements.progress(a))
		var r := UI.label(AchievementService.reward_text(a), 17, UI.GREEN if got else UI.soft())
		r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		r.custom_minimum_size.x = 150
		r.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		h.add_child(r)


func _codex() -> void:
	bar.add_child(tabs(["Enemies", "Bosses", "Fighters", "Realms"], kind, func(n: String) -> void:
		kind = n
		to_top()
		rebuild()))
	var seen := Game.state.codex
	if kind == "Realms":
		for i in Content.realms.size():
			var r: Dictionary = Content.realms[i]
			var open := Game.state.best_wave_ever >= i * Content.waves_per_realm
			var c := UI.card(Color(r.ground).lightened(0.45) if open else UI.DEEP, UI.LINE, 12)
			var v := UI.vbox(1)
			c.add_child(v)
			v.add_child(UI.head(r.name if open else "Unknown realm", 23))
			v.add_child(UI.para((r.motto if not (r.motto as String).is_empty() else "No one has written anything here.") if open else "Reach wave %d." % (i * Content.waves_per_realm + 1), 18))
			if open: v.add_child(UI.label("Waves %d to %s" % [i * Content.waves_per_realm + 1, str((i + 1) * Content.waves_per_realm)], 18, UI.soft()))
			body.add_child(c)
		return
	if kind == "Fighters":
		_origins()
		return
	var src: Dictionary = {"Enemies": Content.enemies, "Bosses": Content.bosses}[kind]
	var ids: Array = src.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return int(src[a].get("from", 0)) < int(src[b].get("from", 0)) if src[a].get("from", 0) != src[b].get("from", 0) else a < b)
	note("%d of %d met. Every defeat teaches the outpost: %d of %d field notes learned here, each worth %d%% more damage of fighters against that kind." % [
		ids.filter(func(i: String) -> bool: return seen.has(i)).size(), ids.size(), ids.reduce(func(n: int, i: String) -> int: return n + Game.notes.rank(i), 0), 5 * ids.size(), 2 if kind == "Bosses" else 1])
	for id: String in ids:
		var d: Dictionary = src[id]
		var open := seen.has(id)
		var c := UI.card(UI.CARD if open else UI.DEEP, UI.LINE, 10)
		body.add_child(c)
		var h := UI.hbox(12)
		c.add_child(h)
		var pic := UI.face(id, 84 if open else 52)
		if not open: pic.modulate = Color(0.25, 0.18, 0.13, 0.7)
		h.add_child(pic)
		var v := UI.vbox(2)
		h.add_child(v)
		if not open:
			v.add_child(UI.label("Not met yet", 20, UI.soft()))
			if int(d.get("from", 1)) > maxi(200, Game.state.best_wave_ever): v.add_child(UI.label("Walks the road from wave %s on" % NumberFormat.group(int(d.from)), 17, UI.soft()))
			continue
		var top := UI.hbox(8)
		v.add_child(top)
		top.add_child(UI.label(d.name, 21, null, true))
		top.add_child(UI.gap())
		if d.get("elite", false): top.add_child(UI.chip("Elite", UI.TERRA))
		match kind:
			"Enemies":
				v.add_child(UI.para("%s %s" % [d.text, d.teach], 18, UI.soft()))
				v.add_child(UI.label("%s · %s · armour %d%s" % [d.archetype, d.element, int(d.armour), _resist(d.resist)], 17))
			"Bosses":
				v.add_child(UI.para("%s. Answer with: %s" % [d.lesson, d.counter], 18, UI.soft()))
				v.add_child(UI.label("%s · %d phases%s" % [d.element, d.phases.size(), _resist(d.resist)], 17))
		_notes(v, id)


## Defeats of one kind, the notes learned from them and where it lives.
func _notes(v: VBoxContainer, id: String) -> void:
	var b := Game.notes
	v.add_child(UI.label("Lives in: " + ", ".join(BestiaryService.homes(id)), 16, UI.soft()))
	(v.get_child(-1) as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var h := UI.hbox(4)
	v.add_child(h)
	for i in 5: h.add_child(UI.icon("g_star", 18, UI.GOLD if i < b.rank(id) else UI.LINE))
	var l := UI.label("", 17)
	h.add_child(l)
	var p := UI.bar(UI.GOLD, 7)
	v.add_child(p)
	live(func() -> void:
		var to := b.next_at(id)
		UI.set_text(l, "%s defeated%s%s" % [NumberFormat.group(b.count(id)), "  ·  +%d%% damage" % roundi(b.bonus(id) * 100.0) if b.rank(id) > 0 else "", "  ·  next note at " + NumberFormat.group(to) if to > 0 else "  ·  nothing left to learn"])
		p.value = b.count(id) / float(to) if to > 0 else 1.0)


## Fighters by origin: how many were met, and the way to their list.
func _origins() -> void:
	var met := {}
	var all := {}
	var reach := Game.state.best_wave_ever + 1
	for id: String in Content.fighter_order:
		var fa: String = Content.fighters[id].faction
		all[fa] = int(all.get(fa, 0)) + 1
		if Game.state.fighters.has(id): met[fa] = int(met.get(fa, 0)) + 1
	note("%d of %s fighters recruited." % [Game.state.fighters.size(), NumberFormat.group(Content.fighters.size())])
	for fa: String in Content.factions:
		var f: Dictionary = Content.factions[fa]
		var first := 1 << 40
		var faces: Array = []
		for id: String in Content.fighter_order:
			if Content.fighters[id].faction == fa:
				first = mini(first, int(Content.fighters[id].wave))
				if Game.state.fighters.has(id) and faces.size() < 6: faces.append(id)
		var open := reach >= first
		var c := UI.card(UI.CARD if open else UI.DEEP, UI.LINE, 10)
		body.add_child(c)
		var v := UI.vbox(3)
		c.add_child(v)
		var h := UI.hbox(8)
		v.add_child(h)
		h.add_child(UI.head(f.name if open else "Unknown origin", 22))
		h.add_child(UI.gap())
		h.add_child(UI.label("%d of %d" % [int(met.get(fa, 0)), all[fa]], 19, UI.soft()))
		if not open:
			v.add_child(UI.label("The first of them joins at wave %s" % NumberFormat.group(first), 17, UI.soft()))
			continue
		v.add_child(UI.para(f.text, 18, UI.soft()))
		var p := UI.bar(UI.GOLD, 8)
		p.value = int(met.get(fa, 0)) / float(all[fa])
		v.add_child(p)
		var row := UI.hbox(4)
		v.add_child(row)
		for id: String in faces: row.add_child(UI.face(id, 48))
		row.add_child(UI.gap())
		row.add_child(UI.button("Show", func() -> void: Events.open_screen.emit("fighters", {"faction": fa})))


static func _resist(r: Dictionary) -> String:
	var t := ""
	for k: String in r: t += " · %s %s" % ["resists" if float(r[k]) > 0.0 else "weak to", k]
	return t


func _help() -> void:
	for x: Array in [["The goal", "Enemies walk the road to your gate. Fighters stop them. Clear waves, grow stronger, go farther. Every tenth wave brings a boss."],
			["Losing", "If the gate falls you go back one wave and keep everything. Raise levels, buy upgrades, change the formation, then press Next wave."],
			["Rows", "The front row holds enemies in place. Middle and back rows attack over them. Put sturdy fighters in front."],
			["Damage and armour", "Armour reduces physical hits, never by more than 75%. Magic ignores armour, but enemies may resist its element. The Codex lists who resists what."],
			["Levels", "Levels multiply power. Levels 10, 25, 50, 100 and every 50 after that double it."],
			["Bosses", "Red circles show where a heavy blow will land. A boss that stands too long becomes enraged. Click an enemy to make fighters with the Marked policy focus it."],
			["While you are away", "The outpost earns Coins at part of your average rate, up to a limit. Research, mining and expeditions continue in full."],
			["Lanes", "The second road opens at wave 31, the third at wave 71. Fighters guard only the lane they stand in. Press Z, X or C to work on a lane."],
			["Battle speed", "Faster speeds are bought once with Coins and kept through every reset. 4× and above also need a best wave. The battle itself is the same at every speed."],
			["The long road", "After wave 200 the realms return, changed. Waves your squad sweeps aside count for several at once. Enemies grow a little tougher than their pay suggests, so Rebirth and the upgrade ranks that open along the way matter. New activities open at the turning points listed in the Journal."],
			["Battle plans", "From wave 40 you can fight by a plan: for the back row, helpers, towers, coins, lanes, burning, healing, bosses, critical hits or relics. A plan always gives something up. Changing is free and counts from the next wave. From wave 60 boss waves may follow a plan of their own. Waves in the farther half of your road raise its rank."],
			["Skies", "From wave 51 some stretches of ten waves lie under a sky of their own: rain, fog, thunder and others. A sky makes some elements stronger and others weaker, and most change the fight. Battle > Battlefield shows the sky you are under and the next one, so you can arrange your squad for it."],
			["Field notes", "The outpost counts whom it defeats, from version 1.8.0 on. Every kind has five notes, and each note makes fighters a little stronger against that kind, for good. The Codex shows them, with what each enemy does and how to answer it."],
			["Titled elites", "From wave 220 most elites carry a title that says what is special about them, such as Swift or Twice-born. Battle names it before the wave comes. They leave materials for two."],
			["Relics", "Relics help one way and hurt another. From wave 120 on some change a rule of the battle. Two relics that know each other wake a bond when both are worn. More slots open at waves 500, 2,000 and 10,000, and with level 6 of the Relic Archive."],
			["Visitors", "From wave 25 people stop at the gate with an offer. The battle does not wait, and the visitor stays until the next one comes. What they leave behind lasts for a number of waves and ends with a Rebirth."],
			["Standing orders", "From wave 45 on you can write orders: a condition and an action. They use commander abilities, change plan, formation or speed, fall back after defeats, or begin a Rebirth. The first order from the top that fits counts, and what you had chosen yourself comes back afterwards. More orders open along the road."],
			["Expeditions", "Fighters without a place on the field can travel. Choose a pace: careful, steady or bold. On the way teams meet things and ask you what to do; the right fighter halves the danger, and an unanswered team decides for itself at the end. Tired travellers may fight, but stay home for a while. Every journey charts its region, and rare finds fill the cabinet, whose sets help the whole outpost."],
			["Tactics", "From wave 120 some waves follow a rule, named beside the wave number. Battle shows the next five. Warded enemies carry shields that elemental attacks break twice as fast. Attuned ones shrug off one element and fear another. Burning or poison stops Regrowth. While a captain leads, aim at elites. A Spearhead takes one lane, so leave none empty."],
			["Structures", "Attacking structures strike with part of the strength of your best fighter. Their levels and upgrades count in full up to three times that, then a little less each time. They support a squad and do not replace it."],
			["Master crafts", "From level 10 on every structure can learn one of two crafts, and at level 30 it masters it. A small standard beside the structure shows which one. You can also choose whom an attacking structure shoots at first."],
			["Upgrades far out", "After wave 200 new upgrade tiers open with the strength of the enemy, not with every twentieth wave. New fighters, levels and Rebirth carry you between them."],
			["Gear sets", "From wave 15,000 rare gear belongs to one of eight sets. Two, four and six pieces wake a bonus each. Retune moves a piece to another set."],
			["Mastery paths", "Fighters learn by fighting. Each follows one of six paths, shown on the fighter's page, with perks at mastery 5, 10, 15 and 20 and deeper ones from wave 15,000."],
			["Automation", "Research opens helpers that buy, build, evolve, forge and study for you. Each has its own switch, and a reserve they never touch."],
			["Profile and statistics", "Under Progress: your rank, your best runs, live rates of the last two minutes and the growth of this save. All of it stays on this computer."],
			["Themes", "Turning points on the road earn new looks for the interface. Choose one under System, Themes."],
			["A clear view", "Press H, or the crossed eye at the top, to hide everything but the village. The small eye, or H again, brings it back."],
			["Rebirth", "From wave 40 you can begin again with Renewal Seeds. Rebirth is worth it as soon as progress slows: the Renewal page shows how much stronger it makes everyone. Every seed you earn counts for that, even after you spend it. Waves you cleared before go by several at a time."],
			["Numbers", "K, M, B and T are thousand to trillion, then Qa, Qi, Sx, Sp, Oc, No and Dc. Settings offers scientific and other notations. Right-click a currency to copy the exact value."],
			["Fair play", "There is nothing to buy with real money, no advertising and no account. Your save stays on this computer."]]:
		section(x[0])
		body.add_child(UI.para(x[1], 20))
	body.add_child(UI.button("Show the lessons again", func() -> void:
		Game.state.tutorial = 0
		Game.state.tutorial_done = false
		Events.toast.emit("Lessons are back in the corner card", "info")))
