extends SceneTree
# Disposable same-scene native diagnostic. Only the requested directional
# shadow pass is toggled between blocks; no game source is edited.
const MEASURED_FRAMES := 32
const WARMUP_FRAMES := 8
var game: Node3D
var output := "res://reports/local/shadow-pass-ab"
var stages: Array[Dictionary] = []
var failures: Array[String] = []
var original_state: Dictionary
var original_configuration: Dictionary

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--output="): output = argument.trim_prefix("--output=")
	DirAccess.make_dir_recursive_absolute(output)
	root.size = Vector2i(1280, 800)
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game._set_graphics_quality(3)
	game.hud.notice.hide()
	_check(game._controlled_test and game.paused, "controlled paused opening")
	_check(DisplayServer.get_name() != "headless", "native graphical display")
	await _settle()
	original_state = game.simulation.snapshot()
	original_configuration = _configuration()
	_check(original_state.exploration.x_mm == -4000 and original_state.exploration.z_mm == 6000 and original_state.minute == 0 and original_state.exploration.tick == 0, "unadvanced authored opening")
	_check(game.view.graphics_quality == 3 and is_equal_approx(root.scaling_3d_scale, 0.25) and root.msaa_3d == Viewport.MSAA_DISABLED, "public Minimum resolution and antialiasing")
	_check(game.view.sun.shadow_enabled, "sun shadow pass remains enabled")
	for treatment in [{"label":"on-before", "shadows":true}, {"label":"off", "shadows":false}, {"label":"on-return", "shadows":true}]:
		print("EXPEDITION PROGRESS: " + JSON.stringify({"stage":"shadow_pass_warmup", "label":treatment.label, "sun_shadows_enabled":treatment.shadows}))
		RenderingServer.directional_shadow_atlas_set_size(512, false)
		game.view.sun.shadow_enabled = bool(treatment.shadows)
		await _frames(WARMUP_FRAMES)
		var samples: Array[float] = []
		for frame in range(MEASURED_FRAMES):
			var started := Time.get_ticks_usec()
			await process_frame
			await RenderingServer.frame_post_draw
			samples.append(float(Time.get_ticks_usec() - started) / 1000.0)
		var configuration: Dictionary = _configuration()
		_check(game.simulation.snapshot() == original_state, str(treatment.label) + " preserves complete simulation state")
		var expected_configuration: Dictionary = original_configuration.duplicate(true)
		expected_configuration.sun_shadows = bool(treatment.shadows)
		_check(configuration == expected_configuration, str(treatment.label) + " preserves camera, other light parameters, casters, scale and UI")
		var image: Image = root.get_texture().get_image()
		_check(image != null and not image.is_empty() and image.get_size() == Vector2i(1280, 800), str(treatment.label) + " captures full-size native pixels")
		var filename := "shadow-pass-" + str(treatment.label) + ".png"
		if image != null and not image.is_empty():
			_check(image.save_png(output.path_join(filename)) == OK, "capture saves: " + filename)
		var stats := _statistics(samples)
		stages.append({"label":treatment.label, "requested_directional_shadow_atlas_size":512, "sun_shadows_enabled":treatment.shadows,
			"shadow_16_bits":false, "warmup_frames":WARMUP_FRAMES, "measured_frames":MEASURED_FRAMES,
			"awaited_frame_ms":stats, "raw_awaited_frame_ms":samples,
			"configuration":configuration, "scene_metrics":game.view.metrics(), "render_monitors":_monitors(), "screenshot":filename})
		_write_report(false)
		print("EXPEDITION PROGRESS: " + JSON.stringify({"stage":"shadow_pass_measured", "label":treatment.label, "statistics":stats}))
	_write_report(true)
	print("EXPEDITION PROGRESS: " + JSON.stringify({"stage":"shadow_pass_complete", "failures":failures}))
	game.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)

func _frames(count: int) -> void:
	for frame in range(count):
		await process_frame
		await RenderingServer.frame_post_draw

