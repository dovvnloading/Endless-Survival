extends Node3D
## Real-time composition root. Input and frame delivery request fixed pure steps;
## only Expedition writes authoritative state. Rendering interpolates snapshots.

const Expedition = preload("res://src/simulation/expedition.gd")
const Store = preload("res://src/persistence/expedition_store.gd")
const Clock = preload("res://src/application/fixed_step_clock.gd")
const World = preload("res://src/content/expedition_world.gd")
const LegacyWorld = preload("res://src/content/world_definition.gd")
const View = preload("res://src/presentation/expedition_view.gd")
const Camera = preload("res://src/presentation/expedition_camera.gd")
const Hud = preload("res://src/presentation/expedition_hud.gd")
const Sound = preload("res://src/presentation/audio_controller.gd")
const WebBridge = preload("res://src/presentation/web_bridge.gd")
const Graphics = preload("res://src/presentation/graphics_quality.gd")

var simulation = Expedition.new()
var clock_driver = Clock.new()
var web_bridge = WebBridge.new()
var view: Node3D
var camera: Camera3D
var hud: CanvasLayer
var sound: Node
var paused := false
var pause_kind := ""
var held: Dictionary = {}
var looking := false
var previous_position := Vector3.ZERO
var rendered_position := Vector3.ZERO
var moving := false
var waypoint := Vector2.ZERO
var has_waypoint := false
var _hud_elapsed := 0.0
var _web_elapsed := 0.0
var _last_frame_msec := 0
var _controlled_test := false
var _last_job := ""
var _last_alive := true
var _awaiting_web_focus := false
var _web_focus_armed := false
var _web_focus_epoch := 0
var _discard_next_frame := false

func _ready() -> void:
	_configure_display_scaling()
	# Window emits size_changed before attaching its resized render surface.
	# Update CSS scaling afterward, so a nested resize cannot restore old gutters.
	get_window().size_changed.connect(_configure_display_scaling, CONNECT_DEFERRED)
	_awaiting_web_focus = OS.has_feature("web")
	simulation.new_game(81733)
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--watch="):
			var loaded: Dictionary = Store.load_into(simulation, argument.trim_prefix("--watch="))
			if not loaded.ok:
				push_error("Expedition load rejected: " + str(loaded.reason))
				get_tree().quit(2)
				return
	_controlled_test = "--expedition-smoke" in OS.get_cmdline_user_args() or "--integration-test" in OS.get_cmdline_user_args()
	view = View.new()
	view.name = "ExpeditionWorld"
	add_child(view)
	view.build(simulation.state)
	camera = Camera.new()
	camera.name = "ExpeditionCamera"
	add_child(camera)
	hud = Hud.new()
	add_child(hud)
	hud.action_requested.connect(_start_action)
	hud.resume_requested.connect(_resume)
	hud.save_requested.connect(_save)
	hud.load_requested.connect(_load)
	hud.restart_requested.connect(_restart)
	hud.waypoint_selected.connect(_set_waypoint)
	hud.graphics_quality_selected.connect(_set_graphics_quality)
	sound = Sound.new()
	add_child(sound)
	web_bridge.action_requested.connect(_web_action)
	previous_position = simulation.position_m()
	rendered_position = previous_position
	view.restore_projection(simulation.state, simulation.weather(), simulation.clock_minutes())
	camera.follow(rendered_position, 0, true)
	_refresh_hud()
	_project(0.0, 1.0)
	hud.show_notice("Four waystations have fallen silent. Reopen the field circuit, survey the outer country, and bring your findings home. M opens the atlas.")
	_discard_next_frame = true
	_last_frame_msec = Time.get_ticks_msec()
	if OS.has_feature("web"):
		_activate_web.call_deferred()
	if "--expedition-smoke" in OS.get_cmdline_user_args():
		var smoke = load("res://tests/expedition_render.gd").new()
		add_child(smoke)
		smoke.run.call_deferred(self)

func _configure_display_scaling() -> void:
	# Native instruments use window pixels. The browser keeps its high-DPI 3D
	# backing buffer while laying out the HUD in CSS pixels, so a compact window
	# does not shrink a fixed 1600 px dashboard into unreadable text.
	var window: Window = get_window()
	var layout_size := Vector2i.ZERO
	if OS.has_feature("web"):
		layout_size = Vector2i(int(JavaScriptBridge.eval("document.getElementById('canvas').clientWidth")),
			int(JavaScriptBridge.eval("document.getElementById('canvas').clientHeight")))
		if layout_size.x <= 0 or layout_size.y <= 0:
			return
	if window.content_scale_mode != Window.CONTENT_SCALE_MODE_CANVAS_ITEMS:
		window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	# Both setters can queue another resize notification. Compare before writing
	# so repeated identical notifications do not update the render surface again.
	if window.content_scale_size != layout_size:
		window.content_scale_size = layout_size

