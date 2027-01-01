class_name GameButton
extends Button
## A button whose icon is a child node, so that it can swing without moving the label.
## The button itself keeps an invisible icon of the same size: the layout is Godot's own.

static var _blank: Dictionary = {}		# px -> invisible texture; its size makes room for the picture

var face: TextureRect
var tint: Variant = null		# colour of one-colour glyphs; null leaves the picture as painted


func _init() -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	Motion.wire(self)


func set_face(t: Texture2D, px: int) -> void:
	if not _blank.has(px): _blank[px] = ImageTexture.create_from_image(Image.create_empty(px, px, false, Image.FORMAT_RGBA8))
	icon = _blank[px]
	add_theme_constant_override("icon_max_width", px)
	if face == null:
		face = TextureRect.new()
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		add_child(face)
	face.texture = t
	queue_redraw()


func change_face(t: Texture2D) -> void:
	if face != null and face.texture != t: face.texture = t


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAW and face != null:
		_fit()


func _fit() -> void:
	var sb := get_theme_stylebox("normal")
	var inner := Rect2(Vector2(sb.get_margin(SIDE_LEFT), sb.get_margin(SIDE_TOP)), size - sb.get_minimum_size())
	var px := minf(float(get_theme_constant("icon_max_width")), inner.size.y)
	var p := Vector2.ZERO
	if vertical_icon_alignment == VERTICAL_ALIGNMENT_TOP and not text.is_empty():
		px = minf(px, inner.size.y - get_theme_font("font").get_height(get_theme_font_size("font_size")))
		p = Vector2(size.x * 0.5 - px * 0.5, inner.position.y)
	elif text.is_empty():
		p = size * 0.5 - Vector2(px, px) * 0.5
	else:
		p = Vector2(inner.position.x, inner.position.y + inner.size.y * 0.5 - px * 0.5)
	if button_pressed or is_pressed(): p.y += 1.0
	face.position = p.round()
	face.size = Vector2(px, px)
	face.pivot_offset = face.size * 0.5
	var k: Color = tint if tint != null else Color.WHITE
	if tint != null and theme_type_variation in [&"OnButton", &"TerraButton", &"GreenButton"]: k = Color.WHITE
	face.modulate = Color(k, 0.4) if disabled else k
