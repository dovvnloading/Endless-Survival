extends RefCounted
## The authored Rill Basin. All coordinates are metres; persistent positions use mm.
## The one-metre triangle surface is shared by traversal and detailed rendering.
const FoundingWorld = preload("res://src/content/world_definition.gd")
const Atlas = preload("res://src/content/expedition_atlas.gd")
const PreviousRegion = preload("res://src/content/expedition_world_v1.gd")
const CONTENT_ID := Atlas.CONTENT_ID
const BOUND := Atlas.BOUND
const CHUNK_SIZE := 64.0
const START_POSITION := Vector2(-4.0, 6.0)
const MAX_WADING_MM := 420
const MAX_SLOPE := 0.90
const MAX_SCENERY_CACHE := 96
const MAX_HEIGHT_CACHE := 131072
const SITES := Atlas.SITES
const ROUTES := Atlas.ROUTES
static var _height_cache: Dictionary = {}
static var _height_order: Array[Vector2i] = []
static var _height_cursor := 0
static var _route_chunks: Dictionary = {}
static var _structure_cache: Dictionary = {}
static var _site_pad_heights: Dictionary = {}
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
static var _scenery_order: Array[Vector2i] = []
static var _scenery_cursor := 0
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
	if u == 0.0 and v == 0.0:
		return _field(ix, iz)
	if u + v <= 1.0:
		var a: float = _field(ix, iz)
		return a + (_field(ix + 1.0, iz) - a) * u + (_field(ix, iz + 1.0) - a) * v
	var b: float = _field(ix + 1.0, iz + 1.0)
	return b + (_field(ix, iz + 1.0) - b) * (1.0 - u) + (_field(ix + 1.0, iz) - b) * (1.0 - v)

static func _field(x: float, z: float) -> float:
	## Bounded FIFO vertex cache. Meshes, collision, water and normals repeatedly
	## request the same canonical metre vertices; history never depends on cache.
	var key := Vector2i(roundi(x), roundi(z))
	if _height_cache.has(key):
		return _height_cache[key]
	var height: float = _unleveled_field(x, z)
	if maxf(absf(x), absf(z)) > 256.0:
		for id in SITES:
			var site: Dictionary = SITES[id]
			if site.category not in ["camp", "supply", "survey"]:
				continue
			var point := Vector2(site.position[0], site.position[1])
			var distance: float = Vector2(x, z).distance_to(point)
			if distance > 17.0:
				continue
			if not _site_pad_heights.has(id):
				_site_pad_heights[id] = maxf(2.1, _unleveled_field(point.x, point.y))
			height = lerpf(height, float(_site_pad_heights[id]), 1.0 - smoothstep(8.5, 17.0, distance))
	if _height_order.size() < MAX_HEIGHT_CACHE:
		_height_order.append(key)
	else:
		_height_cache.erase(_height_order[_height_cursor])
		_height_order[_height_cursor] = key
		_height_cursor = (_height_cursor + 1) % MAX_HEIGHT_CACHE
	_height_cache[key] = height
	return height

static func _unleveled_field(x: float, z: float) -> float:
	var extent: float = maxf(absf(x), absf(z))
	if extent >= 352.0:
		return _outer_field(x, z)
	var original: float = _inner_field(x, z)
	## Preserve the complete previously playable terrain for schema-3 migration.
	## Its former boundary rise now forms an internal ridge crossed by the roads.
	if extent <= 256.0:
		return original
	var outside: float = _outer_field(x, z)
	return lerpf(original, outside, smoothstep(256.0, 352.0, extent))

static func _outer_field(x: float, z: float) -> float:
	var ash: float = 18.0 + 26.0 * exp(-pow((x + 555.0) / 230.0, 2.0) - pow((z + 480.0) / 240.0, 2.0))
	ash += 4.5 * sin(x * 0.014 + z * 0.006) + 2.1 * cos(z * 0.023)
	var glass: float = 15.0 + 31.0 * exp(-pow((x - 580.0) / 185.0, 2.0) - pow((z + 570.0) / 195.0, 2.0))
	glass += 3.0 * sin((x + z * 0.45) * 0.023) + 1.5 * cos(z * 0.013)
	var basalt: float = 17.0 + 22.0 * exp(-pow((x + 560.0) / 260.0, 2.0) - pow((z - 510.0) / 245.0, 2.0))
	basalt += 3.2 * sin(x * 0.015 - z * 0.012) + 2.4 * sin(z * 0.032)
	var reed: float = 1.0 + 1.7 * sin(x * 0.012) * cos(z * 0.011)
	reed += 1.2 * sin((x - z) * 0.021) + 2.0 * exp(-pow((x - 600.0) / 85.0, 2.0) - pow((z - 565.0) / 95.0, 2.0))
	var east: float = smoothstep(-130.0, 130.0, x)
	var south: float = smoothstep(-150.0, 150.0, z)
	var height: float = lerpf(lerpf(ash, glass, east), lerpf(basalt, reed, east), south)
	## The wetland's visible embankments are the same height field used by feet
	## and water. There are no invisible bridge collisions or hidden safe paths.
	if x > 0.0 and z > 150.0:
		var corridor: float = 1.0 - smoothstep(3.8, 11.0, route_distance(x, z))
		height = lerpf(height, maxf(height, 2.1), corridor)
	## Outer ridges explain the surveyed boundary in the landscape. Their slope
	## remains continuous and the final capsule limit is still authoritative.
	height += smoothstep(670.0, 815.0, maxf(absf(x), absf(z))) * 48.0
	return height

