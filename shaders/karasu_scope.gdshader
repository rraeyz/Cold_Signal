shader_type spatial;
uniform bool live = false;
uniform float lock_amount = 0.;
uniform bool steady = false;

void fragment(){
	vec2 q = UV * 2.-1.;
	vec2 p = q * (1.+.046*dot(q,q));
	float radius = dot(q,q);
	vec2 cell = abs(fract(.5+p*vec2(5.,4.))-.5);
	vec2 aa = max(fwidth(p),vec2(.001));
	vec2 grid = 1.-smoothstep(vec2(.012),vec2(.012)+aa*4.,cell);
	float lines = max(grid.x,grid.y);
	float edge = 1.-smoothstep(.93,1.035,max(abs(p.x),abs(p.y)));
	ALBEDO = vec3(.012,.033,.025)*(1.+lines*.48);
	ROUGHNESS = .22;
	METALLIC = .17;
	if(live){
		float time = steady ? 0. : TIME;
		float noise = .16*sin(p.x*34.+sin(p.x*17.+time*3.))+.031*sin(p.x*104.+time);
		float wave = .41*sin(13.*p.x+time*2.2)+.07*sin(26.*p.x+time*4.4);
		float d = abs(p.y - mix(noise,wave,lock_amount));
		float phosphor = 1.-smoothstep(.012,.024+aa.y*1.45,d);
		float halo = exp(-15.*d)*.43;
		float decay = steady ? .94 : .64+.36*fract(time*.78-UV.x);
		EMISSION = vec3(.12,1.,.49)*edge*(.065+lines*.118+(phosphor*1.75+halo)*decay)*(1.-.19*radius);
	}
}
