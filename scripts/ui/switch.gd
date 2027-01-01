class_name Switch
extends Button
## A lever that slides between off and on. Made with UI.toggle().

var _at := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(62, 34)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for s: String in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]: add_theme_stylebox_override(s, StyleBoxEmpty.new())


func _ready() -> void:
	_at = 1.0 if button_pressed else 0.0
	set_process(false)
	toggled.connect(func(_x: bool) -> void: set_process(true))
	for s: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]: s.connect(queue_redraw)


func _process(delta: float) -> void:
	var to := 1.0 if button_pressed else 0.0
	_at = to if Settings.reduced_motion() else move_toward(_at, to, delta * 7.0)
	queue_redraw()
	if _at == to: set_process(false)


func _draw() -> void:
	var r := Rect2(Vector2(0, (size.y - 30.0) * 0.5), Vector2(60, 30))
	var k := (UI.LINE.darkened(0.08)).lerp(UI.GREEN_B, _at)
	if disabled: k = Color(k, 0.45)
	draw_style_box(UI.box(k, k.darkened(0.22), 1, 15, 0, 0), r)
	var c := Vector2(lerpf(15.0, 45.0, _at), r.get_center().y)
	draw_circle(c + Vector2(0, 1.5), 11.5, Color(0, 0, 0, 0.18), true, -1.0, true)
	draw_circle(c, 11.0, Color.WHITE if not is_hovered() else Color("#fff8e6"), true, -1.0, true)
	if has_focus() and not is_hovered(): draw_style_box(UI.box(Color(0, 0, 0, 0), UI.GOLD, 2, 17, 0, 0), r.grow(3))