func _activate_web() -> void:
	await RenderingServer.frame_post_draw
	web_bridge.activate()
	_publish_web()

func _process(delta: float) -> void:
	if not is_instance_valid(hud):
		return
	var now: int = Time.get_ticks_msec()
	var wall_gap: int = now - _last_frame_msec
	_last_frame_msec = now
	var alpha := 1.0
	var may_deliver := true
	if OS.has_feature("web"):
		## The page reveals and focuses the canvas only after its engine and bridge
		## are ready. Observe that boundary before delivering any authoritative time.
		var active: bool = bool(JavaScriptBridge.eval("document.body.dataset.game === 'ready' && !document.hidden && document.hasFocus() && document.activeElement === document.getElementById('canvas')"))
		may_deliver = _observe_web_focus(active, int(JavaScriptBridge.eval("window.endlessSurvival.focusLossEpoch")))
	if _discard_next_frame:
		## The engine delta can begin while loading or paused even when a resume
		## input arrived just before this callback. Discard that complete delivery.
		_discard_next_frame = false
		clock_driver.reset()
		may_deliver = false
	if may_deliver and not _awaiting_web_focus and not paused and not _controlled_test and simulation.state.player.alive:
		if wall_gap > int(Clock.MAX_FRAME_SECONDS * 1000.0):
			_pause("pause", "Paused after a long frame")
			hud.show_notice("The watch paused after a long frame. Resume when you are ready; no unattended time was spent.")
		else:
			var delivery: Dictionary = clock_driver.consume(delta)
			if delivery.stalled:
				_pause("pause", "The watch is paused")
			else:
				for step in range(int(delivery.steps)):
					_step()
				alpha = float(delivery.alpha)
	_project(delta, alpha)
	hud.advance_presentation(minf(delta, 0.1))
	_hud_elapsed += delta
	if _hud_elapsed >= 0.20:
		_hud_elapsed = 0.0
		_refresh_hud()
	_web_elapsed += delta
	if OS.has_feature("web") and _web_elapsed >= 0.25:
		_web_elapsed = 0.0
		_publish_web()

func _observe_web_focus(active: bool, focus_loss_epoch: int) -> bool:
	## The page-owned epoch is read-only: no new command or authoritative write.
	## Unlike polling alone, it remembers a blur/refocus between rendered frames.
	var lost_focus: bool = focus_loss_epoch != _web_focus_epoch
	_web_focus_epoch = focus_loss_epoch
	if not _web_focus_armed:
		_awaiting_web_focus = not active
		held.clear()
		looking = false
		moving = false
		clock_driver.reset()
		if active:
			_web_focus_armed = true
			_discard_next_frame = true
		return false
	## Absorb focus events while already paused, preserving the chosen modal.
	## Neither a focused sample nor a new epoch can automatically resume play.
	if paused:
		return false
	if lost_focus or not active:
		_pause("pause", "Paused while you were away")
		return false
	return true

func _step() -> void:
	if _awaiting_web_focus or paused or not simulation.state.player.alive:
		return
	previous_position = simulation.position_m()
	var direction: Vector2 = camera.movement_direction(_movement_input())
	var result: Dictionary = simulation.step(direction, held.has(KEY_SHIFT))
	var position_now: Vector3 = simulation.position_m()
	moving = Vector2(position_now.x - previous_position.x, position_now.z - previous_position.z).length_squared() > 0.000001
	var job: Dictionary = simulation.state.exploration.job
	var kind: String = str(job.get("kind", ""))
	if not _last_job.is_empty() and kind.is_empty():
		var reason: String = str(result.get("reason", ""))
		if reason.is_empty() and not simulation.state.log.is_empty():
			reason = str(simulation.state.log.back().text)
		if not reason.is_empty():
			hud.show_notice(reason)
			sound.action_resolved(bool(result.get("interrupted", false)))
	_last_job = kind
	if _last_alive and not simulation.state.player.alive:
		hud.show_notice("Your watch has ended. Load an expedition or press N to begin again.")
		held.clear()
	_last_alive = bool(simulation.state.player.alive)

func _project(delta: float, alpha: float) -> void:
	var current: Vector3 = simulation.position_m()
	rendered_position = previous_position.lerp(current, alpha) if not paused else current
	## Re-sample ground at the interpolated X/Z rather than cutting through a slope.
	rendered_position.y = World.height_m(rendered_position.x, rendered_position.z)
	view.update_world(simulation.state, rendered_position, simulation.weather(), simulation.clock_minutes(), delta, moving and not paused)
	camera.follow(rendered_position, delta)
	hud.update_navigation(camera.azimuth, current, waypoint, has_waypoint)

