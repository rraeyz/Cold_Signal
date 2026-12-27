shader_type spatial;
render_mode cull_disabled;
// Repeated hooked diamonds laid out on the weft, with worn runs down the center.
float thread(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
void fragment(){
	vec2 size=vec2(2.42,1.68);
	vec2 p=(UV-.5)*size;
	vec2 st=floor(p*174.)/174.;
	vec2 edge=size*.5-abs(st);
	float d=min(edge.x,edge.y);
	vec3 indigo=vec3(.019,.029,.042);
	vec3 madder=vec3(.205,.038,.026);
	vec3 flax=vec3(.49,.31,.135);
	vec3 moss=vec3(.048,.106,.086);
	vec3 yarn=madder;
	if(d<.174){
		float a=abs(fract((edge.x<edge.y?st.y:st.x)*7.)-.5);
		float b=abs(d-.09)*7.;
		yarn=indigo;
		if(a+b<.41){yarn=a+b<.21?madder:flax;}
		if(abs(b-.48)<.04||abs(b-.56)<.02){yarn=flax;}
	}else{
		vec2 cell=abs(fract(st/vec2(.657,.42)+.5)-.5);
		float r=cell.x+cell.y;
		if(r<.46){yarn=flax;}
		if(r<.405){yarn=indigo;}
		if(r<.31){yarn=moss;}
		if(r<.18){yarn=flax;}
		if(r<.093){yarn=madder;}
		if(abs(cell.x-cell.y)<.043&&r<.53&&r>.2){yarn=indigo;}
	}
	float fiber=thread(floor(p*vec2(440.,730.)));
	float fading=.5+.5*sin(st.y*5.+st.x*2.2);
	ALBEDO=mix(yarn,vec3(.19,.12,.081),fading*.27)*(.58+.56*fiber);
	ROUGHNESS=.94;
	NORMAL_MAP=vec3(.5,.5+.1*(fiber-.5),1.);
}
