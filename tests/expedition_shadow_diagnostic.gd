extends SceneTree
## Isolated native comparison of directional-shadow treatments in the actual
## default scene. Captures are diagnostic evidence, never visual acceptance.
const CASES := [
	{"id": "A-reference", "normal_bias": 2.2, "depth_bias": 0.14, "range_m": 100.0, "terrain_casting": true, "sun_shadows": true},
	{"id": "B-normal-4", "normal_bias": 4.0, "depth_bias": 0.14, "range_m": 100.0, "terrain_casting": true, "sun_shadows": true},
	{"id": "C-normal-8", "normal_bias": 8.0, "depth_bias": 0.14, "range_m": 100.0, "terrain_casting": true, "sun_shadows": true},
	{"id": "D-depth-0p60", "normal_bias": 4.0, "depth_bias": 0.60, "range_m": 100.0, "terrain_casting": true, "sun_shadows": true},
	{"id": "E-range-60", "normal_bias": 4.0, "depth_bias": 0.14, "range_m": 60.0, "terrain_casting": true, "sun_shadows": true},
	{"id": "F-terrain-casters-off", "normal_bias": 2.2, "depth_bias": 0.14, "range_m": 100.0, "terrain_casting": false, "sun_shadows": true},
	{"id": "G-sun-shadows-off", "normal_bias": 2.2, "depth_bias": 0.14, "range_m": 100.0, "terrain_casting": true, "sun_shadows": false},
	{"id": "H-plain-ground", "normal_bias": 2.2, "depth_bias": 0.14, "range_m": 100.0, "terrain_casting": true, "sun_shadows": true, "plain_ground_material": true},
]
const CHANGED_SUN_PROPERTIES := ["shadow_normal_bias", "shadow_bias", "directional_shadow_max_distance", "directional_shadow_mode", "shadow_enabled"]
var game: Node3D
var output := "res://reports/local/shadow-diagnostic"
var run_id := ""
var checks := 0
var failures: Array[String] = []
var captures: Array = []
var source_sun: Dictionary = {}
var terrain_casters: Array = []
var other_casters: Array = []
var plain_ground: StandardMaterial3D
var source_horizon_material: Material
var fixed_state_hash := ""
var fixed_camera_hash := ""
var started_usec := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	started_usec = Time.get_ticks_usec()
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--output="):
			output = argument.trim_prefix("--output=")
		elif argument.begins_with("--run-id="):
			run_id = argument.trim_prefix("--run-id=")
	if DisplayServer.get_name() == "headless" or "--integration-test" not in OS.get_cmdline_user_args():
		push_error("Shadow diagnostic requires a graphical display and --integration-test to hold authoritative time.")
		quit(2)
		return
	var directory_error: Error = DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	if directory_error != OK:
		push_error("Cannot create shadow diagnostic output directory.")
		quit(2)
		return
	_progress("scene_loading")
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	_check(game.get_script().resource_path == "res://src/expedition_main.gd", "diagnostic loads the actual default expedition composition")
	_check(game._controlled_test, "authoritative time is explicitly controlled")
	await _warm_scene()
	## Hold the already projected scene and one idle pose constant. Rendering,
	## normal materials, full resolution, and all ordinary lighting remain active.
	game.set_process(false)
	if game.view.animation_player:
		game.view.animation_player.seek(0.0, true)
		game.view.animation_player.pause()
	source_sun = _sun_settings()
	plain_ground = StandardMaterial3D.new()
	plain_ground.albedo_color = Color(0.20, 0.22, 0.15)
	plain_ground.roughness = 0.9
	source_horizon_material = game.view.terrain.horizon.material_override
	for record in game.view.terrain.chunks.values():
		terrain_casters.append({"node": record.ground, "mode": record.ground.cast_shadow, "material": record.ground.material_override})
	_collect_other_casters(game.view)
	_check(terrain_casters.size() == 25, "all resident terrain ground casters are identified")
	fixed_state_hash = _state_hash()
	fixed_camera_hash = JSON.stringify(_camera_record(), "", true).sha256_text()
	_progress("comparison_ready", {"source_sun_settings": source_sun, "terrain_casters": terrain_casters.size(), "other_geometry": other_casters.size()})
	for candidate in CASES:
		_restore_controls()
		_apply_case(candidate)
		_progress("candidate_started", {"candidate": candidate.id})
		await _frames(2)
		_check(_state_hash() == fixed_state_hash, "%s preserves the full authoritative opening state" % candidate.id)
		_check(JSON.stringify(_camera_record(), "", true).sha256_text() == fixed_camera_hash, "%s preserves the opening camera exactly" % candidate.id)
		_check(_other_casters_unchanged(), "%s preserves all non-terrain caster settings" % candidate.id)
		_check(_settings_match(candidate), "%s applies only its declared shadow treatment" % candidate.id)
		_capture(candidate)
	_restore_controls()
	_check(_sun_settings() == source_sun and _terrain_casting_restored(), "all temporary shadow treatments are restored after comparison")
	var report := {"status": "completed" if failures.is_empty() else "failed", "checks": checks, "failures": failures,
		"run_id": run_id, "purpose": "Directional-shadow diagnosis only; no candidate is selected or accepted by this report.",
		"visual_acceptance": false, "production_source_modified": false,
		"renderer": RenderingServer.get_current_rendering_method(), "device": RenderingServer.get_video_adapter_name(),
		"display": DisplayServer.get_name(), "engine": Engine.get_version_info().string,
		"resolution": [root.get_visible_rect().size.x, root.get_visible_rect().size.y],
		"seed": 81733, "minute": game.simulation.state.minute, "tick": game.simulation.state.exploration.tick,
		"weather": game.simulation.weather(), "fixed_state_sha256": fixed_state_hash, "fixed_camera_sha256": fixed_camera_hash,
		"composition_process_frozen": true, "surveyor_idle_animation_seconds": 0.0,
		"cosmetic_shader_time_frozen": false, "sky_warmed_once": true, "completed_draws_per_candidate": 2,
		"source_sun_settings": source_sun, "directional_shadow_project_settings": _shadow_project_settings(), "terrain_caster_count": terrain_casters.size(),
		"captures": captures, "seconds": float(Time.get_ticks_usec() - started_usec) / 1000000.0,
		"limitations": "Fixed-pose software/runner-specific visual comparison. Shader TIME may animate vegetation. Counters can lag and include render passes. Not gameplay acceptance or a target GPU benchmark."}
	var file := FileAccess.open(output.path_join("shadow-diagnostic.json"), FileAccess.WRITE)
	if file == null:
		push_error("Cannot write shadow diagnostic manifest.")
		quit(2)
		return
	file.store_string(JSON.stringify(report, "\t", true))
	file.flush()
	var write_error: Error = file.get_error()
	file.close()
	if write_error != OK:
		push_error("Shadow diagnostic manifest write failed.")
		quit(2)
		return
	print("EXPEDITION SHADOW DIAGNOSTIC: %d checks, %d failures" % [checks, failures.size()])
	for failure in failures:
		print("FAIL: " + failure)
	quit(0 if failures.is_empty() else 1)