func _movement_input() -> Vector2:
	var x: float = (1.0 if held.has(KEY_D) or held.has(KEY_RIGHT) else 0.0) - (1.0 if held.has(KEY_A) or held.has(KEY_LEFT) else 0.0)
	var z: float = (1.0 if held.has(KEY_S) or held.has(KEY_DOWN) else 0.0) - (1.0 if held.has(KEY_W) or held.has(KEY_UP) else 0.0)
	return Vector2(x, z).limit_length(1.0)

func _input(event: InputEvent) -> void:
	if not is_instance_valid(hud) or _awaiting_web_focus:
		return
	if event is InputEventKey:
		var key: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
		if key in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_SHIFT]:
			if paused:
				held.erase(key)
				return # Paused menus retain arrow-key and focus navigation.
			if event.pressed and not paused:
				held[key] = true
			else:
				held.erase(key)
			get_viewport().set_input_as_handled()
			return
		if not event.pressed or event.echo:
			return
		match key:
			KEY_ESCAPE:
				if paused:
					_resume()
				elif hud.work_panel.visible:
					hud.work_panel.hide()
				else:
					_pause("pause")
			KEY_M: _toggle_menu("map")
			KEY_J: _toggle_menu("journal")
			KEY_H: _toggle_menu("guide")
			KEY_G:
				if not paused:
					_pause("pause")
				else:
					_set_graphics_quality((int(view.graphics_quality) + 1) % Graphics.PRESETS.size())
			KEY_F5:
				if not OS.has_feature("web"): _save()
			KEY_F9:
				if not OS.has_feature("web"): _load()
			KEY_F10: hud.root.visible = not hud.root.visible
			KEY_F11: hud.show_notice("Sound muted." if sound.toggle_mute() else "Sound restored.")
			KEY_HOME: camera.reset_view()
			KEY_N:
				if not simulation.state.player.alive: _restart()
			_:
				if paused:
					return
				match key:
					KEY_E: _interact()
					KEY_B:
						hud.work_panel.visible = not hud.work_panel.visible
						_refresh_hud()
					KEY_X:
						var cancelled: Dictionary = simulation.cancel_action()
						_notice_result(cancelled)
						_last_job = ""
					KEY_1: _start_action("drink", 0)
					KEY_2: _start_action("eat", 0)
					KEY_3: _start_action("bandage", 0)
					_: return
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		looking = event.pressed and not paused
	elif event is InputEventMouseMotion and looking and not paused:
		camera.rotate_view(event.relative)

func _unhandled_input(event: InputEvent) -> void:
	if paused or _awaiting_web_focus:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera.zoom(-1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera.zoom(1)

func _notification(what: int) -> void:
	## Godot 4.5.1's Web display adapter maps canvas blur to WINDOW_FOCUS_OUT;
	## APPLICATION_FOCUS_OUT alone only covers the native application path.
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT] and is_instance_valid(hud) and not _controlled_test and not paused and not _awaiting_web_focus:
		_pause("pause", "Paused while you were away")

func _pause(kind: String, title: String = "The watch is paused") -> void:
	paused = true
	pause_kind = kind
	held.clear()
	looking = false
	moving = false
	clock_driver.reset()
	previous_position = simulation.position_m()
	hud.root.show()
	hud.show_modal(kind, title)
	_refresh_hud()

func _resume() -> void:
	if OS.has_feature("web"):
		## An explicit resume acknowledges focus events accumulated while paused,
		## including a return to the canvas immediately before this input event.
		_web_focus_epoch = int(JavaScriptBridge.eval("window.endlessSurvival.focusLossEpoch"))
	paused = false
	pause_kind = ""
	held.clear()
	looking = false
	clock_driver.reset()
	_discard_next_frame = true
	_last_frame_msec = Time.get_ticks_msec()
	previous_position = simulation.position_m()
	hud.close_panels()
	_refresh_hud()

func _toggle_menu(kind: String) -> void:
	if paused and pause_kind == kind:
		_resume()
	else:
		_pause(kind)

func _set_graphics_quality(index: int) -> void:
	if not Graphics.valid(index):
		return
	## Changing render targets can itself take a frame. Keep the ordinary pause
	## and input boundary around this presentation choice; resume stays explicit.
	_pause("pause")
	if index != int(view.graphics_quality):
		view.set_graphics_quality(index)
	hud.set_graphics_quality(index)
	_publish_web()

func _interact() -> void:
	var nearest: Dictionary = simulation.nearest_site()
	if float(nearest.get("distance", 999.0)) > 3.2 or not bool(nearest.get("reachable", false)):
		hud.show_notice("Walk beside a work site to interact. M shows the surrounding country.")
		return
	var action: String = str(nearest.get("action", ""))
	if action in Hud.ACTION_LABELS:
		_start_action(action, 30 if action == "rest" else 0)
	else:
		var status: Dictionary = nearest.get("status", {})
		hud.show_notice(str(status.get("detail", nearest.get("description", "A place recorded in your field journal."))))

