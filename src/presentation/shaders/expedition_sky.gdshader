shader_type sky;

uniform float daylight = 1.0;
uniform float sunset = 0.0;
uniform float cloud_cover = 0.3;
uniform vec3 sun_direction = vec3(-0.5,0.6,-0.5);
uniform vec3 moon_direction = vec3(0.5,0.6,0.5);
uniform vec2 wind_direction = vec2(1.0,0.0);
uniform float wind_strength = 0.3;
// The view supplies bounded saved-clock updates. Built-in TIME would force a
// fresh radiance cubemap every rendered frame, even while the game is paused.
uniform float cloud_phase = 0.0;

float hash21(vec2 p) {
	p = fract(p*vec2(123.34,456.21));
	p += dot(p,p+45.32);
	return fract(p.x*p.y);
}
float noise(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),mix(hash21(i+vec2(0,1)),hash21(i+vec2(1,1)),f.x),f.y);
}
void sky() {
	vec3 direction = normalize(EYEDIR);
	vec3 rim = mix(vec3(0.065,0.095,0.14),vec3(0.53,0.62,0.67),daylight);
	rim = mix(rim,vec3(0.67,0.40,0.25),sunset*0.55);
	// The lower hemisphere already replaced the entire sky result. Resolve it
	// first so its discarded cloud, star and disc calculations are unnecessary.
	if (direction.y < 0.0) {
		COLOR = mix(rim,vec3(0.06,0.075,0.065),smoothstep(0.0,0.35,-direction.y));
	} else {
		float horizon = pow(1.0-clamp(direction.y,0.0,1.0),3.0);
		vec3 zenith = mix(vec3(0.012,0.022,0.043),vec3(0.16,0.29,0.43),daylight);
		vec3 color = mix(zenith,rim,horizon);
		float sunlight = pow(max(dot(direction,sun_direction),0.0),10.0);
		color += vec3(0.35,0.25,0.12)*sunlight*daylight*(1.0-cloud_cover*0.8);
		float disc = smoothstep(0.99945,0.99980,dot(direction,sun_direction));
		color += vec3(1.3,1.05,0.72)*disc*daylight*(1.0-cloud_cover);
		float moon = smoothstep(0.99955,0.99980,dot(direction,moon_direction));
		color += vec3(0.56,0.65,0.72)*moon*(1.0-daylight)*(1.0-cloud_cover*0.85);
		vec2 cloud_uv = direction.xz/max(direction.y+0.15,0.12)*1.8;
		cloud_uv += wind_direction*cloud_phase*(0.004+wind_strength*0.006);
		float clouds = noise(cloud_uv)*0.58+noise(cloud_uv*2.2+13.1)*0.28+noise(cloud_uv*5.0)*0.14;
		float layer = smoothstep(0.72-cloud_cover*0.48,0.87-cloud_cover*0.48,clouds);
		layer *= smoothstep(-0.03,0.16,direction.y);
		vec3 cloud_color = mix(vec3(0.055,0.075,0.105),vec3(0.70,0.73,0.72),daylight);
		cloud_color *= 0.72+clouds*0.28;
		color = mix(color,cloud_color,layer*0.9);
		float stars = step(0.9985,hash21(floor(direction.xz/max(direction.y,0.1)*420.0)));
		color += vec3(0.42,0.49,0.58)*stars*(1.0-daylight)*(1.0-layer)*smoothstep(0.0,0.2,direction.y);
		COLOR = color;
	}
}
