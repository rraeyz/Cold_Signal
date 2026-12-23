shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

// Live planar haunted mirror shader:
// Blends real-time SubViewport planar reflection with aged silver tarnish, moisture fog,
// vertical condensation streaks, and tension-driven paranormal ripple/silhouette distortion.
uniform sampler2D reflection_tex : source_color, filter_linear;
uniform float use_live_reflection : hint_range(0.0, 1.0) = 0.0;
uniform vec3 mirror_tint : source_color = vec3(0.72, 0.78, 0.79);
uniform float fog_amount : hint_range(0.0, 1.0) = 0.34;
uniform float haunt_intensity : hint_range(0.0, 1.0) = 0.0;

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
	float tarnish = 1.0 - smoothstep(0.02, 0.13, min(edge.x, edge.y));
	float streaks = smoothstep(0.56, 0.86, noise2(vec2(uv.x * 24.0, uv.y * 3.5)));

	// Horizontally mirrored planar reflection UV + subtle paranormal scanline warp at high tension.
	vec2 ref_uv = vec2(1.0 - uv.x, uv.y);
	if (haunt_intensity > 0.02) {
		float wave = sin(uv.y * 42.0 + TIME * 9.0) * 0.008 * haunt_intensity;
		ref_uv.x = clamp(ref_uv.x + wave, 0.005, 0.995);
	}

	vec3 base_col = mix(mirror_tint, vec3(0.16, 0.18, 0.17), tarnish * 0.78);
	base_col = mix(base_col, vec3(0.42, 0.46, 0.48), mist * 0.42);

	if (use_live_reflection > 0.5) {
		vec3 refl = texture(reflection_tex, ref_uv).rgb * mirror_tint;
		// Darken edges and soften through moisture mist.
		refl = mix(refl, vec3(0.28, 0.32, 0.34), mist * 0.52);
		refl = mix(refl, vec3(0.08, 0.09, 0.09), tarnish * 0.85);

		// Eerie shadowy silhouette standing behind the viewer only at high tension / Surge.
		if (haunt_intensity > 0.15) {
			vec2 p = uv - vec2(0.50, 0.54);
			float head_d = length((p - vec2(0.0, -0.18)) * vec2(1.6, 1.3));
			float torso_d = length((p - vec2(0.0, 0.12)) * vec2(0.85, 0.72));
			float fig = 1.0 - smoothstep(0.11, 0.22, min(head_d, torso_d));
			float flicker = 0.65 + 0.35 * sin(TIME * 17.0);
			refl = mix(refl, vec3(0.015, 0.02, 0.03), fig * haunt_intensity * 0.82 * flicker);
		}

		ALBEDO = refl * 0.22;
		EMISSION = refl * 0.88;
		METALLIC = clamp(0.45 - mist * 0.35 - tarnish * 0.35, 0.05, 0.55);
		ROUGHNESS = clamp(0.14 + mist * 0.45 + streaks * 0.14 + tarnish * 0.48, 0.08, 0.92);
	} else {
		ALBEDO = base_col;
		METALLIC = clamp(0.92 - mist * 0.55 - tarnish * 0.65, 0.1, 0.94);
		ROUGHNESS = clamp(0.12 + mist * 0.52 + streaks * 0.14 + tarnish * 0.45, 0.08, 0.92);
	}
}
