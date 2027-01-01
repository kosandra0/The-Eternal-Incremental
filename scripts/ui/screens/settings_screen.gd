extends Screen
## Every setting in the register, grouped. Nothing here is decorative: a key that does nothing is not shown as working.

const CATS := ["General", "Graphics", "Audio", "Game", "Accessibility", "Controls", "Save", "Performance", "Updates", "About"]
const TEXT := {
	"general.language": ["Language", "English is the only language in this version."], "general.ui_scale": ["Interface scale", ""], "general.text_size": ["Text size", ""],
	"general.tooltip_mode": ["Explanations", "Show them when you point, when you click, or both."], "general.tutorial_hints": ["Lessons", "The goal card teaches the basics."],
	"general.pause_on_focus_loss": ["Pause when another window is active", ""], "general.startup_page": ["Open on start", ""], "general.confirm_expensive": ["Confirm small choices", "Off: dismantling, recalling and salvaging common gear no longer ask. Rebirth always does."],
	"general.on_close": ["When the window is closed", "In the tray the battle goes on. Its icon beside the clock opens a small card with the wave and your earnings."], "general.tray_icon": ["Icon beside the clock", "Shown while you play. In the tray it is always there."], "general.tray_sound": ["Sound in the tray", ""],
	"general.welcome_back": ["Welcome back report", "Off: offline rewards are collected silently."], "general.theme": ["Theme", "Earned by progress. Choose one on the Themes page."], "general.theme_light": ["Theme light on the battlefield", "Some themes change the time of day. Off: only the interface changes."], "general.compact_hud": ["Compact HUD", "Hides the squad strip and the goal card."],
	"graphics.resolution": ["Resolution", "In a window: the size of the window. On the whole screen: how finely the 3D picture is drawn. Lower is faster and softer."], "graphics.window_mode": ["Window mode", ""], "graphics.title_bar": ["Themed title bar", "In windowed mode the window frame wears the colours of your theme. Off: the plain frame of Windows."], "graphics.vsync": ["V-Sync", ""], "graphics.fps_limit": ["Frame limit", ""],
	"graphics.render_scale": ["Render scale", "Lower is faster and softer. The interface stays sharp."], "graphics.auto_scale": ["Keep the frame rate", "Softens the 3D picture a little when the graphics card cannot keep up, and sharpens it again when it can."], "graphics.preset": ["Quality", ""], "graphics.texture_quality": ["Texture quality", "Models use painted colours instead of textures, so this has no visible effect in this version."],
	"graphics.animals": ["Wild animals", "Deer, hares, foxes, birds and others beside the road. They change nothing in the battle."],
	"graphics.shadow_quality": ["Shadows", "Low: shadows fall on the ground, not on figures and houses. Much faster."], "graphics.shadow_distance": ["Shadow distance", ""], "graphics.anti_aliasing": ["Edge smoothing", ""], "graphics.foliage_density": ["Plants", ""],
	"graphics.particle_quality": ["Particles", ""], "graphics.model_detail": ["Model detail", ""], "graphics.animation_detail": ["Animation", ""], "graphics.weather_effects": ["Weather", ""], "graphics.bloom": ["Glow", ""],
	"graphics.camera_shake": ["Camera shake", ""], "graphics.damage_text_density": ["Damage numbers", ""], "graphics.show_fps": ["Show frame rate", ""],
	"audio.master": ["Everything", ""], "audio.music": ["Music", ""], "audio.effects": ["Events", ""], "audio.combat": ["Combat", ""], "audio.ui": ["Interface", ""], "audio.ambient": ["Surroundings", ""],
	"audio.mute_unfocused": ["Mute in the background", ""], "audio.limit_repeated_effects": ["Limit repeated sounds", ""], "audio.variation": ["Vary pitch", ""],
	"game.default_speed": ["Speed when the game opens", "Speeds are bought once in the battle bar."], "game.default_target": ["Target of new recruits", ""], "game.auto_wave": ["Advance automatically", ""], "game.boss_speed_cap": ["Slow down for bosses", ""],
	"game.damage_display": ["Which hits show numbers", ""], "game.enemy_health": ["Enemy health bars", ""], "game.fighter_health": ["Fighter health bars", ""], "game.dps_window": ["Measure DPS over", ""],
	"game.number_notation": ["Number style", ""], "game.number_decimals": ["Decimals", ""], "game.number_grouping": ["Digit groups", ""], "game.exact_value_copy": ["Right-click copies exact values", ""],
	"game.offline_report_detail": ["Welcome back detail", ""], "game.auto_claim": ["Collect mining and expeditions automatically", ""],
	"accessibility.reduced_motion": ["Reduce motion", "Stops sway, shake and sliding panels."], "accessibility.reduce_flashes": ["Reduce flashes", ""], "accessibility.high_contrast": ["High contrast", ""],
	"accessibility.colour_assist": ["Colour assistance", "Shifts battlefield colours that are hard to tell apart."], "accessibility.large_text": ["Large text", ""], "accessibility.damage_outline": ["Outline damage numbers", ""],
	"controls.camera_sensitivity": ["Camera speed", ""], "controls.zoom_sensitivity": ["Zoom speed", ""], "controls.invert_drag": ["Invert drag", ""], "controls.invert_zoom": ["Invert zoom", ""],
	"save.auto_backup": ["Automatic backups", ""], "save.backup_count": ["Backups to keep", ""],
	"performance.low_end": ["Low-end mode", "Turns off shadows, particles, weather and wind."], "performance.effect_cap": ["Most effects at once", ""], "performance.background_simulation": ["Keep fighting while minimised", "Off: the battle pauses while the window is minimised."],
	"updates.check": ["Look for updates by itself", "When the game starts and every four hours. It reads one small list on the website and sends nothing about you."], "updates.auto": ["Update by itself", "A new version is loaded while you play and starts with the next start of the game."],
	"updates.notify": ["Mark unread update notes", ""]}
