extends Screen
## The commander: name, title, rank, favourite fighter, collections and records.

static var picking := false


func _init() -> void:
	setup("Profile", "nav_fighters")


func start() -> void:
	watch(Events.achievement_unlocked, 1)
	watch(Events.milestone_reached, 1)
	watch(Events.fighter_recruited, 1)


func build() -> void:
	_banner()
	if picking: _pick()
	_rank()
	_numbers()
	_company()
	_collections()
	_records()
	var h := UI.hbox(8)
	body.add_child(h)
	h.add_child(UI.button("Detailed statistics", func() -> void: Events.open_screen.emit("statistics", null), "Green"))
	h.add_child(UI.button("Copy summary", func() -> void:
		DisplayServer.clipboard_set(Game.tracker.summary())
		Events.toast.emit("Your progress was copied as text", "info")))


func _banner() -> void:
	var s := Game.state
	var c := UI.card(UI.WARM, UI.GOLD, 14)
	body.add_child(c)
	var h := UI.hbox(16)
	c.add_child(h)
	var f := Game.tracker.face()
	if not f.is_empty():
		var b := UI.portrait_button(f, 112, "")
		b.tooltip_text = "Choose another portrait"
		b.pressed.connect(func() -> void:
			picking = not picking
			rebuild())
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(b)
	var v := UI.vbox(4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var n := LineEdit.new()
	n.name = "CommanderName"
	n.text = s.name
	n.max_length = 24
	n.placeholder_text = "Commander"
	n.tooltip_text = "Your name. It stays in your save."
	n.add_theme_font_size_override("font_size", UI.fs(25))
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var keep := func(t: String) -> void: s.name = clean(t)
	n.text_changed.connect(keep)
	n.text_submitted.connect(func(_t: String) -> void: n.release_focus())
	v.add_child(n)
	v.add_child(UI.head(Game.tracker.rank().name, 23))
	v.add_child(UI.para(Game.tracker.rank().text, 18, UI.soft()))
	if s.titles.size() > 0:
		var o := OptionButton.new()
		o.add_item("No title")
		for t: String in s.titles: o.add_item(t)
		o.selected = s.titles.find(s.title) + 1
		o.item_selected.connect(func(i: int) -> void: s.title = "" if i == 0 else s.titles[i - 1])
		v.add_child(o)
	v.add_child(UI.label("On watch since %s" % Time.get_date_string_from_unix_time(s.created_at), 17, UI.soft()))


## Names keep to one line and never end up empty.
static func clean(t: String) -> String:
	var x := t.replace("\n", " ").replace("\t", " ").strip_edges().left(24)
	return x if not x.is_empty() else "Commander"


func _pick() -> void:
	var c := UI.card(UI.DEEP)
	body.add_child(c)
	var v := UI.vbox(6)
	c.add_child(v)
	v.add_child(UI.label("Portrait", 19, null, true))
	var g := HFlowContainer.new()
	v.add_child(g)
	var ids: Array = Game.state.fighters.keys().filter(func(i: String) -> bool: return Game.state.fighters[i].get("fav", false))
	for id: String in Game.tracker.strongest(24):
		if not id in ids: ids.append(id)
	for id: String in ids.slice(0, 28):
		var b := UI.portrait_button(id, 58, "")
		b.tooltip_text = Content.fighters[id].name
		b.pressed.connect(func() -> void:
			Game.state.flags["profile_face"] = id
			picking = false
			Audio.play("click")
			rebuild())
		g.add_child(b)


func _rank() -> void:
	var nx := Game.tracker.next_rank()
	if nx.is_empty(): return
	var now := Game.tracker.rank()
	var p := UI.bar(UI.GOLD, 12)
	body.add_child(p)
	var l := UI.label("", 18, UI.soft())
	body.add_child(l)
	live(func() -> void:
		var w := Game.state.best_wave_ever
		p.value = (w - float(now.wave)) / maxf(1.0, float(nx.wave) - float(now.wave))
		UI.set_text(l, "Next rank: %s at wave %s" % [nx.name, NumberFormat.group(int(nx.wave))]))


func _numbers() -> void:
	var s := Game.state
	var g := UI.grid(3, 8, 8)
	body.add_child(g)
	for x: Array in [["Best wave", func() -> String: return NumberFormat.group(s.best_wave_ever)], ["Squad damage/s", func() -> String: return UI.num(Game.stats.squad_dps())],
			["Time played", func() -> String: return NumberFormat.duration(s.playtime)], ["Enemies defeated", func() -> String: return UI.num(s.stat_big("kills"))],
			["Bosses defeated", func() -> String: return UI.num(s.stat_big("bosses"))], ["Rebirths", func() -> String: return str(s.rebirths_total)]]:
		var l := tile(g, x[0])
		live(func() -> void: UI.set_text(l, x[1].call()))


## A small card with a caption and a large value; returns the label of the value.
static func tile(to: Control, caption: String) -> Label:
	var c := UI.card(UI.CARD, UI.LINE, 10)
	to.add_child(c)
	var v := UI.vbox(0)
	c.add_child(v)
	v.add_child(UI.label(caption, 17, UI.soft()))
	var l := UI.label("", 24, null, true)
	v.add_child(l)
	return l


func _company() -> void:
	var ids := Game.tracker.strongest(6)
	if ids.is_empty(): return
	section("Strongest of the company")
	var h := HFlowContainer.new()
	body.add_child(h)
	for id: String in ids:
		var b := UI.portrait_button(id, 74, "")
		var i: Dictionary = Game.state.fighters[id]
		b.tooltip_text = "%s\nLevel %d, mastery %d" % [Content.fighters[id].name, int(i.level), Game.fighters.mastery_level(id)]
		b.pressed.connect(func() -> void: Events.open_screen.emit("fighters", id))
		h.add_child(b)


func _collections() -> void:
	section("Collections")
	var c := UI.card()
	body.add_child(c)
	var g := UI.grid(3, 12, 6)
	c.add_child(g)
	for x: Array in Game.tracker.collections():
		g.add_child(UI.label(x[0], 19, UI.soft()))
		var p := UI.bar(UI.GREEN if int(x[1]) >= int(x[2]) else UI.GOLD, 10)
		p.value = float(x[1]) / maxf(1.0, float(x[2]))
		p.custom_minimum_size.x = 150
		g.add_child(p)
		g.add_child(UI.label("%s of %s" % [NumberFormat.group(x[1]), NumberFormat.group(x[2])], 19, null, true))


func _records() -> void:
	var r := Game.tracker.records()
	section("Records")
	if r.is_empty() and Game.state.runs.is_empty():
		note("Records of side modes and finished runs appear here.")
		return
	if r.size() > 0:
		var c := UI.card()
		body.add_child(c)
		var g := UI.grid(2, 20, 6)
		c.add_child(g)
		for x: Array in r:
			g.add_child(UI.label(x[0], 19, UI.soft()))
			g.add_child(UI.label(x[1], 19, null, true))
	runs(body, 5)


## Finished runs, best first. These are this player's own runs, kept in the save.
static func runs(to: Control, n: int) -> void:
	var list: Array = Game.state.runs.slice(0, n)
	if list.is_empty(): return
	var c := UI.card()
	to.add_child(c)
	var v := UI.vbox(5)
	c.add_child(v)
	v.add_child(UI.label("Your best runs", 20, null, true))
	for i in list.size():
		var x: Dictionary = list[i]
		var h := UI.hbox(10)
		v.add_child(h)
		h.add_child(UI.label("%d." % (i + 1), 19, UI.soft()))
		h.add_child(UI.label("Wave %s" % NumberFormat.group(int(x.wave)), 19, null, true))
		h.add_child(UI.label("in %s" % NumberFormat.duration(float(x.time)), 18, UI.soft()))
		h.add_child(UI.gap())
		h.add_child(UI.label("%s, %s" % [(x.layer as String).capitalize(), Time.get_date_string_from_unix_time(int(x.at))], 17, UI.soft()))
