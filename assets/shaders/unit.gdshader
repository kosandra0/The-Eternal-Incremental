shader_type spatial;
// One shader animates every character. CUSTOM0 = part id + pivot. INSTANCE_CUSTOM = walk phase, move amount, attack 0..1, flash.
// ONE_PASS is defined for low shadow quality: the renderer draws every lit model twice when the sun casts shadows, so there the
// same sunlight is worked out here and shadows fall on the ground only.
#ifdef ONE_PASS
render_mode unshaded;
uniform vec3 sun = vec3(1.0);
uniform vec3 sky = vec3(0.5);
uniform vec3 to_sun = vec3(0.0, 1.0, 0.0);
varying float v_sun;
// The renderer adds its sun pass to the picture in display colours, so the sum is made there too.
vec3 shown(vec3 c) { return max(vec3(1.055) * pow(max(c, vec3(0.0)), vec3(0.416666667)) - vec3(0.055), vec3(0.0)); }
vec3 linear(vec3 c) { return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878); }
#else
render_mode specular_disabled, diffuse_lambert_wrap;
#endif

uniform float clock = 0.0;
uniform float motion = 1.0;
varying float v_flash;
varying float v_glow;

vec3 rot_x(vec3 v, float a) { float s = sin(a), c = cos(a); return vec3(v.x, c * v.y - s * v.z, s * v.y + c * v.z); }
vec3 rot_y(vec3 v, float a) { float s = sin(a), c = cos(a); return vec3(c * v.x + s * v.z, v.y, -s * v.x + c * v.z); }
vec3 rot_z(vec3 v, float a) { float s = sin(a), c = cos(a); return vec3(c * v.x - s * v.y, s * v.x + c * v.y, v.z); }

void vertex() {
	int part = int(CUSTOM0.x + 0.5);
	vec3 pv = CUSTOM0.yzw;
	vec3 p = VERTEX - pv;
	vec3 n = NORMAL;
	float phase = INSTANCE_CUSTOM.x;
	float move = INSTANCE_CUSTOM.y;
	float atk = INSTANCE_CUSTOM.z;
	float t = clock + float(INSTANCE_ID) * 1.37;
	float step_s = sin(phase) * move * motion;
	// wind-up, strike, settle
	float strike = atk <= 0.0 ? 0.0 : (atk < 0.3 ? -atk / 0.3 * 0.55 : mix(1.0, 0.0, smoothstep(0.45, 1.0, atk)));
	float idle = sin(t * 2.1) * motion;
	float ax = 0.0, ay = 0.0, az = 0.0;
	if (part == 1) { ax = 0.04 * idle + 0.12 * strike; az = 0.05 * step_s; }
	else if (part == 2) { ax = 0.55 * step_s - 0.25 * strike + 0.04 * idle; }
	else if (part == 3) { ax = -0.55 * step_s - 1.75 * strike + 0.05 * idle; }
	else if (part == 4) { ax = -0.8 * step_s; }
	else if (part == 5) { ax = 0.8 * step_s; }
	else if (part == 6) { ax = (0.10 * sin(t * 1.7) + 0.22 * move + 0.1 * step_s) * motion; az = 0.05 * sin(t * 1.3) * motion; }
	else if (part == 7) { az = (0.35 + 0.65 * sin(t * 13.0)) * motion; }
	else if (part == 8) { az = -(0.35 + 0.65 * sin(t * 13.0)) * motion; }
	else if (part == 10) { ay = (0.28 * sin(t * 2.6) + 0.2 * step_s) * motion; }
	else if (part == 11) { ay = t * 1.4 * motion; }
	else if (part == 12) { ax = -0.35 * strike + 0.03 * idle; }
	else if (part == 13) { az = t * 1.6 * motion; }
	else if (part == 14) { ax = 0.10 * idle + 0.6 * max(strike, 0.0); }
	if (ax != 0.0) { p = rot_x(p, ax); n = rot_x(n, ax); }
	if (ay != 0.0) { p = rot_y(p, ay); n = rot_y(n, ay); }
	if (az != 0.0) { p = rot_z(p, az); n = rot_z(n, az); }
	if (part == 15) {	// cloth on a pole, as in env.gdshader
		float d = length(p.xz);
		float amount = 0.3 * d / (1.0 + d) * motion;
		float ripple = sin(t * 5.2 - d * 9.0) + 0.5 * sin(t * 2.9 - d * 4.0);
		p.xz += vec2(-p.z, p.x) / max(d, 0.001) * ripple * amount;
		p.y += (0.35 * sin(t * 2.2 - d * 3.0) - 0.25) * amount;
	}
	p += pv;
	if (part == 9) { p.y += 0.08 * sin(t * 2.4 + pv.x * 3.0) * motion; }
	if (part == 12) { p.z += 0.10 * strike; }
	bool leg = part == 4 || part == 5;
	if (!leg) {
		p.y += abs(sin(phase)) * 0.07 * move * motion + 0.012 * idle;
		p.y *= 1.0 + 0.012 * idle;
	}
	p.z += 0.22 * strike;
	VERTEX = p;
	NORMAL = n;
	v_flash = INSTANCE_CUSTOM.w;
	v_glow = 1.0 - COLOR.a;
#ifdef ONE_PASS
	v_sun = max(0.0, 0.25 + 0.25 * dot(normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz), to_sun));
#endif
}

void fragment() {
	vec3 k = COLOR.rgb;
	ALBEDO = mix(k, vec3(1.0, 0.97, 0.9), v_flash);
	ROUGHNESS = 1.0;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = k * v_glow * 0.75 + vec3(1.0, 0.93, 0.8) * (rim * 0.10 + v_flash * 0.45);
#ifdef ONE_PASS
	vec3 base = linear(ALBEDO);
	ALBEDO = shown(base * sky + linear(EMISSION)) + shown(base * sun * v_sun);
#endif
}
