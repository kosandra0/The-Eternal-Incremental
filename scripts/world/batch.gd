class_name Batch
extends MultiMeshInstance3D
## One mesh drawn many times in a single call. Refill every frame: begin(), put(...), finish().

var n := 0
var _twin: MultiMesh			# simplified copy that only casts the shadow


static func make(m: Mesh, mat: Material, capacity: int, shadow: bool = false) -> Batch:
	var b := Batch.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = m
	mm.instance_count = capacity
	mm.visible_instance_count = 0
	b.multimesh = mm
	b.material_override = mat
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.custom_aabb = AABB(Vector3(-60, -10, -60), Vector3(120, 40, 120))
	if shadow and m.has_meta("shadow"):
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b._twin = mm.duplicate()
		b._twin.instance_count = 0
		b._twin.use_colors = false
		b._twin.mesh = m.get_meta("shadow")
		b._twin.instance_count = capacity
		var s := MultiMeshInstance3D.new()
		s.multimesh = b._twin
		s.material_override = mat
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		s.custom_aabb = b.custom_aabb
		b.add_child(s)
	return b


func begin() -> void:
	n = 0


func put(xf: Transform3D, k: Color, custom: Color) -> void:
	if n >= multimesh.instance_count:
		return
	multimesh.set_instance_transform(n, xf)
	multimesh.set_instance_color(n, k)
	multimesh.set_instance_custom_data(n, custom)
	if _twin != null:
		_twin.set_instance_transform(n, xf)
		_twin.set_instance_custom_data(n, custom)
	n += 1


func finish() -> void:
	if multimesh.visible_instance_count != n:
		multimesh.visible_instance_count = n
		if _twin != null: _twin.visible_instance_count = n
	visible = n > 0
