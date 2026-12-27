shader_type spatial;
render_mode diffuse_burley;
float band(float x,float width,float aa){
	return 1.-smoothstep(width,width+aa,abs(x));
}
void fragment(){
	vec2 p = UV*vec2(1.96,1.167);
	vec2 aa = max(fwidth(p),vec2(.0002));
	vec2 repeat = abs(fract(p/.18)-.5)*.18;
	float warp = band(repeat.x,.033,aa.x);
	float weft = band(repeat.y,.036,aa.y);
	vec3 wool = mix(vec3(.164,.078,.049),vec3(.031,.036,.042),(warp+weft)*.5);
	float line = max(band(repeat.x-.052,.002,aa.x),band(repeat.y-.052,.002,aa.y));
	wool = mix(wool,vec3(.51,.345,.193),.53*line);
	float rib = sin((p.x+p.y)*1430.)*sin(p.y*2130.);
	float detail = 1.-smoothstep(.001,.006,max(aa.x,aa.y));
	float edge = min(min(p.x,p.y),min(1.96-p.x,1.167-p.y));
	ALBEDO = mix(vec3(.085,.04,.028),wool,smoothstep(.008,.014,edge))*(1.+rib*detail*.25);
	NORMAL_MAP = vec3(.5+.11*detail*rib,.5-.07*detail*rib,1.);
	ROUGHNESS = .92;
	RIM = .18;
	RIM_TINT = .72;
}
