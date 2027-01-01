shader_type spatial;
// Static scenery: vertex colour, baked glow in alpha, gentle wind for swaying parts.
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
uniform float wind = 1.0;
uniform float haze = 0.0;	// fog that comes down over the road itself
uniform vec4 fog_color : source_color = vec4(0.9, 0.9, 0.85, 1.0);
varying float v_glow;
varying float v_fog;

void vertex() {
	int part = int(CUSTOM0.x + 0.5);
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (part == 6) {
		// Trees, bushes and grass: gusts wander along the road, every plant answers a little differently.
		// Low things bend with the whole blade, tall ones mostly at the top.
		float h = max(0.0, VERTEX.y - CUSTOM0.z);
		float gust = 0.55 + 0.45 * sin(clock * 0.45 - w.x * 0.16 + w.z * 0.05);
		float s = (0.35 + sin(clock * 1.5 + CUSTOM0.y * 0.7 + CUSTOM0.w * 0.5) + 0.35 * sin(clock * 3.1 + CUSTOM0.w + h * 1.3)) * gust;
		float bend = 0.055 * h + 0.055 * (1.0 - exp(-4.0 * h));
		VERTEX.x += s * bend * wind;
		VERTEX.z += s * 0.55 * bend * wind;
		// leaves tremble
		VERTEX.y += 0.012 * min(h, 2.0) * sin(clock * 4.3 + VERTEX.x * 3.0 + VERTEX.z * 2.0) * gust * wind;
	} else if (part == 15) {
		// Cloth on a pole: a ripple that runs from the pole to the tip and grows on its way.
		vec2 away = VERTEX.xz - CUSTOM0.yw;
		float d = length(away);
		float amount = 0.3 * d / (1.0 + d) * wind;
		float ripple = sin(clock * 5.2 - d * 9.0 + CUSTOM0.y) + 0.5 * sin(clock * 2.9 - d * 4.0 + CUSTOM0.w);
		VERTEX.xz += vec2(-away.y, away.x) / max(d, 0.001) * ripple * amount;
		VERTEX.y += (0.35 * sin(clock * 2.2 - d * 3.0 + CUSTOM0.y) - 0.25) * amount;
	} else if (part == 9) {
		VERTEX.y += 0.12 * sin(clock * 1.1 + CUSTOM0.y * 1.3) * wind;
	} else if (part == 13) {
		float a = clock * 0.7 * wind;
		vec2 d = VERTEX.xy - CUSTOM0.yz;
		VERTEX.xy = CUSTOM0.yz + vec2(d.x * cos(a) - d.y * sin(a), d.x * sin(a) + d.y * cos(a));
	}
	v_glow = 1.0 - COLOR.a;
	v_fog = max(smoothstep(24.0, 33.0, abs(w.z)), max(smoothstep(37.0, 46.0, w.x), smoothstep(-27.0, -36.0, w.x)));
	v_fog = max(v_fog, haze * smoothstep(-16.0, 26.0, w.x));
#ifdef ONE_PASS
	v_sun = max(0.0, 0.25 + 0.25 * dot(normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz), to_sun));
#endif
}

void fragment() {
	ALBEDO = COLOR.rgb * (1.0 - v_fog);
	ROUGHNESS = 1.0;
	EMISSION = COLOR.rgb * v_glow * 0.6 + fog_color.rgb * v_fog;
#ifdef ONE_PASS
	vec3 base = linear(ALBEDO);
	ALBEDO = shown(base * sky + linear(EMISSION)) + shown(base * sun * v_sun);
#endif
}
