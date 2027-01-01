extends Screen
## Place fighters by click or drag. Rows are drawn front to back; synergies update at once.

var shown := 40			# reserve faces, strongest first
var pick := ""
var lane: int:
	get: return Game.state.lane_sel


class Slot:
	extends Button
	var id := ""
	var lane := 0
	var slot := -1
	var owner_screen: Screen

	func _get_drag_data(_p: Vector2) -> Variant:
		if id.is_empty(): return null
		set_drag_preview(UI.face(id, 72))
		return {"fighter": id}

	func _can_drop_data(_p: Vector2, d: Variant) -> bool:
		return d is Dictionary and d.has("fighter")

	func _drop_data(_p: Vector2, d: Variant) -> void:
		owner_screen.call("drop", d.fighter, lane, slot)


func _init() -> void:
	setup("Formation", "nav_formation")


func start() -> void:
	watch(Events.formation_changed)
	watch(Events.fighter_recruited, 1)
	watch(Events.lane_selected, 1)
	watch(Events.wave_completed, 1)


func drop(id: String, l: int, s: int) -> void:
	pick = ""
	if s < 0:
		Game.fighters.remove(id)
		return
	var e := Game.fighters.place(id, l, s)
	if e.is_empty(): Audio.play("click")
	else: Events.toast.emit(e, "warn")
	rebuild()


func _slot(id: String, l: int, s: int, px: int) -> Slot:
	var b := Slot.new()
	b.id = id
	b.lane = l
	b.slot = s
	b.owner_screen = self
	b.theme_type_variation = "OnButton" if not id.is_empty() and id == pick else ("RailButton" if not id.is_empty() else "")
	b.custom_minimum_size = Vector2(px, px)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	Motion.wire(b)
	if not id.is_empty():
		var i := UI.face(id, px - 8)
		i.position = Vector2(4, 4)
		b.add_child(i)
		b.tooltip_text = "%s\n%s, prefers the %s row" % [Content.fighters[id].name, Content.fighters[id].role, {"front": "front", "mid": "middle", "back": "back"}[Content.fighters[id].row]]
	return b


## Tabs for the three lanes. A closed lane shows its condition and answers a click with an explanation.
static func lane_tabs() -> Control:
	var h := UI.hbox(6)
	var n := Game.fighters.lanes_open()
	for l in 3:
		if l < n:
			var b := UI.button("Lane %d" % (l + 1), func() -> void: Game.select_lane(l), "On" if l == Game.state.lane_sel else "")
			b.tooltip_text = "%d fighters here (%s)" % [Game.fighters.lane_ids(l).size(), Settings.key_name("lane_%d" % (l + 1))]
			h.add_child(b)
		else:
			var w := int(Content.balance.lanes.unlock_waves[l])
			h.add_child(UI.locked_button("Lane %d · wave %d" % [l + 1, w], "Lane %d unlocks at wave %d. You have cleared wave %d." % [l + 1, w, Game.state.best_wave_ever]))
	return h


