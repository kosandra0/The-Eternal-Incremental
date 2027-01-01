extends Screen
## Events: the one that runs now with its goals and battle, the calendar, what is being prepared, and the Ribbon Stall.

const TABS := ["Now", "Calendar", "Ribbon Stall"]
static var tab := "Now"


func _init() -> void:
	setup("Events", "festival_ribbons")


func start() -> void:
	watch(Events.festival_changed)
	watch(Events.mode_changed, 1)
	if arg is String and arg in TABS: tab = arg


func build() -> void:
	bar.add_child(tabs(TABS, tab, func(n: String) -> void:
		tab = n
		to_top()
		rebuild()))
	var fs := Game.festivals
	if fs.running() >= 0: Game.state.festival["seen"] = fs.running()
	match tab:
		"Now": _now()
		"Calendar": _calendar()
		_: _stall()


static func left(days: float) -> String:
	var h := maxi(1, ceili(days * 24.0))
	if h >= 24: return "%d day%s %d hour%s" % [h / 24, "" if h / 24 == 1 else "s", h % 24, "" if h % 24 == 1 else "s"]
	return "%d hour%s" % [h, "" if h == 1 else "s"]


# --- now ------------------------------------------------------------------------------------

func _now() -> void:
	var fs := Game.festivals
	var n := fs.running()
	if n < 0:
		note("The road rests today. The next event begins soon.")
		_soonest()
		return
	var ev := fs.event()
	var c := UI.card(UI.WARM, Color(ev.colour), 14)
	body.add_child(c)
	var v := UI.vbox(6)
	c.add_child(v)
	var h := UI.hbox(10)
	v.add_child(h)
	h.add_child(UI.icon("festival_ribbons", 46))
	h.add_child(UI.head(ev.name, 27))
	h.add_child(UI.gap())
	var t := UI.label("", 18, UI.soft(), true)
	h.add_child(t)
	live(func() -> void: UI.set_text(t, "ends in " + left(fs.ends(n) - fs.now())))
	v.add_child(UI.para(ev.text, 19))
	v.add_child(UI.para("On the main road: %s" % Content.text_mods(ev.mods), 19, UI.GREEN))
	if not fs.joined():
		if fs.open(): v.add_child(UI.button("Take part", func() -> void:
			if fs.join():
				Audio.play("unlock")
				rebuild(), "Green"))
		else:
			v.add_child(UI.locked_button("Take part from wave %d on" % int(Content.festival_data.wave), _closed_why()))
		v.add_child(UI.para("The goals below begin to count when you take part. What you did before does not count.", 18, UI.TERRA))
		v.add_child(UI.para("Taking part is free. The event comes back after %d weeks, with everything you see here." % Content.festivals.size(), 17, UI.soft()))
	else: v.add_child(UI.label("You are taking part", 19, UI.GREEN, true))
	section("Goals")
	var gc := UI.card()
	body.add_child(gc)
	var gv := UI.vbox(9)
	gc.add_child(gv)
	for i in ev.goals.size(): _goal(gv, ev, i)
	var k := UI.hbox(10)
	gv.add_child(k)
	k.add_child(UI.icon("g_star", 26, UI.GOLD))
	var lv := fs.level(ev.id)
	k.add_child(UI.para("All goals: %s. %s It gives %s for good%s." % [ev.keepsake.name, ev.keepsake.text, Content.text_mods(ev.keepsake.mods),
		", and more each time you earn it, up to %d times (now %d)" % [int(Content.festival_data.keepsake_max), lv]], 18))
	section("Event battle")
	var b: Dictionary = ev.battle
	var bc := UI.card()
	body.add_child(bc)
	var bh := UI.hbox(10)
	bc.add_child(bh)
	var bv := UI.vbox(1)
	bh.add_child(bv)
	bv.add_child(UI.label(b.name, 21, null, true))
	bv.add_child(UI.para("%s %d waves, as hard as your current run." % [b.text, int(b.waves)], 18, UI.soft()))
	bh.add_child(UI.icon("festival_ribbons", 24))
	bh.add_child(UI.label(str(ceili(float(b.pay) * Game.modes.trials.scale())), 20, null, true))
	var go := UI.button("Enter", func() -> void:
		if not fs.joined():
			Events.toast.emit("Press Take part first. Then this battle is open to you." if fs.open() else _closed_why(), "lock")
			return
		if Game.mode != "main":
			Events.toast.emit("Finish the current run first.", "warn")
			return
		var e := Game.modes.begin("festival", ev.id)
		if e.is_empty(): closed.emit()
		else: Events.toast.emit(e, "warn"), "Terra" if fs.joined() else "Lock", "" if fs.joined() else "g_lock", UI.fs(18))
	bh.add_child(go)
	_soonest()


func _closed_why() -> String:
	return "Events open at wave %d. Your best wave is %d: clear %d more." % [int(Content.festival_data.wave), Game.state.best_wave_ever, maxi(1, int(Content.festival_data.wave) - 1 - Game.state.best_wave_ever)]