static func _inner_field(x: float, z: float) -> float:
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
	for id in SITES:
		if SITES[id].category not in ["camp", "supply", "survey"]:
			continue
		var anchor := Vector2(SITES[id].position[0], SITES[id].position[1])
		if point.distance_squared_to(anchor) > 225.0:
			continue
		for part in structure_parts(id):
			if part.get("walk_blocked", true) and _part_intersects(point - anchor, radius, part):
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

static func solid_height_m(x: float, z: float, include_structures: bool = true) -> float:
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
	if include_structures:
		for id in SITES:
			if SITES[id].category not in ["camp", "supply", "survey"]:
				continue
			var anchor := Vector2(SITES[id].position[0], SITES[id].position[1])
			if point.distance_squared_to(anchor) > 225.0:
				continue
			for part in structure_parts(id):
				if _part_intersects(point - anchor, 0.15, part):
					ceiling = maxf(ceiling, height_m(anchor.x, anchor.y) + float(part.get("bottom", 0.0)) + float(part.height))
	var chunk := Vector2i(floori(x / CHUNK_SIZE), floori(z / CHUNK_SIZE))
	for cz in range(chunk.y - 1, chunk.y + 2):
		for cx in range(chunk.x - 1, chunk.x + 2):
			for item in scenery_in_chunk(Vector2i(cx, cz)):
				if point.distance_squared_to(Vector2(item.x, item.z)) <= pow(float(item.radius), 2):
					ceiling = maxf(ceiling, height_m(item.x, item.z) + _model_height(item.id) * float(item.scale))
	return ceiling

static func camera_obstructed(point: Vector3, clearance: float = 0.55) -> bool:
	## The founding props are solid from ground to top. New roofs and elevated
	## beams have actual undersides so a camera may occupy the sheltered volume.
	if point.y < solid_height_m(point.x, point.z, false) + clearance:
		return true
	var flat := Vector2(point.x, point.z)
	for id in SITES:
		if SITES[id].category not in ["camp", "supply", "survey"]:
			continue
		var anchor := Vector2(SITES[id].position[0], SITES[id].position[1])
		if flat.distance_squared_to(anchor) > 225.0:
			continue
		var foundation: float = height_m(anchor.x, anchor.y)
		for part in structure_parts(id):
			if not _part_intersects(flat - anchor, 0.15, part):
				continue
			var bottom: float = foundation + float(part.get("bottom", 0.0))
			var top: float = bottom + float(part.height)
			if point.y >= bottom - clearance and point.y <= top + clearance:
				return true
	return false

static func _model_height(id: String) -> float:
	return {"dead_ash": 4.98, "rock_01": 1.39, "rock_02": 1.72, "rock_03": 0.64}.get(id, 1.0)

