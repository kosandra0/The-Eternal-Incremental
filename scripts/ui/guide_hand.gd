class_name GuideHand
extends Control
## A friendly hand that leads through a task: it opens nothing by itself, it points at the next thing to press and waits for the player.
## A step is {say, at, page, tab}. `at` names what to point at:
##   "next"            a control marked with that name by the interface (see Hud.mark)
##   "text:Arrange"    the first button whose words begin so, on the open page
##   "head:Reserve"    a heading or line of text that begins so
##   "world:gate"      a place on the battlefield (gate, palace, plot, squad)
## The way to a page (menu, then page, then view) is added in front by itself.

const SIZE := Vector2(63, 84)
const SPEED := 620.0					# the fastest the finger tip ever moves, in points a second
const BEAT := 2.4						# seconds from one tap to the next
const TIP := Vector2(0.39, 0.035)		# the finger tip in the picture, as a share of its size

signal finished(done: bool)

var hud: Hud
var steps: Array = []
var _asked: Array = []			# the steps as they were given
var at := -1
var title := ""
var target: Control				# what the hand points at now, when it is a control
var _rect := Rect2()
var _has := false
var _hand: TextureRect
var _ring: Panel
var _wave_ring: Panel
var _bubble: PanelContainer
var _fit := 0
var _head: Label
var _text: Label
var _count: Label
var _next: GameButton
var _back: GameButton
var _tip := Vector2.ZERO
var _angle := 0.0
var _clock := 0.0
var _hello := 0.0
var _bye := 0.0
var _look := 0.0
var _wired: Control
var _missing := 0.0

static var _greeted := false		# one greeting for each start of the game is enough


func _init(h: Hud) -> void:
	hud = h


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 60
	visible = false
	for i in 2:
		var r := Panel.new()
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var s := UI.box(Color(1.0, 0.84, 0.3, 0.13 if i == 0 else 0.0), Color("#ffd24a"), 4 if i == 0 else 3, 16, 0, 0)
		if i == 0:
			s.shadow_color = Color(1.0, 0.76, 0.2, 0.5)
			s.shadow_size = 14
		r.add_theme_stylebox_override("panel", s)
		add_child(r)
		s.draw_center = false		# otherwise the glow would also lie over the button
		if i == 0: _ring = r
		else: _wave_ring = r
	_bubble = PanelContainer.new()
	var bs := UI.sheet(UI.CARD, 20, 18, 12)
	bs.border_color = Color("#e0a52e")
	bs.set_border_width_all(2)
	_bubble.add_theme_stylebox_override("panel", bs)
	_bubble.custom_minimum_size.x = 340
	add_child(_bubble)
	var v := UI.vbox(6)
	_bubble.add_child(v)
	var h := UI.hbox(8)
	v.add_child(h)
	_head = UI.head("", 20)
	_head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	h.add_child(_head)
	_count = UI.label("", 16, UI.soft())
	h.add_child(_count)
	_text = UI.para("", 20)
	v.add_child(_text)
	var row := UI.hbox(6)
	v.add_child(row)
	row.add_child(UI.button("Stop", func() -> void: stop(false), "Flat"))
	row.add_child(UI.gap())
	_back = UI.button("Back", func() -> void: _go(at - 1))
	row.add_child(_back)
	_next = UI.button("Next", func() -> void: _go(at + 1), "Green")
	row.add_child(_next)
	_hand = TextureRect.new()
	_hand.texture = UI.tex("hand_point")
	_hand.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hand.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_hand.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_hand.size = SIZE
	_hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hand.pivot_offset = SIZE * TIP
	add_child(_hand)


func running() -> bool:
	return visible


## Starts a task. Steps that open a page are added where they are needed.
func start(name_: String, list: Array) -> void:
	if list.is_empty(): return
	if visible and at >= 0 and title == name_ and list == _asked: return		# already on it
	_unwire()
	title = name_
	_asked = list
	steps = _with_way(list)
	hud.close_sheets()
	show()
	move_to_front()
	_hello = 1.2 if not Settings.reduced_motion() and not _greeted else 0.0
	_greeted = true
	_bye = 0.0
	_tip = get_viewport_rect().size * Vector2(0.5, 0.62)
	_angle = 0.0
	at = -1
	_go(0)


## The lesson of the corner card, shown by the hand.
func lesson(c: Dictionary) -> void:
	start(c.title, GuideBook.lesson_steps(int(c.lesson) - 1, c))


func stop(done: bool = false) -> void:
	if not visible: return
	hud._goal.modulate.a = 1.0
	_unwire()
	steps = []
	at = -1
	if done and not Settings.reduced_motion():
		_bye = 1.3
		_bubble.hide()
		_ring.hide()
		_wave_ring.hide()
		_hand.texture = UI.tex("hand_good")
	else: hide()
	finished.emit(done)


