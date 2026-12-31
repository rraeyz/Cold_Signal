shader_type spatial;
render_mode cull_disabled;
uniform sampler2D weather : repeat_enable, filter_linear_mipmap;
uniform float drift = 1.;
uniform float gather = 0.;
uniform float toward = 1.;

void vertex(){
	float fall = UV.y*UV.y;
	VERTEX.x = mix(VERTEX.x,toward*1.26,gather*.72);
	VERTEX.z += .043*cos(UV.x*56.549)+fall*(.075+.048*sin(TIME*1.5*drift+UV.x*6.));
	VERTEX.y += fall*(.02*cos(UV.x*56.549)+.013*sin(TIME*1.9*drift+UV.x*15.));
}

void fragment(){
	vec3 grain = texture(weather,UV*2.2).rgb-.5;
	float fold = sin(UV.x*56.549);
	vec3 dye = vec3(.335,.462,.391);
	if(UV.y<.04 || abs(UV.y-.31)<.016 || abs(UV.y-.345)<.005 || UV.y>.964){
		dye=vec3(.052,.139,.118);
	}
	float stain = smoothstep(.81,1.17,UV.y+.42*grain.r+.17*grain.g);
	ALBEDO = mix(dye,vec3(.213,.112,.064),stain)*(.84+.52*grain.g+.18*cos(UV.x*56.549));
	NORMAL_MAP = vec3(.5+.33*fold,.5+grain.b*.12,1.);
	ROUGHNESS = .86;
	BACKLIGHT = vec3(.18,.29,.23);
}