func build() -> void:
	var fs := Game.fighters
	bar.add_child(lane_tabs())
	var nx := fs.next_slot_wave()
	var top := UI.hbox(8)
	bar.add_child(top)
	top.add_child(UI.head("Lane %d" % (lane + 1), 24))
	top.add_child(UI.label("%d of 9 places  ·  %s damage/s" % [fs.lane_ids(lane).size(), UI.num(load("res://scripts/ui/screens/lanes_screen.gd").lane_dps(lane))], 18, UI.soft()))
	top.add_child(UI.gap())
	top.add_child(UI.label("%d of %d slots" % [fs.deployed().size(), fs.deploy_limit()] + (" · next at wave %d" % nx if nx > 0 else ""), 18, UI.soft()))
	note("Click a fighter, then a place. Or drag. The front row meets the enemy first.")
	var c := UI.card(UI.WARM, UI.LINE, 14)
	body.add_child(c)
	var rows := UI.hbox(14)
	rows.alignment = BoxContainer.ALIGNMENT_CENTER
	c.add_child(rows)
	var lanes: Array = Game.state.formation
	for r: int in [2, 1, 0]:
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 8)
		rows.add_child(v)
		var t := UI.label(["Front", "Middle", "Back"][r], 18, UI.soft(), true)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(t)
		for i in 3:
			var s := r * 3 + i
			var id: String = lanes[lane][s] if lane < lanes.size() else ""
			var b := _slot(id, lane, s, 92)
			b.pressed.connect(func() -> void:
				if not pick.is_empty():
					drop(pick, lane, s)
				elif not id.is_empty():
					pick = id
					rebuild())
			v.add_child(b)
	var arrow := UI.vbox(4)
	arrow.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	arrow.alignment = BoxContainer.ALIGNMENT_CENTER
	arrow.add_child(UI.icon("g_back", 34, UI.TERRA))
	arrow.add_child(UI.label("Enemies", 17, UI.TERRA, true))
	rows.add_child(arrow)
	var acts := UI.hbox(8)
	body.add_child(acts)
	var ar := UI.button("Arrange this lane", func() -> void: fs.arrange_lane(lane), "Green")
	ar.tooltip_text = "Orders lane %d and fills it from the reserve. Other lanes stay as they are." % (lane + 1)
	acts.add_child(ar)
	if fs.lanes_open() > 1:
		var all := UI.button("Arrange every lane", func() -> void: fs.auto_formation())
		all.tooltip_text = "Spreads your strongest fighters over all open lanes."
		acts.add_child(all)
	var wd := UI.button("Withdraw", func() -> void: drop(pick, lane, -1))
	wd.disabled = pick.is_empty() or fs.position_of(pick).x < 0
	wd.tooltip_text = "Select a fighter on the field first."
	acts.add_child(wd)
	var em := UI.button("Empty lane", func() -> void: Dialog.confirm(get_tree().current_scene.ui, "Empty lane %d?" % (lane + 1), "Everyone in this lane returns to the reserve.", "Empty it", func() -> void: fs.clear_lane(lane), "Terra", true), "Flat")
	em.disabled = fs.lane_ids(lane).is_empty()
	acts.add_child(em)
	section("Reserve")
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 8)
	f.add_theme_constant_override("v_separation", 8)
	body.add_child(f)
	var any := false
	var spare := fs.reserve(shown)
	for id: String in spare:
		if true:
			any = true
			var b := _slot(id, 0, -1, 78)
			b.disabled = fs.on_expedition(id)
			if b.disabled: b.tooltip_text += "\nAway on an expedition"
			b.pressed.connect(func() -> void:
				pick = "" if pick == id else id
				rebuild())
			f.add_child(b)
	if not any: note("Everyone is on the field.")
	var rest := Game.state.fighters.size() - fs.deployed().size() - spare.size()
	if rest > 0: body.add_child(UI.button("Show %d more" % mini(40, rest), func() -> void:
		shown += 40
		rebuild()))
	section("Formation bonuses")
	for s: Dictionary in Content.synergies:
		if s.id in Game.stats.active_synergies: body.add_child(load("res://scripts/ui/screens/synergies_screen.gd").card(s))
	body.add_child(UI.button("Show all bonuses", func() -> void: Events.open_screen.emit("synergies", null)))
	section("Saved formations")
	if Game.plans.any_known(): note("The battle plan is saved with the formation.")
	for i in Game.state.presets.size():
		var p := UI.hbox(8)
		p.add_child(UI.label(Game.state.presets[i].name, 20))
		var plan: String = Game.state.presets[i].get("plan", "")
		if Content.plans.has(plan): p.add_child(UI.chip(Content.plans[plan].name))
		p.add_child(UI.gap())
		p.add_child(UI.button("Use", func() -> void:
			var miss := fs.load_preset(i)
			if miss > 0: Events.toast.emit("%d fighters could not be placed" % miss, "warn"), "Green"))
		p.add_child(UI.button("Delete", func() -> void:
			Game.state.presets.remove_at(i)
			Game.orders.preset_gone(i)
			rebuild()))
		body.add_child(p)
	var sb := UI.button("Save this formation (%d of %d)" % [Game.state.presets.size(), fs.preset_slots()], func() -> void:
		if fs.save_preset("Formation %d" % (Game.state.presets.size() + 1)): rebuild())
	sb.disabled = Game.state.presets.size() >= fs.preset_slots()
	body.add_child(sb)