func _with_way(list: Array) -> Array:
	var out: Array = []
	var here := hud.current
	for s: Dictionary in list:
		var p: String = s.get("page", "")
		if not p.is_empty() and p != here:
			out.append({"say": "Open %s in the menu." % Pages.GROUPS[Pages.group_of(p)][0], "at": "group_" + Pages.group_of(p), "way": p, "skip_group": Pages.group_of(p)})
			out.append({"say": "Choose %s." % Pages.ALL[p][0], "at": "page_" + p, "way": p})
			here = p
		if s.has("tab"): out.append({"say": "Choose %s." % s.tab, "at": "text:" + str(s.tab), "on": p})
		if s.has("say"): out.append(s)
	return out


func _go(i: int) -> void:
	_unwire()
	# a step whose purpose is already fulfilled is passed over, forwards only
	while i > at and i < steps.size() and _fulfilled(steps[i]): i += 1
	if i >= steps.size():
		stop(true)
		return
	at = maxi(0, i)
	_missing = 0.0
	target = null
	_has = false
	var s: Dictionary = steps[at]
	UI.set_text(_head, title)
	UI.set_text(_count, "%d of %d" % [at + 1, steps.size()])
	UI.set_text(_text, s.say)
	_back.visible = at > 0
	_find()
	_bubble.reset_size()
	_fit = 3


func _fulfilled(s: Dictionary) -> bool:
	if s.has("way"):
		if hud.current == s.way: return true
		if s.has("skip_group") and Pages.group_of(hud.current) == s.skip_group: return true
	if s.has("on"):
		var b := GuideBook.locate(hud, s.at)
		return b != null and hud.current == s.on and b.theme_type_variation == "OnButton"
	return false


## Looks for the control of this step. Pages are rebuilt while the player acts, so this runs again and again.
func _find() -> void:
	if at < 0 or at >= steps.size(): return
	var s: Dictionary = steps[at]
	var c: Control = null
	var name_: String = s.get("at", "")
	_has = false
	if name_.begins_with("world:"):
		_has = true
	elif not name_.is_empty():
		c = GuideBook.locate(hud, name_)
		_has = c != null
	if c != _wired:
		_unwire()
		target = c
		if c is BaseButton and not s.get("look", false):
			_wired = c
			(c as BaseButton).pressed.connect(_pressed, CONNECT_ONE_SHOT)
		if c != null: _scroll_to(c)
	_next.visible = _wired == null
	_next.text = "Done" if at == steps.size() - 1 else "Next"


func _scroll_to(c: Control) -> void:
	var p := c.get_parent()
	while p != null and p != hud:
		if p is ScrollContainer:
			(p as ScrollContainer).ensure_control_visible.call_deferred(c)
			return
		p = p.get_parent()


func _unwire() -> void:
	if _wired != null and is_instance_valid(_wired) and (_wired as BaseButton).pressed.is_connected(_pressed): (_wired as BaseButton).pressed.disconnect(_pressed)
	_wired = null


func _pressed() -> void:
	_wired = null
	var was := at
	var of := steps
	await get_tree().create_timer(0.12).timeout
	# the clock may have noticed the opened page already and gone on; one press is one step
	if visible and at >= 0 and at == was and is_same(of, steps): _go(was + 1)


func _process(delta: float) -> void:
	if not visible: return
	delta = minf(delta, 0.05)
	var asked := get_parent().get_children().any(func(c: Node) -> bool: return c is Dialog) or hud.get_parent().get_children().any(func(c: Node) -> bool: return c is Dialog)
	modulate.a = 0.0 if asked else 1.0		# a question comes first
	if asked: return
	_clock += delta
	if _bye > 0.0:
		_bye -= delta
		_hand.modulate.a = clampf(_bye * 2.5, 0.0, 1.0)
		_hand.rotation = sin(_clock * 3.5) * 0.06
		_hand.position.y -= delta * 10.0
		if _bye <= 0.0: hide()
		return
	_hand.modulate.a = 1.0
	if _fit > 0:		# the height of a wrapped text is known one frame later
		_fit -= 1
		_bubble.reset_size()
	if at < 0 or at >= steps.size(): return
	_look -= delta
	if _look <= 0.0 or (target != null and not is_instance_valid(target)):
		_look = 0.2
		if _fulfilled(steps[at]):
			_go(at + 1)
			return
		_find()
	_measure()
	_place(delta)
	# the corner card gives way when the words lie over it
	hud._goal.modulate.a = 0.0 if target != hud._goal and _bubble.get_global_rect().intersects(hud._goal.get_global_rect()) else 1.0


## The rectangle to point at, in the coordinates of this layer.
func _measure() -> void:
	var s: Dictionary = steps[at]
	var name_: String = s.get("at", "")
	if name_.begins_with("world:"):
		_rect = GuideBook.world_rect(hud, name_.trim_prefix("world:"))
	elif target != null and is_instance_valid(target) and target.is_visible_in_tree():
		_rect = target.get_global_rect()
		_rect.position -= global_position
	else: _has = false


