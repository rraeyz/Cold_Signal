shader_type spatial;
varying vec3 wall;
void vertex(){
	wall = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}
float grain(vec2 p){
	vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float stain(vec2 uv){
	vec2 f=fract(uv), p=floor(uv);
	f=f*f*(3.-2.*f);
	return mix(mix(grain(p),grain(p+vec2(1,0)),f.x),mix(grain(p+vec2(0,1)),grain(p+1.),f.x),f.y);
}
void fragment(){
	vec2 p=vec2(wall.x+wall.z-2.34,wall.y);
	vec2 tiles=p/vec2(.118,.236);
	vec2 cell=floor(tiles);
	vec2 loc=fract(tiles)-.5;
	vec2 edge=(.5-abs(loc))*vec2(1.,2.);
	float dist=min(edge.x,edge.y);
	float worn=stain(p*9.)*.48+stain(p*38.)*.32+stain(p*160.)*.2;
	float bevel=smoothstep(.008,.053,dist+worn*.012);
	vec3 glaze=mix(vec3(.021,.121,.118),vec3(.073,.283,.229),grain(cell));
	if(cell.y==5.){
		float diamond=abs(loc.x)+abs(loc.y*2.);
		glaze=mix(vec3(.009,.024,.028),vec3(.51,.38,.17),1.-smoothstep(.023,.045,abs(diamond-.43)));
	}
	float grime=smoothstep(.2,.58,worn)*smoothstep(.02,.5,p.y);
	vec3 clay=mix(vec3(.032,.029,.025),vec3(.23,.19,.14),worn);
	float cover=smoothstep(.009,.02,dist)*smoothstep(.19,.31,worn);
	ALBEDO=mix(clay,glaze*(.4+worn),cover)*(.52+.48*grime);
	ROUGHNESS=mix(.87,.28+worn*.26,cover);
	vec2 slope=sign(loc)*step(edge,vec2(dist+.001))*(1.-bevel);
	NORMAL_MAP=vec3(.5+.27*slope.x,.5-.27*slope.y,1.);
}
