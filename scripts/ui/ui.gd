class_name UI
extends RefCounted
## The interface kit: palette, theme and small factories, so every screen looks and behaves the same.

static var PAPER := Color("#f3e7cc")
static var CARD := Color("#fbf4e2")
static var DEEP := Color("#e6d5b0")
static var INK := Color("#3b2a20")
static var SOFT := Color("#6d5643")
static var LINE := Color("#b99b72")
static var BROWN := Color("#5a4030")
static var GREEN := Color("#4f7f42")
static var TERRA := Color("#b9532c")
static var GOLD := Color("#c98a1e")
static var BLUE := Color("#3f6f98")
static var RED := Color("#a63826")
static var GREEN_B := GREEN			# button faces: white text stands on them in every theme
static var TERRA_B := TERRA
static var GOOD := Color("#e3ebd6")		# card of something achieved or worn
static var WARM := Color("#f6e3bd")		# card that asks for attention
static var dark := false
static var painted := ""

static var size_mult := 1.0
static var contrast := false
static var sans: Font
static var bold: Font
static var serif: Font
static var italic: Font
static var _tex: Dictionary = {}


## Loads the palette of the chosen theme. A theme that this save has not earned falls back to the first one.
static func paint() -> void:
	var id: String = Settings.get_value("general.theme")
	if not theme_open(id): id = "hearth"
	if id == painted: return
	painted = id
	var c: Dictionary = Content.themes[id].colours
	dark = Content.themes[id].dark
	PAPER = Color(c.paper); CARD = Color(c.card); DEEP = Color(c.deep); INK = Color(c.ink); SOFT = Color(c.soft); LINE = Color(c.line)
	BROWN = Color(c.brown); GREEN = Color(c.green); TERRA = Color(c.terra); GOLD = Color(c.gold); BLUE = Color(c.blue); RED = Color(c.red)
	GREEN_B = Color(c.green_b); TERRA_B = Color(c.terra_b); GOOD = Color(c.good); WARM = Color(c.warm)


## Themes are earned by progress. On the title screen, before a save is open, the last choice simply stays.
static func theme_open(id: String) -> bool:
	if not Content.themes.has(id): return false
	return Game.state == null or Game.met(Content.themes[id].unlock)


## A text colour made light enough for the dark themes.
static func readable(k: Color) -> Color:
	if not dark: return k
	var out := k
	while out.get_luminance() < 0.56 and out.v < 0.999: out = out.lightened(0.12)
	return out


static func fs(n: int) -> int:
	return roundi(n * size_mult)


static func ink() -> Color:
	return (Color.WHITE if dark else Color("#1d130c")) if contrast else INK


static func soft() -> Color:
	return (Color("#f0ece4") if dark else Color("#33241a")) if contrast else SOFT


static func box(bg: Color, border: Color, bw: int = 2, radius: int = 10, mx: int = 12, my: int = 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw + (1 if contrast and bw > 0 else 0))
	s.set_corner_radius_all(radius)
	s.content_margin_left = mx
	s.content_margin_right = mx
	s.content_margin_top = my
	s.content_margin_bottom = my
	s.anti_aliasing_size = 0.8
	return s


## Lining figures of equal width: numbers stand level with capitals and do not jitter while they count.
static func _font(file: String, weight: int = 0) -> FontVariation:
	var ts := TextServerManager.get_primary_interface()
	var v := FontVariation.new()
	v.base_font = load("res://assets/fonts/%s.ttf" % file)
	v.opentype_features = {ts.name_to_tag("lnum"): 1, ts.name_to_tag("tnum"): 1}
	if weight > 0:
		v.variation_opentype = {ts.name_to_tag("wght"): weight}
	return v


