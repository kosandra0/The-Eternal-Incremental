shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Ground markings. INSTANCE_CUSTOM.x progress 0..1, .y kind: 0 expanding ring, 1 telegraph, 2 lasting zone, 3 selection, 4 soft shadow, 5 lane arrow, 6 broken ground, 7 turning circle of a commander's skill, 8 burnt or frozen ground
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
	} else if (v_c.y > 7.5) {
		float an = atan(UV.y - 0.5, UV.x - 0.5);
		float e = 0.72 + 0.1 * sin(an * 5.0 + 1.3) + 0.07 * sin(an * 11.0) + 0.05 * sin(an * 17.0 + 2.0);
		a = (1.0 - smoothstep(e - 0.25, e, d)) * 0.75 * (1.0 - smoothstep(0.55, 1.0, p));
	} else if (v_c.y > 6.5) {
		float an = atan(UV.y - 0.5, UV.x - 0.5) + p * 6.2832;
		float notch = step(0.5, fract(an / 6.2832 * 10.0));
		a = smoothstep(0.80, 0.84, d) * (1.0 - smoothstep(0.96, 1.0, d)) * (0.45 + 0.55 * notch) + 0.55 * smoothstep(0.62, 0.65, d) * (1.0 - smoothstep(0.68, 0.71, d)) + 0.13 * d;
	} else if (v_c.y > 5.5) {
		float an = atan(UV.y - 0.5, UV.x - 0.5);
		float k = 1.0;
		for (int i = 0; i < 9; i++) {
			float dir = float(i) * 0.698 + 0.35 * sin(float(i) * 2.7);
			float bend = 0.22 * sin(d * 9.0 + float(i) * 1.9) + 0.1 * sin(d * 23.0 + float(i));
			float q = abs(sin((an - dir - bend * 0.5) * 0.5)) * 2.0 * d;
			float wid = 0.045 * (1.0 - d / (0.75 + 0.25 * sin(float(i) * 3.1)));
			k = min(k, q - wid);
		}
		a = (1.0 - smoothstep(-0.005, 0.012, k)) * step(d, 0.97) + 0.35 * (1.0 - smoothstep(0.1, 0.42, d));
		a *= smoothstep(0.0, 0.05, p) * (1.0 - smoothstep(0.55, 1.0, p));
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
