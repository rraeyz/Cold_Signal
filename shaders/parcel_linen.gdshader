shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform float unfold : hint_range(0.,1.) = 0.;
varying float shade;
varying float flap;
void vertex(){
	float side = UV2.x;
	flap = side;
	float u = UV.x;
	float v = UV.y;
	float fold = sin(v*23.+u*9.)*.004 + sin(v*56.-u*11.)*.0019;
	if(abs(side)>.5){
		float t = smoothstep(.0,.82,unfold-.08*side+.04*sin(v*6.));
		float arch = sin(t*3.14159);
		float reach = side<0. ? .217 : .202;
		float crest = side<0. ? .146 : .136;
		float rise = smoothstep(0.,.37,u);
		float tuck = smoothstep(.17,.96,u);
		float fall = smoothstep(.85,1.,v)+1.-smoothstep(0.,.11,v);
		float h = max(.0,rise*crest-.012*tuck-.11*fall*rise);
		float x = mix(-reach*tuck,.198*u,t);
		VERTEX.x += side*(x-.009*rise+fold);
		VERTEX.y += mix(h,.005*u,t) + .19*arch*u + (.005+fold)*rise;
		VERTEX.z += u*.006*sin(v*16.+u*3.);
		shade = .72+.21*t-.38*(1.-rise);
	}else{
		VERTEX.y += .0017+fold*.3;
		shade = .5+.36*smoothstep(.07,.18,abs(VERTEX.x));
	}
}
void fragment(){
	vec3 n = normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	NORMAL = dot(n,VIEW)<0. ? -n:n;
	float lint = fract(sin(dot(floor(UV*vec2(235.,365.)),vec2(46.31,16.73)))*3592.87);
	float seam = min(abs(UV.y-.94),abs(UV.y-.915));
	float stain = smoothstep(.02,.16,distance(UV,vec2(.81,.73))+.03*lint);
	vec3 linen = mix(vec3(.105,.069,.034),vec3(.44,.356,.219),stain);
	if(seam<.007) linen = vec3(.075,.10,.079);
	if(abs(flap)>.5 && UV.x>.963) linen *= .62;
	ALBEDO = linen*shade*(.74+.37*lint);
	ROUGHNESS = .93;
}
