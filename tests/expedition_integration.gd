extends SceneTree
## Headless application integration. Actual InputEvents traverse the composition
## root; fixed steps are delivered explicitly. This does not claim visual review.
const Store = preload("res://src/persistence/expedition_store.gd")
const World = preload("res://src/content/expedition_world.gd")
var checks := 0
var failures: Array[String] = []
var game: Node3D

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	_check(game.get_script().resource_path == "res://src/expedition_main.gd", "default scene opens real-time expedition")
	var initial: Vector3 = game.simulation.position_m()
	await _key(KEY_W, true)
	for tick in range(20):
		game._step()
	await _key(KEY_W, false)
	_check(game.simulation.position_m().distance_to(initial) > 2.0, "W input walks continuously through core")
	_check(int(game.simulation.state.exploration.tick) == 20, "movement accumulates real-time ticks")
	await _key(KEY_M, true)
	_check(game.paused and game.hud.map_panel.visible, "M opens map and pauses")
	var paused_state: Dictionary = game.simulation.snapshot()
	for tick in range(80): game._step()
	_check(game.simulation.snapshot() == paused_state, "paused main blocks all authoritative steps")
	await _key(KEY_W, true)
	await _key(KEY_M, true)
	_check(not game.paused and game.held.is_empty(), "resume clears held input")
	var before_idle: Vector3 = game.simulation.position_m()
	for tick in range(40): game._step()
	_check(game.simulation.position_m() == before_idle, "resuming never leaves movement latched")
	_check(int(game.simulation.state.minute) > int(paused_state.minute), "idle world advances without a command")
	await _key(KEY_H, true)
	_check(game.paused and game.hud.help_panel.visible, "guide owns a real pause")
	await _key(KEY_ESCAPE, true)
	_check(not game.paused, "Escape resumes from guide")
	var water: int = int(game.simulation.state.player.inventory.water)
	await _key(KEY_1, true)
	_check(not game.simulation.state.exploration.job.is_empty(), "quick-use starts asynchronous work")
	_check(int(game.simulation.state.player.inventory.water) == water - 1, "quick-use spends once at acceptance")
	for tick in range(13): game._step()
	game._save()
	var saved: Dictionary = game.simulation.snapshot()
	for tick in range(11): game._step()
	game._load()
	_check(game.simulation.snapshot() == saved, "application save/load restores active job and partial minute")
	game._web_action("import", "{bad-json")
	_check(game.simulation.snapshot() == saved, "invalid portable import preserves entire live expedition")
	await _key(KEY_X, true)
	_check(game.simulation.state.exploration.job.is_empty(), "X cancels active job")
	_check(int(game.simulation.state.player.inventory.water) == water - 1, "cancellation never refunds already-spent supply")
	var before_camera: Dictionary = game.simulation.snapshot()
	game.camera.rotate_view(Vector2(50, -20))
	game.camera.zoom(-1)
	game._project(0.05, 1.0)
	_check(game.simulation.snapshot() == before_camera, "camera and view cannot mutate survival state")
	for cardinal in [[0.0, "N  000°", Vector2(0, -1)], [PI / 2.0, "W  270°", Vector2(-1, 0)],
		[PI, "S  180°", Vector2(0, 1)], [-PI / 2.0, "E  090°", Vector2(1, 0)]]:
		game.camera.azimuth = cardinal[0]
		game.hud.update_navigation(cardinal[0], Vector3.ZERO, Vector2.ZERO, false)
		_check(cardinal[1] in game.hud.compass_label.text and game.camera.movement_direction(Vector2(0, -1)).is_equal_approx(cardinal[2]),
			"compass bearing agrees with actual forward movement: " + cardinal[1])
	game.hud.update_navigation(0.0, Vector3.ZERO, Vector2(100, 0), true)
	_check("100 m" in game.hud.navigation_label.text and "090° E" in game.hud.navigation_label.text,
		"waypoint reports actual east bearing and metres independently of camera")
	var ridge: Vector3 = World.site_position("ridge")
	game.camera.azimuth = -2.4
	game.camera.elevation = 0.28
	game.camera.target_distance = 18.0
	game.camera.follow(ridge, 0.0, true)
	_check(game.camera.position.distance_to(game.camera.focus) >= 3.5
		and game.camera.position.y >= World.solid_height_m(game.camera.position.x, game.camera.position.z) + 0.50,
		"ridge camera finds higher clearance instead of collapsing into the character")
	for point in [Vector2(-8, -2.24), Vector2(-11.46, -6), Vector2(-4.54, -6), Vector2(-8, -8.66)]:
		var clear := World.can_stand(roundi(point.x * 1000.0), roundi(point.y * 1000.0))
		for angle in [0.0, PI / 2.0, PI, -PI / 2.0]:
			for zoom in [13.0, 30.0]:
				game.camera.azimuth = angle
				game.camera.elevation = 0.20
				game.camera.target_distance = zoom
				game.camera.follow(Vector3(point.x, World.height_m(point.x, point.y), point.y), 0.0, true)
				for sample in range(1, 101):
					var ray: Vector3 = game.camera.focus.lerp(game.camera.position, float(sample) / 100.0)
					clear = clear and ray.y >= World.solid_height_m(ray.x, ray.z) + 0.54
		_check(clear, "entire camera sightline stays outside refuge solids at %s across orbit/zoom" % point)
	game.camera.reset_view()
	game.camera.follow(game.simulation.position_m(), 0.0, true)
	game._pause("pause", "Focus lost")
	var before_focus: Dictionary = game.simulation.snapshot()
	game._step()
	_check(game.simulation.snapshot() == before_focus and game.held.is_empty(), "focus pause clears input and holds state")
	game._resume()
	await _key(KEY_B, true)
	_check(game.hud.work_panel.visible and not game.paused, "site work remains a live-world panel")
	var encoded: Dictionary = Store.encode(game.simulation.snapshot())
	_check(bool(encoded.ok), "integrated expedition remains save-valid")
	var metrics: Dictionary = game.view.metrics()
	_check(int(metrics.get("scenery_chunks", 100)) <= 9, "presentation obeys scenery residency bound")
	print("EXPEDITION INTEGRATION: %d checks, %d failures" % [checks, failures.size()])
	for failure in failures: print("FAIL: " + failure)
	game.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)

func _key(key: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)
	await process_frame

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)
