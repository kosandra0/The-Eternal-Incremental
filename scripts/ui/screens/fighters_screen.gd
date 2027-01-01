extends Screen
## Roster and the detail page of one fighter: level, evolve, ascend, target policy, gear, abilities.

static var batch := 1
## The view stays as it was when the page is opened again.
static var view := "Mine"
static var words := ""
static var by := {"role": "", "element": "", "faction": "", "rarity": "", "row": "", "source": ""}
static var order := "Strength"
static var more := false

const VIEWS := ["Mine", "Open", "On the field", "Favourites", "Coming", "Everyone"]
const ORDERS := ["Strength", "Newest", "Name", "Level", "Mastery", "Rarity", "Unlock wave"]
const RARITY := ["Common", "Uncommon", "Rare", "Epic", "Legendary"]
const RCOL := {"Common": "#8a7a66", "Uncommon": "#5c8a44", "Rare": "#3f74a8", "Epic": "#8450a8", "Legendary": "#c07818"}
const STATE := {"locked": ["Locked", "#8a7a66"], "next": ["Coming soon", "#8a7a66"], "open": ["Can join", "#b5533c"], "owned": ["Recruited", "#5c8a44"], "deployed": ["On the field", "#3f7a4c"],
	"away": ["Exploring", "#c07818"], "mastered": ["Mastered", "#8450a8"]}
var sel := ""
var preview := -1
var list: Array = []
var _open_n := 0
var _find: LineEdit


func _init() -> void:
	setup("Fighters", "nav_fighters")


func start() -> void:
	if arg is String and Content.fighters.has(arg):
		sel = arg
	elif arg is Dictionary and arg.has("faction"):
		view = "Everyone"
		by.faction = arg.faction
	_open_n = Game.fighters.offers().size()
	watch(Events.fighter_recruited, 1)
	watch(Events.fighter_evolved, 1)
	watch(Events.formation_changed)
	watch(Events.inventory_changed)
	Events.wave_completed.connect(_on_wave)


## A new wave only matters here when it lets someone new in.
func _on_wave(_w: Variant) -> void:
	var n := Game.fighters.offers().size()
	if n != _open_n:
		_open_n = n
		rebuild()


func build() -> void:
	if sel.is_empty(): _roster()
	else: _detail()


func _batch_row() -> HBoxContainer:
	var h := UI.hbox(5)
	h.add_child(UI.label("Buy", 18, UI.soft()))
	for n: int in [1, 10, 25, 0]:
		h.add_child(UI.button("×%d" % n if n > 0 else "Max", func() -> void:
			batch = n
			rebuild(), "On" if batch == n else ""))
	return h


func _roster() -> void:
	var fs := Game.fighters
	var h := UI.hbox(6)
	h.add_child(_batch_row())
	h.add_child(UI.gap())
	var cl := UI.button("Calls", func() -> void: Events.open_screen.emit("recruit", null), "Terra", "nav_fighters", 26)
	cl.tooltip_text = "Recruitment calls: someone new for less than the direct price"
	h.add_child(cl)
	bar.add_child(h)
	bar.add_child(tabs(VIEWS, view, func(n: String) -> void:
		view = n
		to_top()
		rebuild()))
	var sr := UI.hbox(6)
	_find = LineEdit.new()
	_find.placeholder_text = "Search name, role, ability..."
	_find.text = words
	_find.clear_button_enabled = true
	_find.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_find.custom_minimum_size.y = 42
	_find.text_changed.connect(func(t: String) -> void:
		words = t
		_fill())
	sr.add_child(_find)
	var o := _pick("Sort by", ORDERS, order, func(v: String) -> void: order = v)
	o.tooltip_text = "Sort by"
	sr.add_child(o)
	var on := by.values().filter(func(v: String) -> bool: return not v.is_empty()).size()
	sr.add_child(UI.button("Filter" if on == 0 else "Filter (%d)" % on, func() -> void:
		more = not more
		rebuild(), "On" if more or on > 0 else ""))
	bar.add_child(sr)
	if more:
		var g := UI.grid(3, 6, 6)
		var roles := {}
		var els := {}
		for id: String in Content.fighter_order:
			roles[Content.fighters[id].role] = true
			els[Content.fighters[id].element] = true
		var rl: Array = roles.keys()
		rl.sort()
		var el: Array = els.keys()
		el.sort()
		var fa: Array = Content.factions.keys().map(func(k: String) -> String: return Content.factions[k].name)
		for q: Array in [["role", "Any role", rl], ["element", "Any element", el], ["faction", "Any origin", fa], ["rarity", "Any rarity", RARITY], ["row", "Any row", ["Front", "Middle", "Back"]],
				["source", "Any source", ["The road", "Contracts", "Rift Defense", "Chrono Citadel", "Eternal Gauntlet"]]]:
			var cur: String = by[q[0]]
			if q[0] == "faction" and not cur.is_empty(): cur = Content.factions[cur].name
			g.add_child(_pick(q[1], [q[1]] + q[2], cur if not cur.is_empty() else q[1], func(v: String) -> void:
				var id := ""
				if v != q[1]: id = Content.factions.keys()[fa.find(v)] if q[0] == "faction" else v
				by[q[0]] = id))
		var clr := UI.button("Clear filters", func() -> void:
			for k: String in by: by[k] = ""
			rebuild(), "Flat")
		bar.add_child(g)
		bar.add_child(clr)
	_fill()


