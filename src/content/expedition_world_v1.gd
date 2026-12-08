extends RefCounted
## The authored Rill Basin. All coordinates are metres; persistent positions use mm.
## The one-metre triangle surface is shared by traversal and detailed rendering.
const FoundingWorld = preload("res://src/content/world_definition.gd")
const CONTENT_ID := "rill-basin-expedition-v1"
const BOUND := 256.0
const CHUNK_SIZE := 64.0
const START_POSITION := Vector2(-4.0, 6.0)
const MAX_WADING_MM := 420
const MAX_SLOPE := 0.90
const SITES := {
	"shelter": {"name": "Witness Nine", "position": [-8.0, -2.0], "description": "A public refuge. The damaged catchment still leads to a sealed cistern.", "action": "rest"},
	"mast": {"name": "Sounding mast", "position": [2.0, -2.0], "description": "Pressure marks and weather tables record a country measured in hours.", "action": "survey"},
	"cargo": {"name": "Stranded cargo", "position": [8.0, 8.0], "description": "A recent survey tally hangs above the brine line. Fittings remain inside.", "action": "salvage"},
	"reeds": {"name": "Salt reed bed", "position": [4.0, 12.0], "description": "Pale stems grow along the mineral shore. Roots and binding fibres can be gathered here.", "action": "forage"},
	"ridge": {"name": "Cairn Ridge", "position": [-98.0, -84.0], "description": "Three stone witnesses overlook the old crossing. Their high-water marks disagree.", "action": "discover"},
	"relay": {"name": "North Relay", "position": [88.0, -110.0], "description": "The answering station is silent. A maintained signal mast remains above the floodplain.", "action": "discover"},
	"marsh": {"name": "White Saltmarsh", "position": [88.0, 116.0], "description": "Mineral reeds shelter a survey cache on a low shelf. Returning before a rise matters.", "action": "discover"},
	"quarry": {"name": "Old Quarry", "position": [-142.0, 96.0], "description": "Worked basalt and abandoned haul stones reveal where the basin was opened by hand.", "action": "discover"}
}
## Readable route corridors are kept free of solid scatter, not forced movement paths.
const ROUTES := [
	[[-4.0, 6.0], [-12.0, 20.0], [-35.0, 26.0], [-60.0, -28.0], [-101.0, -78.0], [-98.0, -84.0]],
	[[-4.0, 6.0], [-12.0, 3.0], [-13.0, -10.0], [-2.0, -18.0], [0.0, -54.0], [38.0, -54.0], [88.0, -110.0]],
	[[-4.0, 6.0], [-10.0, 10.0], [-10.0, 40.0], [0.0, 62.0], [48.0, 62.0], [88.0, 116.0]],
	[[-4.0, 6.0], [-68.0, 52.0], [-126.0, 82.0], [-142.0, 88.0], [-142.0, 96.0]]
]
## Solid centre/radius pairs are also the authoritative visual placement list.
const LANDMARK_ROCKS := [
	{"x": -21.0, "z": -13.0, "id": "rock_01", "scale": 1.2, "yaw": 0.3, "radius": 1.65},
	{"x": 17.0, "z": -15.0, "id": "rock_02", "scale": 0.9, "yaw": -0.3, "radius": 1.8},
	{"x": -101.5, "z": -86.5, "id": "rock_01", "scale": 1.5, "yaw": 0.6, "radius": 2.1},
	{"x": -96.0, "z": -88.0, "id": "rock_02", "scale": 1.25, "yaw": 2.0, "radius": 2.4},
	{"x": -94.0, "z": -81.0, "id": "rock_03", "scale": 1.8, "yaw": 1.0, "radius": 1.8},
	{"x": -149.0, "z": 100.0, "id": "rock_02", "scale": 2.2, "yaw": 0.2, "radius": 4.2},
	{"x": -146.0, "z": 90.0, "id": "rock_01", "scale": 2.0, "yaw": 1.1, "radius": 2.8},
	{"x": -135.0, "z": 94.0, "id": "rock_02", "scale": 2.0, "yaw": 0.2, "radius": 3.8}
]
static var _scenery_cache: Dictionary = {}
## Cargo models are offset from the interaction anchor. Their original local
## footprint is1.25×2.90m; use the rotated rectangle instead of a centre sphere.
const CARGO_PROPS := [
	{"position": Vector2(8.0, 10.7), "yaw": -0.3},
	{"position": Vector2(88.0, 118.5), "yaw": 0.5}
]

