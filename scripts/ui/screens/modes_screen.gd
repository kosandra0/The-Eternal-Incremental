extends Screen
## Side activities and mining.

static var view := "Battles"
var depth := -1


func _init() -> void:
	setup("Modes", "nav_modes")


func start() -> void:
	watch(Events.formation_changed)
	watch(Events.mode_changed, 1)
	if not only.is_empty(): setup_title(only)


func build() -> void:
	if only.is_empty():
		bar.add_child(tabs(["Battles", "Long road", "Boards", "Challenges"], view, func(n: String) -> void:
			view = n
			to_top()
			rebuild()))
	match only if not only.is_empty() else view:
		"Battles": _battles()
		"Challenges": _challenges()
		"Long road": _long_road()
		"Boards": _boards()
		"Mining": _mining()


func _enter(m: String, a: String = "") -> void:
	if Game.mode != "main":
		Events.toast.emit("Finish the current run first.", "warn")
		return
	var e := Game.modes.begin(m, a)
	if e.is_empty(): closed.emit()
	else: Events.toast.emit(e, "warn")


func _battles() -> void:
	note("Your main outpost keeps earning at its offline rate while you are away.")
	for m: String in ["training", "endless", "survival", "boss_rush"]:
		var d: Dictionary = Content.modes[m]
		var open := Game.modes.unlocked(m)
		var c := UI.card(UI.CARD if open else UI.DEEP, UI.LINE, 12)
		body.add_child(c)
		var v := UI.vbox(4)
		c.add_child(v)
		var h := UI.hbox(10)
		v.add_child(h)
		h.add_child(UI.icon({"training": "slot_weapon", "endless": "endless_tokens", "survival": "survival_marks", "boss_rush": "boss_sigils"}[m], 38))
		h.add_child(UI.head(d.name, 24))
		h.add_child(UI.gap())
		if open: h.add_child(UI.button("Enter", func() -> void: _enter(m), "Terra"))
		else: h.add_child(UI.label("Reach wave %d" % int(d.unlock), 19, UI.soft()))
		v.add_child(UI.para(d.purpose, 19))
		var g := UI.grid(2, 14, 2)
		v.add_child(g)
		for x: Array in [["Length", d.length], ["Rewards", d.rewards], ["Good for", d.benefit], ["If you lose", d.failure]]:
			g.add_child(UI.label(x[0], 18, UI.soft()))
			g.add_child(UI.para(x[1], 18))
		var p := Game.modes.progress(m)
		if p.has("best"):
			v.add_child(UI.label("Best: " + ("wave %d" % int(p.best) if m == "endless" else (NumberFormat.clock(p.best) if m == "survival" else "%d bosses" % int(p.best))), 19, UI.GREEN, true))


