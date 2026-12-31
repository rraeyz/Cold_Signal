shader_type spatial;
uniform sampler2D fibers : repeat_enable, filter_linear_mipmap;
void fragment(){
	vec2 p = abs(UV-.5)*vec2(3.6,2.44);
	vec2 d = vec2(1.8,1.22)-p;
	float edge = min(d.x,d.y);
	vec2 q = abs(fract((UV-.5)*vec2(6.,4.)+.5)-.5);
	float ring = floor((q.x+q.y)*14.)/14.;
	vec3 blue = vec3(.04,.097,.117);
	vec3 gold = vec3(.515,.302,.129);
	vec3 dye = mix(vec3(.333,.056,.034),blue,step(.23,ring)*step(ring,.45));
	if(abs(ring-.21)<.024 || abs(ring-.51)<.028) {dye = gold;}
	if(edge<.235) {
		dye = mix(blue,gold,step(.66,fract(edge*25.)));
		if(abs(edge-.13)<.08){dye = mix(vec3(.297,.036,.018),gold,step(.62,cos((p.x+p.y+abs(edge-.13))*42.)));}
	}
	vec3 weave = texture(fibers,UV*3.).rgb-.5;
	ALBEDO = dye*(.71+weave.r*.62+weave.g*.35);
	NORMAL_MAP = vec3(.5+weave.gb*.15,1.);
	ROUGHNESS = .94;
}
