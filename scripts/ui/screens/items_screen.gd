extends Screen
## Inventory, crafting and relics.

static var tab := "Gear"
var slot := ""
var fighter := ""
var sel := 0
var sort_new := false


func _init() -> void:
	setup("Gear", "nav_items")


func start() -> void:
	if arg is Dictionary:
		tab = "Gear"
		fighter = arg.get("fighter", "")
		slot = arg.get("slot", "")
	watch(Events.inventory_changed)
	watch(Events.headquarters_changed, 1)


func build() -> void:
	bar.add_child(tabs(["Gear", "Sets", "Workshop", "Relics"], tab, func(n: String) -> void:
		tab = n
		to_top()
		rebuild()))
	match tab:
		"Gear": _gear()
		"Sets": _sets()
		"Workshop": _workshop()
		"Relics": _relics()


func _gear() -> void:
	var it := Game.items
	if Game.state.hq.get("smithy", 0) == 0:
		note("Gear appears once the Smithy stands (wave %d). Bosses drop more of it." % int(Content.hq.smithy.unlock))
	if not fighter.is_empty():
		var fh := UI.hbox(10)
		fh.add_child(UI.face(fighter, 48))
		fh.add_child(UI.label("Choosing for " + str(Content.fighters[fighter].name), 20, null, true))
		fh.add_child(UI.gap())
		fh.add_child(UI.button("Done", func() -> void: Events.open_screen.emit("fighters", fighter), "Green"))
		bar.add_child(fh)
	if fighter.is_empty() and not Game.state.items.is_empty():
		bar.add_child(UI.button("Equip the best free gear on everyone in the squad", func() -> void:
			var n := 0
			for id: String in Game.fighters.deployed(): n += Game.items.quick_equip(id)
			Events.toast.emit("%d pieces changed" % n if n > 0 else "Everyone already wears the best free gear", "info")
			rebuild(), "Green", "nav_formation"))
	var f := HFlowContainer.new()
	bar.add_child(f)
	f.add_child(UI.button("All", func() -> void:
		slot = ""
		rebuild(), "On" if slot.is_empty() else ""))
	for s: Dictionary in Content.items.slots:
		var b := UI.button("", func() -> void:
			slot = s.id
			rebuild(), "On" if slot == s.id else "", "slot_" + str(s.id), 30)
		b.tooltip_text = s.name
		f.add_child(b)
	var cur := it.get_item(sel)
	if not cur.is_empty(): _item_card(cur)
	var list := Game.state.items.filter(func(x: Dictionary) -> bool: return slot.is_empty() or x.slot == slot)
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return it.power(a) > it.power(b))
	body.add_child(UI.label("%d of %d places used" % [Game.state.items.size(), it.capacity()], 18, UI.soft()))
	var g := HFlowContainer.new()
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	body.add_child(g)
	for x: Dictionary in list:
		var rar: Dictionary = Content.items.rarities[x.rarity]
		var b := Button.new()
		b.custom_minimum_size = Vector2(84, 90)
		var st := UI.box(Color(rar.color).lightened(0.72), Color(rar.color) if x.uid != sel else UI.TERRA, 3 if x.uid != sel else 5, 9, 4, 4)
		for k: String in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(k, st)
		var ic := UI.icon("slot_" + str(x.slot), 54)
		ic.position = Vector2(15, 7)
		b.add_child(ic)
		var pips := UI.label("%s%s" % ["+%d " % int(x.rank) if int(x.rank) > 0 else "", "I".repeat(int(rar.pips))], 16, Color(rar.color).darkened(0.35), true)
		pips.position = Vector2(8, 64)
		b.add_child(pips)
		if x.lock:
			var lk := UI.icon("g_lock", 18, UI.BROWN)
			lk.position = Vector2(62, 4)
			b.add_child(lk)
		if not (x.owner as String).is_empty():
			var ow := UI.face(x.owner, 30)
			ow.position = Vector2(52, 58)
			b.add_child(ow)
		b.tooltip_text = "%s\n%s" % [x.name, _stats(x)]
		b.pressed.connect(func() -> void:
			sel = x.uid
			Audio.play("click")
			to_top()
			rebuild())
		g.add_child(b)
	var junk: Array = []
	for x: Dictionary in Game.state.items:
		if int(x.rarity) <= 1 and not x.lock and (x.owner as String).is_empty(): junk.append(x.uid)
	if junk.size() > 0:
		body.add_child(UI.button("Salvage %d unworn Common and Uncommon pieces" % junk.size(), func() -> void:
			Dialog.confirm(get_tree().current_scene.ui, "Salvage %d pieces?" % junk.size(), "Locked and worn gear stays. You receive Iron and Essence.", "Salvage", func() -> void:
				Game.items.salvage(junk)
				Audio.play("claim"), "Terra", true)))


