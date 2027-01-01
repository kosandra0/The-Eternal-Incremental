shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Small signs that always face the camera. INSTANCE_CUSTOM: x progress 0..1, y kind (see BattleFx.G), z turn in radians, w chance 0..1
varying vec4 v_c;
varying vec4 v_k;

void vertex() {
	float a = INSTANCE_CUSTOM.z;
	mat2 m = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	vec4 c = VIEW_MATRIX * MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	float size = length(MODEL_MATRIX[0].xyz);
	c.xy += m * VERTEX.xy * size;
	c.z += 0.5 + 1.1 * size;	// towards the eye, so that neither the ground nor a body cuts it in half
	POSITION = PROJECTION_MATRIX * c;
	v_c = INSTANCE_CUSTOM;
	v_k = COLOR;
}

float box2(vec2 p, vec2 b) { vec2 d = abs(p) - b; return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0); }
float fill(float d, float soft) { return 1.0 - smoothstep(-soft, soft, d); }
float seg(vec2 p, vec2 a, vec2 b) { vec2 q = p - a, d = b - a; return length(q - d * clamp(dot(q, d) / dot(d, d), 0.0, 1.0)); }

void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0);
	float d = length(p);
	float t = v_c.x;
	float w = v_c.w;
	int kind = int(v_c.y + 0.5);
	float a = 0.0;	// shape
	float h = 0.0;	// white heart
	float fade = 1.0 - smoothstep(0.55, 1.0, t);
	float ang = atan(p.y, p.x);
	if (kind == 0) {			// plus sign of healing
		float q = min(box2(p, vec2(0.52, 0.17)), box2(p, vec2(0.17, 0.52))) - 0.05;
		a = fill(q, 0.05) + 0.35 * exp(-5.0 * max(q, 0.0)) * (1.0 - smoothstep(0.7, 1.0, d));
		h = fill(q + 0.13, 0.05);
		fade *= smoothstep(0.0, 0.12, t);
	} else if (kind == 1) {	// flare with four points
		float s = 0.05 / (abs(p.x * p.y) * 9.0 + 0.05) * (1.0 - smoothstep(0.2, 1.0, d));
		a = s; h = s * s;
	} else if (kind == 2) {	// sweep of a blade
		float r = abs(d - 0.72);
		float swing = mix(-2.6, 2.2, smoothstep(0.0, 0.45, t));
		float behind = swing - ang;
		float tail = smoothstep(0.0, 0.25, behind) * (1.0 - smoothstep(0.3, 2.6, behind));
		a = fill(r - 0.17 * tail, 0.05) * tail; h = fill(r - 0.05 * tail, 0.03) * tail;
	} else if (kind == 3) {	// three claws
		for (int i = 0; i < 3; i++) {
			float x = float(i - 1) * 0.36;
			float y = p.y + x * 0.25;
			float cut = smoothstep(0.0, 0.35, t) * 1.8 - 0.9;
			float q = abs(p.x - x + 0.12 * y * y) - 0.085 * (1.0 - y * y);
			a += fill(q, 0.035) * step(-y, cut) * step(abs(y), 0.9);
			h += fill(q + 0.05, 0.03) * step(-y, cut) * step(abs(y), 0.8);
		}
	} else if (kind == 4) {	// flame
		vec2 q = vec2(p.x + 0.13 * sin(p.y * 6.0 + t * 16.0 + w * 9.0) * (p.y + 1.0) * 0.5, p.y + 0.28);
		float wid = 0.44 * sqrt(max(0.0, 1.0 - q.y * 0.85)) * smoothstep(-0.62, -0.15, q.y);
		a = fill(abs(q.x) - wid, 0.12) * step(-0.7, q.y); h = fill(abs(q.x) - wid * 0.45, 0.14) * fill(q.y - 0.25, 0.3);
	} else if (kind == 5) {	// snowflake
		float s6 = mod(ang + 0.5236, 1.0472) - 0.5236;
		vec2 q = d * vec2(cos(s6), abs(sin(s6)));
		float l = min(seg(q, vec2(0.0), vec2(0.85, 0.0)), min(seg(q, vec2(0.45, 0.0), vec2(0.68, 0.22)), seg(q, vec2(0.22, 0.0), vec2(0.38, 0.16))));
		a = fill(l - 0.055, 0.03); h = fill(l - 0.02, 0.03);
	} else if (kind == 6) {	// leaf
		float wid = 0.4 * sin(clamp((p.y + 0.85) / 1.7, 0.0, 1.0) * 3.1416);
		a = fill(abs(p.x) - wid, 0.04); h = 0.5 * fill(abs(p.x) - 0.03, 0.03) * step(abs(p.y), 0.75);
	} else if (kind == 7) {	// smoke
		float n = sin(ang * 5.0 + w * 20.0) * 0.06 + sin(ang * 3.0 - w * 9.0) * 0.07;
		a = (1.0 - smoothstep(0.2, 0.85 + n, d)) * 0.5; h = 0.45 * smoothstep(-0.3, 0.8, p.y + 0.4 * n); fade = (1.0 - t) * smoothstep(0.0, 0.1, t);
	} else if (kind == 8) {	// bolt of lightning
		float l = min(seg(p, vec2(0.25, 0.95), vec2(-0.22, 0.12)), min(seg(p, vec2(-0.22, 0.12), vec2(0.2, 0.02)), seg(p, vec2(0.2, 0.02), vec2(-0.2, -0.95))));
		a = fill(l - 0.1, 0.05) + 0.4 * exp(-9.0 * l); h = fill(l - 0.045, 0.03);
		fade *= step(0.35, fract(t * 4.0 + 0.4));
	} else if (kind == 9) {	// wisp of shadow
		float s = ang + d * 5.0 - t * 7.0 + w * 6.28;
		a = smoothstep(0.1, 0.9, sin(s * 2.0) * 0.5 + 0.5) * (1.0 - smoothstep(0.35, 0.95, d)) + 0.5 * (1.0 - smoothstep(0.0, 0.45, d));
	} else if (kind == 10) {	// circle of runes
		float s8 = fract((ang + t * 2.2) / 6.2832 * 8.0);
		a = fill(abs(d - 0.86) - 0.045, 0.03) + fill(abs(d - 0.58) - 0.03, 0.03) + fill(abs(d - 0.72) - 0.07, 0.03) * step(0.35, s8) * step(s8, 0.65);
		h = 0.4 * a;
	} else if (kind == 11) {	// arrow upwards
		float q = abs(p.y - 0.28 + abs(p.x) * 0.9) - 0.15;
		float q2 = abs(p.y + 0.22 + abs(p.x) * 0.9) - 0.15;
		a = (fill(q, 0.04) + 0.6 * fill(q2, 0.04)) * step(abs(p.x), 0.62); h = 0.4 * fill(q + 0.08, 0.04) * step(abs(p.x), 0.5);
		fade *= smoothstep(0.0, 0.15, t);
	} else if (kind == 12) {	// round wave
		float r = 1.0 - (1.0 - t) * (1.0 - t);
		a = smoothstep(r - 0.3, r - 0.04, d) * (1.0 - smoothstep(r - 0.04, r, d)); h = 0.5 * a; fade = 1.0 - t;
	} else if (kind == 13) {	// hard impact
		float spikes = 0.52 + 0.3 * abs(sin(ang * 4.5 + w * 7.0)) + 0.12 * sin(ang * 7.0 + w * 20.0);
		float grow = smoothstep(0.0, 0.25, t) * (1.0 - 0.25 * t);
		a = fill(d - spikes * grow, 0.05); h = fill(d - spikes * grow * 0.62, 0.06);
		fade = 1.0 - smoothstep(0.3, 0.9, t);
	} else if (kind == 14) {	// drop
		vec2 q = vec2(p.x, p.y + 0.2);
		float wid = q.y < 0.0 ? sqrt(max(0.0, 0.2 - q.y * q.y)) : 0.447 * (1.0 - q.y / 0.95);
		a = fill(abs(q.x) - wid, 0.05) * step(q.y, 0.95); h = fill(length(q - vec2(-0.12, 0.05)) - 0.1, 0.06);
	} else if (kind == 15) {	// soft glow
		a = exp(-4.5 * d * d) * (1.0 - smoothstep(0.8, 1.0, d)); h = exp(-22.0 * d * d);
	} else {					// star with five points
		float s5 = mod(ang - 1.5708 + 0.6283, 1.2566) - 0.6283;
		float edge = 0.36 / max(0.05, cos(abs(s5) - 1.2566 * 0.5 + 0.0)) * 0.5 + 0.42 * (1.0 - abs(s5) / 0.6283);
		a = fill(d - edge, 0.05); h = fill(d - edge * 0.6, 0.08);
	}
	a = clamp(a, 0.0, 1.0) * fade * v_k.a;
	if (a < 0.01) { discard; }
	ALBEDO = mix(v_k.rgb, vec3(1.0, 0.99, 0.94), clamp(h, 0.0, 1.0) * 0.85);
	ALPHA = a;
}
