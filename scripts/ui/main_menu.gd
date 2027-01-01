extends Node3D
## Title screen over a living battlefield view of the meadow.

var _ui: Control
var _side: PanelContainer
var _clock := 0.0
var _mat: ShaderMaterial
var _cam: Camera3D
var _cast: Array = []
var _hero: MultiMeshInstance3D
var _update: Label
var _ground: ShaderMaterial


func _ready() -> void:
	_scene()
	var layer := CanvasLayer.new()
	add_child(layer)
	_ui = Control.new()
	_ui.theme = UI.make_theme()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_ui)
	TitleBar.attach(_ui)
	TitleBar.veil(false)
	_menu()
	Game.updater.found.connect(func() -> void: Game.updater.show_news(_ui))
	if Game.updater.stage != Updater.LOOKING and not Game.updater.news.is_empty() and Settings.get_value("updates.check"): Game.updater.show_news.call_deferred(_ui)
	Audio.music("menu")
	Audio.ambience("meadow")


func _scene() -> void:
	var r: Dictionary = Content.realms[0]
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(r.fog)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(r.amb)
	we.environment.ambient_light_energy = float(r.amb_e)
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(r.sun)
	sun.light_energy = float(r.sun_e)
	sun.rotation_degrees = Vector3(-44, 30, 0)
	sun.shadow_enabled = not Settings.get_value("performance.low_end")
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://assets/shaders/env.gdshader")
	_mat.set_shader_parameter("fog_color", Color(r.fog))
	_mat.set_shader_parameter("wind", 0.0 if Settings.reduced_motion() else 1.0)
	_ground = ModelLib.ground_material(r)
	_ground.set_shader_parameter("wind", _mat.get_shader_parameter("wind"))
	for id: String in ["env_meadow_ground", "env_meadow_props0", "env_meadow_props1", "env_meadow_life0", "env_meadow_life1"]:
		var m := MeshInstance3D.new()
		m.mesh = ModelLib.mesh(id)
		m.material_override = _mat if not id.ends_with("ground") else _ground
		add_child(m)
		for t: Mesh in m.mesh.get_meta("tiles", []):
			var q := MeshInstance3D.new()
			q.mesh = t
			q.material_override = _mat
			add_child(q)
	var gate := MeshInstance3D.new()
	gate.mesh = ModelLib.mesh("gate")
	gate.material_override = _mat
	gate.position = Vector3(-18, 0, 0)
	gate.rotation_degrees.y = 90
	add_child(gate)
	var i := 0
	for id: String in ["FTR-001", "FTR-003", "FTR-002", "FTR-005"]:
		var b := Batch.make(ModelLib.fighter(id, 1), ModelLib.unit_material(), 1, true)
		b.begin()
		var p: Vector3 = [Vector3(-10.6, 0, 0.6), Vector3(-12.6, 0, -0.5), Vector3(-11.4, 0, 2.2), Vector3(-13.0, 0, 1.4)][i]
		b.put(Transform3D(Basis(Vector3.UP, 1.1 - 0.25 * i).scaled(Vector3.ONE * 1.2), p), Color.WHITE, Color(0, 0, 0, 0))
		b.finish()
		add_child(b)
		i += 1
	ModelLib.unit_material().set_shader_parameter("motion", 0.35 if Settings.reduced_motion() else 1.0)
	_cam = Camera3D.new()
	_cam.fov = 38
	add_child(_cam)
	_cam.current = true


func _process(delta: float) -> void:
	_clock += delta
	_mat.set_shader_parameter("clock", _clock)
	_ground.set_shader_parameter("clock", _clock)
	var up := Game.updater
	UI.set_text(_update, "%s  %d%%" % [up.message, int(up.share() * 100.0)] if up.stage == Updater.LOADING else (up.message if up.stage > Updater.LOADING else ""))
	ModelLib.unit_material().set_shader_parameter("clock", _clock)
	var sway := 0.0 if Settings.reduced_motion() else sin(_clock * 0.16) * 0.7
	_cam.position = Vector3(-3.2 + sway, 3.7, 9.4)
	_cam.look_at(Vector3(-17.6, 1.9, -1.2))


