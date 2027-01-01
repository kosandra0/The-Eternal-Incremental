class_name RouteStrip
extends Control
## The road of one journey: camp, meetings on the way, home again, and where the team is now.

var trip: Dictionary = {}


func _init(t: Dictionary) -> void:
	trip = t
	custom_minimum_size = Vector2(120, 34)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func gone() -> float:
	return clampf(1.0 - float(trip.left) / maxf(1.0, float(trip.total)), 0.0, 1.0)


func _point(t: float) -> Vector2:
	return Vector2(12.0 + (size.x - 24.0) * t, size.y * 0.5 + sin(t * TAU * 1.5) * 6.0)


func _draw() -> void:
	var now := gone()
	var n := 48
	for i in n:
		var a := float(i) / n
		if a < now: draw_line(_point(a), _point((i + 1.0) / n), UI.GREEN, 5.0, true)
		elif i % 2 == 0: draw_line(_point(a), _point((i + 1.0) / n), UI.LINE, 3.0, true)
	for t: float in [0.0, 1.0]:
		draw_circle(_point(t), 7.0, UI.BROWN)
		draw_circle(_point(t), 4.0, UI.CARD)
	# ring: still ahead, ring with a dot: waits for an answer, tick: went well, cross: did not
	for e: Dictionary in trip.get("events", []):
		var p := _point(float(e.at))
		var k := UI.SOFT
		if e.met: k = UI.GOLD if int(e.pick) < 0 else (UI.GREEN if e.good else UI.TERRA)
		draw_circle(p, 9.0, k)
		draw_circle(p, 6.5, UI.CARD)
		if not e.met: continue
		if int(e.pick) < 0: draw_circle(p, 3.5, k)
		elif e.good: draw_polyline([p + Vector2(-4, 0), p + Vector2(-1, 3), p + Vector2(4, -3)], k, 2.5, true)
		else:
			draw_line(p + Vector2(-3, -3), p + Vector2(3, 3), k, 2.5, true)
			draw_line(p + Vector2(-3, 3), p + Vector2(3, -3), k, 2.5, true)
	var q := _point(now)
	draw_colored_polygon([q + Vector2(-6, -15), q + Vector2(6, -15), q + Vector2(0, -4)], UI.INK)