static func _stats(x: Dictionary) -> String:
	var t := PackedStringArray()
	var s := Game.items.item_stats(x)
	for k: String in s: t.append(ItemService.stat_text(k, s[k]))
	return "\n".join(t)


func _item_card(x: Dictionary) -> void:
	var it := Game.items
	var rar: Dictionary = Content.items.rarities[x.rarity]
	var c := UI.card(UI.CARD, Color(rar.color), 12)
	body.add_child(c)
	var v := UI.vbox(6)
	c.add_child(v)
	var h := UI.hbox(12)
	v.add_child(h)
	h.add_child(UI.icon("slot_" + str(x.slot), 72))
	var t := UI.vbox(2)
	h.add_child(t)
	t.add_child(UI.head(x.name, 23))
	t.add_child(UI.label("%s · level %s · rank %d%s" % [rar.name, NumberFormat.group(int(x.level)), int(x.rank), "" if (x.owner as String).is_empty() else " · worn by " + str(Content.fighters[x.owner].name)], 18, UI.readable(Color(rar.color).darkened(0.35)), true))
	t.add_child(UI.para(_stats(x), 19))
	var own := it.set_of(x)
	if not own.is_empty() and it.sets_awake():
		var sl := UI.label("Set: " + str(Content.gear_sets[own].name), 18, UI.readable(Color(Content.gear_sets[own].color)), true)
		t.add_child(sl)
	if not fighter.is_empty() and x.owner != fighter:
		var old := it.get_item(int(Game.fighters.inst(fighter).equip.get(x.slot, 0)))
		t.add_child(UI.para("Replaces: %s (%s)" % [old.name, _stats(old).replace("\n", ", ")] if not old.is_empty() else "This place is empty.", 18, UI.soft()))
	var a := UI.hbox(8)
	v.add_child(a)
	if not fighter.is_empty() and x.owner != fighter:
		a.add_child(UI.button("Equip", func() -> void:
			if it.equip(fighter, x.uid): Audio.play("buy"), "Green"))
	if not (x.owner as String).is_empty():
		a.add_child(UI.button("Take off", func() -> void: it.unequip(x.owner, x.slot)))
	elif fighter.is_empty():
		var o := OptionButton.new()
		o.add_item("Give to…")
		var ids: Array = Game.state.fighters.keys()
		for i: String in ids: o.add_item(Content.fighters[i].name)
		o.custom_minimum_size = Vector2(170, 44)
		o.item_selected.connect(func(i: int) -> void:
			if i > 0 and it.equip(ids[i - 1], x.uid): Audio.play("buy"))
		a.add_child(o)
	a.add_child(UI.button("Unlock" if x.lock else "Lock", func() -> void: it.toggle_lock(x.uid), "", "g_lock"))
	if not x.lock and (x.owner as String).is_empty():
		var sb := UI.button("Salvage", func() -> void:
			var go := func() -> void:
				it.salvage([x.uid])
				Audio.play("claim")
			if int(x.rarity) >= 2: Dialog.confirm(get_tree().current_scene.ui, "Salvage this %s piece?" % rar.name, "It cannot be brought back.", "Salvage", go)
			else: go.call())
		sb.tooltip_text = "Returns " + EconomyService.cost_text(it.salvage_value(x))
		a.add_child(sb)
	if it.sets_awake() and not own.is_empty():
		var rh := UI.hbox(8)
		v.add_child(rh)
		var pick := OptionButton.new()
		pick.custom_minimum_size = Vector2(190, 44)
		for s: String in Content.gear_sets: pick.add_item(Content.gear_sets[s].name)
		pick.selected = Content.gear_sets.keys().find(own)
		rh.add_child(pick)
		var rt := UI.button("Retune", func() -> void:
			if it.retune(x.uid, Content.gear_sets.keys()[pick.selected]): Audio.play("evolve")
			else: Events.toast.emit("Choose another set and bring " + EconomyService.cost_text(it.retune_cost(x)), "warn"))
		rt.tooltip_text = "Moves this piece to the chosen set for " + EconomyService.cost_text(it.retune_cost(x))
		rh.add_child(rt)
	if int(x.rank) < int(Content.items.max_rank):
		v.add_child(price_button("Improve", func() -> Dictionary: return it.rank_cost(x), func() -> void:
			if it.rank_up(x.uid): Audio.play("level")))


