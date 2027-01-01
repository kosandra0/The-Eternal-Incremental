class_name ResourceDrawer
extends PanelContainer
## Everything the outpost owns, sorted into small groups. Pointing at one shows what it is, where it comes from and what it is for.

const SORTS := [["Everyday", ["coins", "fighter_xp", "training_manuals", "gems"]],
	["Materials", ["timber", "stone", "iron", "arcane_dust", "essence"]],
	["Prizes and tokens", ["boss_sigils", "relic_fragments", "challenge_tokens", "contract_seals", "survival_marks", "endless_tokens", "rift_shards", "chronal_marks", "star_charts", "crucible_embers", "festival_ribbons"]],
	["Renewal", ["renewal_seeds", "ancient_sigils", "eternal_essence", "eternal_sigils"]]]
const OFF := Color(0.34, 0.27, 0.2, 0.42)

var hud: Hud
var sel := "coins"
var _rows: Dictionary = {}		# id -> [button, amount label]
var _box: VBoxContainer
var _side: VBoxContainer
var _t := 0.0


func _init(h: Hud) -> void:
	hud = h


func _ready() -> void:
	z_index = 20
	add_theme_stylebox_override("panel", hud._panel_box(UI.PAPER, 20, 20, 16))
	custom_minimum_size = Vector2(900, 0)
	var v := UI.vbox(10)
	add_child(v)
	var top := UI.hbox(10)
	v.add_child(top)
	top.add_child(UI.icon("g_chest", 30, UI.BROWN))
	top.add_child(UI.head("Resources", 27))
	top.add_child(UI.gap())
	var x := UI.button("", func() -> void: hide(), "Flat", "g_close")
	x.tooltip_text = "Close (Esc)"
	top.add_child(x)
	var row := UI.hbox(18)
	v.add_child(row)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(560, 590)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(sc)
	_box = UI.vbox(8)
	sc.add_child(_box)
	var c := UI.card(UI.CARD, UI.LINE, 16)
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(c)
	_side = UI.vbox(8)
	c.add_child(_side)
	visibility_changed.connect(func() -> void: if visible: _fill())


## Opens the sheet at one resource.
func show_one(id: String) -> void:
	sel = id
	if visible: _fill()
	else: show()


func _known(id: String) -> bool:
	return id == "coins" or Game.state.lifetime.has(id)


func _fill() -> void:
	UI.clear(_box)
	_rows.clear()
	var left := Content.currency_order.duplicate()
	var sorts := SORTS.duplicate()
	for s: Array in sorts: for id: String in s[1]: left.erase(id)
	if not left.is_empty(): sorts.append(["Others", left])
	for s: Array in sorts:
		var ids: Array = (s[1] as Array).filter(func(i: String) -> bool: return Content.currencies.has(i))
		if ids.is_empty(): continue
		_box.add_child(UI.label(s[0], 18, UI.soft(), true))
		var g := UI.grid(3, 8, 8)
		_box.add_child(g)
		for id: String in ids: g.add_child(_tile(id))
	_detail()
	_amounts()


func _tile(id: String) -> Button:
	var known := _known(id)
	var b := UI.button("", func() -> void:
		sel = id
		for k: String in _rows: _mark(k)
		_detail(), "Rail")
	b.custom_minimum_size = Vector2(178, 66)
	b.set_meta("guide", "tile_" + id)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var h := UI.hbox(8)
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(h)
	h.add_child(UI.icon(id, 38, null if known else OFF))
	var v := UI.vbox(-2)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	var a := UI.label("", 20, null if known else UI.soft(), true)
	v.add_child(a)
	var n := UI.label(Content.currencies[id].name, 15, UI.soft())
	n.clip_text = true
	n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(n)
	_rows[id] = [b, a]
	_mark(id)
	return b


func _mark(id: String) -> void:
	(_rows[id][0] as Button).add_theme_stylebox_override("normal", UI.box(UI.WARM if id == sel else UI.CARD, UI.TERRA if id == sel else Color(UI.LINE, 0.5), 2 if id == sel else 1, 12, 8, 6))


func _detail() -> void:
	UI.clear(_side)
	if not Content.currencies.has(sel): sel = "coins"
	var d: Dictionary = Content.currencies[sel]
	var h := UI.hbox(12)
	_side.add_child(h)
	h.add_child(UI.icon(sel, 64, null if _known(sel) else OFF))
	var t := UI.head(d.name, 24)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	_side.add_child(UI.para(d.text, 18, UI.soft()))
	for x: Array in [["Where it comes from", d.sources], ["What it is for", d.sinks]]:
		_side.add_child(UI.label(x[0], 18, null, true))
		for line: String in x[1]:
			var r := UI.hbox(8)
			_side.add_child(r)
			var ic := UI.icon("g_plus" if x[0] == "Where it comes from" else "g_back", 14, UI.GREEN if x[0] == "Where it comes from" else UI.TERRA)
			ic.flip_h = true
			r.add_child(ic)
			r.add_child(UI.para(line, 18))
	if not _known(sel): _side.add_child(UI.para("You have not found any yet.", 17, UI.TERRA))


func _amounts() -> void:
	for id: String in _rows:
		var v := Game.economy.balance(id)
		UI.set_text(_rows[id][1], "Not found yet" if not _known(id) else (NumberFormat.fmt(v, 0, 2) if v.lt(BigNum.of(1e9)) else UI.num(v)))
		(_rows[id][0] as Control).tooltip_text = NumberFormat.fmt(v, 0, 2) if _known(id) else ""


func _process(delta: float) -> void:
	if not visible: return
	_t += delta
	if _t > 0.25:
		_t = 0.0
		_amounts()
