extends SceneTree
# Disposable CPU-only diagnostic. Never edits simulation state or game source.
const World = preload("res://src/content/expedition_world.gd")
const SAMPLES := 160
const WARMUP := 16
var game: Node3D
var opening := Vector3.ZERO

func _initialize() -> void:
	_run.call_deferred()

func _reset_camera() -> void:
	game.camera.reset_view()
	game.camera.follow(opening, 0.0, true)

func _measure(label: String, work: Callable) -> Dictionary:
	for i in range(WARMUP): work.call(i)
	var samples: Array[float] = []
	var total := 0.0
	for i in range(SAMPLES):
		var started := Time.get_ticks_usec()
		work.call(i)
		var elapsed := float(Time.get_ticks_usec() - started) / 1000.0
		samples.append(elapsed)
		total += elapsed
	samples.sort()
	return {"case": label, "samples": SAMPLES, "warmup": WARMUP,
		"mean_ms": total / SAMPLES, "p50_ms": samples[SAMPLES / 2],
		"p95_ms": samples[int(SAMPLES * 0.95)], "max_ms": samples.back(), "min_ms": samples.front()}

func _camera_static(_i: int) -> void:
	game.camera.follow(opening, 1.0 / 60.0)

func _camera_orbit(i: int) -> void:
	game.camera.azimuth = 0.62 + sin(float(i) * 0.11) * 0.06
	game.camera.follow(opening, 1.0 / 60.0)

func _camera_moving(i: int) -> void:
	var point: Vector3 = opening + Vector3(sin(float(i) * 0.11) * 0.30, 0.0, cos(float(i) * 0.11) * 0.30)
	point.y = World.height_m(point.x, point.z)
	game.camera.follow(point, 1.0 / 60.0)

func _project_static(_i: int) -> void:
	game._project(1.0 / 60.0, 1.0)

func _hud_static(_i: int) -> void:
	game._refresh_hud()

func _run() -> void:
	root.size = Vector2i(1280, 800)
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game._controlled_test = true
	game.set_process(false)
	game.view.set_graphics_quality(3)
	opening = game.simulation.position_m()
	var before: Dictionary = game.simulation.snapshot()
	var cases: Array[Dictionary] = []
	_reset_camera()
	cases.append(_measure("camera.follow unchanged opening", _camera_static))
	_reset_camera()
	cases.append(_measure("camera.follow changed azimuth +/- 0.06 rad", _camera_orbit))
	_reset_camera()
	cases.append(_measure("camera.follow changed focus +/- 0.30 m; includes height sample", _camera_moving))
	_reset_camera()
	cases.append(_measure("complete _project unchanged opening", _project_static))
	cases.append(_measure("HUD refresh unchanged opening", _hud_static))
	var report := {"scope": "Native headless CPU diagnostic only; no rendering, browser or SwiftShader timing claim. Normal game source and physical geometry; controlled clock, no simulation steps.",
		"engine": Engine.get_version_info(), "display": DisplayServer.get_name(), "viewport": [root.size.x, root.size.y],
		"world_position_m": [opening.x, opening.y, opening.z], "cases": cases,
		"simulation_snapshot_unchanged": before == game.simulation.snapshot(), "world_cache": World.cache_metrics()}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--probe-revision="): report["source_revision"] = arg.trim_prefix("--probe-revision=")
	var output: String = "reports/local/realtime-cpu-probe.json"
	var file := FileAccess.open(output, FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "  ") + "\n")
	file.close()
	print(JSON.stringify(report, "  "))
	game.queue_free()
	await process_frame
	quit(0 if report.simulation_snapshot_unchanged else 1)