static func height_m(x: float, z: float) -> float:
	## Match the exact triangle diagonal emitted by expedition_terrain.gd. This
	## avoids a smooth analytic collision surface diverging from a coarse mesh.
	var ix: float = floor(x)
	var iz: float = floor(z)
	var u: float = x - ix
	var v: float = z - iz
	if u + v <= 1.0:
		var a: float = _field(ix, iz)
		return a + (_field(ix + 1.0, iz) - a) * u + (_field(ix, iz + 1.0) - a) * v
	var b: float = _field(ix + 1.0, iz + 1.0)
	return b + (_field(ix, iz + 1.0) - b) * (1.0 - u) + (_field(ix + 1.0, iz) - b) * (1.0 - v)

static func _field(x: float, z: float) -> float:
	var distance: float = Vector2(x, z).length()
	if distance <= 32.0:
		return FoundingWorld.height_m(x, z)
	var channel: float = 10.0 + sin(z * 0.017) * 15.0 + sin(z * 0.041) * 5.0
	var western_ridge: float = 20.0 * exp(-pow((x + 123.0) / 62.0, 2.0))
	western_ridge *= 0.72 + 0.28 * cos((z + 66.0) * 0.013)
	var eastern_hills: float = 14.0 * exp(-pow((x - 122.0) / 78.0, 2.0))
	eastern_hills *= 0.65 + 0.35 * cos((z + 110.0) * 0.014)
	var h: float = 1.9 + western_ridge + eastern_hills
	h += 1.0 * sin(x * 0.033 + z * 0.011) + 0.7 * cos(z * 0.037 - x * 0.012)
	h += 0.18 * sin(x * 0.20 + z * 0.09) + 0.09 * cos(z * 0.23)
	var channel_cut: float = exp(-pow((x - channel) / 9.0, 2.0))
	h -= (3.9 + eastern_hills * 0.4) * channel_cut
	## A wider saline shelf; low routes remain exposed while upland routes stay open.
	var marsh: float = exp(-pow((x - 86.0) / 43.0, 2.0) - pow((z - 116.0) / 44.0, 2.0))
	h = lerpf(h, 0.75 + 0.22 * sin(x * 0.12) * cos(z * 0.09), marsh * 0.95)
	var quarry: float = exp(-pow((x + 142.0) / 20.0, 4.0) - pow((z - 96.0) / 19.0, 4.0))
	h -= quarry * 4.5
	## Two authored raised crossings carry the eastern exploration routes. They
	## use the same terrain surface as the channel, not invisible collision bridges.
	for crossing_z in [-54.0, 62.0]:
		var crossing: float = (1.0 - smoothstep(3.0, 9.0, absf(z - crossing_z))) * (1.0 - smoothstep(9.0, 22.0, absf(x - channel)))
		h = lerpf(h, maxf(h, 1.85), crossing)
	## A legible escarpment beyond the survey extent, not additional playable land.
	h += smoothstep(202.0, 280.0, maxf(absf(x), absf(z))) * 30.0
	var blend: float = smoothstep(32.0, 70.0, distance)
	return lerpf(FoundingWorld.height_m(x, z), h, blend)

static func height_mm_at(x_mm: int, z_mm: int) -> int:
	return int(round(height_m(float(x_mm) / 1000.0, float(z_mm) / 1000.0) * 1000.0))

static func normal_at(x: float, z: float) -> Vector3:
	return Vector3(height_m(x - 0.5, z) - height_m(x + 0.5, z), 1.0, height_m(x, z - 0.5) - height_m(x, z + 0.5)).normalized()

static func site_position(id: String) -> Vector3:
	var p: Array = SITES[id].position
	return Vector3(float(p[0]), height_m(float(p[0]), float(p[1])), float(p[1]))

static func nearest_site(position: Vector3, max_distance: float = 3.2) -> String:
	var nearest: String = ""
	var distance: float = max_distance
	for id in SITES:
		var target: Vector3 = site_position(id)
		var separation: float = Vector2(target.x - position.x, target.z - position.z).length()
		if separation <= distance and at_site(position, id, max_distance):
			distance = separation
			nearest = id
	return nearest

static func at_site(position: Vector3, id: String, radius: float = 3.2) -> bool:
	if not SITES.has(id):
		return false
	var target: Vector3 = site_position(id)
	var start := Vector2(position.x, position.z)
	var end := Vector2(target.x, target.z)
	if start.distance_to(end) > radius:
		return false
	## A nearby work point cannot be used through the gauge-house or a large rock.
	for index in range(1, 8):
		var point: Vector2 = start.lerp(end, float(index) / 8.0)
		if not can_stand(int(round(point.x * 1000.0)), int(round(point.y * 1000.0)), 0):
			return false
	return true

