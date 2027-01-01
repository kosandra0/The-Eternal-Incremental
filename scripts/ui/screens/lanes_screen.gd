extends Screen
## The three roads side by side: who holds them, what stands beside them and how hard they hit.


func _init() -> void:
	setup("Lanes", "nav_formation")


func start() -> void:
	watch(Events.formation_changed)
	watch(Events.structures_changed)
	watch(Events.lane_selected, 1)
	watch(Events.wave_completed, 1)


func build() -> void:
	var fs := Game.fighters
	var nx := fs.next_slot_wave()
	note("%d of %d fighters deployed%s. Each lane has nine places; fighters guard only the lane they stand in." % [fs.deployed().size(), fs.deploy_limit(), ". Next slot at wave %d" % nx if nx > 0 else ""])
	for l in 3: _lane(l)


static func lane_dps(l: int) -> BigNum:
	var t := BigNum.ZERO
	for id: String in Game.fighters.lane_ids(l): t = t.add(Game.stats.fighter(id).theoretical_dps())
	return t


func _lane(l: int) -> void:
	var fs := Game.fighters
	var open := l < fs.lanes_open()
	var sel := open and Game.state.lane_sel == l
	var c := UI.card(UI.CARD if open else UI.DEEP, UI.TERRA if sel else UI.LINE, 12)
	body.add_child(c)
	var v := UI.vbox(8)
	c.add_child(v)
	var h := UI.hbox(8)
	v.add_child(h)
	if not open: h.add_child(UI.icon("g_lock", 26, UI.SOFT))
	h.add_child(UI.head("Lane %d" % (l + 1), 25))
	if sel: h.add_child(UI.chip("Selected", UI.TERRA))
	h.add_child(UI.gap())
	var w := int(Content.balance.lanes.unlock_waves[l])
	if not open:
		h.add_child(UI.label("Unlocks at wave %d" % w, 20, UI.soft(), true))
		v.add_child(UI.para("The barricade on this road comes down once wave %d is cleared. You have cleared wave %d." % [w - 1, Game.state.best_wave_ever], 18, UI.soft()))
		var p := UI.bar(UI.GOLD, 10)
		p.value = clampf(Game.state.best_wave_ever / float(w - 1), 0.0, 1.0)
		v.add_child(p)
		return
	if not sel: h.add_child(UI.button("Select", func() -> void: Game.select_lane(l)))
	h.add_child(UI.button("Formation", func() -> void:
		Game.select_lane(l)
		Events.open_screen.emit("formation", null), "Green"))
	var ids := fs.lane_ids(l)
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 5)
	v.add_child(f)
	for id: String in ids:
		var b := UI.portrait_button(id, 62)
		b.tooltip_text = "%s, %s" % [Content.fighters[id].name, Content.fighters[id].role]
		b.pressed.connect(func() -> void: Events.open_screen.emit("fighters", id))
		f.add_child(b)
	if ids.is_empty(): v.add_child(UI.label("Nobody guards this lane.", 19, UI.RED, true))
	var built := PackedStringArray()
	for p in Game.build.plots_open():
		var s := Game.build.structure_at(l, p)
		if not s.is_empty(): built.append("%s %d" % [Content.structures[s.type].name, int(s.level)])
	var g := UI.grid(4, 14, 3)
	v.add_child(g)
	for x: Array in [["Fighters", "%d of 9" % ids.size()], ["Damage/s", UI.num(lane_dps(l))]]:
		g.add_child(UI.label(x[0], 18, UI.soft()))
		var t := UI.label(x[1], 19, null, true)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(t)
	v.add_child(UI.para("Beside the road: " + (", ".join(built) if built.size() > 0 else "nothing built yet"), 18, UI.soft()))
