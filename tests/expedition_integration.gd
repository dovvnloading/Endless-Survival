extends SceneTree
## Headless application integration. Actual InputEvents traverse the composition
## root; fixed steps are delivered explicitly. This does not claim visual review.
const Store = preload("res://src/persistence/expedition_store.gd")
const World = preload("res://src/content/expedition_world.gd")
const Expedition = preload("res://src/simulation/expedition.gd")
var checks := 0
var failures: Array[String] = []
var game: Node3D

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	var first_state: Dictionary = game.simulation.snapshot()
	game._controlled_test = false
	game._process(0.75)
	_check(not game.paused and game.simulation.snapshot() == first_state,
		"first ready frame discards startup delta without spending time or opening a pause")
	game._controlled_test = true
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
		and _camera_sightline_clear() and _camera_bearing_preserved(),
		"cairn obstruction keeps a clear readable boom and requested bearing")
	for point in [Vector2(-8, -2.24), Vector2(-11.46, -6), Vector2(-4.54, -6), Vector2(-8, -8.66)]:
		var clear := World.can_stand(roundi(point.x * 1000.0), roundi(point.y * 1000.0))
		for angle in [0.0, PI / 2.0, PI, -PI / 2.0]:
			for zoom in [13.0, 30.0]:
				var focus_point := Vector3(point.x, World.height_m(point.x, point.y), point.y)
				game.camera.azimuth = angle + PI
				game.camera.elevation = 0.20
				game.camera.target_distance = zoom
				game.camera.follow(focus_point, 0.0, true)
				game.camera.azimuth = angle
				for delta in [0.0, 1.0 / 60.0, 0.1]:
					game.camera.follow(focus_point, delta)
					clear = _camera_sightline_clear() and clear
				game.camera.follow(focus_point, 0.0, true)
				clear = _camera_sightline_clear() and clear
		_check(clear, "camera sightline stays outside refuge solids at %s across orbit/zoom/interpolation" % point)
	_verify_public_overlook()
	game.camera.reset_view()
	game.camera.follow(game.simulation.position_m(), 0.0, true)
	_verify_focus_pause()
	_verify_web_focus_lifecycle()
	_verify_restored_clock_boundary()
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

func _verify_focus_pause() -> void:
	## Deliver the actual application/window notifications. The Web adapter uses
	## window focus for canvas blur; direct _pause calls cannot catch that wiring.
	game._controlled_test = false
	for fixture in [
		[Node.NOTIFICATION_APPLICATION_FOCUS_OUT, Node.NOTIFICATION_APPLICATION_FOCUS_IN, "application", 0.25],
		[Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT, Node.NOTIFICATION_WM_WINDOW_FOCUS_IN, "window/canvas", 0.75]
	]:
		game._resume()
		game.held[KEY_W] = true
		game.held[KEY_SHIFT] = true
		game.looking = true
		game.moving = true
		game.clock_driver.consume(0.025)
		var before: Dictionary = game.simulation.snapshot()
		game._notification(fixture[0])
		_check(game.paused and game.held.is_empty() and not game.looking and not game.moving
			and is_zero_approx(game.clock_driver.remainder), str(fixture[2]) + " focus loss pauses and clears held input and pending time")
		game._process(0.25)
		game._step()
		_check(game.simulation.snapshot() == before, str(fixture[2]) + " focus pause blocks frame and direct fixed-step delivery")
		game._notification(fixture[1])
		game._process(0.25)
		_check(game.paused and game.simulation.snapshot() == before, str(fixture[2]) + " focus return never resumes or spends unattended time")
		game._resume()
		game._process(fixture[3])
		_check(not game.paused and game.simulation.snapshot() == before and game.held.is_empty(),
			str(fixture[2]) + " explicit resume discards the first frame's paused time without immediately repausing")
		var resumed_tick: int = _world_ticks()
		game._process(0.05)
		_check(_world_ticks() == resumed_tick + 1, str(fixture[2]) + " next active frame delivers legitimate fixed time")
	game._pause("guide")
	game._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	_check(game.paused and game.pause_kind == "guide" and game.hud.help_panel.visible,
		"canvas focus loss preserves an already open paused guide")
	game._controlled_test = true
	game._resume()