func _pick(_label: String, names: Array, current: String, cb: Callable) -> OptionButton:
	var o := OptionButton.new()
	for i in names.size(): o.add_item(names[i], i)
	o.selected = maxi(0, names.find(current))
	o.fit_to_longest_item = false
	o.clip_text = true
	o.custom_minimum_size = Vector2(150, 42)
	o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	o.item_selected.connect(func(i: int) -> void:
		cb.call(names[i])
		to_top()
		rebuild())
	return o


## Who is shown, in which order. Static data first, so a thousand entries stay cheap.
static func select() -> Array:
	var fs := Game.fighters
	var w := words.strip_edges().to_lower()
	var src: Array = Content.fighter_order
	match view:
		"Mine", "Favourites": src = Game.state.fighters.keys()
		"On the field": src = fs.deployed()
		"Open": src = fs.offers().duplicate()
	var out: Array = []
	var modes := {"Contracts": "contracts", "Rift Defense": "rift", "Chrono Citadel": "citadel", "Eternal Gauntlet": "gauntlet"}
	for id: String in src:
		var d: Dictionary = Content.fighters[id]
		if not by.role.is_empty() and d.role != by.role: continue
		if not by.element.is_empty() and d.element != by.element: continue
		if not by.faction.is_empty() and d.faction != by.faction: continue
		if not by.rarity.is_empty() and d.rarity != by.rarity: continue
		if not by.row.is_empty() and d.row != {"Front": "front", "Middle": "mid", "Back": "back"}[by.row]: continue
		if not by.source.is_empty() and d.get("source", {}).get("mode", "") != modes.get(by.source, ""): continue
		if view == "Favourites" and not Game.state.fighters[id].get("fav", false): continue
		if view == "Coming" and fs.status(id) != "next": continue
		if not w.is_empty():
			if fs.status(id) == "locked": continue
			var hay := "%s %s %s %s %s %s" % [d.name, d.role, d.element, d.passive.text, d.abilities[0].name + " " + d.abilities[0].text, d.abilities[1].name + " " + d.abilities[1].text]
			if not hay.to_lower().contains(w): continue
		out.append(id)
	var key := {}
	for id: String in out:
		var d: Dictionary = Content.fighters[id]
		var i := fs.inst(id)
		match order:
			"Strength": key[id] = Game.stats.fighter(id).theoretical_dps().log10f() if not i.is_empty() else -1.0e6 + StatService.unlock_power(d).log10f()
			"Newest": key[id] = float(i.acquired) if not i.is_empty() else -1.0e6 + int(d.wave)
			"Level": key[id] = float(i.get("level", -1))
			"Mastery": key[id] = float(i.get("mastery", -1.0))
			"Rarity": key[id] = float(RARITY.find(d.rarity))
			"Unlock wave": key[id] = -float(d.wave)
	if order == "Name": out.sort_custom(func(a: String, b: String) -> bool: return Content.fighters[a].name.naturalnocasecmp_to(Content.fighters[b].name) < 0)
	elif view == "Coming": out.sort_custom(func(a: String, b: String) -> bool: return Content.fighters[a].wave < Content.fighters[b].wave)
	else: out.sort_custom(func(a: String, b: String) -> bool: return key[a] > key[b] if key[a] != key[b] else a < b)
	return out


