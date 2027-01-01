extends Screen
## Journeys: teams on the road, questions they ask, regions to choose from, the team page and the cabinet of finds.

static var view := "Journeys"
static var how := "steady"
var region := ""
var team: Array = []
var _shown := ""


func _init() -> void:
	setup("Expeditions", "nav_modes")


func start() -> void:
	watch(Events.formation_changed)


func build() -> void:
	bar.add_child(tabs(["Journeys", "Cabinet"], view, func(n: String) -> void:
		view = n
		region = ""
		to_top()
		rebuild()))
	if view == "Cabinet":
		_cabinet()
		return
	var tr := Game.trips
	if tr.teams() > 0 or not Game.state.expeditions.is_empty():
		var away := UI.label("", 18, UI.soft())
		bar.add_child(away)
		live(func() -> void:
			var r: Dictionary = Game.state.journeys.get("rest", {})
			UI.set_text(away, "Teams away: %d of %d%s" % [Game.state.expeditions.size(), tr.teams(), "  ·  resting: %d" % r.size() if not r.is_empty() else ""]))
	if region.is_empty():
		for i in Game.state.expeditions.size(): _away(i, Game.state.expeditions[i])
	_shown = _news()
	live(func() -> void: if _news() != _shown: rebuild())
	if tr.teams() == 0:
		note("Expeditions need the Expedition Gate (Outpost, wave %d)." % int(Content.hq.expedition_gate.unlock))
		if Game.build.hq_unlocked("expedition_gate"): body.add_child(UI.button("Open the Outpost", func() -> void: Events.open_screen.emit("headquarters", null), "Green"))
		return
	if region.is_empty(): _regions()
	else: _team()


## Changes when a team meets something or comes home.
func _news() -> String:
	return ",".join(Game.state.expeditions.map(func(e: Dictionary) -> String: return "%d:%s" % [Game.trips.open_events(e).size(), float(e.left) <= 0.0]))


# --- on the road -----------------------------------------------------------------------------

func _away(i: int, e: Dictionary) -> void:
	var tr := Game.trips
	var asks := tr.open_events(e)
	var c := UI.card(UI.WARM if not asks.is_empty() else UI.GOOD, UI.GOLD if not asks.is_empty() else UI.GREEN, 10)
	body.add_child(c)
	var v := UI.vbox(6)
	c.add_child(v)
	var h := UI.hbox(8)
	v.add_child(h)
	h.add_child(UI.label(ExpeditionService.region(e.region).name, 21, null, true))
	h.add_child(UI.chip(ExpeditionService.pace(e.get("pace", "steady")).name))
	h.add_child(UI.gap())
	var l := UI.label("", 18)
	h.add_child(l)
	var b := UI.button("Collect", func() -> void: _collect(i), "Green")
	h.add_child(b)
	h.add_child(UI.button("Recall", func() -> void: Dialog.confirm(get_tree().current_scene.ui, "Recall this team?", "They come home at once, without rewards.", "Recall", func() -> void: tr.recall(i), "Terra", true), "Flat"))
	var road := UI.hbox(8)
	v.add_child(road)
	for f: String in e.team: road.add_child(UI.tip(UI.face(f, 40), Content.fighters[f].name))
	var strip := RouteStrip.new(e)
	road.add_child(strip)
	live(func() -> void:
		strip.queue_redraw()
		b.visible = float(e.left) <= 0.0
		UI.set_text(l, "" if b.visible else NumberFormat.duration(e.left)))
	for x: Dictionary in asks: _ask(v, e, x)
	for x: Dictionary in e.get("events", []): if int(x.pick) >= 0: _told(v, x)


