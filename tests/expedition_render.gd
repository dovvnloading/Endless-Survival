extends Node
## Native rendered acceptance: genuine engine frames, injected input, and public
## simulation steps. Accelerated clock delivery is declared in the report.
const World = preload("res://src/content/expedition_world.gd")
const Store = preload("res://src/persistence/expedition_store.gd")
var game: Node3D
var checks := 0
var failures: Array[String] = []
var captures: Array = []
var diagnostics: Array = []
var frame_times: Array[float] = []
var milestones: Array = []
var streaming_frames: Array = []
var streaming_transitions: Array = []
var review_traversals: Array = []
var output := "res://reports/local/expedition-render"
var started_usec := 0
var run_id := ""
const WALK_STEPS_PER_FRAME := 12
const MAX_READY_FRAMES := 32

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
	_milestone("started")
	_check(game.view.player.visible, "player is visible in the actual scene")
	_check(DisplayServer.get_name() != "headless", "capture uses a graphical display")
	if DisplayServer.get_name() == "headless":
		push_error("Rendered acceptance requires a graphical display.")
		get_tree().quit(2)
		return
	await _capture("expedition-opening.png", "Opening daylight; seed 81733; normal perspective camera")
	await _shadow_diagnostic()
	var first: Vector3 = game.simulation.position_m()
	await _key(KEY_W, true)
	for frame in range(20):
		game._step()
		await _frames(1)
	await _key(KEY_W, false)
	_check(game.simulation.position_m().distance_to(first) > 2.0, "injected walking input moves the displayed surveyor")
	_check(game.view.player.position.distance_to(game.simulation.position_m()) < 0.10, "rendered feet follow authoritative terrain position")
	_milestone("walking_input_verified")
	await _key(KEY_M, true)
	_check(game.paused and game.hud.map_panel.visible, "rendered field map pauses the world")
	var stopped: Dictionary = game.simulation.snapshot()
	for tick in range(40): game._step()
	_check(game.simulation.snapshot() == stopped, "map reading consumes no world time")
	await _capture("expedition-map.png", "Terrain-derived navigation chart; game paused", false)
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
	_milestone("midtask_restore_and_cancel_verified")
	game.simulation.new_game(81733)
	game._after_restore()
	_milestone("refuge_walk_started")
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
	_milestone("finite_water_transfer_verified")
	_advance_to(100)
	game._after_restore()
	await _capture("expedition-dusk.png", "Saved-clock dusk after public idle steps at shelter")
	_advance_to(240)
	game._after_restore()
	_check(game.view.sun.light_energy < 0.15 and not game.view.sun.visible
		and game.view.moon.visible and game.view.moon.light_energy > 0.0,
		"night lighting follows the authoritative clock with moonlight and no visible sun")
	await _capture("expedition-night.png", "Night at refuge; same seed and environment")
	_advance_to(360)
	game._after_restore()
	_check(float(game.simulation.weather().rain) > 0.6 and game.view.rainfall.visible, "visible rain agrees with weather used by the simulation")
	_check(is_equal_approx(float(game.view._rain_material.get_shader_parameter("rain_intensity")), float(game.simulation.weather().rain)),
		"rain shader intensity matches the authoritative weather sample")
	_check(int(game.simulation.state.exploration.ground_wetness) > 0, "rain leaves persistent ground wetness")
	await _capture("expedition-rain.png", "Coastal rain at night after 360 elapsed world minutes")
	game.simulation.new_game(81733)
	game._after_restore()
	_milestone("ridge_route_started")
	var route: Array = World.ROUTES[0]
	var route_ok := true
	for index in range(1, route.size()):
		if not await _walk_to(Vector2(route[index][0], route[index][1])):
			route_ok = false
			break
		_milestone("ridge_waypoint_reached", {"waypoint": index, "position_mm": [game.simulation.state.exploration.x_mm, game.simulation.state.exploration.z_mm]})
	_check(route_ok and "ridge" in game.simulation.state.exploration.discovered, "continuous expedition reaches and records Cairn Ridge")
	game._after_restore()
	game.camera.azimuth = -2.4
	game.camera.elevation = 0.28
	game.camera.target_distance = 18.0
	game.camera.follow(game.simulation.position_m(), 0, true)
	await _capture("expedition-ridge-arrival-obstruction-diagnostic.png",
		"Actual Cairn Ridge arrival after the public route. Nearby cairns force a higher camera at the unchanged requested bearing; normal build rendering with no treatment.",
		true, {"normal_build_appearance": true, "treatment": {}, "purpose": "ridge_arrival_camera_obstruction"})
	var arrival_tick: int = int(game.simulation.state.minute) * 40 + int(game.simulation.state.exploration.tick)
	var overlook_trace := {"id": "ridge_arrival_to_overlook", "normal_capture": "expedition-ridge.png",
		"from_diagnostic": "expedition-ridge-arrival-obstruction-diagnostic.png", "requested_waypoint_m": [-101, -78],
		"start_fixed_tick": arrival_tick, "public_step_count": 0,
		"positions_mm": [[game.simulation.state.exploration.x_mm, game.simulation.state.exploration.z_mm]],
		"camera_request_unchanged": true, "camera_settled_immediately_for_capture": true}
	_milestone("ridge_overlook_walk_started")
	var overlook_reached: bool = await _walk_to(Vector2(-101, -78), overlook_trace)
	var overlook_tick: int = int(game.simulation.state.minute) * 40 + int(game.simulation.state.exploration.tick)
	overlook_trace["end_fixed_tick"] = overlook_tick
	review_traversals.append(overlook_trace)
	_check(overlook_reached and int(overlook_trace.public_step_count) > 0
		and overlook_tick - arrival_tick == int(overlook_trace.public_step_count),
		"public fixed-step return along the ridge route reaches the overlook with every step recorded")
	_check(is_equal_approx(game.camera.azimuth, -2.4) and is_equal_approx(game.camera.elevation, 0.28)
		and is_equal_approx(game.camera.target_distance, 18.0), "ridge arrival and overlook retain identical requested camera settings")
	## The traversal is accelerated. Settle the unchanged camera request for a
	## fixed review pose without moving or otherwise changing the simulation.
	game.camera.follow(game.simulation.position_m(), 0, true)
	var overlook_offset: Vector3 = game.camera.position - game.camera.focus
	_check(overlook_offset.length() > 17.9
		and absf(atan2(overlook_offset.y, Vector2(overlook_offset.x, overlook_offset.z).length()) - 0.28) < 0.01,
		"publicly reached overlook supports the requested full-length lower camera")
	_milestone("ridge_overlook_reached", {"public_steps": overlook_trace.public_step_count,
		"position_mm": [game.simulation.state.exploration.x_mm, game.simulation.state.exploration.z_mm]})
	await _capture("expedition-ridge.png", "Ridge overlook reached by public walking back to the preceding route waypoint (-101,-78); same requested camera as the separately retained obstructed arrival.")
	var budget: Dictionary = game.view.metrics()
	_check(int(budget.resident_chunks) <= 25 and int(budget.scenery_chunks) <= 9, "rendered traversal maintains bounded resident chunks")
	game._pause("guide")
	await _frames(1)
	_check(game.hud.help_panel.get_global_rect().size.y < game.get_viewport().get_visible_rect().size.y, "field guide fits the review viewport")
	game._resume()
	_milestone("acceptance_complete", {"checks": checks, "failures": failures.size()})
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
		"timing_scope": "Runner-specific awaited rendered-frame wall time, including rendering and streaming; excludes synchronous scenario work between awaits. Not a target GPU or isolated CPU benchmark.",
		"monitor_scope": "Godot Performance samples at capture; some monitors may lag by up to one second. Primitives include render passes, not unique scene triangles.",
		"streaming_timing_scope": "Rendered frame wall time when pending or newly built terrain/scenery was observed; not isolated streaming CPU time.",
		"streaming_frames": streaming_frames, "streaming_transitions": streaming_transitions, "milestones": milestones, "review_traversals": review_traversals,
		"seconds": float(Time.get_ticks_usec() - started_usec) / 1000000.0, "residency": budget, "captures": captures, "diagnostics": diagnostics}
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