## All sets with their bonuses, and who wears them.
func _sets() -> void:
	var it := Game.items
	var awake := it.sets_awake()
	if awake: note("Rare and better gear belongs to a set. Two, four and six pieces on one fighter wake its bonuses. Retune a piece on its card.")
	else: note("Sets awaken at wave %s. Gear made before then takes part as well." % NumberFormat.group(int(Content.items.set_wave)))
	for id: String in Content.gear_sets:
		var s: Dictionary = Content.gear_sets[id]
		var have := 0
		if awake: for x: Dictionary in Game.state.items: have += int(it.set_of(x) == id)
		var c := UI.card(UI.CARD if awake else UI.DEEP, Color(s.color), 12)
		body.add_child(c)
		var v := UI.vbox(3)
		c.add_child(v)
		var h := UI.hbox(8)
		v.add_child(h)
		h.add_child(UI.head(s.name, 23))
		h.add_child(UI.gap())
		if awake: h.add_child(UI.label("%d pieces" % have, 18, UI.soft()))
		v.add_child(UI.para(s.text, 17, UI.soft()))
		var top := 0
		var who := UI.hbox(4)
		if awake:
			for f: String in Game.fighters.deployed():
				var n: int = it.worn_sets(Game.fighters.inst(f)).get(id, 0)
				if n < 2: continue
				top = maxi(top, n)
				who.add_child(UI.tip(UI.face(f, 40), "%s wears %d pieces" % [Content.fighters[f].name, n]))
		for b: Dictionary in s.bonus:
			var on := top >= int(b.n)
			v.add_child(UI.para("%d pieces: %s" % [int(b.n), bonus_text(b.mods)], 18, UI.GREEN if on else null))
		if who.get_child_count() > 0: v.add_child(who)
		else: who.queue_free()


static func bonus_text(mods: Dictionary) -> String:
	var t := PackedStringArray()
	for k: String in mods: t.append(ItemService.stat_text(k, float(mods[k])))
	return ", ".join(t)


func _workshop() -> void:
	var lv: int = Game.state.hq.get("smithy", 0)
	if lv == 0:
		note("The Smithy makes gear. Build it in the Outpost from wave %d." % int(Content.hq.smithy.unlock))
		return
	note("Each piece is made at level %s, your best wave. A higher Smithy opens better rarities." % NumberFormat.group(Game.items.item_level()))
	for r: Dictionary in Content.items.rarities:
		var ok := lv >= int(r.smithy)
		body.add_child(UI.label("%s  ·  %s" % [r.name, "available" if ok else "Smithy level %d" % int(r.smithy)], 19, UI.readable(Color(r.color).darkened(0.3)) if ok else UI.soft(), ok))
	section("Craft")
	for s: Dictionary in [{"id": "", "name": "Anything"}] + Content.items.slots:
		var h := UI.hbox(10)
		h.add_child(UI.icon("slot_" + str(s.id) if not (s.id as String).is_empty() else "nav_items", 40))
		var l := UI.label(s.name, 20)
		l.custom_minimum_size.x = 120
		h.add_child(l)
		var row := price_button("Craft", Game.items.craft_cost, func() -> void:
			var x := Game.items.craft(s.id)
			if not x.is_empty():
				sel = x.uid
				Audio.play("evolve" if int(x.rarity) >= 3 else "buy")
				Events.toast.emit("Made: %s (%s)" % [x.name, Content.items.rarities[x.rarity].name], "unlock" if int(x.rarity) >= 3 else "info"), Game.items.can_craft)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(row)
		body.add_child(h)


