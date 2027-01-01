class_name Dialog
extends Control
## Modal sheet with a dimmed background. Pauses nothing by itself; combat continues safely behind it.

signal done

var content: VBoxContainer
var row: HBoxContainer
var closable := true


static func open(parent: Node, title: String, width: int = 620) -> Dialog:
	var d := Dialog.new()
	d.set_anchors_preset(Control.PRESET_FULL_RECT)
	d.mouse_filter = Control.MOUSE_FILTER_STOP
	d.z_index = 50
	parent.add_child(d)
	var dim := ColorRect.new()
	dim.color = Color(0.13, 0.09, 0.07, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d.add_child(dim)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d.add_child(c)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.sheet(UI.PAPER, 20, 28, 22))
	p.custom_minimum_size.x = width
	c.add_child(p)
	var v := UI.vbox(14)
	p.add_child(v)
	var h := UI.head(title, 32)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(h)
	v.add_child(HSeparator.new())
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(s)
	d.content = UI.vbox(10)
	var m := MarginContainer.new()		# room for the frame of a focused button
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for e: String in ["left", "right", "top", "bottom"]: m.add_theme_constant_override("margin_" + e, 4)
	s.add_child(m)
	m.add_child(d.content)
	d.row = UI.hbox(10)
	d.row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(d.row)
	d.content.minimum_size_changed.connect(func() -> void:
		if is_instance_valid(s) and d.is_inside_tree():
			s.custom_minimum_size.y = minf(d.content.get_combined_minimum_size().y + 8.0, d.get_viewport_rect().size.y - 260.0))
	Audio.play("open")
	return d


func add_button(text: String, cb: Callable = Callable(), kind: String = "") -> Button:
	var b := UI.button(text, func() -> void:
		close()
		if cb.is_valid(): cb.call(), kind)
	b.custom_minimum_size = Vector2(150, 50)
	row.add_child(b)
	if row.get_child_count() == 1:
		b.grab_focus.call_deferred()
	return b


func close() -> void:
	done.emit()
	queue_free()


## `minor` questions can be switched off in the settings; the others always ask.
static func confirm(parent: Node, title: String, text: String, yes: String, cb: Callable, kind: String = "Terra", minor: bool = false) -> Dialog:
	if minor and not Settings.get_value("general.confirm_expensive"):
		cb.call()
		return null
	var d := Dialog.open(parent, title)
	var l := UI.para(text, 21)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.content.add_child(l)
	d.add_button("Cancel")
	d.add_button(yes, cb, kind)
	return d


## One line per currency: icon, name, amount.
static func reward_lines(box: Container, rewards: Dictionary) -> void:
	if rewards.is_empty():
		box.add_child(UI.para("Nothing this time.", 20, UI.soft()))
	for k: String in rewards:
		var h := UI.hbox(10)
		h.add_child(UI.icon(k, 34))
		h.add_child(UI.label(Content.currency_name(k), 21))
		h.add_child(UI.gap())
		h.add_child(UI.label("+" + UI.num(rewards[k]), 23, UI.GREEN.darkened(0.15), true))
		box.add_child(h)
