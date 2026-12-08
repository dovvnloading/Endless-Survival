shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform float water_level = -0.15;
uniform float ground_wetness = 0.0;
varying vec3 world_position;
varying vec3 world_normal;
varying float trail_mask;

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
	trail_mask = COLOR.r;
}
void fragment() {
	vec2 p = world_position.xz;
	float broad = noise(p*0.075)*0.65 + noise(p*0.35)*0.35;
	float grain = noise(p*3.8);
	float slope = smoothstep(0.14,0.43,1.0-world_normal.y);
	vec3 earth = mix(vec3(0.115,0.137,0.088),vec3(0.25,0.245,0.157),broad);
	vec3 strata = mix(vec3(0.14,0.159,0.157),vec3(0.235,0.245,0.22),broad);
	strata *= 0.93 + 0.07*sin(world_position.y*8.0 + noise(p*0.07)*4.0);
	vec3 surface = mix(earth,strata,slope);
	float trail = trail_mask * (1.0-slope) * mix(0.90,1.0,grain);
	surface = mix(surface,vec3(0.235,0.206,0.147),trail*0.72);
	float salt = (1.0-smoothstep(0.02,0.30,abs(world_position.y-1.38))) * smoothstep(0.35,0.78,grain);
	surface = mix(surface,vec3(0.39,0.40,0.31),salt*0.48);
	float wet = max(ground_wetness*0.8,1.0-smoothstep(water_level+0.04,water_level+0.38,world_position.y));
	surface *= mix(1.0,0.63,wet);
	ALBEDO = surface*mix(0.93,1.05,grain);
	ROUGHNESS = mix(0.94,0.35,wet);
	SPECULAR = 0.34;
}