const NAMES := {"recommended": "Best for each fighter", "off": "Off", "low": "Low", "medium": "Medium", "high": "High", "msaa_2x": "MSAA 2×", "msaa_4x": "MSAA 4×", "fxaa": "FXAA", "none": "Never", "15s": "15 seconds", "5s": "5 seconds", "60s": "60 seconds", "encounter": "This wave",
	"en": "English", "ask": "Ask me", "tray": "Keep playing in the tray", "quit": "Close the game", "system": "System", "native": "Fit the screen", "hover": "On pointing", "click": "On click", "hover_and_click": "Both", "1x": "1×", "2x": "2×", "last": "The last one used", "protan": "Red-weak", "deutan": "Green-weak", "tritan": "Blue-weak"}
const NO_EFFECT := ["general.language", "graphics.texture_quality"]
var cat := "General"
var _wait := ""
var _box: VBoxContainer				# the card the next setting goes into


func _init() -> void:
	setup("Settings", "nav_settings")


func start() -> void:
	if arg is String and arg in CATS: cat = arg
	if not only.is_empty():
		cat = only
		setup_title("Account and save")
	Events.settings_changed.connect(func(k: String) -> void:
		if k == "graphics.preset" or k in Settings.PRESET_KEYS or k.ends_with("*"): rebuild())


func build() -> void:
	if only.is_empty(): bar.add_child(tabs(CATS, cat, func(n: String) -> void:
		cat = n
		_wait = ""
		to_top()
		rebuild()))
	if cat == "About":
		_about()
		return
	var pre := cat.to_lower() + "."
	for k: String in Settings.DEFS:
		if k.begins_with(pre) and not k in Settings.UNSEEN and Settings.DEFS[k][0] != "name": _row(k)
	if cat == "General":
		body.add_child(UI.button("Updates of the game", func() -> void:
			cat = "Updates"
			to_top()
			rebuild()))
		if Game.state != null: body.add_child(UI.button("Choose a theme", func() -> void: Events.open_screen.emit("themes", null), "Green", "g_palette"))
	if cat == "Controls": _keys()
	if cat == "Save": _save()
	if cat == "Updates": _updates()
	body.add_child(HSeparator.new())
	body.add_child(UI.button("Reset %s settings" % cat.to_lower(), func() -> void:
		Settings.reset_category(cat.to_lower())
		rebuild()))
	note("Settings are kept apart from your progress. Resetting them never touches a save.")


