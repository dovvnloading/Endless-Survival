shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform float water_level = -0.15;
uniform float rain_wetness = 0.0;
varying vec3 world_position;
varying vec3 world_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1,0)), f.x), mix(hash21(i + vec2(0,1)), hash21(i + vec2(1,1)), f.x), f.y);
}
void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
	vec2 p = world_position.xz;
	float broad = noise(p * 0.19) * 0.60 + noise(p * 0.73) * 0.27 + noise(p * 3.2) * 0.13;
	float grain = noise(p * 5.0);
	vec3 soil = mix(vec3(0.073,0.082,0.066), vec3(0.158,0.165,0.121), smoothstep(0.25,0.78,broad));
	vec3 shale = mix(vec3(0.10,0.125,0.125),vec3(0.19,0.20,0.17),broad);
	float stone = smoothstep(0.10,0.30,1.0-world_normal.y);
	soil = mix(soil,shale,stone * 0.85);
	float path_a = abs(p.x + 4.5 + p.y * 0.16);
	float path_b = abs(p.y + 1.7 - p.x * 0.12);
	float path = (1.0-smoothstep(0.3,1.1,min(path_a,path_b))) * (1.0-stone);
	soil = mix(soil,vec3(0.125,0.104,0.072),path * 0.48);
	float wet = max(rain_wetness,1.0-smoothstep(water_level+0.05,water_level+0.38,world_position.y));
	soil *= mix(1.0,0.64,wet);
	float salt = (1.0-smoothstep(0.02,0.10,abs(world_position.y-1.38))) * smoothstep(0.67,0.88,noise(p*5.3));
	ALBEDO = mix(soil,vec3(0.23,0.25,0.21),salt*0.18) * mix(0.94,1.04,grain);
	ROUGHNESS = mix(0.91,0.40,wet);
	SPECULAR = 0.28;
}
