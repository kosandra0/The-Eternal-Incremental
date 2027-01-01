extends Screen
## What waits on the road: this wave, the next ones, the next boss and the rules that change the fight.


func _init() -> void:
	setup("Battlefield", "nav_formation")


func start() -> void:
	watch(Events.wave_started, 1)
	watch(Events.plan_changed)
	watch(Events.sky_changed)


func build() -> void:
	var s := Game.state
	var w := s.wave
	var b := Waves.band(w)
	var c := UI.card(Color(Content.realm_for(w).ground).lightened(0.5), UI.LINE, 14)
	body.add_child(c)
	var v := UI.vbox(4)
	c.add_child(v)
	v.add_child(UI.head("Wave %s · %s" % [NumberFormat.group(w), Waves.realm_name(w)], 25))
	var span := Waves.realm_span(w)
	v.add_child(UI.label("%s, waves %s to %s in this realm" % [b.name, NumberFormat.group(span.x), NumberFormat.group(span.y)], 18, UI.soft()))
	var p := UI.bar(UI.GOLD, 10)
	p.value = (w - span.x) / float(maxi(1, span.y - span.x))
	v.add_child(p)
	v.add_child(UI.label("Best wave this run %s, ever %s" % [NumberFormat.group(s.best_wave), NumberFormat.group(s.best_wave_ever)], 18))
	if int(b.stride) > 1:
		v.add_child(UI.para("Stride: a wave your squad sweeps aside counts for up to %d waves. It always stops at bosses and milestones, and every wave pays." % int(b.stride), 18, UI.soft()))
	if w < s.best_wave_ever:
		v.add_child(UI.para("Known road: up to wave %s your squad may clear several waves at once, up to the next boss." % NumberFormat.group(s.best_wave_ever), 18, UI.soft()))
	if Game.plans.any_known():
		var pl := UI.hbox(8)
		body.add_child(pl)
		var cur := Game.plans.current()
		pl.add_child(UI.label("Battle plan: %s" % cur.get("name", "none"), 20, null, true))
		var soon: String = Game.plans.wanted()
		if soon != Game.plans.active: pl.add_child(UI.label("Next wave: %s" % (Content.plans[soon].name if Content.plans.has(soon) else "none"), 18, UI.soft()))
		pl.add_child(UI.gap())
		pl.add_child(UI.button("Change", func() -> void: Events.open_screen.emit("plans", null)))
	_sky(w)
	section("Coming up")
	for i in 5: _row(w + i)
	var nb := Waves.next_boss(w)
	if nb > w + 4: _row(nb)
	section("Go back")
	note("Earlier waves are safe ground for earning. Your record never falls.")
	var h := UI.hbox(6)
	body.add_child(h)
	for d: int in [1, 5, 10, 25]:
		var x := UI.button("−%d" % d, func() -> void: Game.go_to_wave(s.wave - d))
		x.disabled = w - d < 1 or Game.mode != "main"
		h.add_child(x)
	var top := UI.button("To the front", func() -> void: Game.go_to_wave(s.best_wave + 1), "Green")
	top.disabled = w > s.best_wave or Game.mode != "main"
	h.add_child(top)


## The sky over this stretch, or the next one, so that squad and plan can be made ready for it.
func _sky(w: int) -> void:
	if Game.state.best_wave_ever + 1 < int(Content.sky_data.first): return
	var now := SkyService.of(w)
	var at := w if not now.is_empty() else SkyService.next_from(w)
	section("The sky")
	_sky_card(at, not now.is_empty())
	if not now.is_empty(): _sky_card(SkyService.next_from(w), false)


func _sky_card(at: int, here: bool) -> void:
	var s := SkyService.of(at)
	var span := SkyService.stretch(at)
	var c := UI.card(Color(s.light.fog).lerp(UI.CARD, 0.45 if here else 0.7), UI.LINE, 11)
	body.add_child(c)
	var v := UI.vbox(3)
	c.add_child(v)
	var h := UI.hbox(8)
	v.add_child(h)
	h.add_child(UI.label(s.name, 22, null, true))
	h.add_child(UI.gap())
	h.add_child(UI.chip("Until wave %s" % NumberFormat.group(span.y) if here else "Waves %s to %s" % [NumberFormat.group(span.x), NumberFormat.group(span.y)], UI.GREEN if here else UI.SOFT))
	if here: v.add_child(UI.para(s.text, 17, UI.soft()))
	v.add_child(UI.para(s.rule_text, 19))
	var ws := SkyService.words(s)
	v.add_child(UI.para("Damage by element: %s%s" % [ws[0], ("; " + ws[1]) if not ws[1].is_empty() else ""], 18, UI.soft()))
	var mine := {}
	for id: String in Game.fighters.deployed():
		if float(s.elements.get(Content.fighters[id].element, 1.0)) > 1.0: mine[id] = true
	v.add_child(UI.para("%d of your %d fighters on the field gain by it." % [mine.size(), Game.fighters.deployed().size()], 17, UI.soft()))


func _row(w: int) -> void:
	var boss := Content.boss_for(w)
	var c := UI.card(UI.CARD if boss.is_empty() else UI.WARM, UI.TERRA if not boss.is_empty() else UI.LINE, 8)
	body.add_child(c)
	var h := UI.hbox(8)
	c.add_child(h)
	var l := UI.label(NumberFormat.group(w), 21, null, true)
	l.custom_minimum_size.x = 66
	h.add_child(l)
	var pv := EncounterDirector.preview(w, Game.fighters.lanes_open())
	if not boss.is_empty(): h.add_child(UI.face(boss, 52))
	for id: String in pv.enemies:
		var x := UI.hbox(0)
		x.add_child(UI.tip(UI.face(id, 42), "%s\n%s" % [Content.enemies[id].name, Content.enemies[id].text]))
		x.add_child(UI.label("×%d" % pv.enemies[id], 16, UI.soft()))
		h.add_child(x)
	h.add_child(UI.gap())
	if not pv.title.is_empty(): h.add_child(UI.tip(UI.chip(pv.title.name, UI.GOLD), "Elites of this wave are called %s.\n%s" % [pv.title.name, pv.title.text]))
	var r := Waves.rule(w) if boss.is_empty() else Waves.boss_affix(w)
	if not r.is_empty():
		var ch := UI.chip(r.name, UI.TERRA)
		UI.tip(ch, r.text)
		h.add_child(ch)
