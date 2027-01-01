extends Screen
## Battlefield structures by plot, and the gate.

var plot := Vector2i(-1, -1)		# the plot whose page is open
var pick := Vector2i(-1, -1)		# the building selected on the board, to be moved


## One plot of the board. Buildings are dragged from it and dropped on it.
class Plot:
	extends Button
	var place := Vector2i.ZERO
	var type := ""
	var owner_screen: Screen

	func _get_drag_data(_p: Vector2) -> Variant:
		if type.is_empty(): return null
		set_drag_preview(UI.icon("portraits/" + type, 84))
		return {"plot": place}

	func _can_drop_data(_p: Vector2, d: Variant) -> bool:
		return d is Dictionary and d.has("plot") and d.plot != place

	func _drop_data(_p: Vector2, d: Variant) -> void:
		owner_screen.call("shift", d.plot, place)


func _init() -> void:
	setup("Buildings", "nav_buildings")


func start() -> void:
	if arg is Vector2i: plot = arg
	watch(Events.structures_changed)
	watch(Events.wave_completed, 1)


func _choose(p: Vector2i) -> void:
	plot = p
	pick = Vector2i(-1, -1)
	(get_tree().current_scene as GameRoot).field.selected_plot = p
	to_top()
	rebuild()


func build() -> void:
	(get_tree().current_scene as GameRoot).field.selected_plot = plot if plot.x >= 0 else pick
	if plot.x >= 0:
		bar.add_child(UI.button("All plots", func() -> void: _choose(Vector2i(-1, -1)), "", "g_back"))
		if Game.build.structure_at(plot.x, plot.y).is_empty(): _catalogue()
		else: _structure()
		return
	var n := Game.build.plots_open()
	if n == 0: note("Structure plots open at wave %d." % int(Content.structure_data.plot_waves[0]))
	else:
		note("Click a building, then another plot to move it there. Or drag it. Moving is free, also between lanes. An empty plot is for building.")
		for lane in Game.fighters.lanes_open(): _board(lane)
		_acts()
		for w: float in Content.structure_data.plot_waves:
			if Game.state.best_wave_ever + 1 < int(w):
				note("The next plot in every lane opens at wave %d." % int(w))
				break
	_gate_card()
	if n > 1: _bonds()
	if n > 0: _yards()


func _gate_card() -> void:
	section("The gate")
	var gc := UI.card(UI.CARD, UI.LINE)
	body.add_child(gc)
	var row := UI.hbox(14)
	gc.add_child(row)
	row.add_child(UI.icon("pg_gate", 64))
	var gv := UI.vbox(5)
	row.add_child(gv)
	var gt := UI.label("", 21, null, true)
	gv.add_child(gt)
	gv.add_child(UI.para("The last line. If it falls, you drop back one wave.", 18, UI.soft()))
	live(func() -> void: UI.set_text(gt, "Level %d  ·  %s health" % [Game.state.gate_level, UI.num(Game.stats.gate_hp())]))
	for k: int in [1, 10]:
		gv.add_child(price_button("Gate +%d" % k, func() -> Dictionary: return Game.build.gate_cost(k), func() -> void:
			if Game.build.gate_up(k): Audio.play("buy")))


# --- the board ---------------------------------------------------------------------------

