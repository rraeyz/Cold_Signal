shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;
#include "window_drops.gdshaderinc"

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
}
