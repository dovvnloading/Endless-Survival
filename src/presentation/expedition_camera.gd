extends Camera3D
## Perspective follow camera. Terrain clearance uses the same authored height
## field as traversal. Camera motion never supplies authoritative player motion.

const World = preload("res://src/content/expedition_world.gd")
const DEFAULT_ELEVATION := 0.24
const DEFAULT_DISTANCE := 7.0
var azimuth := 0.62
var elevation := DEFAULT_ELEVATION
var distance := DEFAULT_DISTANCE
var target_distance := DEFAULT_DISTANCE
var focus := Vector3.ZERO
var initialized := false
var _clearance_elevation := DEFAULT_ELEVATION

func _ready() -> void:
	projection = Camera3D.PROJECTION_PERSPECTIVE
	fov = 72.0
	near = 0.12
	far = 1400.0
	current = true

func follow(point: Vector3, delta: float, immediate: bool = false) -> void:
	var desired := point + Vector3.UP * 1.20
	if immediate or not initialized:
		focus = desired
		distance = target_distance
		initialized = true
	else:
		## The application already interpolates accepted travel. A second lagging
		## focus can cut through the inside corner of an otherwise valid route.
		focus = desired
		distance = lerpf(distance, target_distance, 1.0 - exp(-delta * 9.0))
	## Keep the requested bearing. When rising ground or a nearby prop would
	## collapse the boom into the character, find a higher clear viewing angle.
	## Every candidate still uses the same physical footprint/height definition.
	var resolved_elevation: float = elevation
	var endpoint: Vector3 = _clear_endpoint(elevation)
	var clearance: float = endpoint.distance_to(focus)
	var comfortable_distance: float = minf(8.0, distance * 0.70)
	if clearance < comfortable_distance:
		for attempt in range(1, 7):
			var candidate_elevation: float = minf(1.30, elevation + float(attempt) * 0.15)
			var candidate: Vector3 = _clear_endpoint(candidate_elevation)
			var candidate_clearance: float = candidate.distance_to(focus)
			if candidate_clearance > clearance:
				clearance = candidate_clearance
				resolved_elevation = candidate_elevation
			if clearance >= comfortable_distance:
				break
	var resolved_distance: float = distance
	if clearance < minf(3.5, comfortable_distance):
		## A wall immediately behind the surveyor can leave no useful diagonal
		## boom. A vertical view stays on the accepted player's clear X/Z column.
		resolved_elevation = PI * 0.5
		resolved_distance = minf(distance, 6.0)
	if immediate:
		_clearance_elevation = resolved_elevation
	else:
		_clearance_elevation = lerpf(_clearance_elevation, resolved_elevation, 1.0 - exp(-delta * 8.0))
	## Reuse only this call's identical query. A changed angle or boom length
	## still sweeps the complete shared geometry, with no cross-frame cache.
	position = endpoint if _clearance_elevation == elevation and resolved_distance == distance else _clear_endpoint(_clearance_elevation, resolved_distance)
	if position.distance_to(focus) < 1.0:
		_clearance_elevation = PI * 0.5
		position = _clear_endpoint(_clearance_elevation, minf(distance, 6.0))
	## Never lift an obstructed endpoint independently: that can put the lens
	## above a roof while its sightline still passes through the wall below.
	var planar_distance := Vector2(position.x - focus.x, position.z - focus.z).length()
	var up_direction := Vector3(-sin(azimuth), 0.0, -cos(azimuth)) if planar_distance < 0.001 else Vector3.UP
	if position.distance_squared_to(focus) > 0.000001:
		look_at(focus, up_direction)

func _clear_endpoint(angle: float, requested_length: float = -1.0) -> Vector3:
	var boom_length: float = distance if requested_length < 0.0 else requested_length
	var offset := Vector3(sin(azimuth) * cos(angle), sin(angle), cos(azimuth) * cos(angle))
	var desired_position: Vector3 = focus + offset * boom_length
	var samples: int = maxi(24, int(ceil(boom_length / 0.40)))
	for i in range(1, samples + 1):
		var sample: Vector3 = focus.lerp(desired_position, float(i) / float(samples))
		if World.camera_obstructed(sample, 0.55):
			return focus.lerp(desired_position, float(i - 1) / float(samples))
	return desired_position

func rotate_view(relative: Vector2) -> void:
	azimuth -= relative.x * 0.004
	elevation = clampf(elevation + relative.y * 0.003, 0.08, 1.10)

func zoom(steps: float) -> void:
	target_distance = clampf(target_distance + steps * 1.2, 4.0, 30.0)

func movement_direction(input: Vector2) -> Vector2:
	var right := Vector2(cos(azimuth), -sin(azimuth))
	var forward := Vector2(-sin(azimuth), -cos(azimuth))
	return (right * input.x + forward * -input.y).limit_length(1.0)

func reset_view() -> void:
	azimuth = 0.62
	elevation = DEFAULT_ELEVATION
	target_distance = DEFAULT_DISTANCE
