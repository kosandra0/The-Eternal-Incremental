extends Screen
## The road from the first wave to beyond the last milestone, one card for each stretch.


func _init() -> void:
	setup("Realms", "nav_modes")


func build() -> void:
	var best := Game.state.best_wave_ever
	note("The road has no end. After the tenth realm it turns back through all of them, changed.")
	section("The first ten realms")
	var g := UI.grid(2)
	body.add_child(g)
	for i in Content.realms.size():
		var r: Dictionary = Content.realms[i]
		var a := i * Content.waves_per_realm + 1
		var open := best + 1 >= a
		var c := UI.card(Color(r.ground).lightened(0.45) if open else UI.DEEP, UI.TERRA if Waves.realm(Game.state.wave) == i else UI.LINE, 10)
		g.add_child(c)
		var v := UI.vbox(0)
		c.add_child(v)
		v.add_child(UI.head(r.name if open else "Unknown realm", 20))
		v.add_child(UI.label("Waves %d to %d" % [a, a + Content.waves_per_realm - 1], 17, UI.soft()))
		if open: v.add_child(UI.para("Drops extra %s" % Content.currency_name(r.material), 17))
	section("Stretches of the road")
	var bands: Array = Waves.data().bands
	for i in bands.size():
		var b: Dictionary = bands[i]
		var a := int(b.from)
		var open := best + 1 >= a
		var c := UI.card(UI.CARD if open else UI.DEEP, UI.TERRA if Waves.band_index(Game.state.wave) == i else UI.LINE, 10)
		body.add_child(c)
		var v := UI.vbox(1)
		c.add_child(v)
		var h := UI.hbox(8)
		v.add_child(h)
		h.add_child(UI.head(b.name, 21))
		h.add_child(UI.gap())
		h.add_child(UI.label("From wave %s" % NumberFormat.group(a) if i + 1 == bands.size() else "Waves %s to %s" % [NumberFormat.group(a), NumberFormat.group(int(bands[i + 1].from) - 1)], 18, UI.soft()))
		var t := "Boss every %d waves, a new realm every %d." % [int(b.boss_every), int(b.realm_waves)]
		if int(b.stride) > 1: t += " One clear can count for up to %d waves." % int(b.stride)
		v.add_child(UI.para(t, 18, UI.soft()))
		var rules := PackedStringArray()
		for r: Dictionary in Waves.data().rules:
			if int(r.from) >= a and (i + 1 == bands.size() or int(r.from) < int(bands[i + 1].from)): rules.append("%s (every %d waves): %s" % [r.name, int(r.every), Waves.general(r)])
		for r in rules: v.add_child(UI.para("New rule: " + r, 17))
