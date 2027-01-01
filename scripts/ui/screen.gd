class_name Screen
extends VBoxContainer
## Base of every panel. `build` fills `body`; functions given to `live` run five times a second.

signal closed

var arg: Variant = null
var only := ""						# set by a page that shows one view of a larger screen; hides its own tabs
var title := ""
var icon_id := ""
var about := ""					# one line under the title: what this page is for
var head: HBoxContainer
var bar: VBoxContainer			# fixed area below the title, for tabs and filters
var body: VBoxContainer
var scroll: ScrollContainer
var _live: Array[Callable] = []
var _t := 0.0
var _queued := false
var _title: Label


func setup(t: String, ic: String) -> void:
	title = t
	icon_id = ic


func setup_title(t: String) -> void:
	title = t
	if _title != null: _title.text = t


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 10)
	head = UI.hbox(10)
	head.add_child(UI.icon(icon_id, 46, UI.BROWN if icon_id.begins_with("g_") else null))		# glyphs are white shapes
	var names := UI.vbox(-3)
	head.add_child(names)
	_title = UI.head(title, 29)
	names.add_child(_title)
	if not about.is_empty():
		var a := UI.para(about, 16, UI.soft())
		names.add_child(a)
	add_child(head)
	extra_head()
	var x := UI.button("", func() -> void: closed.emit(), "Flat", "g_close")
	x.tooltip_text = "Close (Esc)"
	head.add_child(x)
	bar = UI.vbox(6)
	add_child(bar)
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	add_child(scroll)
	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.size_flags_vertical = Control.SIZE_EXPAND_FILL
	m.add_theme_constant_override("margin_right", 12)
	m.add_theme_constant_override("margin_bottom", 14)
	scroll.add_child(m)
	body = UI.vbox(10)
	m.add_child(body)
	start()
	_rebuild()


func extra_head() -> void: pass
func start() -> void: pass
func build() -> void: pass


func live(f: Callable) -> void:
	_live.append(f)
	f.call()


## Rebuilds when the signal fires; several signals in one frame cause one rebuild.
func watch(s: Signal, args: int = 0) -> void:
	var f := rebuild.unbind(args) if args > 0 else rebuild
	s.connect(f)


func rebuild() -> void:
	if not _queued:
		_queued = true
		_rebuild.call_deferred()


func _rebuild() -> void:
	# a button replaced between press and release would lose the click, so the page waits for the release
	var held := 0
	while is_inside_tree() and body.get_child_count() > 0 and held < 60 and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		held += 1
		await get_tree().process_frame
	_queued = false
	if not is_inside_tree():
		return
	var y := scroll.scroll_vertical
	_live.clear()
	UI.clear(bar)
	UI.clear(body)
	build()
	for box: Container in [bar, body]:		# a lone button is as wide as its words, not as the page
		for b in box.get_children():
			if b is Button and b.size_flags_horizontal == Control.SIZE_FILL: b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	if y > 0:
		await get_tree().process_frame
		scroll.scroll_vertical = y


func _process(delta: float) -> void:
	_t += delta
	if _t >= 0.2:
		_t = 0.0
		for f in _live:
			f.call()


func to_top() -> void:
	scroll.scroll_vertical = 0


func tabs(names: Array, current: String, cb: Callable) -> Control:
	return UI.segments(names, current, cb)


func section(text: String) -> void:
	var h := UI.hbox(12)
	h.custom_minimum_size.y = UI.fs(23) * 1.9 if body.get_child_count() > 0 else 0.0
	h.add_child(UI.head(text, 22))
	var r := HSeparator.new()
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(r)
	body.add_child(h)


func note(text: String) -> void:
	body.add_child(UI.para(text, 18, UI.soft()))


## A button that shows its price, stays readable when disabled and explains why it is disabled.
func price_button(text: String, cost: Callable, action: Callable, usable: Callable = Callable(), kind: String = "Green") -> HBoxContainer:
	var h := UI.hbox(8)
	var c := CostRow.make(cost.call())
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(c)
	var b := UI.button(text, action, kind)
	h.add_child(b)
	live(func() -> void:
		c.set_cost(cost.call())
		var ok := c.refresh()
		b.disabled = not ok or (usable.is_valid() and not usable.call()))
	return h


## Permanent bonuses with ranks, as the boards and stalls sell them.
static func perk_cards(sc: Screen, perks: Array) -> void:
	for p: Dictionary in perks:
		var c := UI.card(UI.CARD, UI.LINE, 10)
		sc.body.add_child(c)
		var v := UI.vbox(1)
		c.add_child(v)
		var t := UI.hbox(8)
		v.add_child(t)
		t.add_child(UI.label(p.name, 20, null, true))
		t.add_child(UI.gap())
		t.add_child(UI.label("Rank %d%s" % [Game.prestige.perk_rank(p.id), " of %d" % int(p.max) if int(p.max) > 0 else ""], 18, UI.soft()))
		v.add_child(UI.para("%s %s each rank." % [p.text, Content.text_mods(p.mods)], 18, UI.soft()))
		if Game.prestige.perk_maxed(p.id): v.add_child(UI.label("Complete", 18, UI.GREEN, true))
		else: v.add_child(sc.price_button("Buy", func() -> Dictionary: return Game.prestige.perk_cost(p.id), func() -> void:
			if Game.prestige.perk_buy(p.id):
				Audio.play("buy")
				sc.rebuild()))
