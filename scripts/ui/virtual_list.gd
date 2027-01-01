class_name VirtualList
extends Control
## A long list inside a ScrollContainer that only keeps the rows near the view. Every row has the same height.

var count := 0
var row_h := 100.0
var gap := 8.0
var make: Callable				# func(index: int) -> Control
var _rows: Dictionary = {}
var _scroll: ScrollContainer


static func build(n: int, height: float, maker: Callable, scroll: ScrollContainer) -> VirtualList:
	var v := VirtualList.new()
	v.count = n
	v.row_h = height
	v.make = maker
	v._scroll = scroll
	v.custom_minimum_size.y = n * (height + v.gap)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v


func _ready() -> void:
	_scroll.get_v_scroll_bar().value_changed.connect(_fit.unbind(1))
	resized.connect(_layout)
	_scroll.resized.connect(_fit)
	_fit.call_deferred()


func rows_alive() -> int:
	return _rows.size()


func _layout() -> void:
	for i: int in _rows: _put(i)


func _put(i: int) -> void:
	var c: Control = _rows[i]
	c.position = Vector2(0, i * (row_h + gap))
	c.size = Vector2(size.x, row_h)


func _fit() -> void:
	if not is_inside_tree(): return
	var top := _scroll.global_position.y - global_position.y
	var step := row_h + gap
	var a := maxi(0, int(top / step) - 2)
	var b := mini(count - 1, int((top + _scroll.size.y) / step) + 2)
	for i: int in _rows.keys():
		if i < a or i > b:
			var old: Control = _rows[i]
			if old.is_ancestor_of(get_viewport().gui_get_focus_owner()) if get_viewport().gui_get_focus_owner() != null else false: continue
			old.queue_free()
			_rows.erase(i)
	for i in range(a, b + 1):
		if not _rows.has(i):
			_rows[i] = make.call(i)
			add_child(_rows[i])
			_put(i)
