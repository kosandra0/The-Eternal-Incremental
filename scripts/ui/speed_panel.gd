class_name SpeedPanel
extends PanelContainer
## Small sheet above the battle bar: one card per speed, with its price, its condition and its state.

signal chosen
var hud: Hud
var _cards: Dictionary = {}		# x -> [button, state label, cost label]
var _note: Label


func _init(h: Hud) -> void:
	hud = h


func _ready() -> void:
	add_theme_stylebox_override("panel", hud._panel_box(UI.PAPER, 12, 14, 10))
	var v := UI.vbox(8)
	add_child(v)
	var top := UI.hbox(8)
	v.add_child(top)
	top.add_child(UI.head("Battle speed", 23))
	top.add_child(UI.gap())
	top.add_child(UI.button("", func() -> void: hide(), "Flat", "g_close"))
	v.add_child(UI.label("Bought once with Coins, kept through every reset.", 17, UI.soft()))
	var g := UI.grid(4, 6, 6)
	v.add_child(g)
	for t: Dictionary in Content.speeds:
		var x := int(t.x)
		var b := UI.button("", func() -> void: _pick(x))
		b.custom_minimum_size = Vector2(128, 82)
		var c := VBoxContainer.new()
		c.add_theme_constant_override("separation", -2)
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		c.alignment = BoxContainer.ALIGNMENT_CENTER
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(c)
		var n := UI.head("%d×" % x, 26)
		var s := UI.label("", 16)
		for l: Label in [n, s]:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			c.add_child(l)
		g.add_child(b)
		_cards[x] = [b, n, s, t]
	_note = UI.label("", 17, UI.soft())
	_note.custom_minimum_size.x = 530
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_note)
	Events.speed_changed.connect(refresh)
	refresh()


func refresh() -> void:
	if Game.state == null: return
	for x: int in _cards:
		var c: Array = _cards[x]
		var st := Game.speeds.status(x)
		var kind: String = {SpeedService.SELECTED: "On", SpeedService.OWNED: "", SpeedService.READY: "Green", SpeedService.POOR: "", SpeedService.LOCKED: "Lock"}[st]
		UI.look(c[0], kind)
		var price := "Free" if int(c[3].coins) == 0 else "%s Coins" % NumberFormat.fmt(BigNum.of(float(c[3].coins)))
		var text: String = {SpeedService.SELECTED: "In use", SpeedService.OWNED: "Owned", SpeedService.READY: "Buy · " + price, SpeedService.POOR: price,
			SpeedService.LOCKED: "Wave %s" % NumberFormat.group(int(c[3].wave))}[st]
		UI.set_text(c[2], text)
		var k := Color.WHITE if kind in ["On", "Green"] else (UI.RED if st == SpeedService.POOR else UI.soft())
		(c[2] as Label).add_theme_color_override("font_color", k)
		(c[1] as Label).add_theme_color_override("font_color", Color.WHITE if kind in ["On", "Green"] else (UI.ink() if st != SpeedService.LOCKED else UI.soft()))
		(c[0] as Control).tooltip_text = "%d× battle speed\nPrice: %s%s\n%s" % [x, price, "\nNeeds wave %s" % NumberFormat.group(int(c[3].wave)) if int(c[3].wave) > 0 else "", Game.speeds.reason(x)] if st >= SpeedService.READY else "Use %d×" % x
	var eff := Game.effective_speed()
	UI.set_text(_note, "This computer keeps up with %.1f× of %d× right now. No reward is lost, the battle only runs slower." % [Game.reached_speed, eff] if Game.reached_speed < eff * 0.93 and not Game.paused
		else "Higher speeds run more of the same battle steps. Results are identical.")


func _pick(x: int) -> void:
	match Game.speeds.status(x):
		SpeedService.SELECTED, SpeedService.OWNED:
			hud.set_speed(x)
		SpeedService.READY:
			var t := Game.speeds.tier(x)
			Dialog.confirm(hud, "Buy %d× speed?" % x, "One payment of %s Coins. It stays yours through Rebirth, Ascension and Transcendence." % NumberFormat.fmt(BigNum.of(float(t.coins)), 0), "Buy",
				func() -> void: hud.buy_speed(x), "Green", true)
		_:
			hud.toast("%d× speed: %s" % [x, Game.speeds.reason(x)], "lock")


## A short pulse on the card that was just bought.
func celebrate(x: int) -> void:
	refresh()
	if not visible or Settings.reduced_motion(): return
	var b: Button = _cards[x][0]
	var t := b.create_tween()
	t.tween_property(b, "offset_transform_scale", Vector2.ONE * 1.12, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(b, "offset_transform_scale", Vector2.ONE, 0.2)


func _process(_d: float) -> void:
	if visible and Engine.get_process_frames() % 15 == 0: refresh()