static func make_theme() -> Theme:
	paint()
	size_mult = {"small": 0.9, "normal": 1.0, "large": 1.15, "extra_large": 1.3}[Settings.get_value("general.text_size")]
	if Settings.get_value("accessibility.large_text"):
		size_mult = maxf(size_mult, 1.2)
	contrast = Settings.get_value("accessibility.high_contrast")
	if serif == null:
		sans = _font("AlegreyaSans-Medium")
		bold = _font("AlegreyaSans-ExtraBold")
		italic = _font("AlegreyaSans-Italic")
		serif = _font("Alegreya", 750)
	var t := Theme.new()
	var style := button_style()
	t.default_font = sans
	t.default_font_size = fs(20)
	t.set_color("font_color", "Label", ink())
	for kind: Array in [["Button", CARD, LINE, ink()], ["GreenButton", GREEN_B, GREEN_B.darkened(0.35), Color.WHITE], ["TerraButton", TERRA_B, TERRA_B.darkened(0.35), Color.WHITE],
			["FlatButton", Color(1, 1, 1, 0), Color(1, 1, 1, 0), ink()], ["RailButton", DEEP.lerp(CARD, 0.35), Color(LINE, 0.85), ink()]]:
		var n: String = kind[0]
		if n != "Button":
			t.set_type_variation(n, "Button")
		var bg: Color = kind[1]
		var bd: Color = kind[2]
		var flat := n == "FlatButton"
		var normal := box(bg, bd, 2, 9, 14, 7) if flat else shape(style, bg, bd)
		var hover := normal.duplicate() as StyleBoxFlat
		hover.bg_color = bg.lightened(0.1) if n != "FlatButton" else Color(LINE, 0.25)
		var press := normal.duplicate() as StyleBoxFlat
		press.bg_color = bg.darkened(0.12) if n != "FlatButton" else Color(LINE, 0.4)
		press.border_width_bottom = mini(2, normal.border_width_bottom)
		press.content_margin_top = 9
		press.shadow_size = press.shadow_size / 2
		var off := box(Color(1, 1, 1, 0), Color(1, 1, 1, 0), 2, 9, 14, 7) if flat else shape(style, DEEP, LINE.lightened(0.15))
		off.shadow_size = 0
		off.border_width_bottom = mini(2, off.border_width_bottom)
		var focus := box(Color(1, 1, 1, 0), BLUE, 3, 10, 14, 7)
		focus.expand_margin_left = 2
		focus.expand_margin_right = 2
		focus.expand_margin_top = 2
		focus.expand_margin_bottom = 2
		for p: Array in [["normal", normal], ["hover", hover], ["pressed", press], ["hover_pressed", press], ["disabled", off], ["focus", focus]]:
			t.set_stylebox(p[0], n, p[1])
		for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			t.set_color(c, n, kind[3])
		t.set_color("font_disabled_color", n, soft().lerp(DEEP, 0.18 if not contrast else 0.0))
		t.set_font("font", n, bold)
		t.set_font_size("font_size", n, fs(19))
		t.set_constant("h_separation", n, 7)
	# the menu on the left and the list of pages: quiet until pointed at, the open one wears a coloured edge
	for n: String in ["NavButton", "NavOnButton"]:
		t.set_type_variation(n, "Button")
		var clear_bg := Color(CARD, 0.0) if n == "NavButton" else CARD
		var nav := box(clear_bg, Color(LINE, 0.0) if n == "NavButton" else Color(LINE, 0.7), 1, 12, 4, 7)
		if n == "NavOnButton":
			nav.border_width_left = 5
			nav.border_color = TERRA
			nav.border_width_top = 0
			nav.border_width_right = 0
			nav.border_width_bottom = 0
			nav.shadow_color = Color(0, 0, 0, 0.16)
			nav.shadow_size = 4
			nav.shadow_offset = Vector2(0, 2)
		var nav_h := nav.duplicate() as StyleBoxFlat
		if n == "NavButton": nav_h.bg_color = Color(CARD, 0.65) if not dark else Color(LINE, 0.22)
		for p: Array in [["normal", nav], ["hover", nav_h], ["pressed", nav_h], ["hover_pressed", nav_h], ["disabled", nav]]: t.set_stylebox(p[0], n, p[1])
		t.set_stylebox("focus", n, box(Color(1, 1, 1, 0), BLUE, 3, 12, 4, 7))
		for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			t.set_color(c, n, ink() if n == "NavOnButton" else soft())
		t.set_font("font", n, bold)
		t.set_font_size("font_size", n, mini(fs(17), 20))
		t.set_constant("h_separation", n, 0)
	# one choice of several views, side by side in one tray
	t.set_type_variation("SegButton", "Button")
	var seg := box(Color(1, 1, 1, 0), Color(1, 1, 1, 0), 0, 9, 13, 7)
	var seg_h := box(Color(CARD, 0.6) if not dark else Color(LINE, 0.25), Color(1, 1, 1, 0), 0, 9, 13, 7)
	for p: Array in [["normal", seg], ["hover", seg_h], ["pressed", seg_h], ["hover_pressed", seg_h], ["disabled", seg]]: t.set_stylebox(p[0], "SegButton", p[1])
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: t.set_color(c, "SegButton", soft() if c == "font_color" else ink())
	t.set_type_variation("LockButton", "Button")
	var lk := box(DEEP.darkened(0.04), Color(LINE, 0.8), 1, 10, 12, 7)
	for st: String in ["normal", "hover", "pressed"]:
		t.set_stylebox(st, "LockButton", lk)
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.set_color(c, "LockButton", soft())
	# toggled rail and tab buttons
	var on := shape(style, TERRA_B, TERRA_B.darkened(0.35))
	for n: String in ["TabButton", "OnButton"]:
		t.set_type_variation(n, "Button")
	t.set_stylebox("normal", "OnButton", on)
	t.set_stylebox("hover", "OnButton", on)
	t.set_stylebox("pressed", "OnButton", on)
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.set_color(c, "OnButton", Color.WHITE)
	t.set_stylebox("panel", "PanelContainer", box(CARD, Color(LINE, 0.6), 1, 12, 12, 10))
	t.set_stylebox("panel", "TooltipPanel", box(Color("#33241b"), Color("#caa56e"), 1, 10, 14, 10))
	t.set_color("font_color", "TooltipLabel", Color("#fbf1da"))
	t.set_font_size("font_size", "TooltipLabel", fs(18))
	var bg_bar := box(DEEP.darkened(0.08), Color(LINE, 0.7), 1, 7, 0, 0)
	t.set_stylebox("background", "ProgressBar", bg_bar)
	t.set_stylebox("fill", "ProgressBar", box(GREEN, GREEN.darkened(0.2), 0, 6, 0, 0))
	t.set_color("font_color", "ProgressBar", ink())
	t.set_font_size("font_size", "ProgressBar", fs(16))
	for s: String in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", s, box(Color(DEEP, 0.6), DEEP, 0, 5, 4, 4))
		for g: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
			t.set_stylebox(g, s, box(Color(LINE.darkened(0.08), 0.85) if g == "grabber" else BROWN, BROWN, 0, 5, 4, 4))
	var sl := box(DEEP.darkened(0.08), LINE, 1, 5, 4, 4)
	t.set_stylebox("slider", "HSlider", sl)
	t.set_stylebox("grabber_area", "HSlider", box(GREEN, GREEN, 0, 5, 4, 4))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(GREEN.lightened(0.1), GREEN, 0, 5, 4, 4))
	for n: String in ["LineEdit", "OptionButton"]:
		t.set_stylebox("normal", n, box(CARD, Color(LINE, 0.9), 1, 10, 14, 7))
	t.set_stylebox("hover", "OptionButton", box(CARD.lightened(0.3 if not dark else 0.08), BROWN, 1, 10, 14, 7))
	t.set_stylebox("pressed", "OptionButton", box(DEEP, BROWN, 1, 10, 14, 7))
	t.set_stylebox("disabled", "OptionButton", box(DEEP, LINE, 1, 10, 14, 7))
	t.set_stylebox("focus", "LineEdit", box(Color(1, 1, 1, 0), BLUE, 3, 10, 14, 7))
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.set_color(c, "OptionButton", ink())
	t.set_constant("modulate_arrow", "OptionButton", 1)
	t.set_color("font_color", "LineEdit", ink())
	t.set_color("font_placeholder_color", "LineEdit", Color(soft(), 0.85))
	t.set_color("caret_color", "LineEdit", ink())
	t.set_stylebox("panel", "PopupMenu", box(CARD, Color(BROWN, 0.8), 1, 12, 10, 10))
	t.set_stylebox("hover", "PopupMenu", box(DEEP, DEEP, 0, 6, 8, 4))
	t.set_color("font_color", "PopupMenu", ink())
	t.set_color("font_hover_color", "PopupMenu", ink())
	t.set_constant("v_separation", "PopupMenu", 8)
	t.set_stylebox("separator", "HSeparator", _rule())
	return t