func _row(k: String) -> void:
	var d: Array = Settings.DEFS[k]
	var t: Array = TEXT.get(k, [k, ""])
	var h := UI.hbox(12)
	h.custom_minimum_size.y = 52
	if _box == null or not is_instance_valid(_box) or _box.get_parent().get_parent() != body or _box.get_parent().get_index() != body.get_child_count() - 1:
		var c := UI.card(UI.CARD, UI.LINE, 14)
		body.add_child(c)
		_box = UI.vbox(3)
		c.add_child(_box)
	else: _box.add_child(HSeparator.new())
	_box.add_child(h)
	var v := UI.vbox(0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	v.add_child(UI.para(t[0], 20))
	if not (t[1] as String).is_empty(): v.add_child(UI.para(t[1], 17, UI.soft()))
	var cur: Variant = Settings.get_value(k)
	match d[0]:
		"bool":
			h.add_child(UI.toggle(bool(cur), func(x: bool) -> void: Settings.set_value(k, x)))
		"enum":
			var o := OptionButton.new()
			o.custom_minimum_size = Vector2(210, 44)
			o.disabled = k in NO_EFFECT
			for x: String in d[2]: o.add_item(NAMES.get(x, x.replace("_", " ").capitalize() if not x.contains("x") or x.length() < 3 else x.replace("x", " × ") if x[0].is_valid_int() else x.replace("_", " ").capitalize()))
			o.selected = d[2].find(cur)
			o.item_selected.connect(func(i: int) -> void:
				Audio.play("click")
				var was: Variant = Settings.get_value(k)
				Settings.set_value(k, d[2][i])
				if k in ["graphics.resolution", "graphics.window_mode"] and was != d[2][i]: keep_display(get_tree(), k, was))
			h.add_child(o)
		"float", "int":
			var s := HSlider.new()
			s.min_value = d[2][0]
			s.max_value = d[2][1]
			s.step = d[2][2]
			s.value = cur
			s.custom_minimum_size = Vector2(190, 32)
			s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(s)
			var l := UI.label("", 19, null, true)
			l.custom_minimum_size.x = 56
			h.add_child(l)
			var show := func(x: float) -> void: l.text = str(int(x)) if d[0] == "int" else ("%.1f×" % x if k.begins_with("controls") else NumberFormat.percent(x, 0))
			show.call(s.value)
			if k == "general.ui_scale":
				# applied on release, so the slider does not move away from the pointer
				s.value_changed.connect(show)
				s.drag_ended.connect(func(_c: bool) -> void: Settings.set_value(k, s.value))
			else:
				s.value_changed.connect(func(x: float) -> void:
					show.call(x)
					Settings.set_value(k, int(x) if d[0] == "int" else x))


## Asks whether the new picture can be seen. Without an answer the old one comes back by itself.
static func keep_display(tree: SceneTree, key: String, was: Variant) -> Dialog:
	var layer := CanvasLayer.new()
	layer.layer = 80
	tree.root.add_child(layer)
	var hold := Control.new()
	hold.set_anchors_preset(Control.PRESET_FULL_RECT)
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hold.theme = UI.make_theme()
	layer.add_child(hold)
	var d := Dialog.open(hold, "Keep these display settings?", 560)
	var l := UI.para("", 21)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.content.add_child(l)
	var now: String = Settings.get_value("graphics.resolution")
	var left := [15]
	var show := func() -> void: l.text = "%s, %s. The old settings come back in %d seconds." % [NAMES.get(now, now.replace("x", " × ")), {"windowed": "in a window", "borderless": "borderless", "fullscreen": "full screen"}[Settings.get_value("graphics.window_mode")], left[0]]
	show.call()
	var back := func() -> void:
		Settings.set_value(key, was)
		Events.settings_changed.emit("graphics.*")
	var t := Timer.new()
	t.wait_time = 1.0
	t.autostart = true
	t.ignore_time_scale = true
	d.add_child(t)
	t.timeout.connect(func() -> void:
		left[0] -= 1
		show.call()
		if left[0] <= 0:
			d.close()
			back.call())
	d.add_button("Revert changes", back)
	d.add_button("Keep changes", Callable(), "Green")
	d.done.connect(layer.queue_free)
	return d


func _keys() -> void:
	section("Keys")
	note("Choose an action, then press the new key. Escape cancels.")
	for a: String in Settings.ACTIONS:
		var h := UI.hbox(10)
		h.add_child(UI.label(Settings.ACTIONS[a][0], 20))
		h.add_child(UI.gap())
		var b := UI.button("Press a key…" if _wait == a else Settings.key_name(a), func() -> void:
			_wait = a
			rebuild(), "On" if _wait == a else "")
		b.custom_minimum_size.x = 150
		h.add_child(b)
		body.add_child(h)


func _input(e: InputEvent) -> void:
	if _wait.is_empty() or not e is InputEventKey or not e.pressed:
		return
	get_viewport().set_input_as_handled()
	var k: int = e.keycode
	var a := _wait
	_wait = ""
	if k != KEY_ESCAPE:
		var other := Settings.conflict(a, k)
		if other.is_empty(): Settings.bind(a, k)
		else: Events.toast.emit("%s already uses that key" % Settings.ACTIONS[other][0], "warn")
	rebuild()


func _updates() -> void:
	var up := Game.updater
	var c := UI.card(UI.CARD, UI.LINE, 14)
	body.add_child(c)
	body.move_child(c, 0)
	var v := UI.vbox(8)
	c.add_child(v)
	v.add_child(UI.head("You play version %s" % BuildInfo.VERSION, 23))
	var l := UI.para("", 19, UI.soft())
	v.add_child(l)
	var p := UI.bar(UI.GREEN, 12)
	v.add_child(p)
	var h := HFlowContainer.new()
	h.add_theme_constant_override("h_separation", 8)
	v.add_child(h)
	var look := UI.button("Check for updates", func() -> void: up.look(), "Green")
	var get_it := UI.button("Update now", func() -> void: up.fetch(), "Terra")
	var stop := UI.button("Stop", func() -> void: up.cancel())
	var now := UI.button("Start it now", func() -> void: up.restart(), "Terra")
	for b: Control in [look, get_it, stop, now]: h.add_child(b)
	live(func() -> void:
		UI.set_text(l, up.message if up.stage != Updater.LOADING else "%s  %d%%" % [up.message, int(up.share() * 100.0)])
		l.visible = not l.text.is_empty()
		p.visible = up.stage in [Updater.LOADING, Updater.PLACING]
		p.value = up.share()
		look.visible = up.stage in [Updater.IDLE, Updater.LOOKING]
		look.disabled = up.stage != Updater.IDLE
		get_it.visible = up.stage == Updater.IDLE and not up.news.is_empty()
		stop.visible = up.stage == Updater.LOADING
		now.visible = up.stage == Updater.READY)


func _save() -> void:
	section("Your save")
	var root := ProjectSettings.globalize_path(Game.saves.root)
	note("Saved on this computer only: " + root)
	var h := HFlowContainer.new()
	h.add_theme_constant_override("h_separation", 8)
	h.add_theme_constant_override("v_separation", 8)
	body.add_child(h)
	h.add_child(UI.button("Open folder", func() -> void: OS.shell_open(root)))
	if Game.running:
		h.add_child(UI.button("Back up now", func() -> void:
			Events.toast.emit("Backup saved" if Game.saves.backup_now(Game.state) else "Backup failed: " + Game.saves.last_message, "info")
			rebuild(), "Green"))
		h.add_child(UI.button("Export…", func() -> void: _file(false)))
		h.add_child(UI.button("Import…", func() -> void: _file(true)))
	else:
		note("Continue your game to back up, export or restore.")
	section("Backups")
	var list := Game.saves.backups()
	if list.is_empty(): note("None yet. One is made before every Rebirth.")
	for b: Dictionary in list:
		var r := UI.hbox(8)
		var hd: Dictionary = b.header
		r.add_child(UI.label(Time.get_datetime_string_from_unix_time(int(hd.get("created", 0)) + int(Time.get_time_zone_from_system().bias) * 60, true) + ("  ·  " + str(hd.reason) if hd.has("reason") else ""), 18))
		r.add_child(UI.gap())
		if Game.running: r.add_child(UI.button("Restore", func() -> void: _restore(b.path)))
		body.add_child(r)
	note("Cloud sync: " + CloudSaveProvider.UNAVAILABLE)


func _restore(path: String) -> void:
	Dialog.confirm(get_tree().current_scene.ui, "Restore this save?", "Your current progress is backed up first.", "Restore", func() -> void:
		var r := Game.saves.import_from(path)
		if not r.has("state"):
			Events.toast.emit("This file cannot be used: " + str(r.get("error", "unknown problem")), "warn")
			return
		Game.saves.backup_now(Game.state)
		Game.adopt(r.state)
		Events.toast.emit("Save restored", "unlock"))


func _file(load_it: bool) -> void:
	var cb := func(ok: bool, files: PackedStringArray, _i: int) -> void:
		if not ok or files.is_empty(): return
		if load_it: _restore(files[0])
		else: Events.toast.emit("Exported" if Game.saves.export_to(Game.state, files[0]) else "Export failed", "info")
	DisplayServer.file_dialog_show("Import a save" if load_it else "Export your save", OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS), "eternal-incremental.sav", false,
		DisplayServer.FILE_DIALOG_MODE_OPEN_FILE if load_it else DisplayServer.FILE_DIALOG_MODE_SAVE_FILE, PackedStringArray(["*.sav ; Save files"]), cb)


