shader_type spatial;
render_mode unshaded, depth_test_disabled, cull_disabled, shadows_disabled;
// Billboard health bar. INSTANCE_CUSTOM: fill, shield, style (0 enemy, 1 elite, 2 fighter), alpha
uniform vec3 enemy : source_color = vec3(0.76, 0.24, 0.16);
uniform vec3 ally : source_color = vec3(0.36, 0.60, 0.25);
varying vec4 v;
varying float v_a;
void vertex() {
	vec4 c = VIEW_MATRIX * MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	float w = length(MODEL_MATRIX[0].xyz);
	c.xy += VERTEX.xy * vec2(w, 0.20);
	POSITION = PROJECTION_MATRIX * c;
	v = INSTANCE_CUSTOM;
}
void fragment() {
	vec2 u = UV;
	vec3 back = vec3(0.16, 0.11, 0.09);
	vec3 fill = v.z > 1.5 ? ally : (v.z > 0.5 ? vec3(0.86, 0.52, 0.13) : enemy);
	if (v.z > 1.5 && v.x < 0.35) { fill = vec3(0.86, 0.52, 0.13); }
	vec3 k = back;
	bool inner = u.y > 0.2 && u.y < 0.8 && u.x > 0.02 && u.x < 0.98;
	float x = (u.x - 0.02) / 0.96;
	if (inner && x < v.x) { k = fill * (u.y < 0.45 ? 1.18 : 1.0); }
	if (inner && x < v.y && u.y < 0.45) { k = vec3(0.62, 0.82, 0.92); }
	ALBEDO = k;
	ALPHA = v.w * (inner ? 1.0 : 0.85);
}
