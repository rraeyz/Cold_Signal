shader_type spatial;
render_mode unshaded;
uniform float channel;
void fragment(){
	vec2 p = UV-.5;
	float t = TIME*.36 + channel;
	vec2 grid = abs(fract(UV*vec2(12.,6.))-.5);
	float lattice = smoothstep(.435,.49,max(grid.x,grid.y));
	float phase = fract(UV.x-t);
	float pulse = .07+.18*pow(.5+.5*sin(12.*p.x-t*4.),4.);
	float curve = pulse*sin(53.*p.x+channel)*cos(9.*p.x+t)+.032*sin(p.x*144.);
	float d = abs(p.y-curve);
	float beam = exp(-3.1*(1.-phase));
	vec3 tint = channel>.5 ? vec3(1.,.44,.087) : vec3(.17,.95,.76);
	ALBEDO = tint*(.05+.074*lattice+(.22+beam)*(.018/(.011+d)))*max(.17,1.-dot(p,p)*1.9);
}
