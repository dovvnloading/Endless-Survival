extends Node
## Native rendered acceptance: genuine engine frames, injected input, and public
## simulation steps. Accelerated clock delivery is declared in the report.
const World = preload("res://src/content/expedition_world.gd")
const Store = preload("res://src/persistence/expedition_store.gd")
var game: Node3D
var checks := 0
var failures: Array[String] = []
var captures: Array = []
var frame_times: Array[float] = []
var output := "res://reports/local/expedition-render"
var started_usec := 0
var run_id := ""
const WALK_STEPS_PER_FRAME := 8

func run(composition: Node3D) -> void:
	game = composition
	started_usec = Time.get_ticks_usec()
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--output="):
			output = argument.trim_prefix("--output=")
		elif argument.begins_with("--run-id="):
			run_id = argument.trim_prefix("--run-id=")
	var directory_error: Error = DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	if directory_error != OK:
		push_error("Cannot create rendered evidence directory (error %d)." % directory_error)
		get_tree().quit(2)
		return
	await _frames(20)
	_check(game.view.player.visible, "player is visible in the actual scene")
	_check(DisplayServer.get_name() != "headless", "capture uses a graphical display")
	await _capture("expedition-opening.png", "Opening daylight; seed 81733; normal perspective camera")
	var first: Vector3 = game.simulation.position_m()
	await _key(KEY_W, true)
	for frame in range(20):
		game._step()
		await _frames(1)
	await _key(KEY_W, false)
	_check(game.simulation.position_m().distance_to(first) > 2.0, "injected walking input moves the displayed surveyor")
	_check(game.view.player.position.distance_to(game.simulation.position_m()) < 0.10, "rendered feet follow authoritative terrain position")
	await _key(KEY_M, true)
	_check(game.paused and game.hud.map_panel.visible, "rendered field map pauses the world")
	var stopped: Dictionary = game.simulation.snapshot()
	for tick in range(40): game._step()
	await _frames(3)
	_check(game.simulation.snapshot() == stopped, "map reading consumes no world time")
	await _capture("expedition-map.png", "Terrain-derived navigation chart; game paused")
	await _key(KEY_M, true)
	_check(not game.paused, "map shortcut returns to exploration")
	await _key(KEY_1, true)
	_check(not game.simulation.state.exploration.job.is_empty(), "quick-use begins a rendered asynchronous task")
	for tick in range(17): game._step()
	var checkpoint: Dictionary = game.simulation.snapshot()
	var encoded: Dictionary = Store.encode(checkpoint)
	_check(bool(encoded.ok), "rendered in-progress work is save-valid")
	for tick in range(9): game._step()
	if encoded.ok:
		_check(Store.restore_text(game.simulation, encoded.text).ok, "rendered midtask restore validates")
	game._after_restore()
	_check(game.simulation.snapshot() == checkpoint, "rendered restore preserves partial work exactly")
	await _key(KEY_X, true)
	_check(game.simulation.state.exploration.job.is_empty(), "injected cancellation stops work")
	game.simulation.new_game(81733)
	game._after_restore()
	_check(await _walk_to(Vector2(-8, -2)), "surveyor reaches the refuge through continuous movement")
	game._after_restore()
	await _key(KEY_B, true)
	_check(game.hud.work_panel.visible, "site-work panel opens at the refuge")
	_check(not game.hud.work_buttons.draw_water.disabled, "finite cistern work is available")
	var carried_before: int = int(game.simulation.state.player.inventory.water)
	var stored_before: int = int(game.simulation.state.world.cistern_water)
	var quote: Dictionary = game.simulation.preview_action("draw_water")
	_check(bool(quote.ok) and int(quote.get("transfer_count", 0)) == 2, "fresh refuge quotes its two stored water units")
	await _click(game.hud.work_buttons.draw_water)
	_check(game.simulation.state.exploration.job.get("kind", "") == "draw_water", "site-work button starts the requested job")
	for tick in range(199): game._step()
	_check(not game.simulation.state.exploration.job.is_empty()
		and int(game.simulation.state.player.inventory.water) == carried_before
		and int(game.simulation.state.world.cistern_water) == stored_before,
		"unfinished water transfer changes neither finite store")
	game._step()
	_check(game.simulation.state.exploration.job.is_empty()
		and int(game.simulation.state.world.cistern_water) == stored_before - 2
		and int(game.simulation.state.player.inventory.water) == carried_before + 2,
		"completed water transfer conserves both stores and rewards exactly once")
	game._step()
	_check(int(game.simulation.state.player.inventory.water) == carried_before + 2
		and int(game.simulation.state.world.cistern_water) == stored_before - 2,
		"the following tick cannot repeat the transfer reward")
	_advance_to(100)
	game._after_restore()
	await _frames(12)
	await _capture("expedition-dusk.png", "Saved-clock dusk after public idle steps at shelter")
	_advance_to(240)
	game._after_restore()
	await _frames(12)
	_check(game.view.sun.light_energy < 0.15 and not game.view.sun.visible
		and game.view.moon.visible and game.view.moon.light_energy > 0.0,
		"night lighting follows the authoritative clock with moonlight and no visible sun")
	await _capture("expedition-night.png", "Night at refuge; same seed and environment")
	_advance_to(360)
	game._after_restore()
	await _frames(12)
	_check(float(game.simulation.weather().rain) > 0.6 and game.view.rainfall.visible, "visible rain agrees with weather used by the simulation")
	_check(is_equal_approx(float(game.view._rain_material.get_shader_parameter("rain_intensity")), float(game.simulation.weather().rain)),
		"rain shader intensity matches the authoritative weather sample")
	_check(int(game.simulation.state.exploration.ground_wetness) > 0, "rain leaves persistent ground wetness")
	await _capture("expedition-rain.png", "Coastal rain at night after 360 elapsed world minutes")
	game.simulation.new_game(81733)
	game._after_restore()
	var route: Array = World.ROUTES[0]
	var route_ok := true
	for index in range(1, route.size()):
		if not await _walk_to(Vector2(route[index][0], route[index][1])):
			route_ok = false
			break
	_check(route_ok and "ridge" in game.simulation.state.exploration.discovered, "continuous expedition reaches and records Cairn Ridge")
	game._after_restore()
	game.camera.azimuth = -2.4
	game.camera.elevation = 0.28
	game.camera.target_distance = 18.0
	game.camera.follow(game.simulation.position_m(), 0, true)
	await _frames(35)
	await _capture("expedition-ridge.png", "Cairn Ridge after public walking route; camera rotated for landscape review")
	var budget: Dictionary = game.view.metrics()
	_check(int(budget.resident_chunks) <= 25 and int(budget.scenery_chunks) <= 9, "rendered traversal maintains bounded resident chunks")
	game._pause("guide")
	await _frames(5)
	_check(game.hud.help_panel.get_global_rect().size.y < game.get_viewport().get_visible_rect().size.y, "field guide fits the review viewport")
	game._resume()
	frame_times.sort()
	var p50: float = frame_times[int(frame_times.size() * 0.5)] if not frame_times.is_empty() else 0.0
	var p95: float = frame_times[mini(frame_times.size() - 1, int(frame_times.size() * 0.95))] if not frame_times.is_empty() else 0.0
	var report := {"status": "passed" if failures.is_empty() else "failed", "checks": checks, "failures": failures, "run_id": run_id,
		"renderer": RenderingServer.get_current_rendering_method(), "device": RenderingServer.get_video_adapter_name(),
		"display": DisplayServer.get_name(),
		"engine": Engine.get_version_info().string, "resolution": [game.get_viewport().get_visible_rect().size.x, game.get_viewport().get_visible_rect().size.y],
		"seed": 81733, "accelerated_fixed_step_scenarios": true, "route_steps_per_rendered_frame": WALK_STEPS_PER_FRAME,
		"automatic_frame_driver_exercised": false, "human_playtest": false, "production_art_approved": false,
		"frame_samples": frame_times.size(), "observed_frame_p50_ms": p50, "observed_frame_p95_ms": p95,
		"timing_scope": "Software/runner-specific rendered smoke including capture and streaming; not a target GPU benchmark.",
		"seconds": float(Time.get_ticks_usec() - started_usec) / 1000000.0, "residency": budget, "captures": captures}
	var file := FileAccess.open(output.path_join("expedition-render.json"), FileAccess.WRITE)
	if file == null:
		push_error("Cannot write rendered acceptance report (error %d)." % FileAccess.get_open_error())
		get_tree().quit(2)
		return
	file.store_string(JSON.stringify(report, "\t", true))
	file.flush()
	var write_error: Error = file.get_error()
	file.close()
	if write_error != OK:
		push_error("Rendered acceptance report write failed (error %d)." % write_error)
		get_tree().quit(2)
		return
	print("EXPEDITION RENDER: %d checks, %d failures" % [checks, failures.size()])
	for failure in failures: print("FAIL: " + failure)
	get_tree().quit(0 if failures.is_empty() else 1)

