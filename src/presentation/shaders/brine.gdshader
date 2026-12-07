shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 shallow_color : source_color = vec3(0.16,0.27,0.26);
uniform vec3 deep_color : source_color = vec3(0.055,0.12,0.14);
varying vec3 world_position;

void vertex() { world_position = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz; }
void fragment() {
	vec2 p = world_position.xz;
	float ripples = sin(p.x*5.0+p.y*3.1+TIME*0.55)*0.45 + sin(p.x*9.0-p.y*6.0+TIME*0.31)*0.22;
	float broad = sin(p.x*0.37+p.y*0.11+sin(p.y*0.22));
	ALBEDO = mix(deep_color,shallow_color,0.38+broad*0.16) + vec3(0.0015)*ripples;
	NORMAL_MAP = vec3(0.5+cos(p.x*5.0+p.y*3.1+TIME*0.55)*0.025,0.5+cos(p.y*6.0-p.x*9.0-TIME*0.31)*0.018,1.0);
	NORMAL_MAP_DEPTH = 0.4;
	ROUGHNESS = 0.24;
	METALLIC = 0.25;
	SPECULAR = 0.7;
}