func _relics() -> void:
	var it := Game.items
	if Game.state.hq.get("relic_archive", 0) == 0:
		note("Relics bend the rules. The Relic Archive opens at wave %d." % int(Content.hq.relic_archive.unlock))
		return
	var slots := it.relic_slots()
	var worn_ids: Array = Game.state.relics_worn
	var next: Array = Content.relic_data.slot_waves.filter(func(w: float) -> bool: return Game.state.best_wave_ever + 1 < int(w))
	note("Relics help one way and hurt another. Two that know each other wake a bond.%s" % (" The next slot opens at wave %s." % NumberFormat.group(int(next[0])) if not next.is_empty() else ""))
	var c := UI.card(UI.WARM, UI.LINE, 12)
	body.add_child(c)
	var v := UI.vbox(6)
	c.add_child(v)
	v.add_child(UI.label("Worn: %d of %d" % [worn_ids.size(), slots], 20, null, true))
	var row := UI.hbox(8)
	v.add_child(row)
	for i in slots:
		var id: String = worn_ids[i] if i < worn_ids.size() else ""
		var f := UI.card(UI.CARD if not id.is_empty() else UI.DEEP, UI.LINE, 5)
		f.add_child(UI.icon(id if not id.is_empty() else "g_plus", 54, null if not id.is_empty() else Color(UI.SOFT, 0.35)))
		if not id.is_empty(): UI.tip(f, "%s\n%s" % [Content.relics[id].name, Content.relics[id].text])
		row.add_child(f)
	for b: Dictionary in it.relic_bonds():
		v.add_child(UI.para("%s: %s" % [b.name, Content.text_mods(b.mods)], 18, UI.GREEN))
	for id: String in worn_ids: _relic(id)
	var ahead := ""				# the first relic that still waits
	for id: String in Content.relics:
		if it.relic_known(id):
			if not id in worn_ids: _relic(id)
		elif ahead.is_empty() and not id in worn_ids: ahead = id
	if ahead.is_empty(): return
	var l := UI.card(UI.DEEP)
	body.add_child(l)
	var lh := UI.hbox(10)
	l.add_child(lh)
	lh.add_child(UI.icon("g_lock", 24, UI.SOFT))
	lh.add_child(UI.para("%s waits at wave %s." % [Content.relics[ahead].name, NumberFormat.group(int(Content.relics[ahead].wave))], 19, UI.soft()))


func _relic(id: String) -> void:
	var it := Game.items
	var d: Dictionary = Content.relics[id]
	var lv: int = Game.state.relics.get(id, 0)
	var worn: bool = id in Game.state.relics_worn
	var c := UI.card(UI.GOOD if worn else UI.CARD, UI.GREEN if worn else UI.LINE, 10)
	body.add_child(c)
	var h := UI.hbox(12)
	c.add_child(h)
	var pic := UI.icon(id, 62)
	if lv == 0: pic.modulate = Color(0.6, 0.52, 0.45, 0.6)
	h.add_child(pic)
	var v := UI.vbox(2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(UI.label("%s%s" % [d.name, "  ·  level %d" % lv if lv > 0 else ""], 20, null, true))
	v.add_child(UI.para(d.text, 18, UI.soft()))
	if lv > 0:
		var k := it.relic_growth(id)
		var line := "Each level strengthens the good side by %s. The price stays." % NumberFormat.percent(float(Content.relic_data.per_level), 0)
		if k > 1.001: line = "The good side is ×%s now. The price stays." % NumberFormat.f(k, 2)
		var r: Dictionary = d.get("rule", {})
		if not r.is_empty() and float(r.amount) * k >= float(r.cap): line = "Its rule cannot grow any further."
		v.add_child(UI.para(line, 17, UI.soft()))
	for b: Dictionary in Content.relic_bonds:
		if not id in b.relics: continue
		var other: String = b.relics[0] if b.relics[1] == id else b.relics[1]
		var on: bool = worn and other in Game.state.relics_worn
		var who: String = Content.relics[other].name if it.relic_known(other) else "a relic from farther along the road"
		v.add_child(UI.para("%s with %s: %s" % [b.name, who, Content.text_mods(b.mods)], 17, UI.GREEN if on else UI.soft()))
	if lv < int(Content.relic_data.max):
		v.add_child(price_button("Restore" if lv == 0 else "Strengthen", func() -> Dictionary: return it.relic_cost(id), func() -> void:
			if it.relic_upgrade(id): Audio.play("evolve")))
	if lv > 0:
		var b := UI.button("Take off" if worn else "Wear", func() -> void:
			var e := it.relic_wear(id)
			if not e.is_empty(): Events.toast.emit(e, "warn"), "" if worn else "Green")
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(b)
