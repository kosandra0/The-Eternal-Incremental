class_name ModelView
extends SubViewportContainer
## A small turntable that shows one model. Drag to turn it.

var id := ""
var evo := 0
var _vp: SubViewport
var _mi: MeshInstance3D
var _shown := ""
var _drag := false
var _wait: Label


static func make(fighter: String, evolution: int, px: Vector2) -> ModelView:
	var v := ModelView.new()
	v.id = fighter
	v.evo = evolution
	v.custom_minimum_size = px
	return v


func _ready() -> void:
	stretch = true
	tooltip_text = "Drag to turn"
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_4X
	add_child(_vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0, 0, 0, 0)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#cfd8e8")
	env.environment.ambient_light_energy = 0.75
	_vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#fff0d4")
	sun.light_energy = 1.1
	sun.rotation_degrees = Vector3(-38, 30, 0)
	_vp.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.75
	cam.position = Vector3(0, 1.45, 8)
	cam.rotation_degrees.x = -4
	_vp.add_child(cam)
	_mi = MeshInstance3D.new()
	_mi.material_override = ModelLib.unit_material()
	_mi.rotation_degrees.y = 22
	_vp.add_child(_mi)
	_wait = UI.label("Dressing...", 17, UI.soft())
	_wait.set_anchors_preset(Control.PRESET_CENTER)
	add_child(_wait)


func _process(delta: float) -> void:
	var key := "%s_%d" % [id, evo]
	if _shown != key and ModelLib.ready(key):
		_shown = key
		_mi.mesh = ModelLib.mesh(key)
		_wait.visible = false
	if not _drag and not Settings.reduced_motion(): _mi.rotation.y += delta * 0.35


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		_drag = e.pressed
		accept_event()
	elif e is InputEventMouseMotion and _drag:
		_mi.rotation.y += e.relative.x * 0.012
		accept_event()
