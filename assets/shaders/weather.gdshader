shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float clock = 0.0;
uniform vec4 tint_a : source_color = vec4(1.0);
uniform vec4 tint_b : source_color = vec4(1.0);
uniform float fall = 1.0;
uniform float size = 0.12;
uniform float stretch = 1.0;	// rain and falling stars are drawn long and do not tumble
uniform float slant = 0.0;	// how far the wind carries them while they fall
varying vec3 v_k;
void vertex() {
	float id = float(INSTANCE_ID);
	vec3 h = fract(sin(vec3(id * 12.99, id * 78.23, id * 37.72)) * 43758.5);
	float t = clock * (0.05 + 0.04 * h.x) * abs(fall) + h.y;
	float y = fract(t);
	if (fall > 0.0) { y = 1.0 - y; }
	vec3 p = vec3(mix(-26.0, 36.0, fract(h.x + clock * 0.012)), y * 13.0, mix(-19.0, 21.0, h.z));
	p.x += sin(clock * 0.8 + id) * (stretch > 1.5 ? 0.1 : 1.2) - (13.0 - p.y) * slant * 0.5;
	float a = clock * (0.6 + h.y) + id;
	vec3 v = VERTEX * size * (0.7 + 0.6 * h.z);
	v = vec3(v.x * cos(a) - v.y * sin(a), v.x * sin(a) + v.y * cos(a), v.z);
	v = vec3(v.x, v.y * cos(a * 0.7) - v.z * sin(a * 0.7), v.y * sin(a * 0.7) + v.z * cos(a * 0.7));
	if (stretch > 1.5) { v = vec3(VERTEX.x * size * 0.35 + VERTEX.y * size * stretch * slant * 0.5, VERTEX.y * size * stretch, VERTEX.z * size * 0.35); }
	VERTEX = p + v;
	v_k = mix(tint_a.rgb, tint_b.rgb, h.y);
}
void fragment() { ALBEDO = v_k; }