func _fill() -> void:
	UI.clear(body)
	list = select()
	var fs := Game.fighters
	var info := UI.label("%s shown  ·  %d recruited  ·  %d can join  ·  %d of %d on the field" % [NumberFormat.group(list.size()), Game.state.fighters.size(), fs.offers().size(), fs.deployed().size(), fs.deploy_limit()], 17, UI.soft())
	info.tooltip_text = "%s fighters exist in this version. You can recruit those whose wave you have reached.\nRecruited fighters stay in your reserve; only those on the field fight." % NumberFormat.group(Content.fighters.size())
	info.mouse_filter = Control.MOUSE_FILTER_PASS
	body.add_child(info)
	if view in ["Mine", "On the field"] and words.is_empty() and not fs.deployed().is_empty():
		var h := UI.hbox(6)
		var a := UI.button("Level the field", func() -> void:
			var n := fs.level_team(batch if batch > 0 else 10)
			if n > 0: Audio.play("level")
			Events.toast.emit("%d levels bought" % n if n > 0 else "Not enough Coins for the next step", "info" if n > 0 else "warn"), "Green")
		a.tooltip_text = "Buys levels for everyone on the field, cheapest first, until the Coins run out. Locked fighters are skipped."
		h.add_child(a)
		var e := UI.button("Evolve all ready", func() -> void:
			var n := fs.evolve_ready()
			if n > 0: Audio.play("evolve")
			Events.toast.emit("%d evolved" % n if n > 0 else "Nobody is ready to evolve", "info"))
		e.tooltip_text = "Evolves everyone who has the level and the price. Locked fighters are skipped."
		h.add_child(e)
		body.add_child(h)
	if list.is_empty():
		note({"Open": "Everyone who can join has joined. New faces come with new waves.", "Favourites": "Mark a fighter with the star on their page.", "On the field": "The field is empty."}.get(view, "Nobody matches."))
		return
	body.add_child(VirtualList.build(list.size(), 100.0, _row, scroll))
	var near := newcomers()
	if near.size() > 0:
		section("Looking for work")
		for id: String in near: body.add_child(_card(id))
		var n := fs.offers().size()
		if n > near.size(): body.add_child(UI.button("See all %d who can join" % n, func() -> void:
			view = "Open"
			to_top()
			rebuild()))


## A small company sees the cheapest fighters who could join below its own; a large one has the "Open" view.
static func newcomers() -> Array:
	var fs := Game.fighters
	if view != "Mine" or Game.state.fighters.size() >= 8 or not words.strip_edges().is_empty() or by.values().any(func(v: String) -> bool: return not v.is_empty()): return []
	var out: Array = fs.offers().filter(func(id: String) -> bool: return Content.fighters[id].get("source", {}).is_empty())
	var price := {}
	for id: String in out: price[id] = fs.recruit_cost(id).coins
	out.sort_custom(func(a: String, b: String) -> bool: return (price[a] as BigNum).lt(price[b]))
	return out.slice(0, 3)


func _row(i: int) -> Control:
	return _card(list[i])