func _start_action(kind: String, duration: int = 0) -> void:
	if paused or _awaiting_web_focus:
		return
	var result: Dictionary = simulation.start_action(kind, duration)
	if bool(result.ok):
		if not Expedition.action_allows_movement(kind):
			held.clear()
			moving = false
		_last_job = kind
		hud.work_panel.hide()
		var continuation: String = "You can keep walking. X cancels." if Expedition.action_allows_movement(kind) else "Move or press X to stop."
		hud.show_notice("%s. %s" % [str(Hud.ACTION_LABELS.get(kind, kind)), continuation])
	else:
		_notice_result(result)
	_refresh_hud()

func _refresh_hud() -> void:
	var previews: Dictionary = {}
	var nearest: Dictionary = simulation.nearest_site()
	if hud.work_panel.visible:
		for kind in Hud.ACTION_LABELS:
			previews[kind] = simulation.preview_action(kind, 30 if kind == "rest" else 0)
	elif float(nearest.get("distance", 999.0)) <= 3.2 and bool(nearest.get("reachable", false)):
		var primary: String = str(nearest.get("action", ""))
		if primary in Hud.ACTION_LABELS:
			previews[primary] = simulation.preview_action(primary, 30 if primary == "rest" else 0)
	var statuses: Dictionary = {}
	if hud.map_panel.visible:
		for id in World.SITES:
			statuses[id] = simulation.site_status(id)
	hud.update_state(simulation.state, simulation.weather(), simulation.position_m(), nearest, previews, simulation.exploration_objectives(), statuses)

func _set_waypoint(point: Vector2) -> void:
	waypoint = point
	has_waypoint = true
	hud.show_notice("Waypoint marked. Follow the distance on your compass; choose a safe route.")

func _save() -> void:
	_notice_result(Store.save(simulation))
	_publish_web()

func _load() -> void:
	var result: Dictionary = Store.load_into(simulation)
	if result.ok:
		_after_restore()
	_notice_result(result)

func _after_restore() -> void:
	held.clear()
	looking = false
	moving = false
	clock_driver.reset()
	_discard_next_frame = true
	previous_position = simulation.position_m()
	rendered_position = previous_position
	_last_job = str(simulation.state.exploration.job.get("kind", ""))
	_last_alive = bool(simulation.state.player.alive)
	view.restore_projection(simulation.state, simulation.weather(), simulation.clock_minutes())
	camera.follow(rendered_position, 0.0, true)
	_project(0.0, 1.0)
	_refresh_hud()
	_publish_web()

func _restart() -> void:
	if simulation.state.player.alive:
		hud.show_notice("The current expedition is still alive. Save it before beginning another watch.")
		return
	simulation.new_game(81733)
	_after_restore()
	_resume()

func _notice_result(result: Dictionary) -> void:
	var message: String = str(result.get("reason", ""))
	if not message.is_empty():
		hud.show_notice(message)
		web_bridge.notify(message)

func _web_action(action: String, text: String) -> void:
	match action:
		"help": _toggle_menu("guide")
		"save": _save()
		"load": _load()
		"export":
			var encoded: Dictionary = Store.encode(simulation.snapshot())
			if encoded.ok:
				web_bridge.download_watch(encoded.text)
				_notice_result({"reason": "Expedition file download requested."})
			else:
				_notice_result(encoded)
		"import":
			var result: Dictionary = Store.restore_text(simulation, text)
			if result.ok:
				_after_restore()
			_notice_result(result)

func _publish_web() -> void:
	if not OS.has_feature("web"):
		return
	var state: Dictionary = simulation.state
	web_bridge.update({"minute": int(state.minute), "day": 1 + int((LegacyWorld.START_CLOCK_MINUTES + int(state.minute)) / 1440),
		"clock": LegacyWorld.clock_text(int(state.minute)), "turn": int(state.turn), "health": int(state.player.health),
		"hydration": int(state.player.hydration), "nutrition": int(state.player.nutrition), "carried_water": int(state.player.inventory.water),
		"cistern_water": int(state.world.cistern_water), "roof_repaired": bool(state.world.roof_repaired),
		"cell": "%d, %d" % [state.player.cell[0], state.player.cell[1]], "alive": bool(state.player.alive),
		"busy": false, "paused": paused, "pause_kind": pause_kind, "mode": "exploration", "weather": str(simulation.weather().name),
		"graphics_quality": str(Graphics.PRESETS[int(view.graphics_quality)].id),
		"sun_shadows_enabled": bool(view.sun.shadow_enabled),
		"position": [int(state.exploration.x_mm), int(state.exploration.z_mm)]})
