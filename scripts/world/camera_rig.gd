class_name CameraRig
extends Camera3D
## Angled strategy camera: drag or keys to pan, wheel to zoom, with limits and an optional shake.

const PITCH := 47.0
const YAW := -14.0
const HOME := Vector3(-6.0, 0, 0.0)

var focus := HOME
var goal := HOME
var dist := 43.0
var want := 43.0
var trauma := 0.0
var shift := 0.0			# world offset that keeps the action clear of an open side panel
var _shift := 0.0


func _ready() -> void:
	fov = 34.0
	near = 1.0
	far = 160.0
	reset(true)


func reset(snap: bool = false) -> void:
	goal = HOME
	want = 43.0
	if snap:
		focus = goal
		dist = want


func pan(screen: Vector2) -> void:
	var k := dist * 0.00112 * float(Settings.get_value("controls.camera_sensitivity"))
	var b := Basis(Vector3.UP, deg_to_rad(YAW))
	goal -= b * Vector3(screen.x * k, 0, screen.y * k * 1.35)
	goal.x = clampf(goal.x, -21.0, 24.0)
	goal.z = clampf(goal.z, -13.0, 15.0)


func zoom(steps: float) -> void:
	want = clampf(want * pow(0.9, steps * float(Settings.get_value("controls.zoom_sensitivity"))), 15.0, 52.0)


func look_at_point(p: Vector2, d: float = -1.0) -> void:
	goal = Vector3(clampf(p.x, -21, 24), 0, clampf(p.y, -13, 15))
	if d > 0.0:
		want = d


func shake(amount: float) -> void:
	var s := float(Settings.get_value("graphics.camera_shake"))
	if s > 0.0 and not Settings.reduced_motion():
		trauma = minf(1.0, trauma + amount * s)


func _process(delta: float) -> void:
	var k := 1.0 if Settings.reduced_motion() else 1.0 - exp(-delta * 9.0)
	focus = focus.lerp(goal, k)
	dist = lerpf(dist, want, k)
	_shift = lerpf(_shift, shift, k)
	var b := Basis(Vector3.UP, deg_to_rad(YAW)) * Basis(Vector3.RIGHT, deg_to_rad(-PITCH))
	var p := focus + b * Vector3(_shift * dist, 0, dist)
	if trauma > 0.0:
		trauma = maxf(0.0, trauma - delta * 1.8)
		var t := Time.get_ticks_msec() * 0.001
		p += b * Vector3(sin(t * 51.0), cos(t * 43.0), 0) * trauma * trauma * 0.5
	global_transform = Transform3D(b, p)


func ground_point(screen: Vector2) -> Vector2:
	var o := project_ray_origin(screen)
	var d := project_ray_normal(screen)
	if absf(d.y) < 0.001:
		return Vector2.INF
	var h := o - d * (o.y / d.y)
	return Vector2(h.x, h.z)


## Where a point of the field is seen, in the units of the interface.
func on_screen(p: Vector3) -> Vector2:
	var vp := get_viewport()
	var root := get_tree().root
	var size3 := Vector2(vp.get_visible_rect().size)
	return unproject_position(p) * (root.get_visible_rect().size / size3)
