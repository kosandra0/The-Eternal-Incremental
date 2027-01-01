extends Screen
## World Restoration: great works that take materials of the long road, strengthen the squad and stand in the scenery.


func _init() -> void:
	setup("World Restoration", "nav_modes")


func start() -> void:
	Events.world_changed.connect(rebuild)


func build() -> void:
	var ms := Game.milestones
	if not ms.restoration_open():
		var c := UI.card(UI.DEEP)
		body.add_child(c)
		var v := UI.vbox(6)
		c.add_child(v)
		v.add_child(UI.head("Opens after wave 4,000", 24))
		v.add_child(UI.para("The outpost will rebuild what lies beside the road. Every work gives a lasting bonus and appears on the battlefield. Best wave so far: %s." % NumberFormat.group(Game.state.best_wave_ever), 19, UI.soft()))
		var p := UI.bar(UI.GOLD, 12)
		p.value = Game.state.best_wave_ever / 4000.0
		v.add_child(p)
	var done := 0
	for id: String in Content.restoration_order: done += ms.project_level(id)
	bar.add_child(UI.label("%d of %d stages restored" % [done, Content.restoration_order.size() * 10], 18, UI.soft()))
	for id: String in Content.restoration_order:
		var d: Dictionary = Content.restoration[id]
		var lv := ms.project_level(id)
		var c := UI.card(UI.CARD if ms.restoration_open() else UI.DEEP, UI.GREEN if lv > 0 else UI.LINE, 11)
		body.add_child(c)
		var v := UI.vbox(3)
		c.add_child(v)
		var h := UI.hbox(8)
		v.add_child(h)
		h.add_child(UI.head(d.name, 21))
		h.add_child(UI.gap())
		h.add_child(UI.label("%d of %d" % [lv, int(d.max)], 19, UI.GREEN if lv > 0 else UI.soft(), true))
		v.add_child(UI.para(d.text, 18, UI.soft()))
		v.add_child(UI.para("Each stage: " + Content.text_mods(d.mods), 18))
		if ms.restoration_open() and not ms.project_done(id):
			v.add_child(price_button("Restore", func() -> Dictionary: return ms.project_cost(id), func() -> void:
				if ms.restore(id): Audio.play("evolve")))
