shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

// Aged, moisture-fogged bathroom mirror glass with tarnished silver border & condensation streaks.
uniform vec3 mirror_tint : source_color = vec3(0.68, 0.74, 0.76);
uniform float fog_amount : hint_range(0.0, 1.0) = 0.52;

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 uv = UV;
	float n1 = noise2(uv * 6.0);
	float n2 = noise2(uv * 16.0 + vec2(3.1, 7.4));
	float mist = clamp((n1 * 0.65 + n2 * 0.35) * fog_amount, 0.0, 1.0);

	// Desilvered tarnished edge around mirror perimeter.
	vec2 edge = min(uv, 1.0 - uv);
	float tarnish = 1.0 - smoothstep(0.02, 0.14, min(edge.x, edge.y));
	float streaks = smoothstep(0.55, 0.85, noise2(vec2(uv.x * 24.0, uv.y * 3.5)));

	vec3 base_col = mix(mirror_tint, vec3(0.18, 0.20, 0.19), tarnish * 0.75);
	base_col = mix(base_col, vec3(0.46, 0.50, 0.52), mist * 0.45);
	ALBEDO = base_col;
	METALLIC = clamp(0.92 - mist * 0.55 - tarnish * 0.65, 0.1, 0.94);
	ROUGHNESS = clamp(0.12 + mist * 0.52 + streaks * 0.14 + tarnish * 0.45, 0.08, 0.92);
}
