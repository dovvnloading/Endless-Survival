shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 shallow_color : source_color = vec3(0.18,0.245,0.22);
uniform vec3 deep_color : source_color = vec3(0.045,0.115,0.13);
uniform sampler2D terrain_height : filter_linear, repeat_disable;
varying vec3 world_position;

void vertex() { world_position = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz; }
void fragment() {
	vec2 p = world_position.xz;
	float ripples = sin(p.x*5.0+p.y*3.1+TIME*0.55)*0.45 + sin(p.x*9.0-p.y*6.0+TIME*0.31)*0.22;
	vec2 uv = ((p-vec2(-54.0,-48.0))/vec2(108.0,96.0)*vec2(216.0,192.0)+0.5)/vec2(217.0,193.0);
	float depth = max(world_position.y-texture(terrain_height,uv).r,0.0);
	float depth_mix = 1.0-exp(-depth*4.0);
	ALBEDO = mix(shallow_color,deep_color,depth_mix) + vec3(0.0008)*ripples;
	NORMAL_MAP = vec3(0.5+cos(p.x*5.0+p.y*3.1+TIME*0.55)*0.025,0.5+cos(p.y*6.0-p.x*9.0-TIME*0.31)*0.018,1.0);
	NORMAL_MAP_DEPTH = 0.40;
	ROUGHNESS = mix(0.40,0.15,depth_mix);
	METALLIC = 0.0;
	SPECULAR = 0.45;
}