## The chosen button style, or the first one while the chosen is not open.
static func button_style() -> Dictionary:
	var id: String = Settings.get_value("general.buttons")
	return Content.buttons[id] if style_open(id) else Content.buttons.classic


static func style_open(id: String) -> bool:
	return Content.buttons.has(id) and (Game.state == null or Game.met(Content.buttons[id].get("unlock", {})))


## A button plate: corners, rim, lower edge, slant and glow come from data/settings/buttons.json or a pack.
static func shape(st: Dictionary, bg: Color, bd: Color) -> StyleBoxFlat:
	var s := box(bg, bd, int(st.border), 9, 14, 7)
	var r: Array = st.radius
	s.corner_radius_top_left = int(r[0])
	s.corner_radius_top_right = int(r[1])
	s.corner_radius_bottom_right = int(r[2])
	s.corner_radius_bottom_left = int(r[3])
	if st.has("detail"): s.corner_detail = int(st.detail)
	s.border_width_bottom = int(st.bottom)
	s.skew.x = float(st.get("skew", 0.0))
	s.border_blend = st.get("step", false)
	if st.has("glow"):
		s.shadow_size = int(st.glow)
		s.shadow_color = Color(bd.lerp(LINE, 0.5), 0.35)
	elif st.has("drop"):
		s.shadow_size = int(st.drop)
		s.shadow_offset = Vector2(0, int(st.drop) * 0.6)
		s.shadow_color = Color(0, 0, 0, 0.22)
	return s