func _warm_scene() -> void:
	var sky_frames := 1
	if game.view.environment.sky.process_mode == Sky.PROCESS_MODE_INCREMENTAL:
		sky_frames = maxi(1, int(ProjectSettings.get_setting("rendering/reflections/sky_reflections/roughness_layers", 8)))
	for frame in range(maxi(32, sky_frames)):
		await _frames(1)
		var metrics: Dictionary = game.view.metrics()
		if frame + 1 >= sky_frames and int(metrics.pending_chunks) == 0 and int(metrics.pending_scenery) == 0 and bool(metrics.complete_visible_coverage):
			_check(true, "sky warmup and terrain/scenery readiness complete before comparison")
			return
	_check(false, "scene did not settle before the shadow comparison")

func _frames(count: int) -> void:
	for frame in range(count):
		await process_frame
		await RenderingServer.frame_post_draw

func _sun_settings() -> Dictionary:
	var settings := {}
	for property in game.view.sun.get_property_list():
		var property_name: String = property.name
		if property_name.begins_with("shadow_") or property_name.begins_with("directional_shadow_"):
			var value: Variant = game.view.sun.get(property_name)
			if typeof(value) in [TYPE_BOOL, TYPE_INT, TYPE_FLOAT]:
				settings[property_name] = value
	return settings

func _shadow_project_settings() -> Dictionary:
	var settings := {}
	for property in ProjectSettings.get_property_list():
		var property_name: String = property.name
		if property_name.begins_with("rendering/lights_and_shadows/directional_shadow/"):
			settings[property_name] = ProjectSettings.get_setting_with_override(property_name)
	return settings

func _restore_controls() -> void:
	for property_name in CHANGED_SUN_PROPERTIES:
		game.view.sun.set(property_name, source_sun[property_name])
	for record in terrain_casters:
		record.node.cast_shadow = record.mode
		record.node.material_override = record.material
	game.view.terrain.horizon.material_override = source_horizon_material

func _apply_case(candidate: Dictionary) -> void:
	game.view.sun.shadow_normal_bias = float(candidate.normal_bias)
	game.view.sun.shadow_bias = float(candidate.depth_bias)
	game.view.sun.directional_shadow_max_distance = float(candidate.range_m)
	game.view.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	game.view.sun.shadow_enabled = bool(candidate.sun_shadows)
	if not candidate.terrain_casting:
		for record in terrain_casters:
			record.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if bool(candidate.get("plain_ground_material", false)):
		for record in terrain_casters:
			record.node.material_override = plain_ground
		game.view.terrain.horizon.material_override = plain_ground