func _card(id: String) -> Control:
	var d: Dictionary = Content.fighters[id]
	var fs := Game.fighters
	var st := fs.status(id)
	var own := fs.owned(id)
	var c := UI.card(UI.DEEP if st == "locked" else (UI.WARM if st == "open" else UI.CARD), UI.GREEN if st == "deployed" else (UI.TERRA if st == "open" else UI.LINE), 8)
	var h := UI.hbox(10)
	c.add_child(h)
	var fb := Button.new()
	fb.theme_type_variation = "FlatButton"
	fb.custom_minimum_size = Vector2(80, 80)
	fb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var img := UI.face(id, 78)
	img.position = Vector2(1, 1)
	fb.add_child(img)
	h.add_child(fb)
	var v := UI.vbox(1)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	var top := UI.hbox(6)
	v.add_child(top)
	if st == "locked":
		img.modulate = Color(0.25, 0.18, 0.13, 0.75)
		fb.disabled = true
		top.add_child(UI.label(d.role, 20, UI.soft(), true))
		top.add_child(UI.icon("g_lock", 20, UI.SOFT))
		v.add_child(UI.label("%s  ·  joins at wave %s" % [Content.factions[d.faction].name, NumberFormat.group(int(d.wave))], 17, UI.soft()))
		return c
	fb.tooltip_text = "Open " + str(d.name)
	fb.pressed.connect(_select.bind(id))
	var n := UI.label(d.name, 20, null, true)
	n.clip_text = true
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n.tooltip_text = "%s, %s, %s" % [d.role, d.element, Content.factions[d.faction].name]
	n.mouse_filter = Control.MOUSE_FILTER_PASS
	top.add_child(n)
	if own and fs.inst(id).get("fav", false): top.add_child(UI.icon("g_star", 20, UI.GOLD))
	if own and fs.inst(id).get("lock", false): top.add_child(UI.icon("g_lock", 18, UI.SOFT))
	var chips := UI.hbox(5)
	v.add_child(chips)
	chips.add_child(UI.chip(d.role, Color(RCOL[d.rarity])))
	if own and fs.can_evolve(id): chips.add_child(UI.chip("Can evolve", UI.TERRA))
	elif own and fs.can_ascend(id): chips.add_child(UI.chip("Can ascend", UI.TERRA))
	else: chips.add_child(UI.chip(STATE[st][0], Color(STATE[st][1])))
	if own:
		var info := UI.label("", 17, UI.soft())
		info.clip_text = true
		v.add_child(info)
		var b := UI.bar(UI.GOLD, 7)
		v.add_child(b)
		var up := func() -> void:
			var lv := int(fs.inst(id).level)
			var nx := StatService.next_milestone(lv)
			UI.set_text(info, "Level %d  ·  %s damage/s  ·  x2 at %d" % [lv, UI.num(Game.stats.fighter(id).theoretical_dps()), nx])
			b.value = _toward(lv, nx)
		_tick(c, up)
		h.add_child(_level_button(id, c))
	elif st == "open":
		var t := UI.label(d.abilities[0].text, 17, UI.soft())
		t.clip_text = true
		v.add_child(t)
		h.add_child(_join_button(id, c))
	else:
		v.add_child(UI.label("Joins at wave %s" % NumberFormat.group(int(d.wave)), 17, UI.soft()))
	return c


## Refreshes a row five times a second for as long as it exists.
static func _tick(c: Control, f: Callable) -> void:
	f.call()
	var t := Timer.new()
	t.wait_time = 0.2
	t.autostart = true
	t.timeout.connect(f)
	c.add_child(t)


func _join_button(id: String, row: Control) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var b := UI.button("Recruit", func() -> void: Game.fighters.recruit(id), "Terra")
	b.custom_minimum_size.x = 128
	v.add_child(b)
	var c := CostRow.make(Game.fighters.recruit_cost(id), 18)
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(c)
	_tick(row, func() -> void:
		c.set_cost(Game.fighters.recruit_cost(id))
		b.disabled = not c.refresh())
	return v


static func _toward(lv: int, nx: int) -> float:
	var before := 1
	for m: float in Content.balance.fighter.milestones:
		if int(m) <= lv: before = int(m)
	if nx - before > 50: before = nx - 50
	return clampf((lv - before) / float(maxi(1, nx - before)), 0.0, 1.0)


func _level_button(id: String, row: Control = null) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var b := UI.button("Level", func() -> void:
		var n := batch if batch > 0 else Game.fighters.level_affordable(id)
		if Game.fighters.level_up(id, n) > 0: Audio.play("level"), "Green")
	b.custom_minimum_size.x = 128
	v.add_child(b)
	var c := CostRow.make({}, 18)
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(c)
	var up := func() -> void:
		var can := Game.fighters.level_affordable(id)
		var n := batch if batch > 0 else maxi(1, can)
		b.text = "Level +%d" % n
		c.set_cost(Game.fighters.level_cost(id, n))
		b.disabled = can < n
	if row != null: _tick(row, up)
	else: live(up)
	return v


func _select(id: String) -> void:
	sel = id
	preview = -1
	to_top()
	rebuild()


