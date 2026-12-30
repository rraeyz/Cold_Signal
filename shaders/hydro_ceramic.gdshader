shader_type spatial;
uniform sampler2D weather : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 heat_origin = vec3(-3.35,0.,-.65);
uniform bool plinth = false;
varying vec3 local;
varying vec2 tile;

void vertex() {
	local = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz - heat_origin;
	tile = abs(NORMAL.y)>.5 ? local.zx : vec2(abs(NORMAL.x)>.5 ? local.z : local.x, local.y);
}

void fragment() {
	vec2 grid = tile / .15;
	vec2 cell = floor(grid);
	vec2 f = fract(grid);
	vec2 edge = .5-abs(f-.5);
	float joint = min(edge.x,edge.y);
	vec3 n = texture(weather,tile*.52).rgb-.5;
	vec3 fine = texture(weather,tile*2.7).rgb-.5;
	float variation = fract(52.982*fract(dot(cell,vec2(.0671,.00584))))-.5;
	float h = local.y;
	// A hot column rises from the tray, widening until the lintel.
	float rise = max(0.,h-.72);
	float lateral = abs(tile.x+.05*sin(rise*5.)+.13*n.r);
	float width = .14+.24*rise+.23*smoothstep(1.25,1.6,rise);
	float heat = 1.-smoothstep(width*.45,width+.23,lateral);
	heat *= smoothstep(.49,.82,h)*(1.-smoothstep(2.24,2.27,h));
	if (plinth) {
		heat = 1.-smoothstep(.08,.51,length(local.xz)+(.72-h)*.64);
	}
	heat += n.r*.41+fine.r*.21+n.g*.12;
	float chips = smoothstep(.59,.74,heat*.47+fine.r*.5+n.g*.63+variation*.34);
	float glaze = smoothstep(.009,.038,joint+n.g*.017-chips*.29);
	vec3 enamel = mix(vec3(.103,.215,.195),vec3(.54,.515,.40),step(8.,cell.y));
	if (cell.y == 7. || cell.y == 15.) { enamel = vec3(.034,.082,.073); }
	if (plinth) { enamel = vec3(.2,.223,.177); }
	vec3 base = mix(vec3(.098,.08,.054),enamel,glaze);
	base *= clamp(.88+variation*.28+n.r*.36+fine.g*.26+n.b*.29,.23,1.3);
	base = mix(base,vec3(.126,.052,.019),smoothstep(.12,.62,heat)*.83);
	float burn = smoothstep(.33,.93,heat);
	ALBEDO = mix(base,vec3(.012,.009,.007)*(1.+fine.g*.64+n.b*.55),burn);
	ROUGHNESS = mix(.84,.27+n.r*.15,glaze*(1.-burn));
	vec2 slope = sign(f-.5)*(1.-smoothstep(vec2(.012),vec2(.055),edge))*.24;
	NORMAL_MAP = vec3(.5+slope+fine.gb*(.035+.12*burn+.25*chips),1.);
}