static func structure_parts(id: String) -> Array:
	## These physical records drive both solid tests and visible landmark meshes.
	## Roof/beam records clear the feet but still obstruct the camera above them.
	if _structure_cache.has(id):
		return _structure_cache[id]
	var result: Array = []
	if not SITES.has(id):
		return result
	var category: String = SITES[id].category
	if category == "camp":
		for x in [-3.45, 3.45]:
			for z in [-3.45, 3.45]:
				result.append({"shape": "box", "x": x, "z": z, "width": 0.28, "depth": 0.28, "height": 3.6, "material": "wood", "purpose": "post"})
		result.append({"shape": "box", "x": 0.0, "z": -3.55, "width": 7.2, "depth": 0.22, "height": 1.6, "material": "wood", "purpose": "wall"})
		result.append({"shape": "box", "x": 0.0, "z": 0.0, "width": 7.4, "depth": 7.4, "height": 0.35, "bottom": 3.35, "walk_blocked": false, "material": "roof", "purpose": "roof"})
		result.append({"shape": "circle", "x": 4.65, "z": 1.4, "radius": 0.78, "height": 1.95, "material": "iron", "purpose": "cistern"})
	elif category == "supply":
		result.append({"shape": "box", "x": 0.0, "z": -2.5, "width": 2.5, "depth": 1.7, "height": 1.65, "material": "wood", "purpose": "cache"})
	elif id == "ash_crown":
		for needle in [Vector4(-6.8, -3.0, 1.5, 6.7), Vector4(-2.8, -7.4, 1.65, 9.2), Vector4(3.6, -6.8, 1.35, 7.7), Vector4(6.7, -1.8, 1.7, 8.4), Vector4(-6.4, 3.7, 1.3, 5.8)]:
			result.append({"shape": "circle", "x": needle.x, "z": needle.y, "radius": needle.z, "height": needle.w, "material": "basalt", "purpose": "needle"})
	elif id == "glass_spire":
		for point in [Vector2(-3.8, -3.8), Vector2(3.8, -3.8), Vector2(0.0, 4.8)]:
			result.append({"shape": "circle", "x": point.x, "z": point.y, "radius": 1.0, "height": 10.5, "material": "iron", "purpose": "tower_leg"})
		result.append({"shape": "box", "x": 0.0, "z": -1.1, "width": 4.8, "depth": 4.8, "height": 1.0, "bottom": 8.9, "walk_blocked": false, "material": "iron", "purpose": "tower_crown"})
	elif id == "reed_observatory":
		for x in [-4.6, 4.6]:
			result.append({"shape": "box", "x": x, "z": -3.8, "width": 0.8, "depth": 0.8, "height": 6.5, "material": "wood", "purpose": "bell_post"})
		result.append({"shape": "box", "x": 0.0, "z": -3.8, "width": 10.0, "depth": 0.8, "height": 0.65, "bottom": 5.95, "walk_blocked": false, "material": "wood", "purpose": "bell_beam"})
		result.append({"shape": "circle", "x": 0.0, "z": -3.8, "radius": 0.48, "height": 3.0, "material": "iron", "purpose": "gauge"})
	elif id == "basalt_archive":
		for x in [-5.7, 5.7]:
			result.append({"shape": "box", "x": x, "z": -3.2, "width": 1.6, "depth": 1.6, "height": 5.4, "material": "basalt", "purpose": "archive_pier"})
		result.append({"shape": "box", "x": 0.0, "z": -5.8, "width": 10.0, "depth": 0.9, "height": 3.8, "material": "basalt", "purpose": "tablets"})
		result.append({"shape": "box", "x": 0.0, "z": -3.2, "width": 13.0, "depth": 1.9, "height": 1.0, "bottom": 4.8, "walk_blocked": false, "material": "basalt", "purpose": "archive_lintel"})
	_structure_cache[id] = result
	return result

static func _part_intersects(point: Vector2, radius: float, part: Dictionary) -> bool:
	var local: Vector2 = point - Vector2(float(part.x), float(part.z))
	if part.shape == "circle":
		return local.length_squared() <= pow(float(part.radius) + radius, 2.0)
	return _circle_rectangle(local, radius, Rect2(-float(part.width) / 2.0, -float(part.depth) / 2.0, float(part.width), float(part.depth)))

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
	## A spatial trail index answers the <=11m material/scatter/embankment query.
	## A distant point returns a sentinel: this is not a route planner distance.
	if _route_chunks.is_empty():
		_index_routes()
	var point := Vector2(x, z)
	var key := Vector2i(floori(x / CHUNK_SIZE), floori(z / CHUNK_SIZE))
	var distance := 10000.0
	for segment in _route_chunks.get(key, []):
		var a: Vector2 = segment.a
		var delta: Vector2 = segment.delta
		var t: float = clampf((point - a).dot(delta) * float(segment.inverse_length_squared), 0.0, 1.0)
		distance = minf(distance, point.distance_to(a + delta * t))
	return distance

static func _index_routes() -> void:
	for route in ROUTES:
		for i in range(route.size() - 1):
			var a := Vector2(route[i][0], route[i][1])
			var b := Vector2(route[i + 1][0], route[i + 1][1])
			var delta: Vector2 = b - a
			var segment := {"a": a, "delta": delta, "inverse_length_squared": 1.0 / delta.length_squared()}
			for z in range(floori((minf(a.y, b.y) - 12.0) / CHUNK_SIZE), floori((maxf(a.y, b.y) + 12.0) / CHUNK_SIZE) + 1):
				for x in range(floori((minf(a.x, b.x) - 12.0) / CHUNK_SIZE), floori((maxf(a.x, b.x) + 12.0) / CHUNK_SIZE) + 1):
					var key := Vector2i(x, z)
					if not _route_chunks.has(key):
						_route_chunks[key] = []
					_route_chunks[key].append(segment)

