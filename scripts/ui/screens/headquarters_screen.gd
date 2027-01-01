extends Screen
## The outpost's permanent buildings.

func _init() -> void:
	setup("Outpost", "nav_headquarters")


func start() -> void:
	watch(Events.headquarters_changed, 1)
	watch(Events.wave_completed, 1)


func build() -> void:
	note("These buildings help everywhere and survive Rebirth.")
	for id: String in Content.hq_order:
		var d: Dictionary = Content.hq[id]
		var lv := Game.build.hq_level(id)
		var open := Game.build.hq_unlocked(id)
		var c := UI.card(UI.CARD if open else UI.DEEP, UI.LINE, 10)
		body.add_child(c)
		var h := UI.hbox(12)
		c.add_child(h)
		var pic := UI.icon("portraits/hq_" + id, 92)
		if lv == 0: pic.modulate = Color(0.75, 0.68, 0.6, 0.65)
		h.add_child(pic)
		var v := UI.vbox(3)
		h.add_child(v)
		var t := UI.hbox(8)
		v.add_child(t)
		t.add_child(UI.label(d.name, 21, null, true))
		if lv > 0: t.add_child(UI.chip("Level %d" % lv, UI.GREEN))
		v.add_child(UI.para(d.text, 18, UI.soft()))
		if not open:
			v.add_child(UI.label("Reach wave %d" % int(d.unlock), 18, UI.soft()))
			continue
		if d.has("unlocks") and lv == 0: v.add_child(UI.para("Opens: " + str(d.unlocks), 18, UI.GREEN))
		var now := {}
		var nxt := {}
		for k: String in d.get("mods", {}):
			now[k] = float(d.mods[k]) * lv
			nxt[k] = float(d.mods[k]) * (lv + 1)
		if nxt.size() > 0:
			v.add_child(UI.para(("Now: %s\n" % Content.text_mods(now) if lv > 0 else "") + "Next: " + Content.text_mods(nxt), 18))
		if lv >= int(d.max):
			v.add_child(UI.chip("Complete", UI.GREEN))
		else:
			v.add_child(price_button("Build" if lv == 0 else "Raise", func() -> Dictionary: return Game.build.hq_cost(id), func() -> void:
				if Game.build.hq_upgrade(id): Audio.play("recruit" if lv == 0 else "buy")))
