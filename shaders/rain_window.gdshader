shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

uniform vec4 glass_tint : source_color = vec4(0.14, 0.22, 0.34, 0.58);
uniform vec3 moonlight_color : source_color = vec3(0.498, 0.702, 1.0);
uniform float rain_speed : hint_range(0.1, 3.0) = 0.85;
uniform float rain_density : hint_range(4.0, 28.0) = 14.0;
uniform float condensation : hint_range(0.0, 1.0) = 0.32;
uniform float normal_strength : hint_range(0.0, 2.0) = 0.75;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

vec3 rain_layer(vec2 uv, float t, float scale) {
	vec2 aspect = vec2(2.0, 1.0);
	vec2 st = uv * scale * aspect;
	st.y += t * 0.25;

	vec2 id = floor(st);
	vec2 gv = fract(st) - 0.5;
	float n = hash21(id);
	float local_t = t + n * 6.2831;

	float w = uv.y * 10.0;
	float x = (n - 0.5) * 0.75;
	x += (0.4 - abs(x)) * sin(3.0 * w) * pow(sin(w), 6.0) * 0.45;

	float y = -sin(local_t + sin(local_t + sin(local_t) * 0.5)) * 0.42;
	y -= (gv.x - x) * (gv.x - x);

	vec2 drop_pos = (gv - vec2(x, y)) / aspect;
	float drop = smoothstep(0.055, 0.02, length(drop_pos));

	vec2 trail_pos = (gv - vec2(x, local_t * 0.25)) / aspect;
	trail_pos.y = (fract(trail_pos.y * 8.0) - 0.5) / 8.0;
	float trail = smoothstep(0.032, 0.01, length(trail_pos));
	float fog_trail = smoothstep(-0.05, 0.05, drop_pos.y);
	fog_trail *= smoothstep(0.5, y, gv.y);
	trail *= fog_trail;
	fog_trail *= smoothstep(0.05, 0.035, abs(drop_pos.x));

	return vec3(drop_pos * drop + trail_pos * trail * 0.5, clamp(drop + trail * 0.7 + fog_trail * 0.35, 0.0, 1.0));
}

void fragment() {
	float t = TIME * rain_speed;
	vec3 r1 = rain_layer(UV, t, rain_density);
	vec3 r2 = rain_layer(UV * 1.37 + vec2(0.31, 0.19), t * 1.25, rain_density * 1.35);

	float mask = clamp(r1.z + r2.z * 0.65, 0.0, 1.0);
	vec2 offset = (r1.xy + r2.xy * 0.6) * normal_strength;

	// Subtle night moonlight streaks through wet glass.
	float street_glow = smoothstep(0.0, 1.0, 1.0 - UV.y) * 0.18 + mask * 0.22;
	ALBEDO = mix(glass_tint.rgb, moonlight_color * 0.45, street_glow);
	EMISSION = moonlight_color * (0.04 + mask * 0.14);
	ROUGHNESS = mix(0.24 + condensation * 0.42, 0.04, mask);
	METALLIC = 0.05;
	ALPHA = clamp(glass_tint.a + condensation * 0.18 + mask * 0.22, 0.35, 0.92);
	NORMAL_MAP = normalize(vec3(offset.x * 4.0 + 0.5, offset.y * 4.0 + 0.5, 1.0));
	NORMAL_MAP_DEPTH = 0.8;
}
