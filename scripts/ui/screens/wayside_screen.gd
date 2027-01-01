extends Screen
## The visitor by the gate, what earlier ones left behind and who was met so far.


func _init() -> void:
	setup("Visitors", "nav_modes")


func start() -> void:
	watch(Events.wayside_changed)
	watch(Events.wave_completed, 1)


func build() -> void:
	var ws := Game.wayside
	if not ws.open():
		note("From wave %d on, people come along the road and stop at the gate." % int(Content.wayside.first))
		return
	var p := ws.offer()
	if p.is_empty():
		note("Nobody is waiting. The next visitor comes around wave %s of this run." % NumberFormat.group(int(Game.state.wayside.get("next", Game.state.best_wave + 1))))
	else: _offer(p)
	if ws.bonds().size() > 0: section("What visitors left behind")
	for b: Dictionary in ws.bonds():
		var c := ws.choice_of(b)
		var k := UI.card(UI.GOOD, UI.GREEN, 9)
		body.add_child(k)
		var h := UI.hbox(10)
		k.add_child(h)
		h.add_child(UI.icon("portraits/WAY-" + str(b.id), 48))
		var v := UI.vbox(0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		v.add_child(UI.label(c.name, 20, null, true))
		v.add_child(UI.para(Content.text_mods(c.mods), 17, UI.soft()))
		h.add_child(UI.chip("%d wave%s left" % [int(b.left), "" if int(b.left) == 1 else "s"], UI.GREEN))
	var met: Dictionary = Game.state.wayside.get("met", {})
	section("Met so far: %d of %d" % [met.size(), Content.people.size()])
	var g := UI.grid(4, 8, 8)
	body.add_child(g)
	for id: String in Content.people:
		var known := met.has(id)
		var v := UI.vbox(2)
		g.add_child(v)
		var f := UI.icon("portraits/WAY-" + id, 84, null if known else Color(0, 0, 0, 0.35))
		f.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(f)
		var l := UI.para(Content.people[id].name if known else "Not met yet", 16, UI.soft())
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size.x = 134
		v.add_child(l)
	note("What visitors left behind ends with a Rebirth. Automation can take the careful choice for you.")


func _offer(p: Dictionary) -> void:
	var ws := Game.wayside
	var c := UI.card(UI.WARM, UI.TERRA, 14)
	body.add_child(c)
	var h := UI.hbox(14)
	c.add_child(h)
	h.add_child(UI.icon("portraits/WAY-" + str(p.id), 132))
	var v := UI.vbox(4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(UI.head(p.name, 26))
	v.add_child(UI.para(p.text, 19))
	for i in p.choices.size():
		var o: Dictionary = p.choices[i]
		var k := UI.card(UI.CARD, UI.LINE, 11)
		body.add_child(k)
		var r := UI.hbox(10)
		k.add_child(r)
		var t := UI.vbox(3)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(t)
		t.add_child(UI.label(o.name, 21, null, true))
		var w := ws.words(o)
		if not w.is_empty(): t.add_child(UI.para(w, 18, UI.soft()))
		var got := ws.gain(o)
		if not got.is_empty():
			var gh := UI.hbox(6)
			t.add_child(gh)
			gh.add_child(UI.label("You get" if not o.has("chance") else "If you win", 17, UI.soft()))
			for m: String in got:
				gh.add_child(UI.icon(m, 24))
				gh.add_child(UI.label(UI.num(got[m]), 18, null, true))
		var take := func() -> void:
			if ws.take(i): Audio.play("claim")
		if ws.price(o).is_empty():
			var b := UI.button("Choose", take, "Green")
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			r.add_child(b)
		else: t.add_child(price_button("Choose", func() -> Dictionary: return ws.price(o), take))
	note("There is no hurry. The visitor stays until the next one arrives, and the battle goes on.")