func _place(delta: float) -> void:
	var view := get_viewport_rect().size
	_ring.visible = _has
	_wave_ring.visible = _has and not Settings.reduced_motion()
	var still := Settings.reduced_motion()
	var goal := view * Vector2(0.5, 0.55)
	if not _has and hud.panel != null and hud.panel.is_visible_in_tree():		# beside an open page, over the battlefield
		goal.x = hud.panel.get_global_rect().position.x * 0.55
	var ang := 0.0
	var below := true
	if _has:
		var r := _rect.grow(5)
		_ring.position = r.position
		_ring.size = r.size
		_ring.modulate.a = 1.0 if still else 0.72 + 0.28 * sin(_clock * 2.4)
		var beat := fmod(_clock, BEAT) / BEAT
		var w := _rect.grow(5 + 14.0 * beat)
		_wave_ring.position = w.position
		_wave_ring.size = w.size
		_wave_ring.modulate.a = (1.0 - beat) * 0.85
		var c := _rect.get_center()
		below = c.y < view.y * 0.66
		var right := c.x < view.x * 0.55
		# large things are touched near the corner the hand comes from, small ones in the middle
		var reach := Vector2(minf(_rect.size.x * 0.5, 36.0), minf(_rect.size.y * 0.5, 26.0)) * 0.45
		goal = c + Vector2(reach.x if right else -reach.x, reach.y if below else -reach.y)
		ang = (-0.5 if right else 0.5) if below else (PI + 0.45 if right else PI - 0.45)
	if _hello > 0.0:
		# a short greeting before the first step
		_hello -= delta
		_hand.texture = UI.tex("hand_wave")
		_hand.rotation = sin(_clock * 5.2) * 0.16
		_hand.scale = Vector2.ONE
		_hand.position = _tip - SIZE * 0.5
		_put_bubble(Rect2(_tip - SIZE * 0.5, SIZE), view, below, delta)
		if _hello <= 0.0: _hand.texture = UI.tex("hand_point")
		return
	if not _has:
		_hand.texture = UI.tex("hand_wave")
		_missing += delta
		if _missing > 0.6 and steps[at].has("else"): UI.set_text(_text, steps[at]["else"])
	else: _hand.texture = UI.tex("hand_point")
	# it glides: slower near its goal, and never faster than the eye can follow
	var f := 1.0 if still else 1.0 - exp(-delta * 4.0)
	_tip = goal if still else _tip.move_toward(goal, minf(_tip.distance_to(goal) * f, SPEED * delta))
	_angle = lerp_angle(_angle, ang, f)
	# the finger taps: it draws back, comes down, rests a moment, and the whole hand wobbles a little
	var t := fmod(_clock, BEAT) / BEAT
	var near := clampf(1.0 - (_tip.distance_to(goal) - 6.0) / 40.0, 0.0, 1.0)		# on the way it only glides
	var back := 0.0 if still else (pow(sin(PI * clampf(t / 0.7, 0.0, 1.0)), 2.0) * 9.0 * near)
	var press := 0.0 if still else exp(-pow((t - 0.72) / 0.07, 2.0)) * near
	var sway := 0.0 if still else sin(_clock * 1.3) * 0.03
	_hand.rotation = _angle + sway
	_hand.scale = Vector2(1.0 + press * 0.04, 1.0 - press * 0.05)
	var away := Vector2(0, 1).rotated(_angle)
	var tip := _tip + away * (back + 2.0)
	_hand.position = tip - _hand.pivot_offset
	var wrist := tip + away * SIZE.y * 0.62
	_put_bubble(Rect2(wrist - Vector2(28, 28), Vector2(56, 56)).merge(_rect if _has else Rect2(wrist, Vector2.ONE)), view, below, delta)


## The words stand behind the hand, never over what it points at and never outside the window.
func _put_bubble(busy: Rect2, view: Vector2, below: bool, delta: float) -> void:
	_bubble.show()
	var s := _bubble.size
	var x := busy.end.x + 14.0
	if x + s.x > view.x - 10.0: x = busy.position.x - s.x - 14.0
	if x < 10.0: x = clampf(busy.get_center().x - s.x * 0.5, 10.0, view.x - s.x - 10.0)
	var y := (busy.end.y - s.y * 0.7) if below else (busy.position.y - s.y * 0.3)
	var p := Vector2(x, clampf(y, 66.0, view.y - s.y - 10.0))
	if _has and Rect2(p, s).grow(8).intersects(_rect) and _rect.size.y < view.y * 0.5:
		p.y = _rect.end.y + 70.0 if below else _rect.position.y - s.y - 70.0
		p.y = clampf(p.y, 66.0, view.y - s.y - 10.0)
	# beside an open page the words stand over the battlefield, so they cover neither the page nor its menu
	var side := hud.panel.global_position.x - global_position.x if hud.panel.visible else view.x
	if hud.panel.visible and busy.end.x > side and side - s.x - 12.0 > 108.0:
		p = Vector2(side - s.x - 12.0, clampf(p.y, 190.0, maxf(190.0, hud._foot.global_position.y - s.y - 12.0)))
	_bubble.position = p if Settings.reduced_motion() else _bubble.position.move_toward(p, minf(_bubble.position.distance_to(p) * (1.0 - exp(-delta * 5.0)), SPEED * 1.4 * delta))


func _unhandled_key_input(e: InputEvent) -> void:
	if visible and e.is_pressed() and (e as InputEventKey).keycode == KEY_ESCAPE:
		stop(false)
		get_viewport().set_input_as_handled()
