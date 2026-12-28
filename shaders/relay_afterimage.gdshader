shader_type spatial;
render_mode unshaded, depth_prepass_alpha, cull_back;

void fragment(){
	float rim = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	float noise = fract(sin(dot(floor(FRAGCOORD.xy),vec2(12.9898,78.233)))*43758.5453);
	ALBEDO = vec3(.003,.007,.011) + vec3(.16,.34,.42)*rim*(.38+noise);
	ALPHA = .85+.12*noise-.17*rim;
}
