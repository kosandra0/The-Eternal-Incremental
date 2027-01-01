class_name ResourceDrawer
extends PanelContainer
## Everything the outpost owns: exact amounts, where it comes from and what it is for.

var hud: Hud
var _rows: Dictionary = {}
var _box: VBoxContainer
var _t := 0.0


func _init(h: Hud) -> void:
	hud = h


func _ready() -> void:
	add_theme_stylebox_override("panel", hud._panel_box(UI.PAPER, 12, 16, 12))
	custom_minimum_size = Vector2(620, 0)
	var v := UI.vbox(8)
	add_child(v)
	var top := UI.hbox(8)
	v.add_child(top)
	top.add_child(UI.head("Resources", 25))
	top.add_child(UI.gap())
	top.add_child(UI.button("", func() -> void: hide(), "Flat", "g_close"))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size.y = 560
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	_box = UI.vbox(6)
	sc.add_child(_box)
	visibility_changed.connect(func() -> void: if visible: _fill())


func _fill() -> void:
	UI.clear(_box)
	_rows.clear()
	for id: String in Content.currency_order:
		var known: bool = id == "coins" or Game.state.lifetime.has(id)
		var d: Dictionary = Content.currencies[id]
		var c := UI.card(UI.CARD if known else UI.DEEP, UI.LINE, 9)
		_box.add_child(c)
		var h := UI.hbox(10)
		c.add_child(h)
		var i := UI.icon(id, 34)
		if not known: i.modulate = Color(0.3, 0.24, 0.18, 0.6)
		h.add_child(i)
		var t := UI.vbox(0)
		h.add_child(t)
		t.add_child(UI.label(d.name, 20, null, true))
		t.add_child(UI.para("From: %s" % ", ".join(d.sources), 16, UI.soft()))
		if known: t.add_child(UI.para("For: %s" % ", ".join(d.sinks), 16, UI.soft()))
		var a := UI.label("", 20, null, true)
		a.custom_minimum_size.x = 170
		a.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		h.add_child(a)
		if known: _rows[id] = a
	_amounts()


func _amounts() -> void:
	for id: String in _rows:
		var v := Game.economy.balance(id)
		UI.set_text(_rows[id], NumberFormat.fmt(v, 0, 2) if v.lt(BigNum.of(1e12)) else UI.num(v))


func _process(delta: float) -> void:
	if not visible: return
	_t += delta
	if _t > 0.25:
		_t = 0.0
		_amounts()
