shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
void fragment(){
	vec2 q = UV;
	float dust = texture(grain, q*vec2(1.1,1.6)).g;
	q.x = (q.x-.5)*1.4+.5+.22*(q.y-.5)+.015*(dust-.5);
	float penumbra = .015+.026*q.y;
	vec2 slit = .5-abs(fract(q*vec2(6.,4.))-.5);
	float grid = smoothstep(.0,.055+penumbra*4.,min(slit.x,slit.y));
	float edge = smoothstep(.0,penumbra,min(q.x,1.-q.x));
	float fade = smoothstep(.02,.18,q.y)*(1.-smoothstep(.51,1.,q.y));
	ALBEDO = vec3(.145,.255,.39);
	ALPHA = fade*edge*(.24+grid*.76)*(.24+.51*dust);
}