func _walk_to(target: Vector2) -> bool:
	var stalled := 0
	for attempt in range(6000):
		var point: Vector3 = game.simulation.position_m()
		var delta := target - Vector2(point.x, point.z)
		if delta.length() < 0.22:
			game.moving = false
			return true
		game.previous_position = point
		var result: Dictionary = game.simulation.step(delta.normalized(), false)
		game.moving = bool(result.get("moved", false))
		stalled = 0 if bool(result.get("moved", false)) else stalled + 1
		if stalled >= 30 or not game.simulation.state.player.alive:
			game.moving = false
			return false
		## Exercise intermediate rendered terrain/scenery transitions. This is
		## accelerated scripted walking, not a real-time performance benchmark.
		if (attempt + 1) % WALK_STEPS_PER_FRAME == 0:
			await _frames(1)
	game.moving = false
	return false

func _advance_to(minute: int) -> void:
	var remaining: int = maxi(0, (minute - int(game.simulation.state.minute)) * 40 - int(game.simulation.state.exploration.tick))
	for tick in range(remaining):
		game._step()
	_check(int(game.simulation.state.minute) == minute and int(game.simulation.state.exploration.tick) == 0,
		"public idle steps reach the requested capture time %d" % minute)

func _key(key: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)
	await _frames(1)
	if pressed and key not in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_SHIFT]:
		event = event.duplicate()
		event.pressed = false
		Input.parse_input_event(event)
		await _frames(1)