func _walk_to(target: Vector2, trace: Dictionary = {}) -> bool:
	var stalled := 0
	var steps_since_frame := 0
	var projected_chunk: Vector2i = game.view.terrain.centre
	for attempt in range(6000):
		var point: Vector3 = game.simulation.position_m()
		var delta := target - Vector2(point.x, point.z)
		if delta.length() < 0.22:
			game.moving = false
			if steps_since_frame > 0:
				await _frames(1)
			return true
		game.previous_position = point
		var result: Dictionary = game.simulation.step(delta.normalized(), false)
		if not trace.is_empty():
			trace.public_step_count = int(trace.public_step_count) + 1
			trace.positions_mm.append([game.simulation.state.exploration.x_mm, game.simulation.state.exploration.z_mm])
		game.moving = bool(result.get("moved", false))
		stalled = 0 if bool(result.get("moved", false)) else stalled + 1
		if stalled >= 30 or not game.simulation.state.player.alive:
			game.moving = false
			return false
		steps_since_frame += 1
		var current: Vector3 = game.simulation.position_m()
		var current_chunk := Vector2i(floori(current.x / World.CHUNK_SIZE), floori(current.z / World.CHUNK_SIZE))
		## Twelve unsprinted ticks cover at most about 2.17 m including millimetre
		## rounding, far below a 64 m chunk. Additionally render every actual key
		## change immediately, including a near-corner crossing, before continuing.
		if steps_since_frame >= WALK_STEPS_PER_FRAME or current_chunk != projected_chunk:
			await _frames(1)
			steps_since_frame = 0
			if current_chunk != projected_chunk:
				var transition := {"from": [projected_chunk.x, projected_chunk.y], "to": [current_chunk.x, current_chunk.y]}
				streaming_transitions.append(transition)
				_check(game.view.terrain.centre == current_chunk and game.view._scatter_centre == current_chunk
					and bool(game.view.metrics().complete_visible_coverage), "walking chunk transition reaches the rendered terrain and scenery with complete coverage")
				_milestone("chunk_transition_rendered", transition)
			projected_chunk = current_chunk
	game.moving = false
	return false

