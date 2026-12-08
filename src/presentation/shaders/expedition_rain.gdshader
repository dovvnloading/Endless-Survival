shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform float rain_intensity = 0.0;
uniform vec2 wind_direction = vec2(1.0,0.0);
uniform float wind_strength = 0.3;
void vertex() {
	float phase = mod(TIME*13.0+COLOR.r*18.0,18.0);
	VERTEX.y += 14.0-phase;
	VERTEX.xz += wind_direction*(phase-9.0)*wind_strength*0.30;
}
void fragment() {
	float edge = smoothstep(0.0,0.25,UV.x)*(1.0-smoothstep(0.75,1.0,UV.x));
	ALBEDO = vec3(0.61,0.70,0.75);
	ALPHA = 0.24*edge*sin(UV.y*PI)*rain_intensity;
}
