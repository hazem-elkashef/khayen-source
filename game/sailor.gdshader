shader_type spatial;
render_mode unshaded, shadows_disabled, ambient_light_disabled, fog_disabled;
// Every sailor on the boat is one draw call. The walk is read from a texture, light from a small grid.
uniform sampler2D wp: filter_nearest, repeat_disable; uniform sampler2D wn: filter_nearest, repeat_disable;
uniform sampler2D grid: filter_linear, repeat_disable;
uniform int rows=5; uniform bool walk=true;
varying vec3 lit; varying vec3 col; varying vec2 sm;
void vertex(){
	vec4 k=INSTANCE_CUSTOM; vec4 m=CUSTOM0; vec3 n=NORMAL; vec3 tint=COLOR.rgb;
	if(walk){
		int x=VERTEX_ID&511; int y=VERTEX_ID>>9; float f=fract(k.x)*16.; int f0=int(f)&15; int f1=(f0+1)&15;
		vec3 w=mix(texelFetch(wp,ivec2(x,f0*rows+y),0).xyz,texelFetch(wp,ivec2(x,f1*rows+y),0).xyz,fract(f));
		vec3 q=mix(texelFetch(wp,ivec2(x,16*rows+y),0).xyz,texelFetch(wp,ivec2(x,17*rows+y),0).xyz,k.w);
		VERTEX=mix(q,w,k.y); n=mix(texelFetch(wn,ivec2(x,16*rows+y),0).xyz,texelFetch(wn,ivec2(x,f0*rows+y),0).xyz,k.y)*2.-1.;
		if(k.z>.5&&m.a>.12&&m.a<.37) VERTEX=vec3(0.,1.6,0.);
	}
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; n=normalize((MODEL_MATRIX*vec4(n,0.0)).xyz);
	vec3 g=textureLod(grid,vec2((p.x+21.)/42.,(p.z+9.)/18.),0.).rgb; g=g*g*2.;
	lit=(g+.10)*(.40+.66*max(dot(n,vec3(-.30,.74,.60)),0.)+.16*max(n.z,0.))*3.1;
	col=pow(m.rgb,vec3(2.2)); if(m.a<.37) col=tint*(.35+.65*clamp(m.r*1.15,0.,1.));
	sm=vec2(UV.y*13.,(m.a>.4&&m.a<.6)?1.:0.);
	if(sm.y>.5) col=vec3(pow(m.r,2.2));
}
void fragment(){
	vec3 c=col; if(sm.y>.5) c*=mix(vec3(.055,.09,.17),vec3(.62,.56,.45),smoothstep(.38,.46,abs(fract(sm.x)-.5)*1.7));
	vec3 o=c*lit; ALBEDO=o/(1.+max(o.r,max(o.g,o.b))*.4);
}
