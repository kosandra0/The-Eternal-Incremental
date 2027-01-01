shader_type spatial;
// The painted ground. UV.x holds the distance to the nearest road, so road edges stay sharp at any zoom.
render_mode specular_disabled, diffuse_lambert_wrap;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec4 path : source_color = vec4(0.8, 0.7, 0.5, 1.0);
uniform vec4 edge : source_color = vec4(0.7, 0.6, 0.4, 1.0);
uniform vec4 bloom : source_color = vec4(1.0, 0.9, 0.8, 1.0);
uniform float haze = 0.0;	// fog that comes down over the road itself
uniform vec4 fog_color : source_color = vec4(0.9, 0.9, 0.85, 1.0);
uniform float light = 0.9;
uniform float clock = 0.0;
uniform float wind = 1.0;
varying vec3 v_pos;
varying float v_fog;

void vertex() {
	v_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_fog = max(smoothstep(24.0, 33.0, abs(v_pos.z)), max(smoothstep(37.0, 46.0, v_pos.x), smoothstep(-27.0, -36.0, v_pos.x)));
	v_fog = max(v_fog, haze * smoothstep(-16.0, 26.0, v_pos.x));
}

void fragment() {
	vec4 broad = texture(grain, v_pos.xz * 0.045);
	vec4 fine = texture(grain, v_pos.xz * 0.16);
	float soft = max(0.02, fwidth(UV.x));
	// grass: cut-out patches, short strokes, scattered blossoms
	vec3 g = COLOR.rgb;
	g *= 0.95 + 0.09 * smoothstep(0.5, 0.53, broad.r) - 0.06 * smoothstep(0.36, 0.33, broad.r);
	// wind in the meadow: bands of light wander over the grass and the strokes lean with them
	float gust = sin(v_pos.x * 0.75 + v_pos.z * 0.4 - clock * 1.25 + broad.g * 9.0) * (0.6 + 0.4 * sin(clock * 0.45 - v_pos.x * 0.16)) * wind;
	float blade = fine.g + 0.035 * gust;
	g *= 0.98 + 0.05 * smoothstep(0.56, 0.62, blade) - 0.04 * smoothstep(0.42, 0.36, blade);
	g *= 1.0 + 0.06 * smoothstep(0.35, 0.95, gust);
	float dot_ = smoothstep(0.075, 0.045, fine.b) * step(0.74, fine.a) * smoothstep(0.5, 0.56, broad.g);
	g = mix(g, bloom.rgb, dot_ * 0.85);
	// road: worn edge, wheel ruts, pebbles
	float d = UV.x + (fine.g - 0.5) * 0.5 + (broad.g - 0.5) * 0.7;
	float w = 1.62;
	vec3 p = path.rgb * (0.95 + 0.1 * smoothstep(0.42, 0.6, fine.g));
	float rut = smoothstep(0.2, 0.05, abs(UV.x - 0.62 + (broad.g - 0.5) * 0.25));
	p = mix(p, edge.rgb * 0.95, rut * 0.38);
	p = mix(p, edge.rgb * 0.88, smoothstep(w - 0.34, w - 0.3, d) * 0.55);
	float peb = smoothstep(0.17, 0.12, fine.b) * step(0.58, fine.a);
	p = mix(p, mix(edge.rgb * 0.9, vec3(0.93, 0.9, 0.84), fine.a), peb * 0.6);
	float on = 1.0 - smoothstep(w - soft, w + soft, d);
	g = mix(g, g * 0.8, (1.0 - smoothstep(w, w + 0.16, d)) * 0.8);
	g = mix(g, g * 1.1, smoothstep(w + 0.14, w + 0.2, d) * (1.0 - smoothstep(w + 0.35, w + 0.8, d)));
	vec3 c = mix(g, p, on) * light;
	ALBEDO = c * (1.0 - v_fog);
	ROUGHNESS = 1.0;
	EMISSION = fog_color.rgb * v_fog;
}