func _click(button: Button) -> void:
	await _frames(2)
	var point: Vector2 = button.get_global_rect().get_center()
	_check(button.is_visible_in_tree() and not button.disabled
		and game.get_viewport().get_visible_rect().has_point(point), "work button has a reachable on-screen hit target")
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	Input.parse_input_event(motion)
	await _frames(1)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = point
		event.global_position = point
		Input.parse_input_event(event)
		await _frames(1)

func _frames(count: int) -> void:
	for i in range(count):
		var began: int = Time.get_ticks_usec()
		await get_tree().process_frame
		frame_times.append(float(Time.get_ticks_usec() - began) / 1000.0)

func _capture(filename: String, note: String) -> void:
	await RenderingServer.frame_post_draw
	var frame: Image = game.get_viewport().get_texture().get_image()
	if frame == null or frame.is_empty():
		_check(false, "capture %s has rendered pixels" % filename)
		return
	_check(true, "capture %s has rendered pixels" % filename)
	var error: Error = frame.save_png(output.path_join(filename))
	_check(error == OK, "capture %s writes successfully" % filename)
	captures.append({"file": filename, "note": note, "minute": game.simulation.state.minute, "tick": game.simulation.state.exploration.tick,
		"position_mm": [game.simulation.state.exploration.x_mm, game.simulation.state.exploration.z_mm],
		"weather": game.simulation.weather(), "camera_position": [game.camera.position.x, game.camera.position.y, game.camera.position.z],
		"camera_rotation": [game.camera.rotation.x, game.camera.rotation.y, game.camera.rotation.z], "camera_fov_degrees": game.camera.fov,
		"pixels": [frame.get_width(), frame.get_height()]})

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)