func _detail() -> void:
	var id := sel
	var d: Dictionary = Content.fighters[id]
	var fs := Game.fighters
	var inst := fs.inst(id)
	var nav := UI.hbox(6)
	nav.add_child(UI.button("All fighters", func() -> void: _select(""), "", "g_back"))
	nav.add_child(UI.gap())
	nav.add_child(_batch_row())
	bar.add_child(nav)
	var own := fs.owned(id)
	var top := UI.hbox(16)
	body.add_child(top)
	var side := UI.vbox(4)
	side.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	top.add_child(side)
	var pic := UI.card(UI.WARM, Color(RCOL[d.rarity]), 4)
	pic.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var evo := preview if preview >= 0 else mini(3, int(inst.get("evo", 0)))
	pic.add_child(ModelView.make(id, evo, Vector2(210, 236)))
	side.add_child(pic)
	var ev_row := UI.hbox(4)
	for i in 4:
		var eb := UI.button(str(i + 1), func() -> void:
			preview = i
			rebuild(), "On" if i == evo else "")
		eb.tooltip_text = "Show evolution %d" % (i + 1)
		eb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ev_row.add_child(eb)
	side.add_child(ev_row)
	var v := UI.vbox(5)
	top.add_child(v)
	v.add_child(UI.head(d.name, 28))
	var chips := HFlowContainer.new()
	v.add_child(chips)
	chips.add_child(UI.chip(d.rarity, Color(RCOL[d.rarity])))
	for t: String in [d.role, d.element, {"front": "Front row", "mid": "Middle row", "back": "Back row"}[d.row], Content.factions[d.faction].name]: chips.add_child(UI.chip(t, UI.BLUE))
	if int(inst.get("rank", 0)) > 0: chips.add_child(UI.chip("Ascended x%d" % int(inst.rank), UI.GOLD))
	v.add_child(UI.para(d.lore, 18, UI.soft()))
	if not own:
		_newcomer(id, d, v)
		return
	var place := UI.hbox(8)
	v.add_child(place)
	var out := fs.on_expedition(id)
	var on := fs.position_of(id).x >= 0
	var ln_open := fs.lanes_open() > 1
	var pb := UI.button("Withdraw" if on else ("To lane %d" % (Game.state.lane_sel + 1) if ln_open else "Deploy"), func() -> void:
		if on: fs.remove(id)
		elif not fs.auto_place(id, Game.state.lane_sel): Events.toast.emit("All %d deployment slots are in use." % fs.deploy_limit() if fs.deployed().size() >= fs.deploy_limit() else "This lane is full.", "warn"), "" if on else "Green")
	pb.disabled = out
	place.add_child(pb)
	place.add_child(UI.button("Formation", func() -> void: Events.open_screen.emit("formation", null)))
	for q: Array in [["fav", "g_star", "Favourite: shown first in its own list"], ["lock", "g_lock", "Lock: bulk actions leave this fighter alone"]]:
		var fb := UI.button("", func() -> void:
			fs.toggle(id, q[0])
			rebuild(), "On" if inst.get(q[0], false) else "", q[1], 24)
		fb.tooltip_text = q[2]
		place.add_child(fb)
	# level
	var lc := UI.card()
	body.add_child(lc)
	var lh := UI.hbox(12)
	lc.add_child(lh)
	var lv := UI.vbox(4)
	lh.add_child(lv)
	var lt := UI.label("", 22, null, true)
	lv.add_child(lt)
	var lb := UI.bar(UI.GOLD, 12)
	lv.add_child(lb)
	var ln := UI.label("", 18, UI.soft())
	lv.add_child(ln)
	lh.add_child(_level_button(id))
	live(func() -> void:
		var l := int(inst.level)
		var nx := StatService.next_milestone(l)
		UI.set_text(lt, "Level %d" % l)
		UI.set_text(ln, "Level %d doubles power" % nx)
		lb.value = _toward(l, nx))
	# statistics
	var g := UI.grid(4, 14, 6)
	var gc := UI.card()
	gc.add_child(g)
	body.add_child(gc)
	for st: Array in [["Damage/s", func(s: FighterStats) -> String: return UI.num(s.theoretical_dps())], ["Health", func(s: FighterStats) -> String: return UI.num(s.hp)],
			["Hit", func(s: FighterStats) -> String: return UI.num(s.dmg)], ["Attack every", func(s: FighterStats) -> String: return "%.2f s" % s.interval],
			["Critical", func(s: FighterStats) -> String: return "%s ×%.2f" % [NumberFormat.percent(s.crit, 0), s.critdmg]], ["Range", func(s: FighterStats) -> String: return "%.1f" % s.range],
			["Armour", func(s: FighterStats) -> String: return "%d" % roundi(s.armour)], ["Mastery", func(_s: FighterStats) -> String: return str(fs.mastery_level(id))]]:
		g.add_child(UI.label(st[0], 18, UI.soft()))
		var l := UI.label("", 19, null, true)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(l)
		live(func() -> void: UI.set_text(l, (st[1] as Callable).call(Game.stats.fighter(id))))
	# evolve and ascend
	var ev := UI.card(UI.CARD, UI.TERRA if fs.can_evolve(id) else UI.LINE)
	body.add_child(ev)
	var evv := UI.vbox(5)
	ev.add_child(evv)
	evv.add_child(UI.label("Evolution %d" % (int(inst.evo) + 1), 21, null, true))
	evv.add_child(UI.para("×%s power. %s" % [NumberFormat.f(Content.balance.fighter.evolve_mult, 1), d.evolution], 18, UI.soft()))
	var need := fs.evolve_level(id)
	evv.add_child(price_button("Evolve", func() -> Dictionary: return fs.evolve_cost(id), func() -> void:
		if fs.evolve(id): Audio.play("evolve"), func() -> bool: return int(inst.level) >= need, "Terra"))
	if int(inst.level) < need: evv.add_child(UI.label("Needs level %d" % need, 18, UI.RED))
	var asc := UI.card(UI.CARD, UI.TERRA if fs.can_ascend(id) else UI.LINE)
	body.add_child(asc)
	var av := UI.vbox(5)
	asc.add_child(av)
	var at := UI.label("", 21, null, true)
	av.add_child(at)
	av.add_child(UI.para("Bosses leave echoes of your fighters. Enough echoes raise a rank that survives every reset.", 18, UI.soft()))
	av.add_child(price_button("Ascend", func() -> Dictionary: return fs.ascend_cost(id), func() -> void:
		if fs.ascend(id):
			Audio.play("evolve")
			rebuild(), func() -> bool: return int(inst.echoes) >= fs.ascend_echoes(id), "Terra"))
	live(func() -> void: UI.set_text(at, "Ascension rank %d  ·  %d of %d echoes" % [int(inst.rank), int(inst.echoes), fs.ascend_echoes(id)]))
	_mastery(id, d)
	# target policy
	section("Target")
	var o := OptionButton.new()
	for i in Targeting.NAMES.size(): o.add_item("%s: %s" % [Targeting.NAMES[i], Targeting.HELP[i]], i)
	o.selected = int(inst.policy)
	o.fit_to_longest_item = false
	o.custom_minimum_size.y = 44
	o.item_selected.connect(func(i: int) -> void: fs.set_policy(id, i))
	body.add_child(o)
	_abilities(d)
	section("Gear")
	body.add_child(UI.button("Equip the best free gear", func() -> void:
		var n := Game.items.quick_equip(id)
		Events.toast.emit("%d pieces changed" % n if n > 0 else "Already wearing the best free gear", "info"), "Green", "slot_" + str(Content.items.slots[0].id), 30))
	var eq := UI.grid(3)
	body.add_child(eq)
	for s: Dictionary in Content.items.slots:
		var it := Game.items.get_item(int(inst.equip.get(s.id, 0)))
		var b := UI.button(s.name if it.is_empty() else str(it.name), func() -> void: Events.open_screen.emit("items", {"fighter": id, "slot": s.id}), "", "slot_" + str(s.id), 34)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.add_theme_font_size_override("font_size", UI.fs(17))
		if not it.is_empty():
			b.add_theme_color_override("font_color", UI.readable(Color(Content.items.rarities[it.rarity].color).darkened(0.25)))
			b.tooltip_text = _item_tip(it)
		eq.add_child(b)


