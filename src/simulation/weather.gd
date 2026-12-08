extends RefCounted
## Seeded regional weather fronts. A pure sample of saved game time and seed;
## no wall clock, scene nodes or cosmetic random stream can alter the weather.
## These profiles are game tuning, not a physical climate or fluid simulation.

const FRONT_MINUTES := 120
const PROFILES := [
	{"kind": "clear", "name": "Clearing skies", "rain": 0.0, "cloud": 0.18, "fog": 0.0014, "wind_mps": 2.5, "temperature_c": 13.0},
	{"kind": "overcast", "name": "Low overcast", "rain": 0.0, "cloud": 0.78, "fog": 0.0030, "wind_mps": 5.0, "temperature_c": 10.0},
	{"kind": "rain", "name": "Coastal rain", "rain": 0.70, "cloud": 0.92, "fog": 0.0050, "wind_mps": 7.0, "temperature_c": 8.0},
	{"kind": "storm", "name": "Squall front", "rain": 1.0, "cloud": 1.0, "fog": 0.0070, "wind_mps": 12.0, "temperature_c": 6.0},
	{"kind": "fog", "name": "Basin mist", "rain": 0.0, "cloud": 0.56, "fog": 0.0090, "wind_mps": 1.6, "temperature_c": 9.0},
]

static func sample(minute: float, seed_value: int) -> Dictionary:
	var safe_minute: float = maxf(0.0, minute)
	var front: int = int(floor(safe_minute / float(FRONT_MINUTES)))
	var phase: float = fposmod(safe_minute, float(FRONT_MINUTES)) / float(FRONT_MINUTES)
	var weight: float = smoothstep(0.0, 1.0, phase)
	var left: Dictionary = PROFILES[_profile(front, seed_value)]
	var right: Dictionary = PROFILES[_profile(front + 1, seed_value)]
	var prevailing: Dictionary = right if weight >= 0.5 else left
	var result: Dictionary = {"kind": prevailing.kind, "name": prevailing.name}
	for key in ["rain", "cloud", "fog", "wind_mps", "temperature_c"]:
		result[key] = lerpf(float(left[key]), float(right[key]), weight)
	var angle_a: float = float(_hash(front, seed_value) % 3600) / 3600.0 * TAU
	var angle_b: float = float(_hash(front + 1, seed_value) % 3600) / 3600.0 * TAU
	result.wind_angle = lerp_angle(angle_a, angle_b, weight)
	## Temperature follows one continuous local solar cycle in addition to fronts.
	var hour: float = fposmod(970.0 + safe_minute, 1440.0) / 60.0
	result.temperature_c += 2.5 * cos((hour - 14.0) * TAU / 24.0)
	return result

static func _profile(front: int, seed_value: int) -> int:
	## All seeds begin in readable daylight. Subsequent fronts are seed-specific.
	if front == 0:
		return 0
	return _hash(front, seed_value) % PROFILES.size()

static func _hash(front: int, seed_value: int) -> int:
	var mixed: int = posmod(seed_value + (front + 1) * 104729, 2147483647)
	return int((mixed * 48271) % 2147483647)
