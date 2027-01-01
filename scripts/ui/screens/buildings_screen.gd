extends Screen
## Battlefield structures by plot, and the gate.

var plot := Vector2i(-1, -1)


func _init() -> void:
	setup("Buildings", "nav_buildings")


func start() -> void:
	if arg is Vector2i: plot = arg
	watch(Events.structures_changed)
	watch(Events.wave_completed, 1)


func _choose(p: Vector2i) -> void:
	plot = p
	(get_tree().current_scene as GameRoot).field.selected_plot = p
	to_top()
	rebuild()


func build() -> void:
	(get_tree().current_scene as GameRoot).field.selected_plot = plot
	if plot.x >= 0:
		bar.add_child(UI.button("All plots", func() -> void: _choose(Vector2i(-1, -1)), "", "g_back"))
		if Game.build.structure_at(plot.x, plot.y).is_empty(): _catalogue()
		else: _structure()
		return
	var gc := UI.card(UI.CARD, UI.BROWN)
	body.add_child(gc)
	var gv := UI.vbox(5)
	gc.add_child(gv)
	var gt := UI.label("", 22, null, true)
	gv.add_child(gt)
	gv.add_child(UI.para("The gate is the last line. If it falls, you drop back one wave.", 18, UI.soft()))
	live(func() -> void: UI.set_text(gt, "Gate level %d  ·  %s health" % [Game.state.gate_level, UI.num(Game.stats.gate_hp())]))
	var h := UI.hbox(8)
	gv.add_child(h)
	for n: int in [1, 10]:
		h.add_child(price_button("+%d" % n, func() -> Dictionary: return Game.build.gate_cost(n), func() -> void:
			if Game.build.gate_up(n): Audio.play("buy")))
	if Game.build.plots_open() == 0:
		note("Structure plots open at wave %d." % int(Content.structure_data.plot_waves[0]))
	for lane in Game.fighters.lanes_open():
		if Game.build.plots_open() == 0: break
		section("Lane %d" % (lane + 1))
		for p in Game.build.plots_open(): _plot_row(lane, p)
	for w: float in Content.structure_data.plot_waves:
		if Game.state.best_wave_ever + 1 < int(w):
			note("The next plot in every lane opens at wave %d." % int(w))
			break


func _plot_row(lane: int, p: int) -> void:
	var s := Game.build.structure_at(lane, p)
	var c := UI.card(UI.CARD if not s.is_empty() else UI.DEEP, UI.LINE, 9)
	body.add_child(c)
	var h := UI.hbox(12)
	c.add_child(h)
	var where: String = ["near the gate", "behind the line", "beside the line", "ahead of the line", "far ahead"][mini(p, 4)]
	if s.is_empty():
		h.add_child(UI.icon("g_plus", 34, UI.GREEN))
		h.add_child(UI.label("Plot %d, %s" % [p + 1, where], 20, UI.soft()))
		h.add_child(UI.gap())
		h.add_child(UI.button("Build", func() -> void: _choose(Vector2i(lane, p)), "Green"))
		return
	h.add_child(UI.icon("portraits/" + str(s.type), 64))
	var v := UI.vbox(1)
	h.add_child(v)
	v.add_child(UI.label("%s, level %d" % [Content.structures[s.type].name, int(s.level)], 20, null, true))
	v.add_child(UI.label("%s  ·  %s" % [Game.build.effect(s.type, int(s.level), s.get("craft", "")), where], 17, UI.soft()))
	var known := BuildService.craft(s.type, s.get("craft", ""))
	if not known.is_empty(): v.add_child(UI.label(("Mastered: %s" if BuildService.craft_tier(int(s.level)) > 1 else "%s") % known.name, 17, UI.GREEN, true))
	elif BuildService.craft_tier(int(s.level)) > 0: v.add_child(UI.label("A master craft can be chosen", 17, UI.TERRA, true))
	h.add_child(UI.button("Open", func() -> void: _choose(Vector2i(lane, p))))
	var b := UI.button("+1", func() -> void:
		if Game.build.upgrade(lane, p): Audio.play("buy"), "Green")
	h.add_child(b)
	live(func() -> void:
		var cost := Game.build.cost(s.type, s.level)
		b.disabled = not Game.economy.can_afford(cost)
		b.tooltip_text = EconomyService.cost_text(cost))


