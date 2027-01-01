class_name LineChart
extends Control
## One series over time, in the colours of the current theme, and optionally a second one to compare it with, drawn
## dashed so that the two never depend on colour alone. Hovering shows the nearest point of the first.

var points: Array = []			# [x, y] as floats, x rising
var other: Array = []			# the second series, same form
var x_text: Callable			# float -> String
var y_text: Callable			# float -> String
var empty_text := "Not enough data yet"
var from_zero := true
var _hover := -1

const L := 74.0
const R := 14.0
const T := 12.0
const B := 26.0


func _init(px: Callable, py: Callable, h: int = 170) -> void:
	x_text = px
	y_text = py
	custom_minimum_size = Vector2(200, h)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_PASS
	mouse_exited.connect(func() -> void:
		_hover = -1
		queue_redraw())


func put(p: Array, second: Array = []) -> void:
	if p == points and second == other: return
	points = p
	other = second
	_hover = mini(_hover, p.size() - 1)
	queue_redraw()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and points.size() > 1:
		var at := -1
		var near := INF
		for i in points.size():
			var d := absf(_at(i).x - e.position.x)
			if d < near:
				near = d
				at = i
		if at != _hover:
			_hover = at
			queue_redraw()


func _range() -> Array:
	var lo := INF
	var hi := -INF
	for p: Array in points + other:
		lo = minf(lo, p[1])
		hi = maxf(hi, p[1])
	if from_zero: lo = minf(0.0, lo)
	if hi - lo < 1e-9: hi = lo + maxf(1.0, absf(lo) * 0.1)
	return [lo, hi + (hi - lo) * 0.06]


func _span() -> Vector2:
	return Vector2(points[0][0], points[-1][0]) if other.size() < 2 else Vector2(minf(points[0][0], other[0][0]), maxf(points[-1][0], other[-1][0]))


func _at(i: int) -> Vector2:
	return _place(points[i], _range())


func _place(p: Array, r: Array) -> Vector2:
	var x := _span()
	return Vector2(L + (size.x - L - R) * (p[0] - x.x) / maxf(1e-9, x.y - x.x), T + (size.y - T - B) * (1.0 - (p[1] - r[0]) / (r[1] - r[0])))


func _text(pos: Vector2, s: String, k: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, w: float = -1.0) -> void:
	draw_string(get_theme_default_font(), pos, s, align, w, UI.fs(16), k)


func _draw() -> void:
	if points.size() < 2:
		_text(Vector2(0, size.y * 0.5), empty_text, UI.soft(), HORIZONTAL_ALIGNMENT_CENTER, size.x)
		return
	var r := _range()
	var grid := Color(UI.soft(), 0.28)
	for i in 3:
		var y := T + (size.y - T - B) * i * 0.5
		draw_line(Vector2(L, y), Vector2(size.x - R, y), grid, 1.0)
		_text(Vector2(0, y + 6), y_text.call(lerpf(r[1], r[0], i * 0.5)), UI.soft(), HORIZONTAL_ALIGNMENT_RIGHT, L - 8)
	_text(Vector2(L, size.y - 5), x_text.call(_span().x), UI.soft())
	_text(Vector2(L, size.y - 5), x_text.call(_span().y), UI.soft(), HORIZONTAL_ALIGNMENT_RIGHT, size.x - L - R)
	var k := UI.TERRA
	if other.size() > 1:
		var pts: Array = other.map(func(q: Array) -> Vector2: return _place(q, r))
		var way := 0.0			# along the whole line, so that short pieces do not melt into a solid one
		for i in range(1, pts.size()):
			var a: Vector2 = pts[i - 1]
			var len := a.distance_to(pts[i])
			var at := 0.0
			while at < len - 0.01:
				var part := fmod(way, 12.0)
				var go := minf(len - at, (7.0 if part < 7.0 else 12.0) - part + 0.001)
				if part < 7.0: draw_line(a.lerp(pts[i], at / len), a.lerp(pts[i], (at + go) / len), UI.BLUE, 2.0, true)
				at += go
				way += go
	var line := PackedVector2Array()
	for i in points.size(): line.append(_at(i))
	draw_polyline(line, k, 2.0, true)
	var end := _hover if _hover >= 0 else points.size() - 1
	var p := line[end]
	if _hover >= 0: draw_line(Vector2(p.x, T), Vector2(p.x, size.y - B), UI.soft(), 1.0)
	draw_circle(p, 6.0, UI.CARD)
	draw_circle(p, 4.0, k)
	if _hover < 0: return
	var s := "%s  ·  %s" % [y_text.call(points[_hover][1]), x_text.call(points[_hover][0])]
	var w := get_theme_default_font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, UI.fs(16)).x + 16
	var box := Rect2(clampf(p.x - w * 0.5, 0.0, maxf(0.0, size.x - w)), clampf(p.y - 40, 0.0, size.y), w, 28)
	draw_style_box(UI.box(UI.CARD, UI.LINE, 2, 6, 0, 0), box)
	_text(box.position + Vector2(8, 20), s, UI.ink())