func _about() -> void:
	body.add_child(UI.head("The Eternal-Incremental", 28))
	body.add_child(UI.label("Version %s  ·  build %s  ·  %s" % [BuildInfo.VERSION, BuildInfo.BUILD_ID, BuildInfo.CHANNEL], 19, UI.soft()))
	body.add_child(UI.para("Models, icons, music and sound effects were made for this game. There are no advertisements, purchases, accounts or tracking.", 20))
	section("Open source")
	body.add_child(UI.para("Made with Godot Engine (MIT licence). Typefaces: Alegreya and Alegreya Sans by The Alegreya Project Authors (SIL Open Font License 1.1).", 19))
	body.add_child(UI.button("Show licences", func() -> void:
		var d := Dialog.open(get_tree().current_scene.get("ui") if get_tree().current_scene.get("ui") != null else get_tree().current_scene.get("_ui"), "Licences", 860)
		d.content.add_child(UI.para(Engine.get_license_text(), 16))
		for p: String in ["Alegreya-OFL", "AlegreyaSans-OFL"]: d.content.add_child(UI.para(FileAccess.get_file_as_string("res://assets/fonts/%s.txt" % p), 16))
		var t := ""
		for c: Dictionary in Engine.get_copyright_info():
			t += "%s: %s\n" % [c.name, ", ".join(c.parts.map(func(x: Dictionary) -> String: return x.license))]
		d.content.add_child(UI.para("Components of Godot Engine\n" + t, 15))
		d.add_button("Close")))
