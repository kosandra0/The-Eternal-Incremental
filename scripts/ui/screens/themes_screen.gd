class_name ThemesScreen
extends Screen
## Looks for the interface and the light on the battlefield, earned by progress.


func _init() -> void:
	setup("Themes", "nav_settings")


const TABS := ["Themes", "Buttons", "Scenery", "Music"]
static var tab := "Themes"


func start() -> void:
	watch(Events.wave_started, 1)
	watch(Events.packs_changed)
	watch(Events.mods_changed)


func build() -> void:
	bar.add_child(tabs(TABS, tab, func(n: String) -> void:
		tab = n
		to_top()
		rebuild()))
	match tab:
		"Buttons": _buttons()
		"Scenery": _choices("general.scenery", Content.sceneries, "road", "The realms of the road", "The scenery changes with every realm, as always.", "The scenery stands beside the main road, whatever realm you are in. Roads, structures and enemies stay the same.")
		"Music": _choices("general.track", Content.tracks, "road", "The music of the road", "The music changes with the realms, as always.", "Your choice plays on the main road and in every mode. Bosses keep their own music.")
		_: _themes()


func _buttons() -> void:
	note("The shape of every button. Colours come from the theme.")
	var now: String = UI.button_style().id
	for id: String in Content.buttons:
		var b: Dictionary = Content.buttons[id]
		var open := UI.style_open(id)
		var s := Button.new()
		s.text = "Button"
		s.focus_mode = Control.FOCUS_NONE
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		s.custom_minimum_size = Vector2(118, 46)
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		s.add_theme_stylebox_override("normal", UI.shape(b, UI.GREEN_B, UI.GREEN_B.darkened(0.35)))
		s.add_theme_color_override("font_color", Color.WHITE)
		_choice(s, b.name, b.get("text", ""), open, now == id, Game.describe(b.get("unlock", {})), func() -> void: Settings.set_value("general.buttons", id))
	_more()


func _choices(key: String, from: Dictionary, none: String, title: String, text: String, about: String) -> void:
	note(about)
	var now: String = Settings.get_value(key)
	if not from.has(now): now = none
	_choice(null, title, text, true, now == none, "", func() -> void:
		Settings.set_value(key, none)
		rebuild())
	for id: String in from:
		var d: Dictionary = from[id]
		_choice(null, d.name, d.text if d.has("text") else "From %s." % Content.packs[id.trim_prefix("pack_")].name, true, now == id, "", func() -> void:
			Settings.set_value(key, id)
			rebuild())
	_more()


## Says where the rest comes from while there are packs to unlock.
func _more() -> void:
	if Game.packs.count() == Content.packs.size(): return
	var h := UI.hbox(10)
	body.add_child(h)
	h.add_child(UI.para("Every expansion brings one more.", 18, UI.soft()))
	h.add_child(UI.button("Expansions", func() -> void: Events.open_screen.emit("packs", null), "", "g_pack"))


func _choice(sample: Control, title: String, text: String, open: bool, used: bool, need: String, use: Callable) -> void:
	var c := UI.card(UI.GOOD if used else (UI.CARD if open else UI.DEEP), UI.GREEN if used else UI.LINE, 12)
	body.add_child(c)
	var h := UI.hbox(14)
	c.add_child(h)
	if sample != null: h.add_child(sample)
	var v := UI.vbox(3)
	h.add_child(v)
	v.add_child(UI.label(title, 21, null, true))
	v.add_child(UI.para(text, 18, UI.soft()))
	if not open:
		h.add_child(UI.locked_button("Locked", need))
		v.add_child(UI.label(need, 18, UI.TERRA, true))
	elif used: h.add_child(UI.label("In use", 19, UI.GREEN, true))
	else: h.add_child(UI.button("Use", use, "Green"))


func _themes() -> void:
	var open := Content.themes.keys().filter(func(id: String) -> bool: return UI.theme_open(id)).size()
	note("%d of %d themes earned. A theme changes the interface; some also change the light on the battlefield." % [open, Content.themes.size()])
	Game.state.flags["themes_seen"] = open
	for id: String in Content.themes: _card(Content.themes[id])
	body.add_child(HSeparator.new())
	var h := UI.hbox(12)
	body.add_child(h)
	h.add_child(UI.para("Theme light on the battlefield", 20))
	var on: bool = Settings.get_value("general.theme_light")
	h.add_child(UI.button("On" if on else "Off", func() -> void:
		Settings.set_value("general.theme_light", not on)
		rebuild(), "On" if on else ""))


func _card(t: Dictionary) -> void:
	var open := UI.theme_open(t.id)
	var used: bool = UI.painted == t.id
	var c := UI.card(UI.GOOD if used else (UI.CARD if open else UI.DEEP), UI.GREEN if used else UI.LINE, 12)
	body.add_child(c)
	var h := UI.hbox(14)
	c.add_child(h)
	h.add_child(_sample(t, open))
	var v := UI.vbox(3)
	h.add_child(v)
	v.add_child(UI.label(t.name, 21, null, true))
	v.add_child(UI.para(t.text, 18, UI.soft()))
	if not open:
		h.add_child(UI.locked_button("Locked", Game.describe(t.unlock) + " to earn this theme"))
		v.add_child(UI.label(Game.describe(t.unlock), 18, UI.TERRA, true))
	elif used:
		h.add_child(UI.label("In use", 19, UI.GREEN, true))
	else:
		h.add_child(UI.button("Use", func() -> void: Settings.set_value("general.theme", t.id), "Green"))


## A small drawing of the theme: a panel, two lines of text and two buttons in its own colours.
func _sample(t: Dictionary, open: bool) -> Control:
	var k: Dictionary = t.colours
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(128, 78)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_theme_stylebox_override("panel", UI.box(Color(k.paper), Color(k.brown), 3, 9, 9, 8))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.modulate.a = 1.0 if open else 0.6
	var v := UI.vbox(6)
	p.add_child(v)
	var bar_of := func(col: String, w: int, hh: int) -> Control:
		var r := Panel.new()
		r.add_theme_stylebox_override("panel", UI.box(Color(col), Color(col), 0, 3, 0, 0))
		r.custom_minimum_size = Vector2(w, hh)
		r.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return r
	v.add_child(bar_of.call(k.ink, 78, 7))
	v.add_child(bar_of.call(k.soft, 100, 5))
	var h := UI.hbox(5)
	v.add_child(h)
	for q: String in ["green_b", "terra_b", "gold", "card"]: h.add_child(bar_of.call(k[q], 22, 20))
	return p