func _catalogue() -> void:
	section("Build on lane %d, plot %d" % [plot.x + 1, plot.y + 1])
	for id: String in Content.structures:
		var d: Dictionary = Content.structures[id]
		var open := Game.build.unlocked(id)
		var c := UI.card(UI.CARD if open else UI.DEEP, UI.LINE, 10)
		body.add_child(c)
		var h := UI.hbox(12)
		c.add_child(h)
		var pic := UI.icon("portraits/" + id, 80)
		if not open: pic.modulate = Color(0.3, 0.22, 0.17, 0.7)
		h.add_child(pic)
		var v := UI.vbox(3)
		h.add_child(v)
		v.add_child(UI.label(d.name, 21, null, true))
		v.add_child(UI.para(d.text, 18, UI.soft()))
		v.add_child(UI.label("At level 1: " + Game.build.effect(id, 1), 17, UI.GREEN if open else UI.soft()))
		if open:
			v.add_child(price_button("Build", func() -> Dictionary: return Game.build.cost(id, 0), func() -> void:
				var e := Game.build.build(plot.x, plot.y, id)
				Audio.play("recruit" if e.is_empty() else "deny")
				if not e.is_empty(): Events.toast.emit(e, "warn")))
		else:
			v.add_child(UI.label("Reach wave %d" % int(d.unlock), 18, UI.soft()))


func _structure() -> void:
	var s := Game.build.structure_at(plot.x, plot.y)
	var d: Dictionary = Content.structures[s.type]
	var h := UI.hbox(16)
	body.add_child(h)
	h.add_child(UI.icon("portraits/" + str(s.type), 150))
	var v := UI.vbox(5)
	h.add_child(v)
	v.add_child(UI.head(d.name, 28))
	v.add_child(UI.label("Level %d" % int(s.level), 21, null, true))
	v.add_child(UI.para(d.text, 19, UI.soft()))
	v.add_child(UI.label(Game.build.effect(s.type, int(s.level), s.get("craft", "")), 20, UI.GREEN, true))
	v.add_child(UI.label("Next level: " + Game.build.effect(s.type, int(s.level) + 1, s.get("craft", "")), 18, UI.soft()))
	if d.has("atk") and d.has("policy"):
		v.add_child(UI.label("Range %s" % NumberFormat.f(float(d.range) * float(BuildService.craft_fx(s.type, s.get("craft", ""), int(s.level)).get("range", 1.0)), 0), 18, UI.soft()))
	for n: int in [1, 5]:
		body.add_child(price_button("Raise +%d" % n, func() -> Dictionary: return Game.build.cost(s.type, s.level, n), func() -> void:
			if Game.build.upgrade(plot.x, plot.y, n): Audio.play("buy")))
	if d.has("policy"):
		section("Target")
		var o := OptionButton.new()
		for i in Targeting.NAMES.size(): o.add_item("%s: %s" % [Targeting.NAMES[i], (Targeting.HELP[i] as String).replace("this fighter", "this structure")], i)
		o.selected = Game.build.aim(plot.x, plot.y)
		o.fit_to_longest_item = false
		o.custom_minimum_size.y = 44
		o.item_selected.connect(func(i: int) -> void: Game.build.set_aim(plot.x, plot.y, i))
		body.add_child(o)
	_crafts(s)
	body.add_child(HSeparator.new())
	var r := Game.build.refund(plot.x, plot.y)
	note("Dismantling returns %s." % EconomyService.cost_text(r))
	body.add_child(UI.button("Dismantle", func() -> void:
		Dialog.confirm(get_tree().current_scene.ui, "Dismantle the %s?" % d.name, "You get back %s. The plot becomes free." % EconomyService.cost_text(r), "Dismantle", func() -> void: Game.build.dismantle(plot.x, plot.y), "Terra", true)))


## The two crafts of a structure. One can be in use; another can be learnt later for its price.
func _crafts(s: Dictionary) -> void:
	var lv: Array = Content.structure_data.craft_levels
	section("Master craft")
	var tier := BuildService.craft_tier(int(s.level))
	if tier == 0: note("From level %d on this structure learns one of two crafts. At level %d the craft is mastered." % [int(lv[0]), int(lv[1])])
	for i in 2:
		var c: Dictionary = Content.structure_data.crafts[s.type][i]
		var mine: bool = s.get("craft", "") == c.id
		var card := UI.card(UI.CARD if tier > 0 else UI.DEEP, UI.GREEN if mine else UI.LINE, 10)
		body.add_child(card)
		var v := UI.vbox(3)
		card.add_child(v)
		v.add_child(UI.label(c.name, 21, null, true))
		v.add_child(UI.para(c.text, 18, UI.soft()))
		for step in 2:
			v.add_child(UI.para("Level %d: %s" % [int(lv[step]), BuildService.craft_text(c, step)], 17, UI.GREEN if mine and tier == step + 1 else UI.soft()))
		if mine: v.add_child(UI.label("Mastered" if tier > 1 else "In use", 18, UI.GREEN, true))
		elif tier > 0:
			v.add_child(price_button("Change to this craft" if s.get("craft", "") != "" else "Learn this craft", func() -> Dictionary: return Game.build.craft_cost(plot.x, plot.y), func() -> void:
				var e := Game.build.choose_craft(plot.x, plot.y, c.id)
				Audio.play("recruit" if e.is_empty() else "deny")
				if not e.is_empty(): Events.toast.emit(e, "warn")))
	if tier > 0: note("The price of a craft is not returned when you change it or dismantle the structure.")
