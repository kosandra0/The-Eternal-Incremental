extends Screen
## Timed research by branch, with a queue that keeps running while the game is closed.

static var br := ""


func _init() -> void:
	setup("Research", "nav_research")


func start() -> void:
	watch(Events.research_changed)
	watch(Events.headquarters_changed, 1)
	watch(Events.wave_completed, 1)


func build() -> void:
	var rs := Game.research
	if not rs.open():
		note("Research needs a place to happen.")
		body.add_child(UI.label("Build the Research Lodge in the Outpost" if Game.build.hq_unlocked("research_lodge") else "The Research Lodge opens at wave %d" % int(Content.hq.research_lodge.unlock), 21, null, true))
		if Game.build.hq_unlocked("research_lodge"): body.add_child(UI.button("Open the Outpost", func() -> void: Events.open_screen.emit("headquarters", null), "Green"))
		return
	if br.is_empty(): br = Content.research_branches[0].id
	var names := {}
	for b: Dictionary in Content.research_branches: names[b.name] = b.id
	bar.add_child(UI.label("Desks in use: %d of %d" % [Game.state.research_queue.size(), rs.desks()], 18, UI.soft()))
	for q: Dictionary in Game.state.research_queue:
		var c := UI.card(UI.GOOD, UI.GREEN, 9)
		bar.add_child(c)
		var h := UI.hbox(10)
		c.add_child(h)
		h.add_child(UI.label(Content.research[q.id].name, 20, null, true))
		var p := UI.bar(UI.BLUE, 14)
		h.add_child(p)
		var l := UI.label("", 19)
		h.add_child(l)
		live(func() -> void:
			p.value = 1.0 - float(q.left) / float(q.total)
			UI.set_text(l, NumberFormat.duration(maxf(0.0, q.left))))
		var x := UI.button("", func() -> void: rs.cancel(q.id), "Flat", "g_close")
		x.tooltip_text = "Stop and refund"
		h.add_child(x)
	var cur: String = names.find_key(br)
	bar.add_child(tabs(names.keys(), cur, func(n: String) -> void:
		br = names[n]
		to_top()
		rebuild()))
	for b: Dictionary in Content.research_branches:
		if b.id == br:
			for n: Dictionary in b.nodes: _node(n)


func _node(n: Dictionary) -> void:
	var rs := Game.research
	var lv := rs.level(n.id)
	var lock := rs.lock_reason(n.id)
	var full := lv >= int(n.max)
	var c := UI.card(UI.CARD if lock.is_empty() or full else UI.DEEP, UI.GREEN if full else UI.LINE, 10)
	body.add_child(c)
	var v := UI.vbox(3)
	c.add_child(v)
	var h := UI.hbox(8)
	v.add_child(h)
	h.add_child(UI.label(n.name, 21, null, true))
	h.add_child(UI.label("%d / %d" % [lv, int(n.max)], 18, UI.soft()))
	v.add_child(UI.para(n.text, 18, UI.soft()))
	if full:
		return
	if not lock.is_empty():
		var r := UI.hbox(6)
		r.add_child(UI.icon("g_lock", 20, UI.SOFT))
		r.add_child(UI.label(lock, 18, UI.soft()))
		v.add_child(r)
		return
	if not rs.running(n.id).is_empty():
		v.add_child(UI.label("In progress", 19, UI.GREEN, true))
		return
	var row := price_button("Start", func() -> Dictionary: return rs.cost(n.id), func() -> void:
		var e := rs.start(n.id)
		if e.is_empty(): Audio.play("buy")
		else: Events.toast.emit(e, "warn"), func() -> bool: return Game.state.research_queue.size() < rs.desks())
	var t := UI.label(NumberFormat.duration(rs.duration(n.id)), 18, UI.soft())
	row.add_child(t)
	row.move_child(t, 1)
	v.add_child(row)
