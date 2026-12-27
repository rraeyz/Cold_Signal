shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 thread : source_color;
uniform float sheer = 0.0;
void vertex(){
	VERTEX.z += UV.y*UV.y*.019*sin(TIME*1.8+VERTEX.x*3.1+UV.y*4.0);
}
void fragment(){
	float weft = 0.5+0.5*sin(UV.y*4100.)*cos(UV.x*1100.);
	float seam = smoothstep(.004,.007,abs(UV.y-.964))*smoothstep(.004,.007,abs(UV.y-.055));
	float edge = smoothstep(.01,.019,min(UV.x,1.-UV.x));
	float rib = 0.78+.22*weft*(1.-smoothstep(.001,.006,fwidth(UV.y)));
	float thickness = mix(.35,1.,edge*seam);
	ALBEDO = thread*rib*thickness*COLOR.r;
	ROUGHNESS = .93;
	if(!FRONT_FACING){ NORMAL = -NORMAL; }
	EMISSION = vec3(.083,.17,.24)*COLOR.r*thickness*sheer*(1.-smoothstep(.38,.85,UV.y));
	RIM = .33;
	RIM_TINT = .55;
}