static func _rule() -> StyleBoxLine:
	var l := StyleBoxLine.new()
	l.color = Color(LINE, 0.55)
	l.thickness = 1
	return l


# --- factories -------------------------------------------------------------------------

static func label(text: String, px: int = 20, k: Variant = null, strong: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", fs(px))
	if k != null:
		l.add_theme_color_override("font_color", readable(k))
	if strong:
		l.add_theme_font_override("font", bold)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


static func para(text: String, px: int = 19, k: Variant = null) -> Label:
	var l := label(text, px, k)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size.x = 60
	return l


static func head(text: String, px: int = 27) -> Label:
	var l := label(text, px)
	l.add_theme_font_override("font", serif)
	return l


static func on_dark(l: Label, outline: int = 5) -> Label:
	l.add_theme_color_override("font_color", Color("#fff7e6"))
	l.add_theme_color_override("font_outline_color", Color(0.16, 0.1, 0.07, 0.9))
	l.add_theme_constant_override("outline_size", outline)
	return l


static func button(text: String, cb: Callable, kind: String = "", ic: String = "", px: int = 0) -> GameButton:
	var b := GameButton.new()
	b.text = text
	if not kind.is_empty():
		b.theme_type_variation = kind + "Button"
	if not ic.is_empty():
		if ic.begins_with("g_"): b.tint = BROWN
		b.set_face(tex(ic), px if px > 0 else fs(22))
		b.face.id = ic
	b.custom_minimum_size = Vector2(44, 44)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func() -> void:
		Audio.play("click")
		cb.call())
	return b


## A choice that is not available yet. It can still be pressed: the answer says what opens it.
static func locked_button(text: String, why: String) -> GameButton:
	var b := button(text, func() -> void: Events.toast.emit(why, "lock"), "Lock", "g_lock", fs(18))
	b.tooltip_text = why
	return b


## Changes a button's look without rebuilding it.
static func look(b: Button, kind: String) -> void:
	var v := StringName(kind + "Button" if not kind.is_empty() else "")
	if b.theme_type_variation != v:
		b.theme_type_variation = v


## Pictures are looked up again after mods changed.
static func forget_pictures() -> void:
	_tex.clear()
	painted = ""		# a theme of a mod may look different now


static func tex(id: String) -> Texture2D:
	if not _tex.has(id):
		var p := "res://assets/%s.png" % (id if id.contains("/") else "icons/" + id)
		_tex[id] = ModFiles.pictures.get(id if id.contains("/") else "icons/" + id)
		if _tex[id] == null: _tex[id] = load(p) if ResourceLoader.exists(p) else null
		var who := id.trim_prefix("portraits/")
		if _tex[id] == null and Content.relics.get(id, {}).has("pack"): _tex[id] = PackFiles.picture("res://packs/%s/portraits/%s.png" % [Content.relics[id].pack, id])
		if _tex[id] == null and Content.fighters.get(who, {}).has("pack"): _tex[id] = PackFiles.picture("res://packs/%s/portraits/%s.png" % [Content.fighters[who].pack, who])
	return _tex[id]


static func icon(id: String, px: int = 28, tint: Variant = null) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex(id)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(px, px)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if tint != null:
		t.modulate = tint
	return t


static func face(id: String, px: int = 72) -> TextureRect:
	if Content.fighters.has(id) and Content.fighters[id].get("catalogue", false): return icon("portraits/" + id, px)
	var evo := 0
	if Game.state != null and Game.state.fighters.has(id):
		evo = mini(3, int(Game.state.fighters[id].evo))
	return icon("portraits/%s_%d" % [id, evo] if id.begins_with("FTR") else "portraits/" + id, px)


static func hbox(sep: int = 8) -> HBoxContainer:
	var b := HBoxContainer.new()
	b.add_theme_constant_override("separation", sep)
	return b


