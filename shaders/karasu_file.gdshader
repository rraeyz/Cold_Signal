shader_type spatial;
uniform sampler2D cover : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
float paper(vec2 p) {
	vec3 k = fract(p.xyx * vec3(.1031,.103,.0973));
	k += dot(k,k.yzx+33.33);
	return fract((k.x+k.y)*k.z);
}
void vertex(){
	float curl = smoothstep(.68,1.,UV.y)*smoothstep(.71,1.,UV.x);
	VERTEX.z += .004*curl+.0009*exp(-abs(UV.x-.08)*93.);
	NORMAL = normalize(vec3(-.12*curl,.09*curl,1.));
}
void fragment(){
	vec2 edge = min(UV,1.-UV);
	float grain = paper(floor(UV*vec2(1100.,2400.)));
	float wear = 1.-smoothstep(.001,.008,min(edge.x,edge.y)+.003*grain);
	vec3 base = texture(cover,UV).rgb;
	ALBEDO = mix(base*(.79+.24*grain),vec3(.47,.309,.153),wear);
	ROUGHNESS = .89;
	SPECULAR = .13;
}
