shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Ground markings. INSTANCE_CUSTOM.x progress 0..1, .y kind: 0 expanding ring, 1 telegraph, 2 lasting zone, 3 selection, 4 soft shadow, 5 lane arrow
varying vec4 v_c;
varying vec4 v_k;
void vertex() { v_c = INSTANCE_CUSTOM; v_k = COLOR; }
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float p = v_c.x;
	float a = 0.0;
	if (d > 1.0) { discard; }
	if (v_c.y < 0.5) {
		float r = 1.0 - (1.0 - p) * (1.0 - p);
		a = smoothstep(r - 0.28, r - 0.02, d) * (1.0 - smoothstep(r - 0.02, r, d)) * (1.0 - p);
		a += 0.16 * (1.0 - p) * step(d, r);
	} else if (v_c.y < 1.5) {
		a = 0.22 + 0.33 * step(d, p) + 0.6 * smoothstep(0.90, 0.94, d);
	} else if (v_c.y < 2.5) {
		a = (0.42 + 0.12 * sin(d * 18.0 - p * 40.0)) * (1.0 - smoothstep(0.85, 1.0, d)) + 0.4 * smoothstep(0.88, 0.95, d);
	} else if (v_c.y < 3.5) {
		a = smoothstep(0.74, 0.80, d) * (1.0 - smoothstep(0.92, 0.98, d)) + 0.18;
	} else if (v_c.y > 4.5) {
		vec2 q = UV - 0.5;
		float w = abs(q.x) * 0.9 + q.y;
		a = smoothstep(-0.13, -0.09, w) * (1.0 - smoothstep(0.05, 0.09, w)) * (1.0 - smoothstep(0.30, 0.36, abs(q.x)));
		a *= 0.55 + 0.45 * sin(p * 6.2832);
	} else {
		a = 0.34 * (1.0 - smoothstep(0.25, 1.0, d));
	}
	ALBEDO = v_k.rgb;
	ALPHA = clamp(a, 0.0, 1.0) * v_k.a;
}