## Modes of the turning points: contracts, hunts, rifts, delves and what lies beyond.
func _long_road() -> void:
	for m: String in Content.modes:
		var d: Dictionary = Content.modes[m]
		if not d.get("trial", false) or d.get("hidden", false): continue
		var open := Game.modes.unlocked(m)
		var c := UI.card(UI.CARD if open else UI.DEEP, UI.LINE, 12)
		body.add_child(c)
		var v := UI.vbox(5)
		c.add_child(v)
		var h := UI.hbox(10)
		v.add_child(h)
		h.add_child(UI.icon(d.icon, 38))
		h.add_child(UI.head(d.name, 24))
		h.add_child(UI.gap())
		if not open:
			h.add_child(UI.icon("g_lock", 20, UI.SOFT))
			h.add_child(UI.label("Clear wave %s" % NumberFormat.group(int(d.unlock) - 1), 19, UI.soft()))
		v.add_child(UI.para(d.purpose, 19, null if open else UI.soft()))
		if not open: continue
		v.add_child(UI.para("%s. Pays: %s" % [d.length, d.rewards], 17, UI.soft()))
		var t := Game.modes.trials
		match m:
			"contracts":
				for o: Dictionary in t.contracts():
					var r := UI.hbox(10)
					v.add_child(r)
					var x := UI.vbox(0)
					r.add_child(x)
					x.add_child(UI.label(o.name, 19, null, true))
					x.add_child(UI.para("%s %d waves." % [o.text, int(o.waves)], 17, UI.soft()))
					r.add_child(UI.icon("contract_seals", 24))
					r.add_child(UI.label(str(ceili(float(o.pay) * t.scale())), 20, null, true))
					r.add_child(UI.button("Accept", func() -> void: _enter(m, o.id), "Terra"))
				continue
			"hunt":
				var ch := t.champion()
				var r := UI.hbox(12)
				v.add_child(r)
				r.add_child(UI.face(ch.boss, 84))
				var x := UI.vbox(1)
				r.add_child(x)
				x.add_child(UI.label("%s, rank %d" % [Content.bosses[ch.boss].name, t.hunt_rank() + 1], 20, null, true))
				for a: Dictionary in ch.traits: x.add_child(UI.para("%s: %s" % [a.name, a.text], 17, UI.soft()))
			"rift":
				if depth < 0 or depth > t.rift_level(): depth = t.rift_level()
				var r := UI.hbox(8)
				v.add_child(r)
				r.add_child(UI.label("Depth", 19, UI.soft()))
				var mi := UI.button("", func() -> void:
					depth -= 1
					rebuild(), "", "g_minus")
				mi.disabled = depth <= 0
				r.add_child(mi)
				r.add_child(UI.label(str(depth), 22, null, true))
				var pl := UI.button("", func() -> void:
					depth += 1
					rebuild(), "", "g_plus")
				pl.disabled = depth >= t.rift_level()
				r.add_child(pl)
				r.add_child(UI.gap())
				r.add_child(UI.button("Enter the rift", func() -> void: _enter(m, str(depth)), "Terra"))
				var three := UI.button("Threefold", func() -> void: _enter(m, "three:%d" % depth), "Terra")
				three.tooltip_text = "Three surges at once on every lane, for %s times the shards." % NumberFormat.f(d.threefold.pay, 1)
				if not t.threefold_open():
					three.disabled = true
					three.tooltip_text = "Opens at wave %s." % NumberFormat.group(int(d.threefold.wave))
				r.add_child(three)
				continue
		var p := Game.modes.progress(m)
		var f := UI.hbox(8)
		v.add_child(f)
		if p.has("best"): f.add_child(UI.label({"hunt": "Champions beaten: %d", "delve": "Deepest room: %d", "citadel": "Highest floor: %d", "gauntlet": "Best run: %d bosses", "crucible": "Best run: %d waves"}.get(m, "Best: %d") % int(p.best), 19, UI.GREEN, true))
		f.add_child(UI.gap())
		f.add_child(UI.button("Enter", func() -> void: _enter(m), "Terra"))


## Permanent bonuses bought with the currencies of the long road.
func _boards() -> void:
	var gate := {"contracts": "contracts", "rift": "rift", "citadel": "citadel", "celestial": "", "gauntlet": "gauntlet", "crucible": "crucible"}
	note("Everything bought here stays through every reset.")
	for id: String in Content.shops:
		if not gate.has(id): continue		# the Ribbon Stall stands on the page of events
		var shop: Dictionary = Content.shops[id]
		var open: bool = Game.modes.unlocked(gate[id]) if not (gate[id] as String).is_empty() else Game.state.best_wave_ever >= 25000
		var cur: String = shop.perks[0].currency
		var h := UI.hbox(8)
		body.add_child(h)
		h.add_child(UI.icon(cur, 30))
		h.add_child(UI.head(shop.name, 23))
		h.add_child(UI.gap())
		if not open:
			h.add_child(UI.label("Clear wave %s" % NumberFormat.group(int(Content.modes[gate[id]].unlock) - 1 if not (gate[id] as String).is_empty() else 25000), 18, UI.soft()))
			continue
		h.add_child(UI.label(UI.num(Game.economy.balance(cur)), 22, null, true))
		Screen.perk_cards(self, shop.perks)


