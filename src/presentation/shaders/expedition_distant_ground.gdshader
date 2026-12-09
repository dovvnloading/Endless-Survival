shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform float water_level = -0.15;
uniform float ground_wetness = 0.0;
// Distant counterpart of expedition_ground: identical material families,
// separate shader so discard never disables early depth for the nearby ground.
uniform vec2 closer_terrain_min = vec2(-384.0);
uniform vec2 closer_terrain_max = vec2(448.0);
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
	// Compute derivatives for the complete quad before clipping its near edge.
	float footprint = max(length(dFdx(p)),length(dFdy(p)));
	if (p.x >= closer_terrain_min.x && p.x <= closer_terrain_max.x && p.y >= closer_terrain_min.y && p.y <= closer_terrain_max.y) {
		discard;
	}
	// Fade detail before its wavelength falls below the pixel footprint. MSAA
	// cannot filter a procedural material's interior high-frequency pattern.
	float broad = noise(p*0.075)*0.65 + noise(p*0.35)*0.35;
	float detail_weight = 1.0-smoothstep(0.25,0.85,footprint*2.2);
	float grain = 0.5;
	// Derivatives stay outside this branch. Fully filtered detail contributes
	// exactly its neutral value; partial blends retain the original noise.
	if (detail_weight > 0.0) {
		grain = mix(0.5,noise(p*2.2),detail_weight);
	}
	float slope = smoothstep(0.14,0.43,1.0-world_normal.y);
	vec3 earth = mix(vec3(0.115,0.137,0.088),vec3(0.25,0.245,0.157),broad);
	vec3 strata = mix(vec3(0.14,0.159,0.157),vec3(0.235,0.245,0.22),broad);
	// District material families blend over real distances. The original basin
	// keeps its established palette; the outer country has legible mineral and
	// vegetation differences without abrupt square biome seams.
	float outer = smoothstep(256.0, 360.0, max(abs(p.x), abs(p.y)));
	float east = smoothstep(-90.0, 90.0, p.x);
	float south = smoothstep(-90.0, 90.0, p.y);
	vec3 ash_soil = mix(vec3(0.17,0.185,0.145),vec3(0.30,0.31,0.25),broad);
	vec3 glass_soil = mix(vec3(0.20,0.245,0.245),vec3(0.40,0.43,0.37),broad);
	vec3 reed_soil = mix(vec3(0.10,0.15,0.105),vec3(0.27,0.28,0.17),broad);
	vec3 basalt_soil = mix(vec3(0.16,0.145,0.12),vec3(0.30,0.265,0.21),broad);
	earth = mix(earth,mix(mix(ash_soil,glass_soil,east),mix(basalt_soil,reed_soil,east),south),outer);
	vec3 north_stone = mix(vec3(0.21,0.225,0.225),vec3(0.36,0.39,0.37),east);
	vec3 south_stone = mix(vec3(0.18,0.19,0.195),vec3(0.25,0.27,0.235),east);
	strata = mix(strata,mix(north_stone,south_stone,south)*mix(0.80,1.12,broad),outer);
	// Large mineral patches carry the rock face; regular contour stripes read
	// as a rendering artifact at the exploration camera's grazing angles.
	if (slope > 0.0) {
		strata *= mix(0.94,1.03,noise(p*0.13+world_position.y*0.17));
	}
	vec3 surface = mix(earth,strata,slope);
	float trail = trail_mask * (1.0-slope) * mix(0.90,1.0,grain);
	surface = mix(surface,vec3(0.235,0.206,0.147),trail*0.72);
	float salt = (1.0-smoothstep(0.02,0.30,abs(world_position.y-1.38))) * smoothstep(0.35,0.78,grain);
	surface = mix(surface,vec3(0.32,0.33,0.27),salt*0.28);
	float wet = max(ground_wetness*0.8,1.0-smoothstep(water_level+0.04,water_level+0.38,world_position.y));
	surface *= mix(1.0,0.63,wet);
	ALBEDO = surface*mix(0.96,1.04,grain);
	ROUGHNESS = mix(mix(0.88,0.97,grain),0.35,wet);
	SPECULAR = 0.34;
}
