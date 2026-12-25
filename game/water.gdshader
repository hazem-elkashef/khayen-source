shader_type spatial;
render_mode unshaded, shadows_disabled, ambient_light_disabled;
uniform sampler2D n1: filter_linear_mipmap, repeat_enable;
varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	vec2 p=wp.xz;
	vec2 s=texture(n1,p*.17+vec2(TIME*.018,TIME*.006)).xy+texture(n1,p*vec2(.31,.43)+vec2(-TIME*.012,TIME*.022)).xy-1.;
	vec3 col=mix(vec3(.006,.026,.042),vec3(.035,.085,.135),clamp(.30+s.y*1.1,0.,1.));
	float g=max(s.x+s.y*.8-.42,0.); col+=vec3(.55,.68,.85)*g*g*3.5;
	vec2 e=max(abs(p)-vec2(20.1,8.),0.); col+=vec3(.55,.24,.07)*max(1.-dot(e,e)*.18,0.)*(.05+.35*max(s.x,0.));
	ALBEDO=col;
}
