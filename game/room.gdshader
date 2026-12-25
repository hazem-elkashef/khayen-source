shader_type spatial;
render_mode unshaded, shadows_disabled, ambient_light_disabled, fog_disabled;
uniform sampler2D baked: filter_linear_mipmap;
uniform vec4 eye=vec4(0.,0.,99.,0.); // x, z, radius
varying vec2 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz; }
void fragment(){
	vec3 c=texture(baked,UV).rgb; float d=distance(wp,eye.xy);
	ALBEDO=c*c*(1.-.88*smoothstep(eye.z*.72,eye.z*1.04,d));
}