func _advance_to(minute: int) -> void:
	_milestone("clock_advance_started", {"target_minute": minute})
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
		var before: Dictionary = game.view.metrics()
		var began: int = Time.get_ticks_usec()
		await get_tree().process_frame
		## Finish the same rendered frame before delivering another scripted batch.
		## A process_frame signal alone fires before the root's _process projection.
		await RenderingServer.frame_post_draw
		var elapsed_ms: float = float(Time.get_ticks_usec() - began) / 1000.0
		frame_times.append(elapsed_ms)
		var after: Dictionary = game.view.metrics()
		var built: int = int(after.terrain_mesh_builds) - int(before.terrain_mesh_builds)
		if built > 0 or int(before.pending_chunks) > 0 or int(before.pending_scenery) > 0:
			streaming_frames.append({"wall_ms": elapsed_ms, "terrain_meshes_built": built,
				"pending_chunks_after": after.pending_chunks, "pending_scenery_after": after.pending_scenery,
				"reported_process_ms": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0})

func _wait_for_world(stage: String, settle_sky: bool) -> void:
	var minimum_frames := 1
	if settle_sky and game.view.environment.sky.process_mode == Sky.PROCESS_MODE_INCREMENTAL:
		## Godot 4.5 Sky documents an incremental radiance pass per roughness layer:
		## https://docs.godotengine.org/en/4.5/classes/class_sky.html
		## Preserve that quality budget after a clock jump; do not reduce sky quality.
		minimum_frames = maxi(1, int(ProjectSettings.get_setting("rendering/reflections/sky_reflections/roughness_layers", 8)))
	var observed: Dictionary = {}
	for frame in range(maxi(MAX_READY_FRAMES, minimum_frames)):
		await _frames(1)
		observed = game.view.metrics()
		var ready: bool = int(observed.pending_chunks) == 0 and int(observed.pending_scenery) == 0 \
			and bool(observed.complete_visible_coverage) and int(observed.resident_chunks) == 25 and int(observed.scenery_chunks) == 9
		if ready and frame + 1 >= minimum_frames:
			_check(true, "%s has settled terrain and scenery before capture" % stage)
			_milestone("capture_ready", {"file": stage, "rendered_wait_frames": frame + 1, "sky_budget_frames": minimum_frames})
			return
	_check(false, "%s did not settle its terrain and scenery queues" % stage)
	_milestone("capture_not_ready", {"file": stage, "residency": observed})