## Mastery path: level, the way to the next one and every perk.
func _mastery(id: String, d: Dictionary) -> void:
	var path := StatService.mastery_path(d)
	var c := UI.card()
	body.add_child(c)
	var v := UI.vbox(4)
	c.add_child(v)
	var h := UI.hbox(8)
	v.add_child(h)
	h.add_child(UI.label(path.name, 21, null, true))
	h.add_child(UI.gap())
	var lv := UI.label("", 19, UI.soft())
	h.add_child(lv)
	v.add_child(UI.para(path.text + " Mastery grows with every wave this fighter helps to clear.", 18, UI.soft()))
	var p := UI.bar(UI.GOLD, 9)
	v.add_child(p)
	var deep := Game.stats.deep_mastery()
	var rows: Array = []
	for k: Dictionary in path.perks:
		var l := UI.para("", 18)
		v.add_child(l)
		rows.append(l)
	if deep: v.add_child(UI.para("Every %d levels after %d: %s" % [int(Content.mastery.beyond.every), int(path.perks[-1].level), preload("res://scripts/ui/screens/items_screen.gd").bonus_text(Content.mastery.beyond.mods)], 17, UI.soft()))
	live(func() -> void:
		var xp := float(Game.fighters.inst(id).get("mastery", 0.0))
		var m := StatService.mastery_level(xp)
		UI.set_text(lv, "Mastery %d" % m)
		var a := StatService.mastery_xp_for(m)
		p.value = (xp - a) / maxf(1.0, StatService.mastery_xp_for(m + 1) - a)
		for i in rows.size():
			var k: Dictionary = path.perks[i]
			var far: bool = int(k.level) > int(Content.mastery.early) and not deep
			UI.set_text(rows[i], "Level %d  %s" % [int(k.level), "Known from wave %s on" % NumberFormat.group(int(Content.mastery.deep_wave)) if far else "%s: %s" % [k.name, preload("res://scripts/ui/screens/items_screen.gd").bonus_text(k.mods)]])
			rows[i].add_theme_color_override("font_color", UI.GREEN if m >= int(k.level) and not far else UI.soft()))


