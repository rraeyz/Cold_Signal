shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

// Hidden markings / salt residue revealed ONLY inside the active UV flashlight cone.
uniform sampler2D reveal_texture : source_color, hint_default_white;
uniform vec4 glow_color : source_color = vec4(0.68, 0.42, 1.0, 1.0);
uniform float emission_strength : hint_range(0.5, 6.0) = 2.6;
uniform float ambient_hint_alpha : hint_range(0.0, 0.08) = 0.0;

// Updated each frame by FlashlightController (in world space).
uniform vec3 uv_light_pos = vec3(0.0, -100.0, 0.0);
uniform vec3 uv_light_dir = vec3(0.0, 0.0, -1.0);
uniform float uv_light_active = 0.0;
uniform float uv_cone_cos = 0.86;
uniform float uv_range = 7.5;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 tex = texture(reveal_texture, UV);
	float mask = tex.a * max(tex.r, max(tex.g, tex.b));

	vec3 to_frag = world_pos - uv_light_pos;
	float dist = length(to_frag);
	vec3 dir = to_frag / max(dist, 0.0001);

	float cos_angle = dot(normalize(uv_light_dir), dir);
	float cone_fade = smoothstep(uv_cone_cos, min(0.995, uv_cone_cos + 0.09), cos_angle);
	float dist_fade = clamp(1.0 - (dist / max(uv_range, 0.1)), 0.0, 1.0);
	dist_fade *= dist_fade;

	float uv_hit = uv_light_active * cone_fade * dist_fade;
	float pulse = 0.92 + 0.08 * sin(TIME * 3.2 + world_pos.x * 4.0);

	float alpha_out = mask * max(ambient_hint_alpha, uv_hit * glow_color.a);
	ALBEDO = glow_color.rgb * emission_strength * pulse;
	ALPHA = clamp(alpha_out, 0.0, 1.0);
}