func _ask(v: Container, e: Dictionary, x: Dictionary) -> void:
	var d := ExpeditionService.event(x.id)
	v.add_child(HSeparator.new())
	v.add_child(UI.label(d.name, 20, null, true))
	v.add_child(UI.para(d.text, 19))
	for n in d.choices.size():
		var ch: Dictionary = d.choices[n]
		var who := Game.trips.helper(e.team, ch)
		var h := UI.hbox(8)
		v.add_child(h)
		var b := UI.button(ch.text, func() -> void:
			var o := Game.trips.answer(e, x, n)
			if o.is_empty(): return
			Audio.play("claim" if o.good else "deny")
			rebuild(), "Green" if not who.is_empty() else "")
		b.custom_minimum_size.x = 250
		var gain := _effects(ch.good.get("fx", {}))
		var loss := _effects(ch.get("bad", {}).get("fx", {}))
		b.tooltip_text = "If it goes well: %s." % (gain if not gain.is_empty() else "nothing changes")
		if ch.has("bad"): b.tooltip_text += "\nIf it does not: %s." % (loss if not loss.is_empty() else "nothing changes")
		h.add_child(b)
		var p := Game.trips.chance(e, ch)
		var t := "certain" if p >= 1.0 else NumberFormat.percent(p, 0)
		var line := UI.para("%s%s" % [t, ", %s helps" % Content.fighters[who].name if not who.is_empty() else (", easier with %s" % _names(ch.want) if ch.has("want") else "")], 17, UI.soft())
		line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(line)
	v.add_child(UI.para("Without an answer the team decides for itself when it comes home.", 16, UI.soft()))


func _told(v: Container, x: Dictionary) -> void:
	var o := ExpeditionService.outcome(x)
	var fx := _effects(o.get("fx", {}))
	v.add_child(UI.para("%s: %s%s" % [ExpeditionService.event(x.id).name, o.text, " (%s)" % fx if not fx.is_empty() else ""], 17, UI.GREEN if x.good else UI.TERRA))


static func _effects(fx: Dictionary) -> String:
	var out := PackedStringArray()
	for k: String in fx:
		var n := float(fx[k])
		var sign := "+" if n >= 0.0 else "−"
		match k:
			"haul": out.append("rewards %s%s" % [sign, NumberFormat.percent(absf(n), 0)])
			"find": out.append("chance of a find %s%s" % [sign, NumberFormat.percent(absf(n), 0)])
			"tired": out.append("one traveller tired")
			"chart": out.append("counts as another journey for the chart")
	return ", ".join(out)


static func _names(want: Array) -> String:
	return " or ".join(want.map(func(w: String) -> String: return w.replace("_", " ").capitalize()))


func _collect(i: int) -> void:
	var r := Game.trips.collect(i)
	if r.is_empty(): return
	Audio.play("claim")
	var d := Dialog.open(get_tree().current_scene.ui, ExpeditionService.region(r.region).name, 680)
	for x: Dictionary in r.events: _told(d.content, x)
	Dialog.reward_lines(d.content, r.rewards)
	if not (r.item as Dictionary).is_empty(): d.content.add_child(UI.label("Gear: %s (%s)" % [r.item.name, Content.items.rarities[r.item.rarity].name], 21, UI.GREEN, true))
	if not (r.find as Dictionary).is_empty():
		var x: Dictionary = Content.journey_finds[r.find.id]
		var h := UI.hbox(12)
		d.content.add_child(h)
		h.add_child(UI.icon(x.id, 72))
		var v := UI.vbox(2)
		h.add_child(v)
		v.add_child(UI.label(("New for the cabinet: %s" if r.find.fresh else "Another %s") % x.name, 21, UI.GREEN, true))
		v.add_child(UI.para(x.text if r.find.fresh else "Traded for %s." % EconomyService.cost_text({"relic_fragments": r.find.trade}), 18, UI.soft()))
	if r.chart > 0: d.content.add_child(UI.para("The chart of this region reaches step %d: richer journeys, fewer dangers." % r.chart, 19, UI.GREEN))
	for f: String in r.weary: d.content.add_child(UI.para("%s is tired and stays home for %s. The battle does not mind." % [Content.fighters[f].name, NumberFormat.duration(Game.trips.rests(f))], 18, UI.TERRA))
	d.add_button("Good", Callable(), "Green")
	Events.formation_changed.emit()


# --- regions ---------------------------------------------------------------------------------