func _settle() -> void:
	for frame in range(40):
		await _frames(1)
		var metrics: Dictionary = game.view.metrics()
		if frame >= 7 and int(metrics.pending_chunks) == 0 and int(metrics.pending_scenery) == 0 and bool(metrics.complete_visible_coverage) and bool(metrics.complete_horizon_coverage):
			return
	_check(false, "scene residency settles before timing")

func _configuration() -> Dictionary:
	return {"window_size":str(root.size), "visible_rect":str(root.get_visible_rect()), "scale_3d":root.scaling_3d_scale,
		"msaa_3d":root.msaa_3d, "graphics_preset":game.view.graphics_quality,
		"camera_transform":str(game.camera.global_transform), "camera_fov":game.camera.fov, "camera_near":game.camera.near, "camera_far":game.camera.far,
		"player_transform":str(game.view.player.global_transform), "paused":game.paused, "pause_kind":game.pause_kind,
		"pause_panel_rect":str(game.hud.pause_panel.get_global_rect()), "pause_title":game.hud.pause_title.text,
		"sun_transform":str(game.view.sun.global_transform), "sun_energy":game.view.sun.light_energy, "sun_shadows":game.view.sun.shadow_enabled,
		"sun_shadow_range":game.view.sun.directional_shadow_max_distance, "sun_shadow_mode":game.view.sun.directional_shadow_mode,
		"sun_bias":game.view.sun.shadow_bias, "sun_normal_bias":game.view.sun.shadow_normal_bias,
		"moon_shadows":game.view.moon.shadow_enabled, "world_node_count":game.view.get_child_count()}

func _statistics(samples: Array[float]) -> Dictionary:
	var sorted := samples.duplicate()
	sorted.sort()
	var total := 0.0
	var over_500 := 0
	for value in samples:
		total += value
		if value > 500.0: over_500 += 1
	return {"mean":total / samples.size(), "p50":sorted[int((sorted.size() - 1) * 0.50)], "p95":sorted[int((sorted.size() - 1) * 0.95)], "min":sorted.front(), "max":sorted.back(), "gaps_over_500ms":over_500}

func _monitors() -> Dictionary:
	return {"objects":int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
		"primitives":int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		"draw_calls":int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"reported_process_ms":Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		"reported_physics_process_ms":Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0}

func _write_report(complete: bool) -> void:
	var report := {"status":"complete" if complete and failures.is_empty() else "failed" if not failures.is_empty() else "in_progress",
		"scope":"Native Minimum shadow-pass A/B/A diagnostic at the paused opening; not SwiftShader, hardware acceptance or production preset approval.",
		"engine":Engine.get_version_info().string, "display":DisplayServer.get_name(), "renderer":RenderingServer.get_current_rendering_method(), "device":RenderingServer.get_video_adapter_name(),
		"resolution":[1280,800], "seed":81733, "automatic_frame_driver_exercised":false, "simulation_steps_delivered":0,
		"treatment":"Only sun.shadow_enabled: on, off, then on. Requested directional atlas remains512 with full shadow depth. Other light parameters, caster flags, geometry, UI and viewport scale retained.",
		"timing_scope":"Wall time from immediately before process_frame await through frame_post_draw. Warmup, captures and report writes excluded. Native llvmpipe timings cannot establish a SwiftShader gain.",
		"cosmetic_scope":"Same camera/world state; normal paused-scene idle and shader-time animation continues.",
		"monitor_scope":"Godot counters can lag up to one second; primitives include render passes, not unique geometry. Atlas size stays at the public Minimum512 value throughout; stages record the diagnostic sun-shadow switch.",
		"failures":failures, "stages":stages}
	FileAccess.open(output.path_join("shadow-pass-ab.json"),FileAccess.WRITE).store_string(JSON.stringify(report,"\t"))

func _check(condition: bool, reason: String) -> void:
	if not condition: failures.append(reason)
