shader_type canvas_item;

// Subtle film grain + vignette + tension-scaled chromatic aberration + SLR viewfinder overlay.
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float grain_strength : hint_range(0.0, 0.12) = 0.012;
uniform float vignette_strength : hint_range(0.0, 1.2) = 0.33;
uniform float tension_factor : hint_range(0.0, 1.0) = 0.0;
uniform float surge_factor : hint_range(0.0, 1.0) = 0.0;
uniform float cold_factor : hint_range(0.0, 1.0) = 0.0;
uniform float camera_viewfinder : hint_range(0.0, 1.0) = 0.0;
uniform float flash_alpha : hint_range(0.0, 1.0) = 0.0;

float rand_hash(vec2 co) {
	return fract(sin(dot(co, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 centered = uv - vec2(0.5);
	float dist = length(centered);

	// Tension & Surge driven chromatic aberration (subtle during calm, stronger in Surge).
	float ca_amount = (0.0006 + tension_factor * 0.0028 + surge_factor * 0.0065) * dist;
	vec2 dir = centered / max(dist, 0.0001);

	// Surge horizontal micro-jitter.
	float jitter = 0.0;
	if (surge_factor > 0.01) {
		float line_noise = rand_hash(vec2(floor(uv.y * 120.0), floor(TIME * 24.0)));
		jitter = (line_noise - 0.5) * 0.008 * surge_factor * step(0.84, line_noise);
	}

	vec2 uv_r = clamp(uv + dir * ca_amount + vec2(jitter, 0.0), vec2(0.0), vec2(1.0));
	vec2 uv_g = clamp(uv + vec2(jitter, 0.0), vec2(0.0), vec2(1.0));
	vec2 uv_b = clamp(uv - dir * ca_amount + vec2(jitter, 0.0), vec2(0.0), vec2(1.0));

	vec3 col;
	col.r = texture(screen_texture, uv_r).r;
	col.g = texture(screen_texture, uv_g).g;
	col.b = texture(screen_texture, uv_b).b;

	// Fine photographic film grain.
	float grain = (rand_hash(uv * vec2(1280.0, 720.0) + vec2(TIME * 37.0, TIME * 19.0)) - 0.5);
	col += grain * (grain_strength + tension_factor * 0.025 + surge_factor * 0.05);

	// Soft vignette (tightens subtly during tension/viewfinder).
	float vig_power = vignette_strength + tension_factor * 0.25 + camera_viewfinder * 0.22;
	float vig = 1.0 - smoothstep(0.25, 0.88, dist * (1.0 + vig_power * 0.55));
	col *= mix(1.0 - vig_power * 0.65, 1.0, vig);

	// Paranormal cold-spot frost rim tint near cursed objects (< 6C).
	if (cold_factor > 0.01) {
		float frost_edge = smoothstep(0.32, 0.72, dist);
		float frost_grain = 0.8 + 0.2 * rand_hash(floor(uv * vec2(320.0, 180.0)));
		col = mix(col, mix(col, vec3(0.45, 0.72, 0.94), 0.38) * frost_grain, frost_edge * cold_factor * 0.65);
	}

	// SLR Camera Viewfinder frame brackets & center crosshair when Camera tool is equipped.
	if (camera_viewfinder > 0.01) {
		vec2 p = abs(centered);
		float border_x = smoothstep(0.418, 0.422, p.x) * (1.0 - smoothstep(0.422, 0.426, p.x));
		float border_y = smoothstep(0.398, 0.402, p.y) * (1.0 - smoothstep(0.402, 0.406, p.y));
		float corner_x = step(0.32, p.x) * step(p.x, 0.425) * border_y;
		float corner_y = step(0.28, p.y) * step(p.y, 0.405) * border_x;
		float cross_h = step(p.y, 0.0018) * step(0.012, p.x) * step(p.x, 0.032);
		float cross_v = step(p.x, 0.0014) * step(0.018, p.y) * step(p.y, 0.048);
		float vf_line = clamp(corner_x + corner_y + cross_h + cross_v, 0.0, 1.0);
		col = mix(col, vec3(0.88, 0.94, 0.90), vf_line * 0.68 * camera_viewfinder);
	}

	// Camera flash pop.
	col = mix(col, vec3(1.0), clamp(flash_alpha, 0.0, 1.0));

	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
