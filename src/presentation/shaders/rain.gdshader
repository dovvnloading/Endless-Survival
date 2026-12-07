shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

void vertex() {
	float fall = 10.0-mod(TIME*11.0+COLOR.r*10.0,10.0);
	VERTEX.y += fall;
}

void fragment() {
	float edge = smoothstep(0.0,0.25,UV.x)*(1.0-smoothstep(0.75,1.0,UV.x));
	float taper = sin(UV.y*PI);
	ALBEDO = vec3(0.57,0.68,0.72);
	ALPHA = 0.12*edge*taper;
}
