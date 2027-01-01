class_name Route
extends RefCounted
## One lane: a smoothed path sampled at even arc length, plus the defensive slots and structure plots beside it.

const STEP := 0.25

static var _data: Dictionary = {}

var points: PackedVector2Array = []
var tangents: PackedVector2Array = []
var length := 0.0
var slots: PackedVector2Array = []
var slot_s: PackedFloat32Array = []
var plots: PackedVector2Array = []


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string("res://data/realms/layouts.json"))
	return _data


static func gate_pos() -> Vector2:
	var g: Array = data().gate
	return Vector2(g[0], g[1])


static func for_realm(realm: int, lanes: int) -> Array[Route]:
	var out: Array[Route] = []
	var l: Array = data().layouts[realm % data().layouts.size()]
	for i in mini(lanes, l.size()):
		out.append(Route.new(l[i]))
	return out


func _init(ctrl: Array) -> void:
	var c: Array[Vector2] = []
	for p: Array in ctrl:
		c.append(Vector2(p[0], p[1]))
	var dense := PackedVector2Array()
	for i in c.size() - 1:
		var p0 := c[maxi(0, i - 1)]
		var p3 := c[mini(c.size() - 1, i + 2)]
		for k in 24:
			dense.append(c[i].cubic_interpolate(c[i + 1], p0, p3, k / 24.0))
	dense.append(c[-1])
	points.append(dense[0])
	var carry := 0.0
	for i in dense.size() - 1:
		var seg := dense[i].distance_to(dense[i + 1])
		var d := STEP - carry
		while d <= seg:
			points.append(dense[i].lerp(dense[i + 1], d / seg))
			d += STEP
		carry = seg - (d - STEP)
	length = (points.size() - 1) * STEP
	for i in points.size():
		tangents.append((points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized())
	var dt := data()
	for row: String in ["front", "mid", "back"]:
		for lat in [-1.0, 0.0, 1.0]:
			var s: float = length - float(dt[row])
			slot_s.append(s)
			slots.append(at(s, lat * float(dt.lateral)))
	for p: Array in dt.plots:
		plots.append(at(length - float(p[0]), p[1]))


func at(s: float, lateral: float = 0.0) -> Vector2:
	var x := clampf(s / STEP, 0.0, points.size() - 1.001)
	var i := int(x)
	var p := points[i].lerp(points[i + 1], x - i)
	if lateral != 0.0:
		var t := tangents[i]
		p += Vector2(-t.y, t.x) * lateral
	return p


func dir(s: float) -> Vector2:
	return tangents[clampi(int(s / STEP), 0, tangents.size() - 1)]
