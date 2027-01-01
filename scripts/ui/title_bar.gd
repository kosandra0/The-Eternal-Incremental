class_name TitleBar
extends CanvasLayer
## The game's own window frame: a soft bar in the colours of the chosen theme, with minimise, maximise and close, and edges
## that resize the window. Used in windowed mode only; it lives above every scene, and screens leave room for it.

const HEIGHT := 38.0
const GRIP := 6.0
const CORNER := 20.0

static var it: TitleBar

var _root: Control
var _bar: Panel
var _name: Label
var _max: Button
var _grips: Array[Control] = []
var _screens: Array[Control] = []
var _restore := Rect2i()			# where the window was before it was maximised
var _zoomed := false
var _veiled := false
var _stowed := false				# the window is the small card of the tray
var _pressed_at := Vector2.INF


## Should the window be drawn without the frame of Windows?
static func wanted() -> bool:
	return Settings.get_value("graphics.window_mode") == "windowed" and Settings.get_value("graphics.title_bar")


## Space at the top of the screen that belongs to the bar.
static func inset() -> float:
	return HEIGHT if wanted() else 0.0


## Makes room above a full-screen Control and keeps it right when the setting changes.
static func attach(c: Control) -> void:
	if it == null or not is_instance_valid(it):
		it = TitleBar.new()
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(it)
	it._screens = it._screens.filter(func(x: Variant) -> bool: return is_instance_valid(x))
	it._screens.append(c)
	c.offset_top = inset()
	if it.is_inside_tree(): it.paint.call_deferred()


## Gone while the game is in the system tray.
static func stow(on: bool) -> void:
	if it == null or not is_instance_valid(it): return
	it._stowed = on
	if it._root != null: it._root.visible = not on


## Hidden together with the rest of the interface.
static func veil(on: bool) -> void:
	if it == null or not is_instance_valid(it): return
	it._veiled = on
	if it._bar != null: it._show()


func _ready() -> void:
	layer = 90
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	paint()
	Events.settings_changed.connect(func(k: String) -> void:
		if k in ["graphics.title_bar", "graphics.window_mode", "graphics.resolution", "graphics.*"]:
			_zoomed = false
			paint.call_deferred()
		elif k in ["general.theme", "general.text_size", "general.*", "accessibility.high_contrast", "accessibility.large_text", "accessibility.*"]: paint.call_deferred())
	get_window().size_changed.connect(round_off)
	get_window().focus_entered.connect(_dim.bind(false))
	get_window().focus_exited.connect(_dim.bind(true))


## Cuts the corners of the window round. Only a window in the game's own frame has them; a maximised one fills its edges.
static func round_off() -> void:
	if DisplayServer.get_name() == "headless": return
	var w := (Engine.get_main_loop() as SceneTree).root
	var on := Tray.on or wanted() and w.mode == Window.MODE_WINDOWED and not (is_instance_valid(it) and it._zoomed)
	var shape := corners(Vector2(w.size), CORNER) if on else PackedVector2Array()
	DisplayServer.window_set_mouse_passthrough(shape)


## The outline of a rectangle with round corners of `r` pixels.
static func corners(s: Vector2, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for c: Array in [[Vector2(r, r), PI], [Vector2(s.x - r, r), PI * 1.5], [Vector2(s.x - r, s.y - r), 0.0], [Vector2(r, s.y - r), PI * 0.5]]:
		for i in 13: out.append(c[0] + Vector2.from_angle(c[1] + PI * 0.5 * i / 12.0) * r)
	return out


func _show() -> void:
	_bar.visible = wanted() and not _veiled
	for g in _grips: g.visible = wanted() and not _zoomed


## Builds the bar in the colours of the theme.
func paint() -> void:
	for c in _screens: if is_instance_valid(c): c.offset_top = inset()
	for c in _root.get_children():
		_root.remove_child(c)
		c.queue_free()
	_grips.clear()
	_root.theme = UI.make_theme()
	_bar = Panel.new()
	_bar.name = "TitleBar"
	_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_bar.offset_bottom = HEIGHT
	var face := UI.DEEP.lerp(UI.PAPER, 0.25)
	var g := Gradient.new()
	g.set_color(0, face.lightened(0.06 if UI.dark else 0.25))
	g.set_color(1, face)
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_to = Vector2(0, 1)
	gt.width = 4
	gt.height = 38
	var s := StyleBoxTexture.new()
	s.texture = gt
	_bar.add_theme_stylebox_override("panel", s)
	_bar.gui_input.connect(_on_bar)
	_root.add_child(_bar)
	var line := ColorRect.new()		# a soft seam instead of a hard border
	line.color = Color(UI.LINE, 0.55)
	line.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	line.offset_top = -1.5
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_child(line)
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 14
	h.offset_right = -8
	h.add_theme_constant_override("separation", 9)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_child(h)
	var ic := UI.icon("app_icon", 24)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(ic)
	_name = UI.head(ProjectSettings.get_setting("application/config/name"), 18)
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name.clip_text = true
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(_name)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(row)
	row.add_child(_knob("Minimise", "min", func() -> void: get_window().mode = Window.MODE_MINIMIZED))
	_max = _knob("Maximise", "max", toggle)
	row.add_child(_max)
	row.add_child(_knob("Close", "close", close))
	_edges()
	_dim(not get_window().has_focus())
	_show()


## A round, quiet button whose sign is drawn, so that it is sharp at every scale.
func _knob(tip: String, sign_id: String, cb: Callable) -> Button:
	var b := Button.new()
	b.name = "Window" + tip
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(38, 26)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var hot := UI.TERRA_B if sign_id == "close" else Color(UI.LINE, 0.45)
	for st: Array in [["normal", Color(UI.LINE, 0.16)], ["hover", hot], ["pressed", hot.darkened(0.15)], ["hover_pressed", hot.darkened(0.15)], ["focus", Color(0, 0, 0, 0)]]:
		var x := UI.box(st[1], Color(0, 0, 0, 0), 0, 13, 0, 0)
		b.add_theme_stylebox_override(st[0], x)
	b.draw.connect(_draw_sign.bind(b, sign_id))
	b.pressed.connect(func() -> void:
		Audio.play("click")
		cb.call())
	return b


func _draw_sign(b: Button, sign_id: String) -> void:
	var c := b.size * 0.5
	var k := Color.WHITE if sign_id == "close" and b.is_hovered() else UI.ink()
	if sign_id == "min":
		b.draw_line(c + Vector2(-5, 0), c + Vector2(5, 0), k, 2.0, true)
	elif sign_id == "close":
		b.draw_line(c + Vector2(-4.5, -4.5), c + Vector2(4.5, 4.5), k, 2.0, true)
		b.draw_line(c + Vector2(-4.5, 4.5), c + Vector2(4.5, -4.5), k, 2.0, true)
	else:
		var o := UI.box(Color(0, 0, 0, 0), k, 2, 2, 0, 0)
		o.draw_center = false
		if _zoomed:
			b.draw_style_box(o, Rect2(c + Vector2(-3, -6), Vector2(9, 9)))
			b.draw_style_box(o, Rect2(c + Vector2(-6, -3), Vector2(9, 9)))
		else:
			b.draw_style_box(o, Rect2(c - Vector2(5.5, 5.5), Vector2(11, 11)))


func _dim(away: bool) -> void:
	if is_instance_valid(_name): _name.modulate.a = 0.55 if away else 1.0


func close() -> void:
	get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)


