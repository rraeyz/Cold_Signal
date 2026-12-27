shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

// Authentic CRT static snow + rolling sync bar + phosphor scanlines for Television_01.
uniform float static_power : hint_range(0.0, 1.0) = 0.0;
uniform vec3 phosphor_tint : source_color = vec3(0.76, 0.88, 1.0);

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = UV;
	// Subtle CRT screen curvature vignette.
	vec2 centered = (uv - 0.5) * 2.0;
	float tube_vig = clamp(1.0 - dot(centered, centered) * 0.28, 0.0, 1.0);

	if (static_power <= 0.01) {
		ALBEDO = vec3(0.03, 0.035, 0.042) * tube_vig;
		ROUGHNESS = 0.14;
		METALLIC = 0.08;
		EMISSION = vec3(0.0);
	} else {
		float t = floor(TIME * 30.0);
		float grain = hash12(floor(uv * vec2(180.0, 130.0)) + vec2(t * 7.13, t * 3.71));
		float scan = 0.78 + 0.22 * sin(uv.y * 280.0);
		float roll_bar = 1.0 - smoothstep(0.0, 0.18, abs(fract(uv.y - TIME * 0.65) - 0.5));
		float snow = clamp(grain * scan + roll_bar * 0.35, 0.0, 1.0) * tube_vig;

		ALBEDO = mix(vec3(0.04), phosphor_tint * snow, static_power);
		EMISSION = phosphor_tint * snow * (2.2 * static_power);
		ROUGHNESS = 0.12;
		METALLIC = 0.05;
	}
}
