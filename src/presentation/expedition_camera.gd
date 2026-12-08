extends Camera3D
## Perspective follow camera. Terrain clearance uses the same authored height
## field as traversal. Camera motion never supplies authoritative player motion.

const World = preload("res://src/content/expedition_world.gd")
var azimuth := 0.62
var elevation := 0.52
var distance := 13.0
var target_distance := 13.0
var focus := Vector3.ZERO
var initialized := false

func _ready() -> void:
	projection = Camera3D.PROJECTION_PERSPECTIVE
	fov = 59.0
	near = 0.12
	far = 440.0
	current = true

func follow(point: Vector3, delta: float, immediate: bool = false) -> void:
	var desired := point + Vector3.UP * 1.05
	if immediate or not initialized:
		focus = desired
		distance = target_distance
		initialized = true
	else:
		focus = focus.lerp(desired, 1.0 - exp(-delta * 12.0))
		distance = lerpf(distance, target_distance, 1.0 - exp(-delta * 9.0))
	var offset := Vector3(sin(azimuth) * cos(elevation), sin(elevation), cos(azimuth) * cos(elevation))
	var desired_position: Vector3 = focus + offset * distance
	## Shorten the camera boom if it crosses terrain or a solid scenery footprint.
	## This is presentation clearance; it does not become a second player collider.
	for i in range(1, 25):
		var sample: Vector3 = focus.lerp(desired_position, float(i) / 24.0)
		if sample.y < World.solid_height_m(sample.x, sample.z) + 0.55:
			desired_position = focus.lerp(desired_position, maxf(0.1, float(i - 1) / 24.0))
			break
	position = desired_position
	position.y = maxf(position.y, World.height_m(position.x, position.z) + 0.65)
	look_at(focus, Vector3.UP)

func rotate_view(relative: Vector2) -> void:
	azimuth -= relative.x * 0.004
	elevation = clampf(elevation + relative.y * 0.003, 0.20, 1.10)

func zoom(steps: float) -> void:
	target_distance = clampf(target_distance + steps * 1.6, 5.0, 30.0)

func movement_direction(input: Vector2) -> Vector2:
	var right := Vector2(cos(azimuth), -sin(azimuth))
	var forward := Vector2(-sin(azimuth), -cos(azimuth))
	return (right * input.x + forward * -input.y).limit_length(1.0)

func reset_view() -> void:
	azimuth = 0.62
	elevation = 0.52
	target_distance = 13.0
