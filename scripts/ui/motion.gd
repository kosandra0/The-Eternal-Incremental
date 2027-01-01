class_name Motion
extends RefCounted
## One quiet answer to pointing, focusing and pressing, shared by every button.
## Works on the visual offset transform, so neither the layout nor the clickable area moves.

const LIFT := Vector2(0, -1.5)
const TURN := 0.055			# about three degrees
const SEQ := [1.0, -0.8, 0.35, 0.0]


static func wire(b: BaseButton) -> void:
	b.offset_transform_enabled = true
	b.offset_transform_visual_only = true
	b.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	b.mouse_entered.connect(_rise.bind(b))
	b.mouse_exited.connect(_rest.bind(b))
	b.focus_entered.connect(_rise.bind(b))
	b.focus_exited.connect(_rest.bind(b))
	b.button_down.connect(_press.bind(b))
	b.button_up.connect(func() -> void: _rest(b) if not b.is_hovered() else _rise(b))


## Only one motion runs per button: a new one replaces the old, nothing queues up.
static func _tween(b: BaseButton) -> Tween:
	var old: Variant = b.get_meta("mv") if b.has_meta("mv") else null
	if old is Tween and (old as Tween).is_valid(): (old as Tween).kill()
	var t := b.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	b.set_meta("mv", t)
	return t


static func still() -> bool:
	return Settings.reduced_motion()


static func _rise(b: BaseButton) -> void:
	if still() or b.disabled or not b.is_inside_tree(): return
	var t := _tween(b)
	t.tween_property(b, "offset_transform_position", LIFT, 0.12)
	t.tween_property(b, "offset_transform_scale", Vector2.ONE * (1.015 if b.size.x > 160.0 else 1.025), 0.12)
	_wobble(b)


static func _rest(b: BaseButton) -> void:
	if not b.is_inside_tree(): return
	if still():
		b.offset_transform_position = Vector2.ZERO
		b.offset_transform_scale = Vector2.ONE
		return
	if b.has_focus() and b.is_visible_in_tree() and b.is_hovered(): return
	var t := _tween(b)
	t.tween_property(b, "offset_transform_position", Vector2.ZERO, 0.14)
	t.tween_property(b, "offset_transform_scale", Vector2.ONE, 0.14)


static func _press(b: BaseButton) -> void:
	if still() or not b.is_inside_tree(): return
	var t := _tween(b)
	t.tween_property(b, "offset_transform_position", Vector2(0, 1), 0.05)
	t.tween_property(b, "offset_transform_scale", Vector2.ONE * 0.985, 0.05)


## One short swing of the icon. The label is drawn by the button itself and stays where it is.
static func _wobble(b: BaseButton) -> void:
	var i := _icon(b as Button)
	if i == null: return
	var old: Variant = i.get_meta("wb") if i.has_meta("wb") else null
	if old is Tween and (old as Tween).is_running(): return
	var t := i.create_tween()
	i.set_meta("wb", t)
	for a: float in SEQ:
		t.tween_property(i, "rotation", TURN * a, 0.07).set_trans(Tween.TRANS_SINE)


static func _icon(b: Button) -> TextureRect:
	return (b as GameButton).face if b is GameButton else null
