shader_type spatial;
render_mode depth_draw_opaque, cull_back, specular_schlick_ggx;

#include "window_drops.gdshaderinc"

// Project the street at two distances behind the pane. Movement shifts
// the nearest roofline faster than the misty blocks across the water.
varying vec3 local_eye;
void vertex(){
	local_eye = (inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz-VERTEX;
}
vec3 district(vec3 fog, vec2 p, float seed, float blur) {
	float block = floor(p.x / 4.5);
	float roof = floor(hash21(vec2(block, seed)) * 5.0) - 1.5;
	float level = p.y - roof;
	// Soft foggy skyline silhouette instead of a razor-sharp block edge.
	float wall = 1.0 - smoothstep(-0.28, 0.28, level);

	vec2 cell = floor(p);
	vec2 bay = fract(p) - 0.5;
	float light = hash21(cell + vec2(seed, 3.0));
	float jitter_x = (hash21(cell + vec2(seed, 11.0)) - 0.5) * 0.28;
	float jitter_y = (hash21(cell + vec2(seed, 19.0)) - 0.5) * 0.22;
	vec2 d = bay - vec2(jitter_x, jitter_y);

	// Soft circular out-of-focus bokeh disc + wet glass halo (no sharp square blocks).
	float radius = length(d * vec2(1.15, 1.35));
	float active = smoothstep(0.76, 0.90, light);
	float bokeh = (1.0 - smoothstep(0.06, 0.22 + blur * 0.16, radius)) * active * 0.58;
	float halo = exp(-dot(d, d) * mix(16.0, 7.5, blur)) * active * 0.34;

	vec3 lamp_col = mix(vec3(0.32, 0.54, 0.72), vec3(0.95, 0.52, 0.20), smoothstep(0.84, 0.94, light));
	vec3 facade = vec3(0.008, 0.016, 0.028) + vec3(0.007, 0.011, 0.017) * hash21(vec2(block, 1.0));
	return mix(fog, facade + (bokeh + halo) * lamp_col, wall);
}

void fragment() {
	float t = TIME * rain_speed;
	vec3 r1 = rain_layer(UV, t, rain_density);
	vec3 r2 = rain_layer(UV * 1.37 + vec2(0.31, 0.19), t * 1.25, rain_density * 1.35);

	float mask = clamp((r1.z + r2.z * 0.65) * rain_intensity, 0.0, 1.0);
	vec2 offset = (r1.xy + r2.xy * 0.6) * normal_strength;

	// Subtle night moonlight streaks through wet glass.
	float street_glow = smoothstep(0.0, 1.0, 1.0 - UV.y) * 0.18 + mask * 0.22;
	ALBEDO = mix(glass_tint.rgb, moonlight_color * 0.45, street_glow);
	vec2 ray = -local_eye.xy / max(0.28, local_eye.z);
	vec2 pane = (UV - 0.5) * vec2(2.6, -2.2);
	vec2 wet = offset * 2.2 + vec2(mask * 0.003);
	vec3 sky = vec3(0.097, 0.198, 0.307) * clamp(1.0 - ray.y * 0.75, 0.32, 1.45);
	sky += vec3(0.61, 0.78, 1.0) * sky_flash * 2.8;
	vec3 far_street = district(sky, (pane + ray * 42.0) * 0.55 + wet + vec2(18.5, 1.2), 13.0, 0.85);
	vec3 street = district(mix(far_street, sky, 0.45), (pane + ray * 16.0) * 0.65 + wet + vec2(5.4, 0.8), 27.0, 0.55 + condensation * 0.35);
	EMISSION = street + moonlight_color * (0.013 + mask * (0.105 + 0.92 * sky_flash));
	ROUGHNESS = mix(0.24 + condensation * 0.42, 0.04, mask);
	METALLIC = 0.05;
	float coverage = clamp(glass_tint.a + 0.22 + condensation * 0.18 + mask * 0.22, 0.35, 0.92);
	EMISSION *= coverage;
	ALBEDO *= 0.16;
	NORMAL_MAP = normalize(vec3(offset.x * 4.0 + 0.5, offset.y * 4.0 + 0.5, 1.0));
	NORMAL_MAP_DEPTH = 0.8;
}
