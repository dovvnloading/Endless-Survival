shader_type spatial;
render_mode cull_disabled;
varying vec3 point;
float hash31(vec3 p) { return fract(sin(dot(p,vec3(12.9898,78.233,54.53)))*43758.5453); }
void vertex() { point=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment() {
	float strata = sin(point.y*15.0+sin(point.x*0.3)*2.0)*0.5+0.5;
	float breakup = hash31(floor(point*7.0));
	ALBEDO=mix(vec3(0.045,0.06,0.065),vec3(0.12,0.135,0.13),strata*0.33+breakup*0.22);
	ROUGHNESS=0.88;
	SPECULAR=0.24;
}