func _regions() -> void:
	section("Regions")
	var shut := 0
	for r: Dictionary in Content.mode_data.regions:
		var open := Game.state.best_wave_ever + 1 >= int(r.wave)
		if not open:
			shut += 1
			if shut > 2: continue
		var c := UI.card(UI.CARD if open else UI.DEEP, UI.LINE, 10)
		body.add_child(c)
		var h := UI.hbox(10)
		c.add_child(h)
		var v := UI.vbox(3)
		h.add_child(v)
		v.add_child(UI.label(r.name, 21, null, true))
		v.add_child(UI.para(r.text, 18, UI.soft()))
		v.add_child(UI.para("%s  ·  suits: %s  ·  brings about %s" % [NumberFormat.duration(Game.trips.seconds(r.id)), r.role, EconomyService.cost_text(Game.trips.rewards(r.id, 1.0))], 18))
		if open: v.add_child(UI.para(_chart_text(r.id), 17, UI.soft()))
		for x: Dictionary in Game.trips.finds_of(r.id): h.add_child(_find_icon(x, 40))
		if open: h.add_child(UI.button("Choose team", func() -> void:
			region = r.id
			team = []
			to_top()
			rebuild(), "Green"))
		else: h.add_child(UI.label("Wave %s" % NumberFormat.group(int(r.wave)), 19, UI.soft()))
	if shut > 2: note("%d more regions lie farther along the road." % (shut - 2))


func _chart_text(id: String) -> String:
	var tr := Game.trips
	var n := tr.chart_next(id)
	var step := tr.chart(id)
	var t := "Charted %d of %d" % [step, Content.journey_data.charts.size()]
	if step > 0: t += " (rewards +%s, danger −%s)" % [NumberFormat.percent(float(Content.journey_data.chart_reward) * step, 0), NumberFormat.percent(float(Content.journey_data.chart_safety) * step, 0)]
	return t + (". Next step at %d journeys, %d so far." % [n, tr.walked(id)] if n > 0 else ".")


func _find_icon(x: Dictionary, px: int) -> Control:
	var has := Game.trips.held(x.id) > 0
	return UI.tip(UI.icon(x.id, px, null if has else Color(UI.INK, 0.0).lerp(Color(0, 0, 0, 0.22), 1.0)), "%s\n%s" % [x.name, x.text] if has else "Something for the cabinet is still out there.")


# --- a new team ------------------------------------------------------------------------------

func _team() -> void:
	var tr := Game.trips
	var r := ExpeditionService.region(region)
	section("Team for " + str(r.name))
	note("Pick up to %d. A %s counts for half again. Fighters on the field leave it for the journey." % [tr.team_size(), r.role])
	note("This land often calls for: %s." % _calls(r.land))
	var paces := UI.hbox(6)
	body.add_child(paces)
	for p: Dictionary in Content.journey_data.paces:
		var b := UI.button(p.name, func() -> void:
			how = p.id
			rebuild(), "On" if p.id == how else "")
		b.tooltip_text = p.text
		paces.add_child(b)
	paces.add_child(UI.para(ExpeditionService.pace(how).text, 18, UI.soft()))
	var pw := tr.team_power(region, team)
	var h := UI.hbox(10)
	body.add_child(h)
	h.add_child(UI.label("Strength %s" % NumberFormat.percent(pw, 0), 21, UI.GREEN if pw >= 1.0 else UI.TERRA, true))
	var pb := UI.bar(UI.GREEN if pw >= 1.0 else UI.TERRA, 14)
	pb.value = minf(1.0, pw)
	h.add_child(pb)
	body.add_child(UI.para("Expected: %s. Back in %s. Chance of a find: %s." % [EconomyService.cost_text(tr.rewards(region, pw, how)), NumberFormat.duration(tr.seconds(region, how)), NumberFormat.percent(tr.find_chance(region, how), 0)], 19))
	var a := UI.hbox(8)
	body.add_child(a)
	a.add_child(UI.button("Back", func() -> void:
		region = ""
		rebuild()))
	a.add_child(UI.button("Best of the reserve", func() -> void:
		team = tr.best_team(region)
		rebuild()))
	var go := UI.button("Send", func() -> void:
		var err := tr.send(region, team, how)
		if err.is_empty():
			region = ""
			Audio.play("recruit")
			to_top()
			rebuild()
		else: Events.toast.emit(err, "warn"), "Terra")
	go.disabled = team.is_empty() or Game.state.expeditions.size() >= tr.teams()
	if Game.state.expeditions.size() >= tr.teams(): go.tooltip_text = "Every expedition team is away."
	a.add_child(go)
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 8)
	f.add_theme_constant_override("v_separation", 8)
	body.add_child(f)
	# the strongest helpers first; the field and those who rest come last
	var base := tr.mentor_level()
	var worth := {}
	for id: String in Game.state.fighters: worth[id] = tr.fighter_power(r, id, base)
	var by := func(x: String, y: String) -> bool: return worth[x] > worth[y]
	var idle: Array = Game.fighters.reserve().filter(func(x: String) -> bool: return tr.at_home(x) and not x in team)
	idle.sort_custom(by)
	var field: Array = Game.fighters.deployed().filter(func(x: String) -> bool: return tr.at_home(x) and not x in team)
	var weary: Array = Game.state.fighters.keys().filter(func(x: String) -> bool: return tr.rests(x) > 0.0)
	for id: String in team + idle.slice(0, 36) + field + weary: f.add_child(_pick(id, r))