func _menu() -> void:
	var v := UI.vbox(12)
	v.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	v.offset_left = 90
	v.offset_right = 610
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(v)
	var title := VBoxContainer.new()
	title.add_theme_constant_override("separation", -34)
	title.add_child(UI.on_dark(UI.head("The Eternal-", 58), 14))
	title.add_child(UI.on_dark(UI.head("Incremental", 88), 16))
	v.add_child(title)
	v.add_child(UI.on_dark(UI.label("Hold the road. Ring the bell. Begin again.", 25), 8))
	var sp := Control.new()
	sp.custom_minimum_size.y = 22
	v.add_child(sp)
	var has := Game.saves.exists()
	var first: Button = null
	for x: Array in [["Continue" if has else "Play", _play, "Terra"], ["Settings", func() -> void: _panel("settings"), ""],
			["Practice and tests", func() -> void: _panel("practice"), ""], ["Update log", func() -> void: _panel("updates"), ""], ["Guide", func() -> void: _panel("help"), ""], ["Exit", func() -> void:
			Settings.save_file()
			get_tree().quit(), ""]]:
		var b := UI.button(x[0], x[1], x[2])
		b.custom_minimum_size = Vector2(320, 62)
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.add_theme_font_size_override("font_size", UI.fs(26))
		v.add_child(b)
		if first == null: first = b
		if x[0] == "Update log" and _unread():
			b.text = "Update log  ●"
			b.tooltip_text = "There are notes you have not read"
	first.grab_focus.call_deferred()
	var ver := UI.on_dark(UI.label("Version %s · build %s" % [BuildInfo.VERSION, BuildInfo.BUILD_ID], 17))
	ver.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	ver.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	ver.grow_vertical = Control.GROW_DIRECTION_BEGIN
	ver.offset_right = -16
	ver.offset_bottom = -10
	_ui.add_child(ver)
	_update = UI.on_dark(UI.label("", 18))
	_update.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_update.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_update.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_update.offset_right = -16
	_update.offset_bottom = -38
	_ui.add_child(_update)


static func _unread() -> bool:
	return Settings.get_value("updates.notify") and UpdatesScreen.unread_count() > 0


func _play() -> void:
	if Game.saves.exists():
		if not Game.load_game():
			var d := Dialog.open(_ui, "This save cannot be opened")
			d.content.add_child(UI.para("The save file and its backups are damaged or come from a newer version. Nothing was deleted: a copy was kept in the save folder. You can restore a backup from Settings, or start a new outpost.", 20))
			d.add_button("Open save folder", func() -> void: OS.shell_open(ProjectSettings.globalize_path(Game.saves.root)))
			d.add_button("Start new", func() -> void:
				Game.new_game()
				_go(), "Terra")
			return
	else:
		Game.new_game()
	_go()


func _go() -> void:
	get_tree().change_scene_to_file("res://scenes/game.tscn")


func _panel(id: String) -> void:
	if _side != null:
		_side.queue_free()
	_side = PanelContainer.new()
	var s := UI.sheet(UI.PAPER, 0, 22, 16)
	s.corner_radius_top_left = 22
	s.corner_radius_bottom_left = 22
	_side.add_theme_stylebox_override("panel", s)
	_side.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_side.offset_left = -740
	_ui.add_child(_side)
	var sc: Screen = Pages.make(id)
	sc.closed.connect(func() -> void:
		_side.queue_free()
		_side = null)
	_side.add_child(sc)
	Audio.play("open")


func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_pressed() and (e as InputEventKey).keycode == KEY_ESCAPE and _side != null:
		_side.queue_free()
		_side = null
