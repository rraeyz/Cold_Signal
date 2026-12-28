shader_type spatial;
render_mode depth_draw_opaque, cull_back, specular_schlick_ggx;

#include "window_drops.gdshaderinc"

// Project the street at two distances behind the pane. Movement shifts
// the nearest roofline faster than the misty blocks across the water.
varying vec3 local_eye;
void vertex(){
	local_eye = (inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz-VERTEX;
}
vec3 district(vec3 fog,vec2 p,float seed){
	float block=floor(p.x/5.);
	float roof=floor(hash21(vec2(block,seed))*6.)-2.;
	float level=p.y-roof;
	float wall=1.-smoothstep(-.04,.04,level);
	vec2 bay=fract(p);
	float light=hash21(floor(p)+vec2(seed,3.));
	vec2 d=abs(bay-.5);
	float frame=max(d.x*.94,d.y*.78);
	float lamp=(1.-smoothstep(.157,.22,frame))*step(.77,light);
	float haze=exp(-dot(d,d)*12.)*.21*step(.77,light);
	vec3 tungsten=mix(vec3(.3,.58,.78),vec3(1.,.48,.15),step(.89,light));
	vec3 front=vec3(.008,.018,.031)+vec3(.009,.014,.02)*hash21(vec2(block,1.));
	return mix(fog,front+(lamp+haze)*tungsten,wall);
}

void fragment() {
	float t = TIME * rain_speed;
	vec3 r1 = rain_layer(UV, t, rain_density);
	vec3 r2 = rain_layer(UV * 1.37 + vec2(0.31, 0.19), t * 1.25, rain_density * 1.35);

	float mask = clamp((r1.z + r2.z * 0.65)*rain_intensity, 0.0, 1.0);
	vec2 offset = (r1.xy + r2.xy * 0.6) * normal_strength;

	// Subtle night moonlight streaks through wet glass.
	float street_glow = smoothstep(0.0, 1.0, 1.0 - UV.y) * 0.18 + mask * 0.22;
	ALBEDO = mix(glass_tint.rgb, moonlight_color * 0.45, street_glow);
	vec2 ray = -local_eye.xy/max(.15,local_eye.z);
	vec2 pane = (UV-.5)*vec2(1.48,-1.32);
	vec2 wet = offset*1.6+vec2(mask*.002);
	vec3 sky = vec3(.097,.198,.307)*clamp(1.-ray.y,.32,1.45);
	sky += vec3(.61,.78,1.)*sky_flash*2.8;
	vec3 far_street = district(sky,(pane+ray*62.)/2.9+wet+vec2(18.5,1.),13.);
	vec3 street = district(mix(far_street,sky,.37),(pane+ray*19.)/2.8+wet+vec2(5.4,1.),27.);
	EMISSION = street + moonlight_color*(.013+mask*(.105+.92*sky_flash));
	ROUGHNESS = mix(0.24 + condensation * 0.42, 0.04, mask);
	METALLIC = 0.05;
	float coverage = clamp(glass_tint.a + .22 + condensation * 0.18 + mask * 0.22, 0.35, 0.92);
	EMISSION *= coverage;
	ALBEDO *= .16;
	NORMAL_MAP = normalize(vec3(offset.x * 4.0 + 0.5, offset.y * 4.0 + 0.5, 1.0));
	NORMAL_MAP_DEPTH = 0.8;
}
