shader_type spatial;
render_mode unshaded;
varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
float h(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5); }
void fragment(){
	vec2 p=wp.xy; vec3 c=mix(vec3(.05,.10,.17),vec3(.012,.028,.07),smoothstep(1.1,2.2,p.y));
	vec2 g=floor(p*26.); vec2 q=fract(p*26.)-.5; c+=step(.955,h(g))*smoothstep(.16,.0,length(q))*vec3(.8,.9,1.);
	float m=length(p-vec2(3.32,1.93)); c+=vec3(.95,.93,.82)*smoothstep(.125,.112,m)+vec3(.25,.33,.45)*exp(-m*4.);
	float bank=1.22+.035*sin(p.x*3.)+.02*sin(p.x*11.); c=mix(vec3(.008,.014,.02),c,smoothstep(bank,bank+.01,p.y));
	ALBEDO=c;
}
