shader_type spatial;
render_mode cull_disabled, blend_mix, diffuse_burley;
varying vec2 pane;

void vertex() {
	pane = VERTEX.xy;
}
float grain(vec2 p) {
	vec3 q = fract(p.xyx * vec3(.1031,.1030,.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
void fragment() {
	vec2 p = pane;
	float reed = p.x*51.;
	float fade = 1.-smoothstep(.19,.57,fwidth(reed));
	float roll = sin(reed*6.283185)*fade;
	vec2 cell = p*vec2(69.,37.);
	vec2 seed = floor(cell);
	float r = grain(seed);
	vec2 xy = fract(cell) - vec2(.28+.44*r,.28+.44*grain(seed+17.));
	xy.x *= 0.76;
	float bead = step(.68,r)*(1.-smoothstep(.07,.14,length(xy)));
	float film = smoothstep(.3,.93,abs(p.y));
	float lime = smoothstep(.75,.93,-p.y+grain(floor(p*550.))*.045);
	vec3 n = normalize(NORMAL);
	vec3 edge = normalize(cross(vec3(0.,1.,0.),n));
	NORMAL = normalize(n+edge*(roll*.39+bead*xy.x*5.)+vec3(0.,bead*xy.y*5.,0.));
	ALBEDO = mix(vec3(.117,.245,.224),vec3(.37,.37,.261),lime) * (1.+roll*.19);
	ROUGHNESS = .32+.22*film-.15*bead;
	SPECULAR = .58;
	ALPHA = .59 + .14*film+.09*lime+.07*roll+.09*bead;
}
