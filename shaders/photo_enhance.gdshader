shader_type canvas_item;

// Develop only the recorded pixels. Keep the original PNG untouched.
uniform int process_mode = 0;
uniform vec2 focus = vec2(0.5);
uniform float zoom = 1.0;

void fragment() {
	vec2 pos = focus + (UV - focus) / zoom;
	vec4 base = texture(TEXTURE, pos);
	vec3 rgb = base.rgb;
	if (process_mode == 1) {
		vec2 px = TEXTURE_PIXEL_SIZE;
		vec3 blur = (texture(TEXTURE, pos + vec2(px.x,0.)).rgb +
			texture(TEXTURE, pos - vec2(px.x,0.)).rgb +
			texture(TEXTURE, pos + vec2(0.,px.y)).rgb +
			texture(TEXTURE, pos - vec2(0.,px.y)).rgb) * 0.25;
		float luma = dot(rgb + 1.3 * (rgb-blur), vec3(.299,.587,.114));
		rgb = smoothstep(.032,.68,luma) * vec3(.86,1.,.92);
	} else if (process_mode == 2) {
		rgb = vec3(1.) - sqrt(max(rgb,vec3(0.)));
	} else if (process_mode == 3) {
		float violet = smoothstep(.015,.35,rgb.b - rgb.g);
		rgb = rgb * .46 + violet * vec3(.65,.48,.94);
	}
	COLOR = vec4(rgb, base.a);
}
