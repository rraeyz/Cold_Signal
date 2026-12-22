shader_type canvas_item;

// Forensic high-contrast photo enhancement filter for the Evidence Board photo lightbox.
uniform float enhance_strength : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	if (enhance_strength <= 0.01) {
		COLOR = base;
	} else {
		// Micro-contrast boost + forensic cool cyan-green luminance lift + slight edge sharpen.
		vec2 px = TEXTURE_PIXEL_SIZE * 1.5;
		vec3 blur = (
			texture(TEXTURE, UV + vec2(px.x, 0.0)).rgb +
			texture(TEXTURE, UV - vec2(px.x, 0.0)).rgb +
			texture(TEXTURE, UV + vec2(0.0, px.y)).rgb +
			texture(TEXTURE, UV - vec2(0.0, px.y)).rgb
		) * 0.25;
		vec3 sharp = clamp(base.rgb + (base.rgb - blur) * 1.6, vec3(0.0), vec3(1.0));
		float lum = dot(sharp, vec3(0.299, 0.587, 0.114));
		float boosted = clamp((lum - 0.18) * 2.1 + 0.24, 0.0, 1.0);
		vec3 forensic = vec3(boosted * 0.72, boosted * 1.0, boosted * 0.88);
		// Subtle scanlines.
		float scan = 0.94 + 0.06 * sin(UV.y * 260.0);
		COLOR = vec4(mix(base.rgb, forensic * scan, enhance_strength), base.a);
	}
}
