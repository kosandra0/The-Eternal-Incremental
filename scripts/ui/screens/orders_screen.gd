extends Screen
## Standing orders: the player writes "when this, then that" and puts the orders in line.


func _init() -> void:
	setup("Standing orders", "nav_formation")


func start() -> void:
	watch(Events.wave_completed, 1)


func build() -> void:
	var os := Game.orders
	note("Orders act on their own while you play. They are read from the top: when two ask for the same thing, the upper one counts.")
	if not os.open():
		note("The first order opens at wave %d." % os.next_slot_wave())
		return
	var list: Array = Game.state.orders
	for i in list.size(): _card(i, list[i])
	var b := UI.button("Add an order (%d of %d)" % [list.size(), os.slots()], func() -> void:
		if os.add():
			Audio.play("equip")
			rebuild(), "Green")
	b.disabled = list.size() >= os.slots()
	body.add_child(b)
	if os.next_slot_wave() > 0: note("The next order opens at wave %s." % NumberFormat.group(os.next_slot_wave()))
	if list.is_empty():
		section("Ideas")
		for t: String in ["On a boss wave: use Rally.", "When the gate falls below 50%: use Mend.", "After 3 defeats without a new best: fall back by 10 waves.", "After 10 minutes without a new best: begin a Rebirth."]:
			var c := UI.card(UI.CARD, UI.LINE, 10)
			body.add_child(c)
			var h := UI.hbox(10)
			c.add_child(h)
			h.add_child(UI.icon("g_star", 22, UI.GOLD))
			h.add_child(UI.para(t, 19))


func _card(i: int, o: Dictionary) -> void:
	var os := Game.orders
	var beyond := i >= os.slots()
	var on: bool = o.on and not beyond
	var c := UI.card(UI.CARD if on else UI.DEEP, UI.LINE, 10)
	body.add_child(c)
	var v := UI.vbox(6)
	c.add_child(v)
	var h := UI.hbox(6)
	v.add_child(h)
	h.add_child(UI.label("Order %d" % (i + 1), 21, null, true))
	var did := UI.label("", 17, UI.soft())
	h.add_child(did)
	live(func() -> void: UI.set_text(did, "acted %s×" % NumberFormat.group(int(o.n)) if int(o.n) > 0 else ""))
	h.add_child(UI.gap())
	var up := UI.button("Earlier", func() -> void:
		os.move(i, -1)
		rebuild())
	up.disabled = i == 0
	h.add_child(up)
	h.add_child(UI.toggle(o.on, func(x: bool) -> void:
		o.on = x
		rebuild()))
	h.add_child(UI.button("Remove", func() -> void:
		os.remove(i)
		rebuild()))
	var w := OrderService.when(o.when)
	_row(v, "When", Content.order_whens.values().map(func(x: Dictionary) -> Array: return [x.name, x.id]), o.when, func(x: Variant) -> void: os.edit(i, "when", x),
		w.get("values", []).map(func(x: float) -> Array: return [w.unit % int(x), int(x)]), o.v, func(x: Variant) -> void: os.edit(i, "v", x))
	v.add_child(UI.para(w.text, 17, UI.soft()))
	var t := OrderService.then(o.then)
	_row(v, "Then", Content.order_thens.values().map(func(x: Dictionary) -> Array: return [x.name, x.id]), o.then, func(x: Variant) -> void: os.edit(i, "then", x),
		os.choices(o.then), o.w, func(x: Variant) -> void: os.edit(i, "w", x))
	v.add_child(UI.para(t.text, 17, UI.soft()))
	var why := "This order rests until its place opens at wave %s." % NumberFormat.group(os.next_slot_wave()) if beyond else os.trouble(o)
	if not why.is_empty(): v.add_child(UI.para(why, 18, UI.TERRA))


## A word, the choice and, where there is one, its value.
func _row(v: Container, word: String, names: Array, now: Variant, cb: Callable, values: Array, value: Variant, cb2: Callable) -> void:
	var h := UI.hbox(8)
	v.add_child(h)
	var l := UI.label(word, 19, null, true)
	l.custom_minimum_size.x = 54
	h.add_child(l)
	h.add_child(_list(names, now, cb, 0))
	if not values.is_empty(): h.add_child(_list(values, value, cb2, 170))


func _list(items: Array, now: Variant, cb: Callable, width: int) -> OptionButton:
	var b := OptionButton.new()
	b.fit_to_longest_item = false
	b.clip_text = true
	b.custom_minimum_size = Vector2(width, 42)
	if width == 0: b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.selected = -1
	for i in items.size():
		b.add_item(items[i][0], i)
		if typeof(items[i][1]) == typeof(now) and items[i][1] == now: b.selected = i
	if not items.any(func(x: Array) -> bool: return typeof(x[1]) == typeof(now) and x[1] == now): b.selected = -1
	b.item_selected.connect(func(i: int) -> void:
		cb.call(items[i][1])
		rebuild())
	return b