static func _item_tip(it: Dictionary) -> String:
	var t := PackedStringArray(["%s, rank %d" % [Content.items.rarities[it.rarity].name, int(it.rank)]])
	var s := Game.items.item_stats(it)
	for k: String in s: t.append(ItemService.stat_text(k, s[k]))
	var own := Game.items.set_of(it)
	if not own.is_empty() and Game.items.sets_awake(): t.append("Set: " + str(Content.gear_sets[own].name))
	return "\n".join(t)


func _ability(n: String, t: String) -> void:
	var c := UI.card(UI.CARD, UI.LINE, 10)
	var v := UI.vbox(1)
	c.add_child(v)
	v.add_child(UI.label(n, 20, null, true))
	v.add_child(UI.para(t, 18, UI.soft()))
	body.add_child(c)


func _abilities(d: Dictionary) -> void:
	section("Abilities")
	_ability("Passive", d.passive.text)
	for a: Dictionary in d.abilities:
		_ability(a.name, "%s Recharge %d s." % [a.text, int(a.cd)])


## Page of someone who has not joined: the price or the wave, and everything there is to know beforehand.
func _newcomer(id: String, d: Dictionary, v: VBoxContainer) -> void:
	var fs := Game.fighters
	var src: Dictionary = d.get("source", {})
	if fs.recruit_unlocked(id):
		v.add_child(price_button("Recruit", func() -> Dictionary: return fs.recruit_cost(id), func() -> void: fs.recruit(id), Callable(), "Terra"))
	else:
		v.add_child(UI.label("Joins at wave %s" % NumberFormat.group(int(d.wave)), 20, UI.TERRA, true))
	if not src.is_empty(): v.add_child(UI.para("Asks for %s, earned in %s." % [Content.currency_name(src.currency), Content.modes[src.mode].name], 18, UI.soft()))
	var st := Game.stats.compute(id, {})
	var g := UI.grid(4, 14, 6)
	var gc := UI.card()
	gc.add_child(g)
	body.add_child(gc)
	for q: Array in [["Damage/s", UI.num(st.theoretical_dps())], ["Health", UI.num(st.hp)], ["Attack every", "%.2f s" % st.interval], ["Range", "%.1f" % st.range], ["Critical", NumberFormat.percent(st.crit, 0)], ["Armour", str(roundi(st.armour))]]:
		g.add_child(UI.label(q[0], 18, UI.soft()))
		var l := UI.label(q[1], 19, null, true)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(l)
	note("Values at level 1.")
	_abilities(d)