func _verify_web_focus_lifecycle() -> void:
	## Exercise the source gate independently of unavailable browser execution.
	## Its active sample combines page readiness, visibility and both focus checks.
	game._controlled_test = false
	game._resume()
	game._awaiting_web_focus = true
	game._web_focus_armed = false
	game._web_focus_epoch = 0
	game._discard_next_frame = false
	var before: Dictionary = game.simulation.snapshot()
	var waiting: bool = game._observe_web_focus(false, 2)
	var movement := InputEventKey.new()
	movement.physical_keycode = KEY_W
	movement.pressed = true
	game._input(movement)
	var could_drink: bool = bool(game.simulation.preview_action("drink").ok)
	game._start_action("drink")
	game._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	game._step()
	game._process(0.75)
	_check(could_drink and not waiting and game._awaiting_web_focus and not game._web_focus_armed
		and not game.paused and game.pause_kind.is_empty() and game.held.is_empty()
		and game.simulation.snapshot() == before,
		"web loading holds input, action supplies and direct/frame time without opening an away pause")
	var first_focus: bool = game._observe_web_focus(true, 3)
	game._process(0.75)
	_check(not first_focus and game._web_focus_armed and not game._awaiting_web_focus
		and not game.paused and game.simulation.snapshot() == before,
		"first ready focused canvas absorbs loading epochs and discards startup delivery")
	var may_run: bool = game._observe_web_focus(true, 3)
	var ready_tick: int = _world_ticks()
	game._process(0.05)
	_check(may_run and _world_ticks() == ready_tick + 1,
		"web world starts on the next legitimate frame after the first focused ready canvas")
	before = game.simulation.snapshot()
	game.held[KEY_W] = true
	var after_short_blur: bool = game._observe_web_focus(true, 4)
	game._process(0.25)
	_check(not after_short_blur and game.paused and game.held.is_empty() and game.simulation.snapshot() == before,
		"read-only epoch catches a complete blur and refocus between rendered frames")
	var refocused: bool = game._observe_web_focus(true, 4)
	game._process(0.25)
	_check(not refocused and game.paused and game.simulation.snapshot() == before,
		"a focused browser sample never resumes a watch paused by actual focus loss")
	game._pause("guide")
	game._observe_web_focus(false, 5)
	game._observe_web_focus(true, 6)
	_check(game.paused and game.pause_kind == "guide" and game._web_focus_epoch == 6,
		"already paused browser absorbs new focus epochs and preserves its chosen modal")
	game._resume()
	game._observe_web_focus(true, 6)
	game._process(0.75)
	_check(not game.paused and game.simulation.snapshot() == before,
		"explicit browser resume discards elapsed paused delivery after consuming observed epochs")
	game._controlled_test = true
	game._resume()

func _verify_restored_clock_boundary() -> void:
	game._controlled_test = false
	for stale_delta in [0.25, 0.75]:
		game._resume()
		game.clock_driver.consume(0.025)
		var before: Dictionary = game.simulation.snapshot()
		game._after_restore()
		game._process(stale_delta)
		_check(not game.paused and game.simulation.snapshot() == before and is_zero_approx(game.clock_driver.remainder),
			"restore discards pre-load frame time at delta %.2f without changing saved state" % stale_delta)
		var restored_tick: int = _world_ticks()
		game._process(0.05)
		_check(_world_ticks() == restored_tick + 1, "restore resumes legitimate next-frame delivery at delta %.2f" % stale_delta)
	game._controlled_test = true
	game._resume()

func _world_ticks() -> int:
	return int(game.simulation.state.minute) * Expedition.TICKS_PER_MINUTE + int(game.simulation.state.exploration.tick)

func _camera_sightline_clear() -> bool:
	if not game.camera.transform.is_finite() or game.camera.position.distance_to(game.camera.focus) < 1.0:
		return false
	for sample in range(1, 101):
		var ray: Vector3 = game.camera.focus.lerp(game.camera.position, float(sample) / 100.0)
		if ray.y < World.solid_height_m(ray.x, ray.z) + 0.54:
			return false
	return true

func _camera_bearing_preserved() -> bool:
	var offset: Vector3 = game.camera.position - game.camera.focus
	var horizontal := Vector2(offset.x, offset.z)
	return horizontal.length() > 0.01 and horizontal.normalized().is_equal_approx(Vector2(sin(game.camera.azimuth), cos(game.camera.azimuth)))

func _verify_public_overlook() -> void:
	## A cairn is physically close behind the arrival point: preserving a low
	## pitch there would force a roughly two-metre close-up. Preserve that stress
	## case above, then establish the scenic view by walking the existing route.
	var expedition := Expedition.new()
	expedition.new_game(81733)
	var route: Array = World.ROUTES[0]
	var arrived := true
	for index in range(1, route.size()):
		if not _walk_expedition_to(expedition, Vector2(route[index][0], route[index][1])):
			arrived = false
			break
	_check(arrived and "ridge" in expedition.state.exploration.discovered, "camera overlook fixture reaches Cairn Ridge through public walking steps")
	var overlook := Vector2(-101.0, -78.0)
	var returned: bool = arrived and _walk_expedition_to(expedition, overlook)
	_check(returned, "ridge overlook is reachable by walking back 6.7m along the existing route")
	game.camera.azimuth = -2.4
	game.camera.elevation = 0.28
	game.camera.target_distance = 18.0
	game.camera.follow(expedition.position_m(), 0.0, true)
	var boom: Vector3 = game.camera.position - game.camera.focus
	var pitch: float = atan2(boom.y, Vector2(boom.x, boom.z).length())
	_check(returned and boom.length() >= 17.99 and is_equal_approx(pitch, 0.28)
		and _camera_bearing_preserved() and _camera_sightline_clear(),
		"public overlook preserves the full 18m boom and requested 16-degree landscape view without clipping")

func _walk_expedition_to(expedition: RefCounted, target: Vector2) -> bool:
	for attempt in range(6000):
		var position: Vector3 = expedition.position_m()
		var direction := target - Vector2(position.x, position.z)
		if direction.length() < 0.22:
			return true
		var result: Dictionary = expedition.step(direction.normalized(), false)
		if not bool(result.get("moved", false)) or not expedition.state.player.alive:
			return false
	return false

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
