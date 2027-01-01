class_name TextLayer
extends Control
## Floating numbers over the battlefield, drawn in one item.

var field: Battlefield


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_d: float) -> void:
	queue_redraw()


func _draw() -> void:
	if field == null or field.texts.is_empty():
		return
	var outline: bool = Settings.get_value("accessibility.damage_outline")
	var still := Settings.reduced_motion()
	for x in field.texts:
		if field.cam.is_position_behind(x.pos):
			continue
		var p := field.cam.unproject_position(x.pos) - global_position
		var a := 1.0 - smoothstep(0.6, 0.95, x.t)
		var up := 0.0 if still else 44.0 * (1.0 - pow(1.0 - x.t, 2.0))
		var px := UI.fs(30 if x.crit else (24 if x.boss else 20))
		if not still and x.t < 0.12 and x.crit:
			px = roundi(px * 1.25)
		var s := x.text + ("!" if x.crit else "")
		var f := UI.bold
		var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var at := p + Vector2(x.dx - w * 0.5, -up)
		if outline:
			draw_string_outline(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 6, Color(0.17, 0.1, 0.07, a * 0.85))
		draw_string(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(Color("#ffd45a") if x.crit else x.k, a))