func _settings_match(candidate: Dictionary) -> bool:
	var expected: Dictionary = source_sun.duplicate(true)
	expected.shadow_normal_bias = float(candidate.normal_bias)
	expected.shadow_bias = float(candidate.depth_bias)
	expected.directional_shadow_max_distance = float(candidate.range_m)
	expected.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	expected.shadow_enabled = bool(candidate.sun_shadows)
	var observed: Dictionary = _sun_settings()
	for key in expected:
		if typeof(expected[key]) == TYPE_FLOAT:
			if not is_equal_approx(float(expected[key]), float(observed[key])):
				return false
		elif observed[key] != expected[key]:
			return false
	for record in terrain_casters:
		var expected_mode: int = int(record.mode) if candidate.terrain_casting else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if int(record.node.cast_shadow) != expected_mode:
			return false
		var expected_material: Material = plain_ground if candidate.get("plain_ground_material", false) else record.material
		if record.node.material_override != expected_material:
			return false
	var expected_horizon: Material = plain_ground if candidate.get("plain_ground_material", false) else source_horizon_material
	if game.view.terrain.horizon.material_override != expected_horizon:
		return false
	return true

func _terrain_casting_restored() -> bool:
	for record in terrain_casters:
		if record.node.cast_shadow != record.mode or record.node.material_override != record.material:
			return false
	return game.view.terrain.horizon.material_override == source_horizon_material

func _collect_other_casters(node: Node) -> void:
	if node is GeometryInstance3D:
		var is_terrain := false
		for record in terrain_casters:
			if record.node == node:
				is_terrain = true
				break
		if not is_terrain:
			other_casters.append({"node": node, "mode": node.cast_shadow})
	for child in node.get_children():
		_collect_other_casters(child)

func _other_casters_unchanged() -> bool:
	for record in other_casters:
		if record.node.cast_shadow != record.mode:
			return false
	return true

func _state_hash() -> String:
	return JSON.stringify(game.simulation.snapshot(), "", true).sha256_text()

func _camera_record() -> Dictionary:
	return {"position": [game.camera.position.x, game.camera.position.y, game.camera.position.z],
		"rotation": [game.camera.rotation.x, game.camera.rotation.y, game.camera.rotation.z],
		"focus": [game.camera.focus.x, game.camera.focus.y, game.camera.focus.z],
		"fov_degrees": game.camera.fov, "requested_distance_m": game.camera.target_distance,
		"actual_distance_m": game.camera.position.distance_to(game.camera.focus)}

func _capture(candidate: Dictionary) -> void:
	var filename: String = "shadow-%s.png" % candidate.id
	var frame: Image = root.get_texture().get_image()
	if frame == null or frame.is_empty():
		_check(false, "%s produces rendered pixels" % candidate.id)
		return
	var error: Error = frame.save_png(output.path_join(filename))
	_check(error == OK and frame.get_width() == 1600 and frame.get_height() == 1000, "%s writes a full-resolution native capture" % candidate.id)
	var active_terrain_casters := 0
	for record in terrain_casters:
		active_terrain_casters += 1 if record.node.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else 0
	captures.append({"file": filename, "candidate": candidate, "diagnostic_only": true, "visual_acceptance": false,
		"ground_material_treatment": {"kind": "plain_rough_standard" if candidate.get("plain_ground_material", false) else "source_material",
			"scope": "resident terrain ground and distant terrain horizon",
			"plain_albedo_rgb": [0.20, 0.22, 0.15] if candidate.get("plain_ground_material", false) else [],
			"plain_roughness": 0.9 if candidate.get("plain_ground_material", false) else null},
		"sun_settings": _sun_settings(), "sun_rotation": [game.view.sun.rotation.x, game.view.sun.rotation.y, game.view.sun.rotation.z],
		"sun_energy": game.view.sun.light_energy, "terrain_casters_enabled": active_terrain_casters,
		"state_sha256": _state_hash(), "camera_sha256": JSON.stringify(_camera_record(), "", true).sha256_text(),
		"camera": _camera_record(), "pixels": [frame.get_width(), frame.get_height()],
		"render_counters": {"objects": int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
			"primitives": int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
			"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))}})
	_progress("candidate_written", {"candidate": candidate.id, "file": filename, "error": error})

func _progress(stage: String, details: Dictionary = {}) -> void:
	var entry := {"stage": "shadow_" + stage, "seconds": float(Time.get_ticks_usec() - started_usec) / 1000000.0}
	entry.merge(details)
	print("EXPEDITION PROGRESS: " + JSON.stringify(entry))

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)
