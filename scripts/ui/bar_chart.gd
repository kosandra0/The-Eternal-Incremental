class_name BarChart
extends Control
## One value per day as upright bars. Hovering names the day and the exact amount; today's bar is drawn stronger.

const L := 74.0
const R := 8.0
const T := 12.0
const B := 26.0

var rows: Array = []			# [label, height as float, text]
var y_text: Callable			# float -> String
var empty_text := "Nothing recorded yet"
var _hover := -1


func _init(py: Callable, h: int = 190) -> void:
	y_text = py
	custom_minimum_size = Vector2(200, h)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_PASS
	mouse_exited.connect(func() -> void:
		_hover = -1
		queue_redraw())


func put(r: Array) -> void:
	if r == rows: return
	rows = r
	_hover = mini(_hover, r.size() - 1)
	queue_redraw()


func _slot() -> float:
	return (size.x - L - R) / maxf(1.0, rows.size())


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and not rows.is_empty():
		var i := floori((e.position.x - L) / _slot())
		i = i if i >= 0 and i < rows.size() else -1
		if i != _hover:
			_hover = i
			queue_redraw()


func _text(pos: Vector2, s: String, k: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, w: float = -1.0) -> void:
	draw_string(get_theme_default_font(), pos, s, align, w, UI.fs(16), k)


func _draw() -> void:
	var hi := 0.0
	for r: Array in rows: hi = maxf(hi, r[1])
	if hi <= 0.0:
		_text(Vector2(0, size.y * 0.5), empty_text, UI.soft(), HORIZONTAL_ALIGNMENT_CENTER, size.x)
		return
	var h := size.y - T - B
	for i in 3:
		var y := T + h * i * 0.5
		draw_line(Vector2(L, y), Vector2(size.x - R, y), Color(UI.soft(), 0.28), 1.0)
		_text(Vector2(0, y + 6), y_text.call(hi * (1.0 - i * 0.5)), UI.soft(), HORIZONTAL_ALIGNMENT_RIGHT, L - 8)
	var w := _slot()
	var gap := minf(2.0, w * 0.2)
	var bw := minf(w - gap, 34.0)
	var face := UI.box(Color(UI.TERRA, 0.72), UI.TERRA, 0, 0, 0, 0)
	face.corner_radius_top_left = mini(4, int(bw * 0.4))
	face.corner_radius_top_right = face.corner_radius_top_left
	var strong := face.duplicate() as StyleBoxFlat
	strong.bg_color = UI.TERRA
	for i in rows.size():
		var v := float(rows[i][1]) / hi
		if v <= 0.0: continue
		var bh := maxf(2.0, h * v)
		draw_style_box(strong if i == rows.size() - 1 or i == _hover else face, Rect2(L + w * i + (w - bw) * 0.5, T + h - bh, bw, bh))
	_text(Vector2(L, size.y - 5), rows[0][0], UI.soft())
	if rows.size() > 1: _text(Vector2(L, size.y - 5), rows[-1][0], UI.soft(), HORIZONTAL_ALIGNMENT_RIGHT, size.x - L - R)
	if _hover < 0: return
	var s := "%s  ·  %s" % [rows[_hover][2], rows[_hover][0]]
	var tw := get_theme_default_font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, UI.fs(16)).x + 16
	var box := Rect2(clampf(L + w * (_hover + 0.5) - tw * 0.5, 0.0, maxf(0.0, size.x - tw)), clampf(T + h * (1.0 - float(rows[_hover][1]) / hi) - 34, 0.0, size.y), tw, 28)
	draw_style_box(UI.box(UI.CARD, UI.LINE, 2, 6, 0, 0), box)
	_text(box.position + Vector2(8, 20), s, UI.ink())
