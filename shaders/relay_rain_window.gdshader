shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;
#include "window_drops.gdshaderinc"

// Both north panes share a continuous view of the reservoir.
// The east port stays transparent for the walkable mast and photo anomaly.
varying vec3 pane_world;
varying float north;
void vertex() {
	pane_world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	north = MODEL_MATRIX[2].z;
}

vec3 reservoir(vec2 ray) {
	vec2 p = pane_world.xy + ray*54.;
	float ridge = 6. + sin(p.x*.145)*2.8 + sin(p.x*.41)*.87 + sin(p.x*1.27)*.21;
	vec3 fog = vec3(.19,.31,.46) * clamp(1.-ray.y,.28,1.4);
	fog += sky_flash*vec3(.48,.69,.9);
	vec3 scene = mix(vec3(.065,.125,.18)+sky_flash*.16,fog,smoothstep(ridge-.21,ridge+.21,p.y));
	float shore = -1.7+.37*sin(.29*p.x);
	float lake = 1.-smoothstep(shore-.08,shore+.08,p.y);
	float ripple = hash21(floor(p*vec2(.35,4.)));
	scene = mix(scene, vec3(.073,.16,.22)*(.67+.43*ripple)+sky_flash*.32,lake);
	float lamp = mod(p.x+2.,5.)-2.5;
	float row = hash21(vec2(floor((p.x+2.)/5.),7.));
	float halo = exp(-length(vec2(lamp,p.y-shore-.19))*2.1);
	float reflection = lake*exp(-abs(lamp)*2.9+(p.y-shore)*.43)*ripple;
	scene += vec3(1.,.45,.12)*(halo+.74*reflection)*step(.28,row);
	vec2 q = pane_world.xy + ray*13.;
	float trunk = floor(q.x/.83);
	float tip = -1.9+.12*abs(q.x)+hash21(vec2(trunk,5.))*2.4;
	float dy = tip-q.y;
	float dx = abs(fract(q.x/.83)-.5);
	float crown = dy*(.21+.076*fract(dy*4.3)) - dx;
	float pine = smoothstep(-.05,.05,crown);
	return mix(scene,vec3(.009,.029,.041),pine);
}

void fragment() {
	float t = TIME * rain_speed;
	vec3 near_drop = rain_layer(UV, t, rain_density);
	vec3 mist = rain_layer(UV * 1.37 + vec2(.31,.19), t * 1.25, rain_density * 1.35);
	float wet = clamp((near_drop.z + mist.z*.65)*rain_intensity,0.,1.);
	float edge = smoothstep(.28,.51,max(abs(UV.x-.5),abs(UV.y-.5)));
	vec2 offset = (near_drop.xy+mist.xy*.6)*normal_strength;
	NORMAL_MAP = normalize(vec3(offset*4.+.5,1.));
	ALBEDO = glass_tint.rgb*.19;
	ROUGHNESS = mix(.26+condensation*.36,.054,wet);
	EMISSION = moonlight_color*(.052+wet*.23+edge*.043+sky_flash*1.38);
	ALPHA = clamp(.23+wet*.43+edge*condensation+sky_flash*.29,0.,.94);
	if (north > .5) {
		vec3 dir = pane_world-CAMERA_POSITION_WORLD;
		EMISSION += reservoir(dir.xy/max(.22,-dir.z)+offset*.16);
		ALPHA = .97;
	}
}
