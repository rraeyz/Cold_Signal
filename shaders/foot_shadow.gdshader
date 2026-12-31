shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
void fragment(){
	vec2 d = abs(UV*2.-1.);
	float r = length(max(d-.36,vec2(0.)));
	ALBEDO = vec3(.008,.006,.004);
	ALPHA = .58*(1.-smoothstep(.06,.64,r));
}