func _challenges() -> void:
	if not Game.modes.unlocked("challenge"):
		note(Game.modes.lock_text("challenge"))
		return
	note(Content.modes.challenge.purpose + " The first clear gives a permanent bonus.")
	var done: Dictionary = Game.modes.progress("challenge").get("cleared", {})
	for x: Dictionary in Content.modes.challenge.challenges:
		var open := Game.state.best_wave_ever + 1 >= int(x.wave)
		var clear := done.has(x.id)
		var c := UI.card(UI.CARD if open else UI.DEEP, UI.GREEN if clear else UI.LINE, 10)
		body.add_child(c)
		var h := UI.hbox(10)
		c.add_child(h)
		var v := UI.vbox(2)
		h.add_child(v)
		v.add_child(UI.label(x.name, 21, null, true))
		v.add_child(UI.para("%s %d waves at wave %d strength." % [x.text, int(x.waves), int(x.wave)], 18))
		v.add_child(UI.para("%s: %s" % ["Earned" if clear else "First clear", Content.text_mods(x.bonus)], 18, UI.GREEN if clear else UI.soft()))
		if open: h.add_child(UI.button("Enter", func() -> void: _enter("challenge", x.id), "Terra"))
		else: h.add_child(UI.label("Wave %d" % int(x.wave), 19, UI.soft()))


func _mining() -> void:
	var md := Game.modes
	if md.workers_total() == 0:
		note("Mining needs the Mining Workshop (Outpost, wave %d)." % int(Content.hq.mining_workshop.unlock))
		return
	var h := UI.hbox(10)
	bar.add_child(h)
	h.add_child(UI.label("Free workers: %d of %d" % [md.workers_total() - md.workers_used(), md.workers_total()], 20, null, true))
	h.add_child(UI.gap())
	var cb := UI.button("Collect all", func() -> void:
		if not md.collect_mining().is_empty(): Audio.play("claim"), "Green")
	h.add_child(cb)
	live(func() -> void: cb.disabled = md.mining_ready() < 1.0)
	for s: Dictionary in Content.mode_data.seams:
		var open := md.seam_open(s)
		var c := UI.card(UI.CARD if open else UI.DEEP, UI.LINE, 10)
		body.add_child(c)
		var r := UI.hbox(12)
		c.add_child(r)
		r.add_child(UI.icon(s.id, 52))
		var v := UI.vbox(3)
		r.add_child(v)
		v.add_child(UI.label(s.name, 21, null, true))
		if not open:
			v.add_child(UI.label("Reach wave %d" % int(s.wave), 18, UI.soft()))
			continue
		var l := UI.label("", 18, UI.soft())
		v.add_child(l)
		var p := UI.bar(UI.GOLD, 12)
		v.add_child(p)
		live(func() -> void:
			var have := float(Game.state.mining.stored.get(s.id, 0.0))
			var cap := md.seam_capacity(s)
			p.value = have / maxf(1.0, cap)
			UI.set_text(l, "%s per minute  ·  %s of %s stored" % [NumberFormat.f(md.seam_rate(s), 1), NumberFormat.f(floorf(have), 0), NumberFormat.f(cap, 0)]))
		var n := int(Game.state.mining.workers.get(s.id, 0))
		var mb := UI.button("", func() -> void:
			md.assign(s.id, -1)
			rebuild(), "", "g_minus")
		mb.disabled = n == 0
		r.add_child(mb)
		var nl := UI.label(str(n), 24, null, true)
		nl.custom_minimum_size.x = 28
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		r.add_child(nl)
		var pb := UI.button("", func() -> void:
			md.assign(s.id, 1)
			rebuild(), "", "g_plus")
		pb.disabled = md.workers_used() >= md.workers_total()
		r.add_child(pb)
