shader_type spatial;
// Metre coordinates continue through the short slabs above each doorway.
uniform sampler2D weather : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D plaster : source_color, hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D paper : source_color, hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform int building;
varying vec3 p;
varying vec3 n;

void vertex(){
	p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	n = (MODEL_MATRIX * vec4(NORMAL,0.)).xyz;
}

float shade(vec2 id) {
	return fract(52.982*fract(dot(id,vec2(.0671,.00584))))-.5;
}

// Faded block-printed palmettes. Offset alternate rows by half a repeat.
float palmette(vec2 u) {
	u *= vec2(2.13,1.73);
	u.x += .5*mod(floor(u.y),2.);
	vec2 q = fract(u)-.5;
	q.x = abs(q.x);
	float stem = abs(q.x-.24*sin((q.y+.5)*3.14159));
	float band = 1.-smoothstep(.009,.019,stem);
	vec2 leaf = vec2(q.x-.095*sin((q.y+.35)*5.),q.y+.01);
	float petal = 1.-smoothstep(.91,1.,length(leaf*vec2(17.,4.9)));
	float filigree = abs(length((q-vec2(.31,.01))*vec2(1.,.71))-.132);
	return max(max(petal,band),1.-smoothstep(.006,.014,filigree));
}

void fragment(){
	vec2 side = p.xz + n.xz*.12;
	bool ground = abs(n.y)>.5;
	bool command = building==0 && side.y>5.;
	bool apartment = building==0 && side.x< -1. && side.y<5. && side.y> -7.;
	bool mill = building==2 || (building==0 && side.x>9. && !command);
	bool wood = apartment || building==3;
	vec2 uv = ground ? p.xz : vec2(abs(n.x)>.5 ? p.z : p.x,p.y);
	vec3 a = texture(weather, uv*.39).rgb-.5;
	vec3 b = texture(weather, uv*2.1).rgb-.5;
	vec3 c = texture(weather, uv*vec2(1.48,.135)).rgb-.5;
	vec3 lime = texture(plaster,uv*.43).rgb;
	float h = p.y+.014*a.g+.006*b.r;
	float wear = a.r*.68+b.r*.36+c.r*.47;
	float aging = smoothstep(.22,.5,wear+.16*abs(h-1.5));
	vec3 enamel = command ? vec3(.048,.106,.156) : vec3(.044,.178,.163);
	vec3 color = vec3(.58,.529,.388);
	float gloss = .0;
	vec2 bump = b.gb*.06;
	if (ground) {
		vec2 grid = uv*2.5;
		float id = shade(floor(grid));
		vec2 join = .5-abs(fract(grid)-.5);
		float mosaic = mod(dot(floor(grid),vec2(1.)),2.);
		float face = smoothstep(.001,.013,min(join.x,join.y)+.005*b.b);
		color = mix(vec3(.34,.319,.254),enamel*1.23,mosaic);
		if (command) {
			float line = abs(p.z-9.);
			color = mix(vec3(.105,.172,.176),vec3(.411,.352,.243),step(1.16,line));
			color *= .91+.32*lime+.21*b.g;
			float edge = abs(line-1.16);
			if (edge<.119) {color = vec3(.031,.049,.051);}
			if ((edge<.032 || abs(edge-.107)<.009) && wear<.31) {color = vec3(.84,.515,.139);}
			if (line<.44 && abs(fract((p.x+line)*.45)-.5)<.029 && wear<.14) {
				color = vec3(.51,.433,.257);
			}
		} else if (mill) {
			vec2 axis = vec2(uv.x+uv.y,uv.x-uv.y)*10.;
			vec2 tread = abs(fract(axis)-.5);
			if (mod(dot(floor(axis),vec2(1.)),2.)>.5) {tread=tread.yx;}
			float fade = 1.-smoothstep(1.6,4.7,length(VERTEX));
			float ridge = (1.-smoothstep(.72,1.,length(tread*vec2(2.6,8.))))*fade;
			color = mix(vec3(.124,.161,.166),vec3(.321,.143,.057),smoothstep(.08,.39,wear));
			color *= .92+.23*lime+.39*ridge;
			bump += vec2(.08,-.125)*ridge;
			float line = abs(p.x-(building==0?12.:0.));
			if (abs(line-1.08)<.065 && wear<.25) {color = vec3(.69,.41,.083);}
			if (length(join-.061)<.024) {color *= .33;}
		} else if (building==3) {
			color = vec3(.26,.173,.091)*(.71+.41*lime);
		}
		color *= (.54+.46*face)*(.86+.22*id);
		gloss = face*(.42+.5*smoothstep(.06,.26,a.g+b.g*.16));
		bump += sign(fract(grid)-.5)*.095*(1.-smoothstep(vec2(.0),vec2(.023),join));
	} else if (wood) {
		color = texture(paper,uv*.52).rgb*(apartment ? vec3(1.12,.96,.78):vec3(.94,.66,.51));
		if (h>=1.12 && apartment) {
			float motif = palmette(uv+a.rg*.009);
			color *= mix(vec3(.73,.91,.81),vec3(.37,.415,.275),motif*(.77+.32*c.r));
			gloss = .11+motif*.21;
			if (h>2.67) {
				color *= vec3(.59,.34,.23);
				if (abs(h-2.708)<.009 || abs(h-2.77)<.018) {color = vec3(.55,.32,.095);}
			}
		}
		if (h<1.12) {
			float stile = abs(fract(uv.x*1.85)-.5);
			float border = min(.46-stile,min(h-.17,1.01-h));
			color = vec3(.211,.082,.029)*(.91+c.g*.7+.11*sin(uv.x*164.+c.r*6.));
			color *= .48+.39*smoothstep(.0,.032,abs(border))+.33*step(.042,border);
			if(abs(h-1.073)<.009 || abs(border-.032)<.005) {color = vec3(.62,.34,.095);}
			gloss = .64;
		}
	} else if (mill) {
		vec2 plate = fract(uv*vec2(1.09,.68));
		vec2 dist = .5-abs(plate-.5);
		color = mix(vec3(.086,.107,.118),vec3(.31,.283,.223),step(1.42,h));
		if (abs(h-1.31)<.08 && wear<.24) {
			color = mix(vec3(.04),vec3(.76,.352,.043),step(.5,fract((uv.x-h*.72)*3.1)));
		}
		color *= .36+.64*smoothstep(.0,.009,min(dist.x,dist.y));
		if(length(dist-vec2(.035,.024))<.009) {color=vec3(.48,.435,.38);}
		gloss = .53;
	} else {
		color *= (.59+lime*.74);
		if (h<1.36) {
			vec2 grid = uv*vec2(3.125,6.25);
			grid.x += mod(floor(grid.y),2.)*.5;
			vec2 dist = (.5-abs(fract(grid)-.5))*vec2(2.,1.);
			float face = smoothstep(.007,.033,min(dist.x,dist.y)+b.b*.012);
			float id = shade(floor(grid));
			color = mix(vec3(.245,.217,.161),enamel*(1.+id*.36),face);
			bump += sign(fract(grid)-.5)*.19*(1.-smoothstep(vec2(.008),vec2(.062),dist));
			gloss = face*.84;
			if(h>1.268){color=enamel*.42;}
			if(abs(h-1.3)<.012 || abs(h-1.236)<.011) {color=vec3(.66,.515,.258);}
		}
	}
	if (!ground && (h<.127 || h>2.914)) {color=vec3(.046,.042,.033);}
	if (!ground) {
		color = mix(color,vec3(.147,.082,.038)*(.52+lime),aging*.84);
		color *= .47+.53*smoothstep(.0,.42,min(h,3.04-h));
		bump += a.bg*aging*.21;
	}
	ALBEDO = color*clamp(.92+a.r*.49+b.g*.36+c.b*.21,.3,1.33);
	ROUGHNESS = .88-gloss*.76;
	NORMAL_MAP = vec3(.5+bump,1.);
}