static func vbox(sep: int = 8) -> VBoxContainer:
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", sep)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b


static func grid(cols: int, h: int = 8, v: int = 8) -> GridContainer:
	var g := GridContainer.new()
	g.columns = cols
	g.add_theme_constant_override("h_separation", h)
	g.add_theme_constant_override("v_separation", v)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return g


static func gap() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func card(bg: Color = CARD, border: Color = LINE, m: int = 12) -> PanelContainer:
	var p := PanelContainer.new()
	var plain := border == LINE
	p.add_theme_stylebox_override("panel", box(bg, Color(LINE, 0.55) if plain else border, 1 if plain else 2, 12, m + 2, maxi(6, m - 1)))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	return p


static func bar(k: Color = GREEN, h: int = 14) -> ProgressBar:
	var b := ProgressBar.new()
	b.max_value = 1.0
	b.step = 0.0
	b.show_percentage = false
	b.custom_minimum_size = Vector2(40, h)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if k != GREEN:
		b.add_theme_stylebox_override("fill", box(k, k, 0, 6, 0, 0))
	return b


static func chip(text: String, k: Color = BROWN) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(Color(k, 0.13), Color(k, 0.6), 1, 9, 9, 2))
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.add_child(label(text, 16, k.darkened(0.35) if not dark else k.lightened(0.45)))
	return p


## The paper sheet that floats over the battlefield: a hair line, round corners and a soft shadow.
static func sheet(bg: Color = PAPER, r: int = 16, mx: int = 14, my: int = 10) -> StyleBoxFlat:
	var s := box(bg, Color(BROWN, 0.45), 1, r, mx, my)
	s.shadow_color = Color(0.09, 0.06, 0.03, 0.3)
	s.shadow_size = 9
	s.shadow_offset = Vector2(0, 3)
	return s


## A number with its picture in a rounded field.
static func pill(ic: String, px: int = 26, text: String = "", fsize: int = 20) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(Color(DEEP, 0.6), Color(LINE, 0.35), 1, 15, 9, 3))
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var h := hbox(6)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(h)
	h.add_child(icon(ic, px))
	var l := label(text, fsize, null, true)
	h.add_child(l)
	p.set_meta("label", l)
	return p


## Several views side by side in one tray; `cb` gets the name of the chosen one.
static func segments(names: Array, current: String, cb: Callable) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(Color(DEEP, 0.75), Color(LINE, 0.3), 1, 13, 4, 4))
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if names.size() < 6 else Control.SIZE_EXPAND_FILL
	var h: Container = hbox(3) if names.size() < 6 else HFlowContainer.new()
	if names.size() >= 6:
		h.add_theme_constant_override("h_separation", 3)
		h.add_theme_constant_override("v_separation", 3)
	p.add_child(h)
	for n: String in names:
		var b := button(n, func() -> void: cb.call(n), "On" if n == current else "Seg")
		b.custom_minimum_size = Vector2(44, 40)
		h.add_child(b)
	return p


## Explanation on hover, on click, or both, as the player chose.
static func tip(c: Control, text: String) -> Control:
	var mode: String = Settings.get_value("general.tooltip_mode")
	if c.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		c.mouse_filter = Control.MOUSE_FILTER_PASS
	if mode != "click":
		c.tooltip_text = text
	if mode != "hover" and not c is BaseButton:
		c.set_meta("tip", text)
		if not c.has_meta("tip_on"):
			c.set_meta("tip_on", true)
			c.gui_input.connect(func(e: InputEvent) -> void:
				if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and not (c.get_meta("tip") as String).is_empty():
					Events.toast.emit(c.get_meta("tip"), "info"))
	return c


static func clear(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()


static func set_text(l: Label, s: String) -> void:
	if l.text != s:
		l.text = s


static func num(v: BigNum) -> String:
	return NumberFormat.fmt(v)


## A picture button for a fighter, with the shared motion.
static func portrait_button(id: String, px: int, kind: String = "Rail") -> Button:
	var b := Button.new()
	b.theme_type_variation = kind + "Button"
	b.custom_minimum_size = Vector2(px, px)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var i := face(id, px - 8)
	i.position = Vector2(4, 4)
	b.add_child(i)
	Motion.wire(b)
	return b


## A switch: a small lever that slides, green when on. `cb` gets the new state.
static func toggle(on: bool, cb: Callable) -> Button:
	var b := Switch.new()
	b.toggle_mode = true
	b.button_pressed = on
	b.toggled.connect(func(x: bool) -> void:
		Audio.play("click")
		cb.call(x))
	return b
