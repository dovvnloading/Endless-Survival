extends SceneTree
## New walk-under roofs must not collapse the camera into the surveyor. This
## checks shared volume clearance; native images remain a separate art gate.
const World = preload("res://src/content/expedition_world.gd")
const Atlas = preload("res://src/content/expedition_atlas.gd")
const Camera = preload("res://src/presentation/expedition_camera.gd")
var checks := 0
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	for id in Atlas.WAYSTATIONS:
		var anchor: Vector3 = World.site_position(id)
		_check(not World.camera_obstructed(anchor + Vector3.UP * 1.6), "%s allows a lens inside the sheltered volume" % id)
		_check(World.camera_obstructed(anchor + Vector3.UP * 3.5), "%s roof obstructs an intersecting lens" % id)
		_check(not World.camera_obstructed(anchor + Vector3.UP * 4.5), "%s permits a lens above the roof" % id)
		_check(World.camera_obstructed(anchor + Vector3(3.45, 1.7, 3.45)), "%s posts remain camera obstacles" % id)
		var camera := Camera.new()
		root.add_child(camera)
		camera.follow(anchor, 0.0, true)
		_check(camera.position.distance_to(camera.focus) >= 2.0, "%s camera keeps useful space under a roof" % id)
		var clear := true
		for step in range(1, 33):
			clear = clear and not World.camera_obstructed(camera.focus.lerp(camera.position, float(step) / 32.0))
		_check(clear, "%s resolved sightline crosses no roof, wall or terrain" % id)
		camera.queue_free()
	var old_house := Vector3(-8.0, World.height_m(-8.0, -6.0), -6.0)
	_check(World.camera_obstructed(old_house + Vector3.UP * 2.0), "The original sealed house remains solid below its roof")
	_check(not World.camera_obstructed(old_house + Vector3.UP * 5.3), "The original house permits a lens above its clearance")
	var output := "res://reports/local/expedition-camera-volumes.json"
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--output="):
			output = argument.trim_prefix("--output=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output.get_base_dir()))
	var file := FileAccess.open(output, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"checks": checks, "failures": failures, "status": "passed" if failures.is_empty() else "failed"}, "\t", true))
		file.close()
	else:
		_check(false, "Camera volume report could not be written")
	print("EXPEDITION CAMERA VOLUMES: %d checks, %d failures" % [checks, failures.size()])
	for failure in failures:
		push_error(failure)
	quit(0 if failures.is_empty() else 1)

func _check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures.append(label)