func _render_monitors() -> Dictionary:
	## These engine counters can lag; they describe observed render work rather
	## than unique mesh complexity or a benchmark on the intended target GPU.
	return {"objects": int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
		"primitives": int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"reported_process_ms": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		"reported_physics_process_ms": Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0}

func _milestone(stage: String, details: Dictionary = {}) -> void:
	var entry := {"stage": stage, "seconds": float(Time.get_ticks_usec() - started_usec) / 1000000.0}
	entry.merge(details)
	milestones.append(entry)
	print("EXPEDITION PROGRESS: " + JSON.stringify(entry))

func _shadow_diagnostic() -> void:
	var before: Dictionary = game.simulation.snapshot()
	var camera_before: Transform3D = game.camera.transform
	var shadows_before: bool = game.view.sun.shadow_enabled
	game.view.sun.shadow_enabled = false
	await _capture("expedition-opening-shadows-disabled-diagnostic.png",
		"Diagnostic only: opening pose and authoritative clock with sun shadows disabled to isolate terrain banding; not normal build appearance.",
		false, {"normal_build_appearance": false, "treatment": {"sun_shadows_enabled": false}, "purpose": "shadow_isolation"})
	game.view.sun.shadow_enabled = shadows_before
	_check(game.simulation.snapshot() == before and game.camera.transform.is_equal_approx(camera_before)
		and game.view.sun.shadow_enabled == shadows_before,
		"shadow diagnostic preserves the opening pose and world state and restores the normal shadow setting")
	_milestone("shadow_diagnostic_restored", {"sun_shadows_enabled": shadows_before})

func _capture(filename: String, note: String, settle_sky: bool = true, diagnostic: Dictionary = {}) -> void:
	_milestone("capture_started", {"file": filename})
	await _wait_for_world(filename, settle_sky)
	var frame: Image = game.get_viewport().get_texture().get_image()
	if frame == null or frame.is_empty():
		_check(false, "capture %s has rendered pixels" % filename)
		return
	_check(true, "capture %s has rendered pixels" % filename)
	var error: Error = frame.save_png(output.path_join(filename))
	_check(error == OK, "capture %s writes successfully" % filename)
	var camera_offset: Vector3 = game.camera.position - game.camera.focus
	var record := {"file": filename, "note": note, "minute": game.simulation.state.minute, "tick": game.simulation.state.exploration.tick,
		"position_mm": [game.simulation.state.exploration.x_mm, game.simulation.state.exploration.z_mm],
		"weather": game.simulation.weather(), "camera_position": [game.camera.position.x, game.camera.position.y, game.camera.position.z],
		"camera_rotation": [game.camera.rotation.x, game.camera.rotation.y, game.camera.rotation.z], "camera_fov_degrees": game.camera.fov,
		"camera_focus": [game.camera.focus.x, game.camera.focus.y, game.camera.focus.z],
		"camera_requested_azimuth_radians": game.camera.azimuth,
		"camera_requested_distance_m": game.camera.target_distance, "camera_actual_distance_m": camera_offset.length(),
		"camera_requested_elevation_degrees": rad_to_deg(game.camera.elevation),
		"camera_effective_elevation_degrees": rad_to_deg(atan2(camera_offset.y, Vector2(camera_offset.x, camera_offset.z).length())),
		"pixels": [frame.get_width(), frame.get_height()], "render_counters": _render_monitors(), "residency": game.view.metrics(),
		"sun_shadow_settings": {"enabled": game.view.sun.shadow_enabled, "depth_bias": game.view.sun.shadow_bias,
			"normal_bias": game.view.sun.shadow_normal_bias, "range_m": game.view.sun.directional_shadow_max_distance,
			"mode": game.view.sun.directional_shadow_mode}}
	if not diagnostic.is_empty():
		record["normal_build_appearance"] = bool(diagnostic.normal_build_appearance)
		record["treatment"] = diagnostic.treatment.duplicate(true)
		record["diagnostic_purpose"] = diagnostic.purpose
		diagnostics.append(record)
	else:
		captures.append(record)
	_milestone("capture_written", {"file": filename, "error": error})

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)