static func scenery_in_chunk(chunk: Vector2i) -> Array:
	if _scenery_cache.has(chunk):
		return _scenery_cache[chunk]
	var result: Array = []
	if not playable_chunk(chunk):
		return result
	var original_chunk: bool = chunk.x >= -4 and chunk.x <= 3 and chunk.y >= -4 and chunk.y <= 3
	var population: int = 19 if original_chunk else 30
	for i in range(population):
		var x: float = (float(chunk.x) + _scenery_hash(chunk, i * 5 + 1, original_chunk)) * CHUNK_SIZE
		var z: float = (float(chunk.y) + _scenery_hash(chunk, i * 5 + 2, original_chunk)) * CHUNK_SIZE
		if near_site(x, z, 8.0 if original_chunk else 14.0) or route_distance(x, z) < 3.2 or height_m(x, z) < 1.7:
			continue
		if original_chunk and PreviousRegion.route_distance(x, z) < 3.2:
			continue # New navigation cannot put an obstacle onto a valid schema-3 position.
		if x > -12.0 and x < 16.0 and z > -14.0 and z < 20.0:
			continue
		var size: float = 0.7 + _scenery_hash(chunk, i * 5 + 3, original_chunk) * 0.7
		var tree: bool = i % 3 == 0 and height_m(x, z) > 2.0
		if not original_chunk:
			tree = i % (2 if Atlas.district_at(x, z) == "ash" else 5) == 0 and height_m(x, z) > 2.0
		var model: String = "dead_ash" if tree else "rock_%02d" % (i % 3 + 1)
		var radius: float = 0.27 * size if tree else (1.25 if i % 3 == 0 else (1.85 if i % 3 == 1 else 0.90)) * size
		## A new outer prop's footprint must not reach inside the original world,
		## where every formerly valid saved capsule position remains valid.
		if not original_chunk and _circle_rectangle(Vector2(x, z), radius, Rect2(-256.0, -256.0, 512.0, 512.0)):
			continue
		result.append({"id": model, "x": x, "z": z, "yaw": _scenery_hash(chunk, i * 5 + 4, original_chunk) * TAU, "scale": size, "radius": radius})
	if _scenery_order.size() < MAX_SCENERY_CACHE:
		_scenery_order.append(chunk)
	else:
		_scenery_cache.erase(_scenery_order[_scenery_cursor])
		_scenery_order[_scenery_cursor] = chunk
		_scenery_cursor = (_scenery_cursor + 1) % MAX_SCENERY_CACHE
	_scenery_cache[chunk] = result
	return result

static func playable_chunk(chunk: Vector2i) -> bool:
	var extent: int = ceili(BOUND / CHUNK_SIZE)
	return chunk.x >= -extent and chunk.x < extent and chunk.y >= -extent and chunk.y < extent

static func cache_metrics() -> Dictionary:
	return {"scenery_entries": _scenery_cache.size(), "maximum_scenery_entries": MAX_SCENERY_CACHE, "height_entries": _height_cache.size(), "maximum_height_entries": MAX_HEIGHT_CACHE, "route_cells": _route_chunks.size()}

static func near_site(x: float, z: float, radius: float) -> bool:
	for site in SITES.values():
		if Vector2(x - float(site.position[0]), z - float(site.position[1])).length() < radius:
			return true
	return false

static func _hash(x: int, z: int, salt: int) -> float:
	var value: int = posmod(x * 73856093 + z * 19349663 + salt * 83492791 + 90173, 2147483647)
	value = (value * 48271) % 2147483647
	return float(value) / 2147483647.0

static func _scenery_hash(chunk: Vector2i, salt: int, original_chunk: bool) -> float:
	if original_chunk:
		return _hash(chunk.x, chunk.y, salt)
	## The legacy linear salt sequence places consecutive X/Z samples in a
	## constant modular-difference band. Avalanche the outer chunks' integer key
	## before normalization so neighboring salts do not form parallel prop rows.
	## Explicit 32-bit masks and small multipliers keep intermediates inside
	## signed 64-bit arithmetic; this does not consume the gameplay RNG.
	var value: int = ((chunk.x * 73856093) ^ (chunk.y * 19349663) ^ (salt * 83492791) ^ 90173) & 0xffffffff
	value = ((value ^ (value >> 16)) * 0x45d9f3b) & 0xffffffff
	value = ((value ^ (value >> 16)) * 0x45d9f3b) & 0xffffffff
	value = value ^ (value >> 16)
	return float(value) / 4294967296.0

static func _circle_rectangle(point: Vector2, radius: float, rectangle: Rect2) -> bool:
	var nearest := Vector2(clampf(point.x, rectangle.position.x, rectangle.end.x), clampf(point.y, rectangle.position.y, rectangle.end.y))
	return point.distance_squared_to(nearest) <= radius * radius
