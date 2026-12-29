shader_type spatial;

// Printed palmettes on 48 cm rolls. Map in metres so the repeat survives door cutouts.
uniform sampler2D plaster : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wear : filter_linear_mipmap, repeat_enable;
varying vec3 room_pos;

void vertex() {
	room_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = vec2(room_pos.x + room_pos.z, room_pos.y);
	vec2 uv = p * vec2(.49, -.49);
	vec3 fibres = texture(plaster, uv).rgb;
	float erosion = texture(wear, uv * vec2(1.3, .65)).g;
	float grain = dot(fibres, vec3(.24, .65, .11));
	vec2 roll = p / vec2(.24, .285);
	roll.x += .5 * mod(floor(roll.y), 2.);
	vec2 flower = fract(roll) - .5;
	flower.y += .47;
	float r = length(flower * vec2(1., .82));
	float theta = atan(abs(flower.x), flower.y);
	float fringe = .446 + .035*cos(12.*theta);
	float fan = max(r-fringe, theta-1.32);
	float ink = min(abs(fan), max(fan, abs(sin(theta*12.))*.055 - .008));
	ink = min(ink, abs(r-.107));
	float aa = max(.004, fwidth(r));
	float printed = (1.-smoothstep(.003, .008+aa, ink)) * smoothstep(.05,.12,r);
	float seam = smoothstep(.493,.5,abs(fract(p.x/.48)-.5));
	float intact = smoothstep(.10, .26, grain) * smoothstep(.28, .47, erosion);
	vec3 pigment = mix(vec3(.17,.245,.203), vec3(.55,.412,.212),printed*intact);
	float border = smoothstep(.92,1.12,p.y) * (1.-smoothstep(2.45,2.76,p.y));
	ALBEDO = mix(fibres*.73, pigment * (fibres*1.92+.13),intact) *
		(.58+.42*border) * (1.-.35*seam);
	ROUGHNESS = .86-.29*printed*intact;
	NORMAL_MAP = texture(relief,uv).rgb;
	NORMAL_MAP_DEPTH = .38;
}
