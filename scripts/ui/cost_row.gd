class_name CostRow
extends HBoxContainer
## Prices with icons. Text turns red (with a warning sign) when something is missing.

var _key := ""
var _labels: Dictionary = {}
var _cost: Dictionary = {}
var _px := 19


static func make(cost: Dictionary = {}, px: int = 19) -> CostRow:
	var c := CostRow.new()
	c._px = px
	c.add_theme_constant_override("separation", 5)
	c.mouse_filter = Control.MOUSE_FILTER_PASS
	c.set_cost(cost)
	return c


func set_cost(cost: Dictionary) -> void:
	_cost = cost
	var key := ",".join(cost.keys())
	if key != _key or (_labels.is_empty() and not cost.is_empty()):
		_key = key
		UI.clear(self)
		_labels.clear()
		for id: String in cost:
			add_child(UI.icon(id, UI.fs(_px + 5)))
			var l := UI.label("", _px, null, true)
			add_child(l)
			_labels[id] = l
	refresh()


func refresh() -> bool:
	var ok := true
	var tip := PackedStringArray()
	for id: String in _cost:
		var have := Game.economy.balance(id)
		var enough := have.gte(_cost[id])
		ok = ok and enough
		UI.set_text(_labels[id], UI.num(_cost[id]))
		var k := UI.ink() if enough else UI.RED
		if _labels[id].get_theme_color("font_color") != k:
			_labels[id].add_theme_color_override("font_color", k)
		tip.append("%s: have %s, need %s" % [Content.currency_name(id), UI.num(have), UI.num(_cost[id])])
	tooltip_text = "\n".join(tip)
	return ok
