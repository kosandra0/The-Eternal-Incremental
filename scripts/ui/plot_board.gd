class_name PlotBoard
extends Control
## The ground of one lane on the Buildings page: the road, and a line between neighbours. Golden when a bond is awake.

const CELL := Vector2(126, 104)
const GAP := Vector2(16, 34)
const TOP := 22.0

var lane := 0


## Left: by the gate. Middle: ahead of the line. Right: far out. Upper and lower row are the two sides of the road.
static func cell(p: int) -> Vector2:
	var c: Vector2i = [Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 0), Vector2i(2, 1), Vector2i(0, 1)][clampi(p, 0, 4)]
	return Vector2(c.x * (CELL.x + GAP.x), TOP + c.y * (CELL.y + GAP.y))


func _init() -> void:
	custom_minimum_size = Vector2(CELL.x * 3 + GAP.x * 2, TOP + CELL.y * 2 + GAP.y)
	mouse_filter = Control.MOUSE_FILTER_PASS


func _draw() -> void:
	var y := TOP + CELL.y + GAP.y * 0.5
	draw_line(Vector2(-6, y), Vector2(size.x + 6, y), Color(UI.LINE, 0.55), 20.0)
	for i in 7: draw_line(Vector2(20 + i * 58, y), Vector2(44 + i * 58, y), Color(UI.PAPER, 0.8), 3.0)
	var live := {}
	for b: Array in Game.build.bonds():
		if b[1] == lane: live[Vector2i(b[2], b[3])] = true
	var open := Game.build.plots_open()
	for n: Array in Content.structure_data.neighbours:
		var a := int(n[0])
		var b := int(n[1])
		if a >= open or b >= open: continue
		var on := live.has(Vector2i(a, b))
		var p := cell(a) + CELL * 0.5
		var q := cell(b) + CELL * 0.5
		draw_line(p, q, Color("#f0b52e") if on else Color(UI.LINE, 0.5), 9.0 if on else 3.0, true)
		if on: draw_line(p, q, Color("#fff0b0"), 3.0, true)
