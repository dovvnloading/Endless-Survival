shader_type spatial;
render_mode cull_disabled, diffuse_burley;

uniform vec2 wind_direction = vec2(1.0,0.0);
uniform float wind_strength = 0.3;
uniform float ground_wetness = 0.0;
uniform float blade_height = 0.55;
uniform vec3 root_color = vec3(0.15,0.19,0.105);
uniform vec3 tip_color = vec3(0.34,0.35,0.19);
varying float height_factor;
void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	height_factor = clamp(VERTEX.y/blade_height,0.0,1.0);
	float gust = sin(dot(world.xz,vec2(0.28,0.13))+TIME*1.7);
	float flutter = sin(dot(world.xz,vec2(1.6,1.2))+TIME*4.2);
	VERTEX.xz += wind_direction*(gust*0.12+flutter*0.025)*height_factor*wind_strength;
}
void fragment() {
	ALBEDO = mix(root_color,tip_color,height_factor)*mix(1.0,0.72,ground_wetness);
	ROUGHNESS = 0.92;
	SPECULAR = 0.18;
}