static func can_stand(x_mm: int, z_mm: int, radius_mm: int = 350) -> bool:
	var point := Vector2(float(x_mm) / 1000.0, float(z_mm) / 1000.0)
	var radius: float = float(radius_mm) / 1000.0
	if absf(point.x) + radius > BOUND or absf(point.y) + radius > BOUND:
		return false
	## The sealed gauge-house is a refuge at its porch, not an enterable interior.
	if _circle_rectangle(point, radius, Rect2(-11.10, -8.30, 6.20, 5.70)):
		return false
	for rock in LANDMARK_ROCKS:
		if point.distance_squared_to(Vector2(rock.x, rock.z)) < pow(float(rock.radius) + radius, 2.0):
			return false
	## Mast columns and survey caches have small physical footprints. Their work
	## points sit beside those models so arriving at the marker remains possible.
	for prop in CARGO_PROPS:
		var local: Vector2 = (point - prop.position).rotated(float(prop.yaw))
		if _circle_rectangle(local, radius, Rect2(-0.65, -1.85, 1.25, 2.90)):
			return false
	for obstacle in [Vector3(2.0, -3.1, 0.45), Vector3(88.0, -112.0, 0.60), Vector3(-101.5, -87.5, 0.70), Vector3(-99.0, -87.5, 0.70), Vector3(-96.5, -87.5, 0.70)]:
		if point.distance_squared_to(Vector2(obstacle.x, obstacle.y)) < pow(obstacle.z + radius, 2.0):
			return false
	var chunk := Vector2i(floori(point.x / CHUNK_SIZE), floori(point.y / CHUNK_SIZE))
	for z in range(chunk.y - 1, chunk.y + 2):
		for x in range(chunk.x - 1, chunk.x + 2):
			for item in scenery_in_chunk(Vector2i(x, z)):
				if point.distance_squared_to(Vector2(item.x, item.z)) < pow(float(item.radius) + radius, 2.0):
					return false
	return true

static func can_step(from: Vector2, to: Vector2, water_mm: int) -> bool:
	var length: float = from.distance_to(to)
	if length > 2.0:
		return false # A tick is a swept local move, never a teleport request.
	var old_height: float = height_m(from.x, from.y)
	var old_depth: float = float(water_mm) / 1000.0 - old_height
	var starting_depth: float = old_depth
	var sample_count: int = maxi(1, ceili(length / 0.18))
	var samples: Array[float] = _segment_breakpoints(from, to)
	for i in range(1, sample_count):
		samples.append(float(i) / float(sample_count))
	samples.sort()
	var previous: Vector2 = from
	for t in samples:
		if t <= 0.0:
			continue
		var p: Vector2 = from.lerp(to, t)
		if previous.distance_squared_to(p) < 0.0000000001:
			continue
		if not can_stand(roundi(p.x * 1000.0), roundi(p.y * 1000.0)):
			return false
		var height: float = height_m(p.x, p.y)
		var local_length: float = previous.distance_to(p)
		if local_length > 0.0001 and absf(height - old_height) > local_length * MAX_SLOPE + 0.002:
			return false
		var depth: float = float(water_mm) / 1000.0 - height
		if depth > float(MAX_WADING_MM) / 1000.0 and (old_depth <= float(MAX_WADING_MM) / 1000.0 or depth > old_depth + 0.00001):
			return false
		old_height = height
		old_depth = depth
		previous = p
	## Above wading depth, the complete step must make progress toward shallower
	## ground. Do not demand a millimetre of gain at every arbitrarily tiny
	## triangle-edge interval: that would trap an otherwise valid escape.
	return old_depth <= float(MAX_WADING_MM) / 1000.0 or old_depth < starting_depth - 0.00001

static func solid_height_m(x: float, z: float) -> float:
	## Conservative camera clearance envelopes, using the same physical prop
	## records as traversal. These are not an independently authored collision map.
	var point := Vector2(x, z)
	var ceiling: float = height_m(x, z)
	if Rect2(-11.45, -8.45, 6.90, 6.10).has_point(point):
		ceiling = maxf(ceiling, height_m(-8.0, -6.0) + 4.55)
	for rock in LANDMARK_ROCKS:
		if point.distance_squared_to(Vector2(rock.x, rock.z)) <= pow(float(rock.radius), 2):
			ceiling = maxf(ceiling, height_m(rock.x, rock.z) + _model_height(rock.id) * float(rock.scale))
	for prop in CARGO_PROPS:
		var local: Vector2 = (point - prop.position).rotated(float(prop.yaw))
		if Rect2(-0.65, -1.85, 1.25, 2.90).has_point(local):
			ceiling = maxf(ceiling, height_m(prop.position.x, prop.position.y) + 1.12)
	for prop in [Vector4(2.0, -3.1, 0.96, 4.16), Vector4(88.0, -112.0, 1.2, 5.2)]:
		if point.distance_squared_to(Vector2(prop.x, prop.y)) <= prop.z * prop.z:
			ceiling = maxf(ceiling, height_m(prop.x, prop.y) + prop.w)
	var chunk := Vector2i(floori(x / CHUNK_SIZE), floori(z / CHUNK_SIZE))
	for cz in range(chunk.y - 1, chunk.y + 2):
		for cx in range(chunk.x - 1, chunk.x + 2):
			for item in scenery_in_chunk(Vector2i(cx, cz)):
				if point.distance_squared_to(Vector2(item.x, item.z)) <= pow(float(item.radius), 2):
					ceiling = maxf(ceiling, height_m(item.x, item.z) + _model_height(item.id) * float(item.scale))
	return ceiling