## Fills the screen without covering the taskbar, or goes back to the size before.
func toggle() -> void:
	var w := get_window()
	if _zoomed:
		_zoomed = false
		w.size = _restore.size
		w.position = _restore.position
	else:
		_restore = Rect2i(w.position, w.size)
		_zoomed = true
		var r := DisplayServer.screen_get_usable_rect(w.current_screen)
		if r.size == DisplayServer.screen_get_size(w.current_screen): r.size.y -= 1		# a taskbar that hides itself needs a line to come back
		w.position = r.position
		w.size = r.size
	round_off()
	_max.tooltip_text = "Restore" if _zoomed else "Maximise"
	_max.queue_redraw()
	_show()


func _on_bar(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		_pressed_at = e.position if e.pressed else Vector2.INF
		if e.pressed and e.double_click:
			_pressed_at = Vector2.INF
			toggle()
	elif e is InputEventMouseMotion and _pressed_at != Vector2.INF and e.position.distance_to(_pressed_at) > 4.0:
		_pressed_at = Vector2.INF
		if _zoomed:		# a maximised window comes off the edge under the pointer
			var at := DisplayServer.mouse_get_position()
			var share := (at.x - get_window().position.x) / float(maxi(1, get_window().size.x))
			_restore.position = Vector2i(at.x - roundi(_restore.size.x * share), get_window().position.y)
			toggle()
		var before := get_window().position
		get_window().start_drag()		# Windows moves the window and answers when the button is released
		if not _zoomed and DisplayServer.mouse_get_position().y <= DisplayServer.screen_get_position(get_window().current_screen).y + 1:
			toggle()		# let go at the top edge of the screen
			_restore.position = before


## Invisible strips along the border that resize the window.
func _edges() -> void:
	for x: Array in [[DisplayServer.WINDOW_EDGE_LEFT, Control.PRESET_LEFT_WIDE, Control.CURSOR_HSIZE], [DisplayServer.WINDOW_EDGE_RIGHT, Control.PRESET_RIGHT_WIDE, Control.CURSOR_HSIZE],
			[DisplayServer.WINDOW_EDGE_TOP, Control.PRESET_TOP_WIDE, Control.CURSOR_VSIZE], [DisplayServer.WINDOW_EDGE_BOTTOM, Control.PRESET_BOTTOM_WIDE, Control.CURSOR_VSIZE],
			[DisplayServer.WINDOW_EDGE_TOP_LEFT, Control.PRESET_TOP_LEFT, Control.CURSOR_FDIAGSIZE], [DisplayServer.WINDOW_EDGE_TOP_RIGHT, Control.PRESET_TOP_RIGHT, Control.CURSOR_BDIAGSIZE],
			[DisplayServer.WINDOW_EDGE_BOTTOM_LEFT, Control.PRESET_BOTTOM_LEFT, Control.CURSOR_BDIAGSIZE], [DisplayServer.WINDOW_EDGE_BOTTOM_RIGHT, Control.PRESET_BOTTOM_RIGHT, Control.CURSOR_FDIAGSIZE]]:
		var g := Control.new()
		g.set_anchors_preset(x[1])
		var t := GRIP if x[0] in [DisplayServer.WINDOW_EDGE_LEFT, DisplayServer.WINDOW_EDGE_RIGHT, DisplayServer.WINDOW_EDGE_BOTTOM] else (4.0 if x[0] == DisplayServer.WINDOW_EDGE_TOP else 12.0)
		if g.anchor_left == g.anchor_right:
			if g.anchor_left > 0.5: g.offset_left = -t
			else: g.offset_right = t
		if g.anchor_top == g.anchor_bottom:
			if g.anchor_top > 0.5: g.offset_top = -t
			else: g.offset_bottom = t
		g.mouse_default_cursor_shape = x[2]
		var edge: int = x[0]
		g.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed: get_window().start_resize(edge))
		_root.add_child(g)
		_grips.append(g)