func _goal(to: Container, ev: Dictionary, i: int) -> void:
	var fs := Game.festivals
	var g: Dictionary = ev.goals[i]
	var v := UI.vbox(2)
	to.add_child(v)
	var h := UI.hbox(8)
	v.add_child(h)
	h.add_child(UI.para(fs.goal_text(g), 19))
	var l := UI.label("", 18, UI.soft(), true)
	h.add_child(l)
	h.add_child(UI.icon("festival_ribbons", 22))
	h.add_child(UI.label(str(ceili(float(g.pay) * Game.modes.trials.scale())), 19, null, true))
	var b := UI.bar(UI.GREEN, 11)
	v.add_child(b)
	live(func() -> void:
		var n := fs.count(i)
		b.value = n / float(g.n)
		if not fs.joined():
			UI.set_text(l, "starts when you take part")
			return
		UI.set_text(l, "Done" if fs.is_done(i) else "%s of %s" % [NumberFormat.group(n), NumberFormat.group(int(g.n))]))


func _soonest() -> void:
	section("Next")
	for n: int in Game.festivals.upcoming(2): _coming(n)


# --- calendar -------------------------------------------------------------------------------

func _coming(n: int) -> void:
	var fs := Game.festivals
	var ev := fs.of_slot(n)
	var c := UI.card(UI.CARD, UI.LINE, 11)
	body.add_child(c)
	var h := UI.hbox(12)
	c.add_child(h)
	var mark := ColorRect.new()
	mark.color = Color(ev.colour)
	mark.custom_minimum_size = Vector2(7, 40)
	h.add_child(mark)
	var v := UI.vbox(1)
	h.add_child(v)
	v.add_child(UI.label(ev.name, 21, null, true))
	v.add_child(UI.para(ev.text, 18, UI.soft()))
	v.add_child(UI.para("%s to %s  ·  %s" % [fs.day_text(fs.starts(n)), fs.day_text(fs.ends(n) - 1), Content.text_mods(ev.mods)], 17))
	var r := UI.vbox(3)
	r.size_flags_horizontal = Control.SIZE_SHRINK_END
	h.add_child(r)
	var t := UI.label("", 17, UI.TERRA, true)
	r.add_child(t)
	live(func() -> void: UI.set_text(t, "in " + left(fs.starts(n) - fs.now())))
	var on := fs.reminds(ev.id)
	r.add_child(UI.button("Will remind you" if on else "Remind me", func() -> void:
		fs.remind(ev.id, not on)
		rebuild(), "On" if on else "", "g_bell"))


func _calendar() -> void:
	note("A new event begins every week and lasts %d days. After the last one the round begins again, so nothing is ever gone for good." % int(Content.festival_data.days))
	for n: int in Game.festivals.upcoming(Content.festivals.size() - 1): _coming(n)
	section("In preparation")
	note("These are planned and not made yet, so they carry no date.")
	for s: Dictionary in Content.festival_data.soon:
		var c := UI.card(UI.DEEP, UI.LINE, 11)
		body.add_child(c)
		var h := UI.hbox(10)
		c.add_child(h)
		var v := UI.vbox(1)
		h.add_child(v)
		v.add_child(UI.label(s.name, 21, null, true))
		v.add_child(UI.para(s.text, 18, UI.soft()))
		h.add_child(UI.chip("Coming later", UI.GOLD))


# --- stall ----------------------------------------------------------------------------------

func _stall() -> void:
	var shop: Dictionary = Content.shops.festival
	var top := UI.hbox(8)
	body.add_child(top)
	top.add_child(UI.icon("festival_ribbons", 32))
	top.add_child(UI.head("Your ribbons", 23))
	top.add_child(UI.gap())
	var l := UI.label("", 23, null, true)
	top.add_child(l)
	live(func() -> void: UI.set_text(l, UI.num(Game.economy.balance("festival_ribbons"))))
	note("Everything bought here stays through every reset.")
	Screen.perk_cards(self, shop.perks)
	section("Keepsakes")
	var c := UI.card()
	body.add_child(c)
	var v := UI.vbox(6)
	c.add_child(v)
	for id: String in Content.festivals:
		var k: Dictionary = Content.festivals[id].keepsake
		var lv := Game.festivals.level(id)
		var h := UI.hbox(8)
		v.add_child(h)
		h.add_child(UI.icon("g_star" if lv > 0 else "g_lock", 20, UI.GOLD if lv > 0 else UI.soft()))
		h.add_child(UI.para("%s, from %s" % [k.name, Content.festivals[id].name], 18, null if lv > 0 else UI.soft()))
		h.add_child(UI.label("%s%s" % [Content.text_mods(k.mods), " ×%d" % lv if lv > 0 else ""], 17, UI.GREEN if lv > 0 else UI.soft(), true))
