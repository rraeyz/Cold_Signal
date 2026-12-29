shader_type spatial;
render_mode depth_draw_opaque, cull_back, specular_schlick_ggx;

#include "window_drops.gdshaderinc"

// Project the street at two distances behind the pane. Movement shifts
// the nearest roofline faster than the misty blocks across the water.
varying vec3 local_eye;
uniform bool courtyard = false;
varying vec3 pane_world;
void vertex(){
	pane_world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	local_eye = (inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz-VERTEX;
}
vec3 district(vec3 fog, vec2 p, float seed, float blur) {
	float block = floor(p.x / 4.5);
	float roof = floor(hash21(vec2(block, seed)) * 5.0) - 1.5;
	float level = p.y - roof;
	// Soft foggy skyline silhouette instead of a razor-sharp block edge.
	float wall = 1.0 - smoothstep(-0.28, 0.28, level);

	vec2 cell = floor(p);
	vec2 bay = fract(p) - 0.5;
	float light = hash21(cell + vec2(seed, 3.0));
	float jitter_x = (hash21(cell + vec2(seed, 11.0)) - 0.5) * 0.28;
	float jitter_y = (hash21(cell + vec2(seed, 19.0)) - 0.5) * 0.22;
	vec2 d = bay - vec2(jitter_x, jitter_y);

	// Soft circular out-of-focus bokeh disc + wet glass halo (no sharp square blocks).
	float radius = length(d * vec2(1.15, 1.35));
	float active = smoothstep(0.76, 0.90, light);
	float bokeh = (1.0 - smoothstep(0.06, 0.22 + blur * 0.16, radius)) * active * 0.58;
	float halo = exp(-dot(d, d) * mix(16.0, 7.5, blur)) * active * 0.34;

	vec3 lamp_col = mix(vec3(0.32, 0.54, 0.72), vec3(0.95, 0.52, 0.20), smoothstep(0.84, 0.94, light));
	vec3 facade = vec3(0.008, 0.016, 0.028) + vec3(0.007, 0.011, 0.017) * hash21(vec2(block, 1.0));
	return mix(fog, facade + (bokeh + halo) * lamp_col, wall);
}

// Across the service courtyard. Project each plane from the player's eye,
// sharing the same horizontal origin across both tall living-room windows.
float under(float d, float width) {
	return 1. - smoothstep(-width, width, d);
}

vec3 tenement(vec3 sky, vec2 p, float aa) {
	vec2 bay = p/vec2(2.45,3.05);
	vec2 id = floor(bay);
	vec2 q = fract(bay)-.5;
	vec2 d = abs(q);
	float roof = 1. + floor(2.5*hash21(vec2(floor(id.x/4.),12.)));
	float lit = hash21(id + vec2(41.,7.));
	vec3 stucco = vec3(.027,.054,.071) * (.67+.36*hash21(vec2(id.x,5.)));
	stucco *= .62+.38*smoothstep(-.5,-.28,q.y);
	float lintel = under(max(d.x-.373,abs(q.y-.262)-.021), aa);
	float recess = under(max(d.x-.325,d.y-.236),aa);
	float pane = under(max(d.x-.30,d.y-.219),aa);
	float mullions = under(min(abs(d.x-.105)-.012,abs(q.y-.087)-.016),aa);
	float curtain = smoothstep(.07,.23,d.x+.046*sin(id.y+q.y*6.));
	float folds = .8+.15*sin(61.*q.x+3.*q.y);
	vec3 light = mix(vec3(.21,.47,.59),vec3(1.,.53,.195),step(.82,lit));
	vec3 window = mix(vec3(.023,.059,.084),light*folds,step(.673,lit));
	window *= 1.-.68*curtain;
	window *= 1.-.88*mullions;
	vec3 wall = mix(stucco + lintel*vec3(.035,.05,.066),vec3(.006,.014,.022),recess);
	wall = mix(wall,window,pane);
	wall += light*.19*exp(-dot(q,q)*10.)*step(.673,lit);
	wall += sky_flash*vec3(.22,.29,.41)*(1.-recess);
	return mix(sky, mix(wall,sky,.14),under(bay.y-roof,aa));
}

vec3 outside(vec2 ray, vec2 wet, vec3 sky) {
	vec2 origin = vec2(pane_world.x+pane_world.z,pane_world.y);
	vec2 slope = ray + wet*.14;
	vec2 far_p = (origin+slope*67.)/3.1;
	vec3 haze = district(sky,far_p+vec2(9.,-.5),19.,.85);
	vec2 mid = origin+slope*16. + vec2(1.32,0.);
	vec3 street = tenement(mix(haze,sky,.52),mid,clamp(fwidth(mid.x)*.18,.005,.065));
	// Two drooping insulated lines and an overhead junction pole.
	vec2 near = origin+slope*4.2;
	float u = mod(near.x+7.,14.)-7.;
	float h = near.y-1.87-.017*u*u;
	float cable = min(abs(h)-.011,abs(h+.09+.003*u*u)-.009);
	cable = min(cable,abs(abs(u)-6.91)-.055);
	street = mix(street,vec3(.007,.013,.019),under(cable,max(.004,fwidth(h)*.6)));
	return street;
}

// Basement sightline across the fenced boiler yard.
uniform bool ward_yard = false;
vec3 boiler_yard(vec2 ray, vec2 wet, vec3 sky) {
	vec2 origin = vec2(pane_world.x+pane_world.z,pane_world.y);
	vec2 slope = ray + wet*.09;
	vec2 p = origin+slope*19.;
	vec3 haze = mix(sky,vec3(.24,.36,.43),.29);
	float stack = abs(p.x-3.8)-(.68-.034*p.y);
	float chimney = under(max(stack,p.y-8.),.06);
	vec3 scene = mix(haze,vec3(.044,.063,.069),chimney);
	scene += vec3(.96,.088,.013)*exp(-length(p-vec2(3.8,8.15))*3.1);
	float roof = 3.45-.21*abs(mod(p.x+1.,6.)-3.);
	float mill = under(p.y-roof,.05);
	vec2 sash = vec2(mod(p.x+.32,1.6)-.8,p.y-1.88);
	float open_window = under(max(abs(sash.x)-.59,abs(sash.y)-.76),.035);
	float grid = under(min(abs(sash.x),abs(abs(sash.y)-.29))-.023,.022);
	float light = hash21(vec2(floor((p.x+.32)/1.6),8.));
	vec3 lamp = mix(vec3(.025,.049,.062),vec3(.89,.39,.12),step(.53, light));
	vec3 brick = vec3(.067,.085,.094)*(.8+.24*hash21(floor(p*vec2(3.,9.))));
	brick += sky_flash*vec3(.19,.31,.42);
	scene = mix(scene,mix(brick,lamp,open_window*(1.-grid)),mill);
	vec2 fence = origin+slope*3.6;
	vec2 wire = fract(vec2(fence.x+fence.y,fence.x-fence.y)*4.8)-.5;
	float mesh = min(abs(wire.x),abs(wire.y));
	float aa = clamp(fwidth(fence.x)*4.8,.01,.26);
	float steel = under(mesh-.022,aa)*.57*under(fence.y-1.61,.012);
	steel = max(steel,under(abs(fence.y-1.61)-.025,.012));
	return mix(scene,vec3(.011,.026,.034),steel);
}

void fragment() {
	float t = TIME * rain_speed;
	vec3 r1 = rain_layer(UV, t, rain_density);
	vec3 r2 = rain_layer(UV * 1.37 + vec2(0.31, 0.19), t * 1.25, rain_density * 1.35);

	float mask = clamp((r1.z + r2.z * 0.65) * rain_intensity, 0.0, 1.0);
	vec2 offset = (r1.xy + r2.xy * 0.6) * normal_strength;

	// Subtle night moonlight streaks through wet glass.
	float street_glow = smoothstep(0.0, 1.0, 1.0 - UV.y) * 0.18 + mask * 0.22;
	ALBEDO = mix(glass_tint.rgb, moonlight_color * 0.45, street_glow);
	vec2 ray = -local_eye.xy / max(0.28, local_eye.z);
	vec2 pane = (UV - 0.5) * vec2(2.6, -2.2);
	vec2 wet = offset * 2.2 + vec2(mask * 0.003);
	vec3 sky = vec3(0.097, 0.198, 0.307) * clamp(1.0 - ray.y * 0.75, 0.32, 1.45);
	sky += vec3(0.61, 0.78, 1.0) * sky_flash * 2.8;
	vec3 street;
	if (ward_yard) {
		street = boiler_yard(ray,wet,sky);
	} else if (courtyard) {
		street = outside(ray,wet,sky);
	} else {
		vec3 far_street = district(sky, (pane + ray * 42.0) * 0.55 + wet + vec2(18.5, 1.2), 13.0, 0.85);
		street = district(mix(far_street, sky, 0.45), (pane + ray * 16.0) * 0.65 + wet + vec2(5.4, 0.8), 27.0, 0.55 + condensation * 0.35);
	}
	EMISSION = street + moonlight_color * (0.013 + mask * (0.105 + 0.92 * sky_flash));
	ROUGHNESS = mix(0.24 + condensation * 0.42, 0.04, mask);
	METALLIC = 0.05;
	float coverage = clamp(glass_tint.a + 0.22 + condensation * 0.18 + mask * 0.22, 0.35, 0.92);
	EMISSION *= coverage;
	ALBEDO *= 0.16;
	NORMAL_MAP = normalize(vec3(offset.x * 4.0 + 0.5, offset.y * 4.0 + 0.5, 1.0));
	NORMAL_MAP_DEPTH = 0.8;
}