## One lane seen from above, as on the field: the gate on the left, the enemies on the right.
func _board(lane: int) -> void:
	var c := UI.card(UI.WARM, UI.LINE, 12)
	body.add_child(c)
	var v := UI.vbox(8)
	c.add_child(v)
	var open := Game.build.plots_open()
	var used := 0
	for p in open: if not Game.build.structure_at(lane, p).is_empty(): used += 1
	var top := UI.hbox(8)
	v.add_child(top)
	top.add_child(UI.head("Lane %d" % (lane + 1), 21))
	top.add_child(UI.label("%d of %d plots used" % [used, open], 17, UI.soft()))
	top.add_child(UI.gap())
	var ar := UI.button("Arrange", func() -> void:
		pick = Vector2i(-1, -1)
		if Game.build.arrange(lane): Events.toast.emit("Lane %d is arranged" % (lane + 1), "unlock")
		else: Events.toast.emit("Lane %d already stands at its best" % (lane + 1), "info")
		rebuild(), "", "g_grid")
	ar.tooltip_text = "Finds the best places inside this lane: neighbours with a bond first, then what suits each depth."
	ar.disabled = used == 0
	top.add_child(ar)
	var row := UI.hbox(8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	row.add_child(_edge("pg_gate", "Gate", UI.soft()))
	var b := PlotBoard.new()
	b.lane = lane
	row.add_child(b)
	for cell: Array in [[0, "By the gate"], [1, "Ahead of the line"], [2, "Far out"]]:
		var l := UI.label(cell[1], 15, UI.soft())
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = Vector2(int(cell[0]) * (PlotBoard.CELL.x + PlotBoard.GAP.x), 0)
		l.size = Vector2(PlotBoard.CELL.x, 20)
		b.add_child(l)
	for p in open: b.add_child(_plot(lane, p))
	for p in range(open, 5): b.add_child(_later(p))
	row.add_child(_edge("g_back", "Enemies", UI.TERRA))
	if pick.x == lane: _picked(v)


func _edge(ic: String, text: String, k: Color) -> Control:
	var v := UI.vbox(2)
	v.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.custom_minimum_size.x = 60
	var i := UI.icon(ic, 34, k if ic.begins_with("g_") else null)
	v.add_child(i)
	var l := UI.label(text, 15, k, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	return v


## A plot that is not open yet says when it will be.
func _later(p: int) -> Control:
	var c := PanelContainer.new()
	c.add_theme_stylebox_override("panel", UI.box(Color(UI.DEEP, 0.4), Color(UI.LINE, 0.6), 1, 14, 4, 4))
	c.position = PlotBoard.cell(p)
	c.size = PlotBoard.CELL
	var waves: Array = Content.structure_data.plot_waves
	c.tooltip_text = "Opens at wave %d." % int(waves[p]) if p < waves.size() else "Opens with a structure upgrade or a study far along the road."
	var i := UI.icon("g_lock", 26, UI.SOFT)
	i.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	c.add_child(i)
	return c


func _plot(lane: int, p: int) -> Plot:
	var s := Game.build.structure_at(lane, p)
	var me := Vector2i(lane, p)
	var b := Plot.new()
	b.place = me
	b.type = s.get("type", "")
	b.owner_screen = self
	b.theme_type_variation = "RailButton"
	b.add_theme_stylebox_override("normal", UI.box(UI.CARD if not s.is_empty() else Color(UI.DEEP, 0.55), UI.TERRA if pick == me else (Color(UI.BROWN, 0.5) if not s.is_empty() else Color(UI.LINE, 0.9)), 3 if pick == me else 1, 14, 4, 4))
	b.position = PlotBoard.cell(p)
	b.size = PlotBoard.CELL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.set_meta("guide", "plot_empty" if s.is_empty() else "plot_full")
	Motion.wire(b)
	b.pressed.connect(func() -> void:
		Audio.play("click")
		if pick.x >= 0 and pick != me: shift(pick, me)
		elif pick == me:
			pick = Vector2i(-1, -1)
			rebuild()
		elif s.is_empty(): _choose(me)
		else:
			pick = me
			rebuild())
	if s.is_empty():
		var q := UI.icon("g_plus" if pick.x < 0 else "g_swap", 30, UI.GREEN)
		q.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		b.add_child(q)
		b.tooltip_text = "Empty plot. Press to build here." if pick.x < 0 else "Press to move the building here."
		return b
	var i := UI.icon("portraits/" + str(s.type), 76)
	i.position = Vector2((PlotBoard.CELL.x - 76) * 0.5, 2)
	b.add_child(i)
	var l := UI.chip("Level %d" % int(s.level), UI.BROWN)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_stylebox_override("panel", UI.box(Color(UI.PAPER, 0.92), Color(UI.LINE, 0.6), 1, 8, 6, 0))
	b.add_child(l)
	l.position = Vector2(4, PlotBoard.CELL.y - 25)
	var up := UI.button("+1", func() -> void:
		if Game.build.upgrade(lane, p): Audio.play("buy"), "Green")
	up.add_theme_font_size_override("font_size", 15)
	up.custom_minimum_size = Vector2(38, 28)
	up.add_theme_stylebox_override("normal", UI.box(UI.GREEN_B, UI.GREEN_B.darkened(0.3), 1, 8, 4, 1))
	up.add_theme_stylebox_override("disabled", UI.box(UI.DEEP, Color(UI.LINE, 0.6), 1, 8, 4, 1))
	up.position = Vector2(PlotBoard.CELL.x - 42, PlotBoard.CELL.y - 32)
	b.add_child(up)
	live(func() -> void:
		var cost := Game.build.cost(s.type, s.level)
		up.disabled = not Game.economy.can_afford(cost)
		up.tooltip_text = "Raise by one level: " + EconomyService.cost_text(cost))
	b.tooltip_text = "%s, level %d\n%s" % [Content.structures[s.type].name, int(s.level), Game.build.effect(s.type, int(s.level), s.get("craft", ""))]
	return b


func shift(from: Vector2i, to: Vector2i) -> void:
	pick = Vector2i(-1, -1)
	var e := Game.build.move(from.x, from.y, to.x, to.y)
	if e.is_empty(): Audio.play("recruit")
	else: Events.toast.emit(e, "warn")
	rebuild()


## What is selected on the board, and what can be done with it.
func _picked(v: VBoxContainer) -> void:
	var s := Game.build.structure_at(pick.x, pick.y)
	if s.is_empty(): return
	v.add_child(HSeparator.new())
	var h := UI.hbox(10)
	v.add_child(h)
	var t := UI.vbox(0)
	h.add_child(t)
	t.add_child(UI.label("%s, level %d" % [Content.structures[s.type].name, int(s.level)], 20, null, true))
	t.add_child(UI.para(Game.build.effect(s.type, int(s.level), s.get("craft", "")), 17, UI.GREEN))
	var wish := PackedStringArray()
	for x: Dictionary in Content.structure_data.bonds:
		if s.type in x.types:
			var o: String = x.types[1] if x.types[0] == s.type else x.types[0]
			if Game.build.unlocked(o): wish.append(Content.structures[o].name)
	if not wish.is_empty(): t.add_child(UI.para("Likes to stand beside: " + ", ".join(wish), 17, UI.soft()))
	h.add_child(UI.button("Open", func() -> void:
		var p := pick
		pick = Vector2i(-1, -1)
		_choose(p), "Green"))


func _acts() -> void:
	var h := UI.hbox(8)
	body.add_child(h)
	var all := UI.button("Arrange every lane", func() -> void:
		var any := false
		for l in Game.fighters.lanes_open(): any = Game.build.arrange(l) or any
		Events.toast.emit("The yard is arranged" if any else "Everything already stands at its best", "unlock" if any else "info")
		rebuild(), "Green", "g_grid")
	all.disabled = Game.state.structures.is_empty()
	h.add_child(all)


func _bonds() -> void:
	section("Neighbour bonds")
	note("Two buildings that stand side by side can wake a bond. It counts once in every lane.")
	var on := {}
	for x: Array in Game.build.bonds(): on[x[0].id] = int(on.get(x[0].id, 0)) + 1
	var g := UI.grid(2, 8, 8)
	body.add_child(g)
	var later := 0
	for x: Dictionary in Content.structure_data.bonds:
		if not Game.build.unlocked(x.types[0]) or not Game.build.unlocked(x.types[1]):
			later += 1
			continue
		var n := int(on.get(x.id, 0))
		var c := UI.card(UI.GOOD if n > 0 else UI.CARD, UI.GREEN if n > 0 else UI.LINE, 8)
		g.add_child(c)
		var h := UI.hbox(6)
		c.add_child(h)
		for t: String in x.types: h.add_child(UI.icon("portraits/" + t, 42))
		var v := UI.vbox(-2)
		h.add_child(v)
		v.add_child(UI.label(x.name + (" ×%d" % n if n > 1 else ""), 18, null, true))
		v.add_child(UI.para(Content.text_mods(x.mods), 15, UI.GREEN if n > 0 else UI.soft()))
		c.tooltip_text = "%s beside %s" % [Content.structures[x.types[0]].name, Content.structures[x.types[1]].name]
	if later > 0: note("%d more bonds open with new buildings along the road." % later)


func _yards() -> void:
	section("Saved layouts")
	note("A layout remembers where everything stands. After a Rebirth it can also build what is missing.")
	for i in Game.state.yards.size():
		var y: Dictionary = Game.state.yards[i]
		var c := UI.card(UI.CARD, UI.LINE, 8)
		body.add_child(c)
		var h := UI.hbox(8)
		c.add_child(h)
		h.add_child(UI.label(y.name, 20, null, true))
		h.add_child(UI.label("%d buildings" % y.map.size(), 17, UI.soft()))
		h.add_child(UI.gap())
		var miss := Game.build.yard_missing(i).size()
		if miss > 0: h.add_child(UI.button("Build %d missing" % miss, func() -> void:
			var n := Game.build.build_missing(i)
			Events.toast.emit("%d built" % n if n > 0 else "Not enough materials for the next one", "unlock" if n > 0 else "warn")
			rebuild()))
		h.add_child(UI.button("Use", func() -> void:
			Game.build.load_yard(i)
			Events.toast.emit("%s is in place" % y.name, "unlock"), "Green"))
		var del := UI.button("", func() -> void:
			Game.state.yards.remove_at(i)
			rebuild(), "Flat", "g_close")
		del.tooltip_text = "Forget this layout"
		h.add_child(del)
	var sb := UI.button("Save this layout (%d of %d)" % [Game.state.yards.size(), Game.build.yard_slots()], func() -> void:
		if Game.build.save_yard("Layout %d" % (Game.state.yards.size() + 1)): rebuild(), "", "g_save")
	sb.disabled = Game.state.yards.size() >= Game.build.yard_slots() or Game.state.structures.is_empty()
	body.add_child(sb)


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
