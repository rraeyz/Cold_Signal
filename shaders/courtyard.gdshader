shader_type spatial;
render_mode unshaded;
#include "window_drops.gdshaderinc"
uniform sampler2D view_photo : source_color, filter_linear_mipmap;
uniform vec3 wash : source_color = vec3(.6,.78,.96);
uniform float strength = 1.;
varying vec3 eye;
void vertex(){
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD,1.)).xyz - VERTEX;
}
void fragment(){
	vec2 d = UV-.5;
	float clock = TIME*.46;
	vec3 r = rain_layer(UV,clock,11.) + rain_layer(UV+.3,clock*1.45,20.)*.5;
	vec2 parallax = eye.xy / max(length(eye),.1) * vec2(-.13,.11);
	vec2 uv = .5 + d * vec2(.69,.83) + parallax + r.xy*.22;
	vec3 sky = texture(view_photo,uv).rgb*wash*strength;
	float rim = smoothstep(.32,.51,max(abs(d.x),abs(d.y)));
	vec3 haze = vec3(.044,.104,.163)*(.7+rim*.43+r.z*.94);
	vec2 arch = vec2(d.x*2.,(d.y+.202)*3.53);
	ALBEDO = (sky*(1.-.49*rim)+haze)* (d.y<-.202 && length(arch)>1. ? .084:1.);
}