static func _model_height(id: String) -> float:
	return {"dead_ash": 4.98, "rock_01": 1.39, "rock_02": 1.72, "rock_03": 0.64}.get(id, 1.0)

static func maximum_depth_mm(from: Vector2, to: Vector2, water_mm: int) -> int:
	## A segment through the shared piecewise-linear grid reaches height extrema
	## at endpoints or crossings of the x, z and x+z integer triangle boundaries.
	var deepest: int = -1000000
	for t in _segment_breakpoints(from, to):
		var point: Vector2 = from.lerp(to, t)
		deepest = maxi(deepest, water_mm - roundi(height_m(point.x, point.y) * 1000.0))
	return deepest

static func _segment_breakpoints(from: Vector2, to: Vector2) -> Array[float]:
	var samples: Array[float] = [0.0, 1.0]
	for axis in range(3):
		var a: float = from.x if axis == 0 else (from.y if axis == 1 else from.x + from.y)
		var b: float = to.x if axis == 0 else (to.y if axis == 1 else to.x + to.y)
		if absf(b - a) < 0.0000001:
			continue
		for boundary in range(ceili(minf(a, b)), floori(maxf(a, b)) + 1):
			var t: float = (float(boundary) - a) / (b - a)
			if t > 0.0 and t < 1.0:
				samples.append(t)
	return samples

static func route_distance(x: float, z: float) -> float:
	var point := Vector2(x, z)
	var distance: float = 10000.0
	for route in ROUTES:
		for i in range(route.size() - 1):
			var a := Vector2(route[i][0], route[i][1])
			var b := Vector2(route[i + 1][0], route[i + 1][1])
			var t: float = clampf((point - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
			distance = minf(distance, point.distance_to(a.lerp(b, t)))
	return distance

static func scenery_in_chunk(chunk: Vector2i) -> Array:
	if _scenery_cache.has(chunk):
		return _scenery_cache[chunk]
	var result: Array = []
	if chunk.x < -4 or chunk.x > 3 or chunk.y < -4 or chunk.y > 3:
		return result
	for i in range(19):
		var x: float = (float(chunk.x) + _hash(chunk.x, chunk.y, i * 5 + 1)) * CHUNK_SIZE
		var z: float = (float(chunk.y) + _hash(chunk.x, chunk.y, i * 5 + 2)) * CHUNK_SIZE
		if near_site(x, z, 8.0) or route_distance(x, z) < 3.2 or height_m(x, z) < 1.7:
			continue
		if x > -12.0 and x < 16.0 and z > -14.0 and z < 20.0:
			continue
		var size: float = 0.7 + _hash(chunk.x, chunk.y, i * 5 + 3) * 0.7
		var tree: bool = i % 3 == 0 and height_m(x, z) > 2.0
		var model: String = "dead_ash" if tree else "rock_%02d" % (i % 3 + 1)
		var radius: float = 0.27 * size if tree else (1.25 if i % 3 == 0 else (1.85 if i % 3 == 1 else 0.90)) * size
		result.append({"id": model, "x": x, "z": z, "yaw": _hash(chunk.x, chunk.y, i * 5 + 4) * TAU, "scale": size, "radius": radius})
	_scenery_cache[chunk] = result
	return result

static func near_site(x: float, z: float, radius: float) -> bool:
	for site in SITES.values():
		if Vector2(x - float(site.position[0]), z - float(site.position[1])).length() < radius:
			return true
	return false

static func _hash(x: int, z: int, salt: int) -> float:
	var value: int = posmod(x * 73856093 + z * 19349663 + salt * 83492791 + 90173, 2147483647)
	value = (value * 48271) % 2147483647
	return float(value) / 2147483647.0

static func _circle_rectangle(point: Vector2, radius: float, rectangle: Rect2) -> bool:
	var nearest := Vector2(clampf(point.x, rectangle.position.x, rectangle.end.x), clampf(point.y, rectangle.position.y, rectangle.end.y))
	return point.distance_squared_to(nearest) <= radius * radius