func _pick(id: String, r: Dictionary) -> Button:
	var d: Dictionary = Content.fighters[id]
	var x := Button.new()
	x.theme_type_variation = "OnButton" if id in team else "RailButton"
	Motion.wire(x)
	x.custom_minimum_size = Vector2(84, 84)
	var rest := Game.trips.rests(id)
	x.disabled = rest > 0.0
	x.tooltip_text = "%s (%s)%s%s%s" % [d.name, d.role, "\nSuits this region" if Game.trips.suits(r, id) else "", "\nOn the field" if Game.fighters.position_of(id).x >= 0 else "", "\nRests for %s" % NumberFormat.duration(rest) if rest > 0.0 else ""]
	var i := UI.face(id, 74)
	i.position = Vector2(5, 5)
	if x.disabled: i.modulate.a = 0.35
	x.add_child(i)
	x.pressed.connect(func() -> void:
		if id in team: team.erase(id)
		elif team.size() < Game.trips.team_size(): team.append(id)
		rebuild())
	return x


## The four families that the events of a land ask for most.
func _calls(land: String) -> String:
	var n := {}
	for e: Dictionary in Content.journey_data.events:
		if e.has("lands") and not land in e.lands: continue
		for c: Dictionary in e.choices:
			for w: String in c.get("want", []): n[w] = n.get(w, 0) + (3 if e.has("lands") else 1)
	var l := n.keys()
	l.sort_custom(func(a: String, b: String) -> bool: return n[a] > n[b] or n[a] == n[b] and a < b)
	return ", ".join(l.slice(0, 4).map(func(w: String) -> String: return w.replace("_", " ").capitalize()))


# --- the cabinet -----------------------------------------------------------------------------

func _cabinet() -> void:
	var tr := Game.trips
	note("Every region hides two things. %d of %d stand in the cabinet." % [tr.total_finds(), Content.journey_data.finds.size()])
	for l: Dictionary in Content.journey_data.lands:
		var n := tr.land_held(l.id)
		var c := UI.card(UI.GOOD if n >= 6 else UI.CARD, UI.GREEN if n >= 6 else UI.LINE, 12)
		body.add_child(c)
		var v := UI.vbox(6)
		c.add_child(v)
		var h := UI.hbox(8)
		v.add_child(h)
		h.add_child(UI.label(l.name, 22, null, true))
		h.add_child(UI.gap())
		h.add_child(UI.label("%d of 6" % n, 19, UI.soft()))
		v.add_child(UI.para(l.text, 18, UI.soft()))
		for i in Content.journey_data.steps.size():
			var need := int(Content.journey_data.steps[i])
			v.add_child(UI.para("%d finds: %s%s" % [need, Content.text_mods(l.bonus[i]), " (awake)" if n >= need else ""], 18, UI.GREEN if n >= need else UI.soft()))
		var g := UI.grid(2, 14, 8)
		v.add_child(g)
		for x: Dictionary in tr.land_finds(l.id):
			var has := tr.held(x.id) > 0
			var r := ExpeditionService.region(x.region)
			var row := UI.hbox(8)
			row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			g.add_child(row)
			row.add_child(_find_icon(x, 60))
			var t := UI.vbox(0)
			t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(t)
			t.add_child(UI.para(x.name if has else "Not found yet", 18, null if has else UI.soft()))
			t.add_child(UI.para(x.text if has else "%s, from wave %s" % [r.name, NumberFormat.group(int(r.wave))], 16, UI.soft()))
