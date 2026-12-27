shader_type spatial;
render_mode cull_disabled;
uniform sampler2D print_mask : filter_linear_mipmap_anisotropic, repeat_disable;

float grain(vec2 p) {
	vec3 q = fract(p.xyx * vec3(.1031,.103,.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

float blot(vec2 p) {
	vec2 f = smoothstep(vec2(0.),vec2(1.),fract(p));
	vec2 i = floor(p);
	return mix(mix(grain(i),grain(i+vec2(1,0)),f.x),mix(grain(i+vec2(0,1)),grain(i+1.),f.x),f.y);
}

void vertex() {
	float curl = smoothstep(.67,1.,UV.y)*smoothstep(.46,1.,UV.x);
	VERTEX.z += .012*curl + .0018*pow(abs(sin(UV.x*13.+UV.y*2.)),2.);
	NORMAL = normalize(vec3(-.18*curl,.27*curl,1.));
}

void fragment() {
	float text = texture(print_mask,UV).r;
	float pulp = grain(floor(UV*vec2(740.,1380.)));
	float stain = blot(UV*7.)+.45*blot(UV*19.);
	float d = min(1.-UV.y,length(UV-vec2(1.04,1.07))-.27)+.094*(stain-.89)+.021*(pulp-.5);
	if (d<0. || min(UV.x,1.-UV.x)<.006*pulp) { discard; }
	float wet = 1.-smoothstep(.26,.31,length(UV-vec2(-.04,.32))-.083*stain);
	vec3 sheet = vec3(.59,.468,.28)*(.83+.17*stain+.12*pulp)*(1.-.46*wet);
	vec3 paper = mix(vec3(.019,.013,.01),sheet,.92*text);
	paper *= mix(vec3(.39,.17,.055),vec3(1.),smoothstep(.02,.126,d));
	ALBEDO = mix(vec3(.011,.008,.006),paper,smoothstep(.013,.042,d));
	ROUGHNESS = .87-.54*wet;
}
