shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D terrain_height : filter_nearest, repeat_disable;
uniform vec2 chunk_origin = vec2(0.0);
uniform float chunk_size = 64.0;
uniform float wind_strength = 0.4;
uniform vec2 wind_direction = vec2(1.0,0.0);
uniform float rain = 0.0;
varying vec3 world_position;

void vertex() { world_position = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz; }
void fragment() {
	vec2 p = world_position.xz;
	vec2 local = clamp((p-chunk_origin)/chunk_size*64.0,vec2(0.0),vec2(63.99999));
	ivec2 cell = ivec2(floor(local));
	vec2 fraction = fract(local);
	float a = texelFetch(terrain_height,cell,0).r;
	float b = texelFetch(terrain_height,cell+ivec2(1,0),0).r;
	float c = texelFetch(terrain_height,cell+ivec2(0,1),0).r;
	float d = texelFetch(terrain_height,cell+ivec2(1,1),0).r;
	float ground = fraction.x+fraction.y <= 1.0 ? a+(b-a)*fraction.x+(c-a)*fraction.y : d+(c-d)*(1.0-fraction.x)+(b-d)*(1.0-fraction.y);
	float depth = world_position.y-ground;
	if (depth < 0.0) { discard; }
	float wave_a = dot(p,wind_direction)*4.2 + TIME*(0.75+wind_strength);
	float wave_b = p.x*7.4-p.y*6.0-TIME*0.65;
	float ripple = sin(wave_a)*0.6+sin(wave_b)*0.3;
	float absorption = 1.0-exp(-max(depth,0.0)*2.5);
	vec3 shallow = vec3(0.22,0.29,0.24);
	vec3 deep = vec3(0.045,0.12,0.135);
	float edge = (1.0-smoothstep(0.03,0.17,depth)) * (0.25+0.75*smoothstep(0.05,0.9,ripple));
	ALBEDO = mix(mix(shallow,deep,absorption),vec3(0.39,0.44,0.36),edge*0.38);
	NORMAL_MAP = vec3(0.5+cos(wave_a)*(0.025+wind_strength*0.035),0.5+cos(wave_b)*0.025,1.0);
	NORMAL_MAP_DEPTH = 0.5+wind_strength*0.35;
	ROUGHNESS = mix(0.34,0.17,absorption)+rain*0.10;
	SPECULAR = 0.48;
}
