extends Node3D

## Composition root. Simulation and presentation are composed here.
const Simulation = preload("res://src/simulation/simulation.gd")
const SaveStore = preload("res://src/persistence/save_store.gd")
const World = preload("res://src/content/world_definition.gd")
const WorldView = preload("res://src/presentation/world_view.gd")
const OrbitCamera = preload("res://src/presentation/orbit_camera.gd")
const Hud = preload("res://src/presentation/hud.gd")
const Sound = preload("res://src/presentation/audio_controller.gd")
const Terrain = preload("res://src/presentation/terrain_view.gd")
const WebBridge = preload("res://src/presentation/web_bridge.gd")

var simulation = Simulation.new()
var web_bridge = WebBridge.new()
var view: Node3D
var camera: Camera3D
var hud: CanvasLayer
var sound: Node
var selected: Dictionary = {}
var busy := false
var smoke_checks := 0
var smoke_errors: Array[String] = []
var smoke_deadline_msec: int = 0

func _ready() -> void:
	set_process(false)
	simulation.new_game(81733)
	## Developer captures can start from a validated saved watch, including a
	## first-week policy checkpoint. Failed loads never fall back to a new scene.
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--watch="):
			var loaded: Dictionary = SaveStore.load_into(simulation,argument.trim_prefix("--watch="))
			if not loaded.ok:
				push_error("Capture watch could not load: "+str(loaded.reason))
				get_tree().quit(2)
				return
	view = WorldView.new()
	view.name = "WorldView"
	add_child(view)
	view.build(simulation.state)
	camera = OrbitCamera.new()
	camera.name = "SurveyCamera"
	add_child(camera)
	hud = Hud.new()
	add_child(hud)
	hud.command_selected.connect(_select_command)
	hud.location_selected.connect(_select_poi)
	hud.commit_requested.connect(_commit)
	hud.save_requested.connect(_save)
	hud.load_requested.connect(_load)
	hud.restart_requested.connect(_restart)
	hud.mute_requested.connect(_mute)
	sound = Sound.new()
	add_child(sound)
	hud.update_state(simulation.snapshot())
	web_bridge.action_requested.connect(_on_web_action)
	if OS.has_feature("web"):
		_activate_web_bridge.call_deferred()
	if "--smoke-test" in OS.get_cmdline_user_args():
		_run_smoke.call_deferred()
	else:
		for argument in OS.get_cmdline_user_args():
			if argument.begins_with("--capture="):
				_capture_and_quit.call_deferred(argument.trim_prefix("--capture="))

func _activate_web_bridge() -> void:
	if not OS.has_feature("web"):
		return
	## Ready means the composed scene has reached a rendered frame. Native/headless
	## paths never await this Web-only readiness handshake.
	await RenderingServer.frame_post_draw
	web_bridge.activate()
	_publish_web_summary()

func _process(_delta: float) -> void:
	## Smoke timeout uses real elapsed time; software-rendered frame delta can be clamped.
	if smoke_deadline_msec > 0 and Time.get_ticks_msec() >= smoke_deadline_msec:
		set_process(false)
		push_error("Rendered smoke exceeded 450 wall-clock seconds; busy=%s, selected=%s"%[busy,selected])
		get_tree().quit(2)

func _input(event: InputEvent) -> void:
	## Reserve planning shortcuts before a focused Button can activate on Space/Enter.
	## Block them while resolving or reading help; Tab remains ordinary UI navigation.
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_SPACE:
			get_viewport().set_input_as_handled()
			if busy or (hud and hud.help_panel.visible):
				return
			_select_command({"type":"wait","duration":15})
		elif event.physical_keycode in [KEY_ENTER,KEY_KP_ENTER] and not selected.is_empty():
			get_viewport().set_input_as_handled()
			if busy or (hud and hud.help_panel.visible):
				return
			_commit()

func _unhandled_input(event: InputEvent) -> void:
	if busy:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for id in World.POIS:
			var point: Array = World.POIS[id].render_position
			var anchor := Vector3(point[0],World.height_m(point[0],point[1])+1.1,point[1])
			var radius: float = 50.0 if id == "shelter" else 26.0
			if camera.unproject_position(anchor).distance_to(event.position) < radius:
				_select_poi(id)
				return
		var origin: Vector3 = camera.project_ray_origin(event.position)
		var direction: Vector3 = camera.project_ray_normal(event.position)
		var query := PhysicsRayQueryParameters3D.create(origin,origin+direction*250)
		var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			var position_on_ground: Vector3 = hit.position
			var cell := [int(round(position_on_ground.x/World.CELL_SIZE)),int(round(position_on_ground.z/World.CELL_SIZE))]
			_select_command({"type":"move","target":cell})
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE:
				selected.clear()
				view.show_path([])
				hud.clear_plan()
			KEY_1: _select_poi("shelter")
			KEY_2: _select_poi("mast")
			KEY_3: _select_poi("cargo")
			KEY_4: _select_poi("reeds")
			KEY_F5:
				if not OS.has_feature("web"):
					_save()
			KEY_F9:
				if not OS.has_feature("web"):
					_load()
			KEY_M: _mute()
			KEY_F:
				camera.focus_point = Terrain.cell_position(simulation.state.player.cell)
				camera.refresh()
			KEY_N:
				if not simulation.state.player.alive:
					_restart()

func _select_command(command: Dictionary) -> void:
	if busy:
		return
	var kind: String = str(command.get("type",""))
	if Simulation.ACTIONS.has(kind):
		var site: String = Simulation.ACTIONS[kind].poi
		if not site.is_empty():
			hud.focus_site(site)
	selected = command.duplicate(true)
	var plan: Dictionary = simulation.preview(selected)
	hud.show_plan(selected,plan)
	view.show_path(plan.get("path",[]))

func _select_poi(id: String) -> void:
	var poi: Dictionary = World.POIS[id]
	hud.focus_site(id)
	if World.at_poi(simulation.state.player.cell,id):
		_select_command({"type":poi.action})
	else:
		_select_command({"type":"move","target":poi.cell.duplicate()})
	hud.show_notice("%s — %s"%[poi.name,poi.description])

func _commit() -> void:
	if busy or selected.is_empty():
		return
	var plan: Dictionary = simulation.preview(selected)
	if not plan.ok:
		hud.show_plan(selected,plan)
		return
	busy = true
	hud.set_busy(true)
	var command: Dictionary = selected.duplicate(true)
	var result: Dictionary = simulation.dispatch(command)
	selected.clear()
	view.show_path([])
	view.sync(simulation.snapshot(),plan.path if command.type == "move" else [])
	hud.update_state(simulation.snapshot())
	_publish_web_summary()
	hud.clear_plan()
	sound.action_resolved(result.interrupted)
	hud.show_notice(result.reason if result.interrupted else "%s · %d minutes committed."%[plan.action_label,result.elapsed])
	if command.type == "move" and view.movement and view.movement.is_running():
		await view.movement.finished
	busy = false
	hud.set_busy(false)
	_publish_web_summary()

func _save() -> void:
	var result: Dictionary = SaveStore.save(simulation)
	var message: String = "Save failed: "+str(result.get("error",result.get("reason","Unknown error")))
	if result.ok:
		message = "Watch recorded. F9 returns to this moment."
		if OS.has_feature("web"):
			message = "Watch saved in this browser. Use Load to return to it." if OS.is_userfs_persistent() else "Watch saved for this session. Export a file to keep it after closing this page."
	_show_notice(message)
	_publish_web_summary()

func _load() -> void:
	if busy:
		return
	var result: Dictionary = SaveStore.load_into(simulation)
	if result.ok:
		selected.clear()
		view.show_path([])
		view.sync(simulation.snapshot())
		hud.update_state(simulation.snapshot())
		hud.clear_plan()
		_show_notice("Recorded watch restored. The water remembers its hour.")
	else:
		_show_notice("Load failed: "+str(result.get("error",result.get("reason","Unknown error"))))
	_publish_web_summary()

func _restart() -> void:
	if busy:
		return
	simulation.new_game(81733)
	selected.clear()
	view.show_path([])
	view.sync(simulation.snapshot())
	hud.update_state(simulation.snapshot())
	hud.clear_plan()
	_show_notice("A new watch begins at Witness Nine.")
	_publish_web_summary()

func _show_notice(message: String) -> void:
	hud.show_notice(message)
	web_bridge.notify(message)

func _publish_web_summary() -> void:
	if not OS.has_feature("web"):
		return
	var state: Dictionary = simulation.snapshot()
	var minute: int = int(state.minute)
	web_bridge.update({
		"minute": minute,
		"day": 1+int((World.START_CLOCK_MINUTES+minute)/World.DAY_MINUTES),
		"clock": World.clock_text(minute),
		"turn": int(state.turn),
		"health": int(state.player.health),
		"hydration": int(state.player.hydration),
		"nutrition": int(state.player.nutrition),
		"carried_water": int(state.player.inventory.water),
		"cistern_water": int(state.world.cistern_water),
		"roof_repaired": bool(state.world.roof_repaired),
		"cell": "%d, %d"%[state.player.cell[0],state.player.cell[1]],
		"alive": bool(state.player.alive),
		"busy": busy
	})

func _on_web_action(action: String, text: String) -> void:
	if action == "help":
		hud.help_panel.visible = not hud.help_panel.visible
		return
	if busy:
		_show_notice("Wait for the current action to finish before using watch controls.")
		_publish_web_summary()
		return
	match action:
		"save": _save()
		"load": _load()
		"export": _export_watch()
		"import": _import_watch(text)

func _export_watch() -> void:
	var encoded: Dictionary = SaveStore.encode(simulation.snapshot())
	if not encoded.ok:
		_show_notice("Export failed: "+str(encoded.reason))
		return
	web_bridge.download_watch(encoded.text)
	_show_notice("Watch file download requested. Keep it to restore this watch.")

func _import_watch(text: String) -> void:
	var result: Dictionary = SaveStore.restore_text(simulation, text)
	if not result.ok:
		## Validation failure preserves the current state and every pending-plan view.
		_show_notice("Import rejected: "+str(result.reason))
		_publish_web_summary()
		return
	selected.clear()
	view.show_path([])
	view.sync(simulation.snapshot())
	hud.update_state(simulation.snapshot())
	hud.clear_plan()
	_show_notice("Watch imported. Use Save to replace this browser's recorded watch.")
	_publish_web_summary()

func _mute() -> void:
	hud.show_notice("Sound muted." if sound.toggle_mute() else "Sound restored.")

func _capture_and_quit(path: String) -> void:
	if "--neutral-light" in OS.get_cmdline_user_args():
		view.set_review_lighting(true)
	if "--detail-view" in OS.get_cmdline_user_args():
		camera.focus_point = Vector3(-5.0,1.8,-3.2)
		camera.size = 18.0
		camera.elevation = 0.64
		camera.azimuth = 0.70
		camera.refresh()
		hud.root.hide()
	for i in range(12):
		await get_tree().process_frame
	await _capture(path)
	get_tree().quit()

func _capture(path: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	var error: Error = image.save_png(path)
	if error != OK:
		push_error("Capture failed: %s (%s)"%[path,error_string(error)])

func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	event = InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = false
	Input.parse_input_event(event)
	await get_tree().process_frame

func _click_button(button: Button) -> void:
	await get_tree().process_frame
	var point: Vector2 = button.get_global_rect().get_center()
	for pressed in [true,false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = point
		click.pressed = pressed
		Input.parse_input_event(click)
		await get_tree().process_frame

func _check(condition: bool,message: String) -> void:
	smoke_checks += 1
	if not condition:
		smoke_errors.append(message)
		push_error("SMOKE: "+message)

func _smoke_action(command: Dictionary) -> void:
	print("SMOKE_ACTION "+JSON.stringify(command))
	_select_command(command)
	_check(simulation.preview(command).ok,"Action rejected: "+str(command))
	await _commit()
	await get_tree().process_frame

func _run_smoke() -> void:
	## Exercises actual composition and injected input, with native rendering enabled.
	smoke_deadline_msec = Time.get_ticks_msec() + 450000
	set_process(true)
	var output := "res://reports/local"
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--output="):
			output = argument.trim_prefix("--output=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	for i in range(8):
		await get_tree().process_frame
	_check(view.player != null and view.wildlife.size()==2,"Representative actors loaded")
	_check(view.animation_player != null,"Surveyor rig loaded")
	_check(hud.layout_fits(),"HUD panels clip or overlap at the benchmark size")
	_check(view.cistern_marker != null and view.gutter_broken.visible and not view.gutter_repaired.visible,"Broken catchment or cistern marker missing")
	await _capture(output+"/witness-nine-low.png")
	print("SMOKE_CAPTURE low")
	## Regression: an interrupted first step keeps the player at the route origin.
	var stopped_state: Dictionary = simulation.snapshot()
	var stopped_plan: Dictionary = simulation.preview({"type":"move","target":World.POIS.mast.cell.duplicate()})
	view.sync(stopped_state,stopped_plan.path)
	_check(not view.movement or not view.movement.is_running(),"Unreached route was animated after a zero-step interruption")
	_check(view.player.position.is_equal_approx(Terrain.cell_position(stopped_state.player.cell)),"Zero-step interruption moved the visual player")
	var minute_before: int = simulation.state.minute
	await _key(KEY_Q)
	await _key(KEY_E)
	print("SMOKE_INPUT camera")
	_check(simulation.state.minute==minute_before,"Camera consumed simulation time")
	## Regression: Space must plan waiting, even on a focused enabled Commit button.
	_select_command({"type":"move","target":World.POIS.mast.cell.duplicate()})
	var before_shortcuts: Dictionary = simulation.snapshot()
	hud.commit.grab_focus()
	await _key(KEY_SPACE)
	_check(hud.commit.has_focus() and selected=={"type":"wait","duration":15},"Focused Space did not select a 15-minute wait")
	_check(simulation.snapshot()==before_shortcuts and not busy,"Focused Space committed work or changed the world")
	var notes_were_visible: bool = hud.journal_panel.visible
	await _key(KEY_J)
	_check(hud.commit.has_focus() and hud.journal_panel.visible!=notes_were_visible,"J did not fold field notes with button focus")
	await _key(KEY_J)
	_check(hud.journal_panel.visible==notes_were_visible and simulation.snapshot()==before_shortcuts,"J did not restore notes without spending time")
	hud.commit.release_focus()
	selected.clear()
	view.show_path([])
	hud.clear_plan()
	var screen: Vector2 = camera.unproject_position(Terrain.cell_position(World.POIS.mast.cell))
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = screen
	click.pressed = true
	Input.parse_input_event(click)
	await get_tree().process_frame
	click = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = screen
	click.pressed = false
	Input.parse_input_event(click)
	await get_tree().process_frame
	_check(selected.get("type","")=="move","Terrain click did not plan movement")
	_check(simulation.state.minute==minute_before,"Planning consumed simulation time")
	print("SMOKE_INPUT route "+JSON.stringify(selected))
	## Enter must commit even when a landmark button retains keyboard focus.
	hud.poi_buttons["mast"].grab_focus()
	await _key(KEY_ENTER)
	hud.poi_buttons["mast"].release_focus()
	print("SMOKE_INPUT commit busy=",busy)
	while busy:
		await get_tree().process_frame
	print("SMOKE_MOVE complete")
	_check(simulation.state.minute>minute_before,"Enter did not commit planned route")
	if simulation.state.player.cell != World.POIS.mast.cell:
		await _smoke_action({"type":"move","target":World.POIS.mast.cell.duplicate()})
	await _smoke_action({"type":"survey"})
	_check(simulation.state.world.mast_surveyed,"Mast did not reveal forecast")
	await _smoke_action({"type":"move","target":World.POIS.cargo.cell.duplicate()})
	await _smoke_action({"type":"salvage"})
	_check(simulation.state.world.cargo_salvaged,"Cargo recovery failed")
	await _smoke_action({"type":"move","target":World.POIS.shelter.cell.duplicate()})
	await _smoke_action({"type":"rest"})
	var saved: Dictionary = simulation.snapshot()
	var save_path: String = output+"/smoke-watch.json"
	_check(SaveStore.save(simulation,save_path).ok,"Integrated save failed")
	await _smoke_action({"type":"wait","duration":15})
	_check(SaveStore.load_into(simulation,save_path).ok,"Integrated load failed")
	_check(simulation.snapshot()==saved,"Integrated save/load changed state")
	view.sync(simulation.snapshot())
	hud.update_state(simulation.snapshot())
	await _smoke_action({"type":"wait","duration":60})
	hud.show_notice("HIGH-WATER WATCH  /  The same landscape, changed by your commitments.")
	for i in range(5):
		await get_tree().process_frame
	await _capture(output+"/witness-nine-high.png")
	var samples: Array[float] = []
	var previous: int = Time.get_ticks_usec()
	for i in range(90):
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		if i >= 10:
			samples.append(float(now-previous)/1000.0)
		previous = now
	samples.sort()
	var baseline_minute: int = int(simulation.state.minute)
	var baseline_draw_calls: float = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var baseline_primitives: float = Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	## Complete the provisioning loop through the same native composition. The
	## autonomous seven-day experiment remains a separate headless gate.
	await _smoke_action({"type":"wait","duration":60})
	await _smoke_action({"type":"move","target":World.POIS.reeds.cell.duplicate()})
	await _smoke_action({"type":"forage"})
	await _smoke_action({"type":"forage"})
	var minute_before_harvest: int = int(simulation.state.minute)
	await _click_button(hud.site_buttons["Harvest roots"])
	_check(selected.get("type","")=="harvest" and simulation.state.minute==minute_before_harvest,"Root work button did not plan without time")
	_check(hud.materials.text.to_lower().contains("root"),"Harvest preview omitted its actual output")
	await _commit()
	_check(simulation.state.player.inventory.raw_roots==2,"Native harvest did not add its finite roots")
	await _smoke_action({"type":"move","target":World.POIS.shelter.cell.duplicate()})
	hud.focus_site("shelter")
	await _click_button(hud.site_buttons["Repair roof"])
	_check(selected.get("type","")=="repair_roof" and simulation.preview(selected).ok,"Repair button did not select available shelter work")
	await _commit()
	_check(simulation.state.world.roof_repaired and simulation.state.player.inventory.scrap==0,"Native repair did not consume fittings and persist")
	_check(view.gutter_repaired.visible and not view.gutter_broken.visible,"Repair did not switch the visible connector")
	await _smoke_action({"type":"cook"})
	_check(simulation.state.player.inventory.raw_roots==0 and simulation.state.player.inventory.ration==3,"Native cooking did not convert raw food")
	await _smoke_action({"type":"draw_water"})
	_check(simulation.state.world.cistern_water==0 and simulation.state.player.inventory.water==5,"Native water draw did not transfer finite storage")
	await _smoke_action({"type":"eat"})
	_check(simulation.state.player.inventory.ration==2 and simulation.state.player.nutrition>900,"Native meal did not consume food and restore nutrition")
	await _smoke_action({"type":"drink"})
	_check(SaveStore.save(simulation,output+"/repaired-watch.json").ok,"Repaired watch could not be recorded")
	var before_long_rest: int = int(simulation.state.minute)
	await _smoke_action({"type":"rest","duration":360})
	_check(simulation.state.minute==before_long_rest+360,"Prepared six-hour rest did not finish")
	_check(simulation.state.world.cistern_water>=3 and view.rainfall.visible,"Rain failed to replenish and appear during the long watch")
	_check(is_equal_approx(view.cistern_marker.position.y,0.95+float(simulation.state.world.cistern_water)*0.10),"Cistern pointer disagrees with stored water")
	_check(view.environment.ambient_light_energy<0.4,"The overnight watch did not change the lighting")
	_check(hud.layout_fits(),"Provisioning HUD clips or overlaps after long field notes")
	var camp: Dictionary = simulation.snapshot()
	_check(SaveStore.save(simulation,output+"/rain-watch.json").ok,"Rain watch could not be recorded")
	await _smoke_action({"type":"draw_water"})
	_check(SaveStore.load_into(simulation,output+"/rain-watch.json").ok,"Provisioned watch could not reload")
	view.sync(simulation.snapshot())
	hud.update_state(simulation.snapshot())
	_check(simulation.snapshot()==camp and view.gutter_repaired.visible,"Provisioning save changed resources, time or repair presentation")
	## Portable import uses the same validated restore boundary as local saving.
	## A rejected candidate must leave the player's current plan visible and intact.
	var pending_watch: Dictionary = {"type":"wait","duration":15}
	_select_command(pending_watch)
	var pending_cost: String = hud.cost.text
	var pending_materials: String = hud.materials.text
	_import_watch("This is not a watch envelope.")
	_check(simulation.snapshot()==camp and selected==pending_watch,"Rejected portable import changed the watch or pending intent")
	_check(hud.cost.text==pending_cost and hud.materials.text==pending_materials,"Rejected portable import cleared the visible preview")
	var portable: Dictionary = SaveStore.encode(camp)
	_check(portable.ok,"Current watch could not be encoded for portable restore")
	if portable.ok:
		_import_watch(portable.text)
		_check(simulation.snapshot()==camp and selected.is_empty(),"Valid portable import did not restore transactionally and clear the plan")
	## Exercise the actual six-hour preparation control, then restore the retained
	## camp so the visual benchmark still represents the same minute674 watch.
	hud.focus_site("shelter")
	_check(hud.site_buttons.has("Prepare + rest 6h"),"Six-hour preparation control is missing")
	if hud.site_buttons.has("Prepare + rest 6h"):
		var before_preparation: Dictionary = simulation.snapshot()
		await _click_button(hud.site_buttons["Prepare + rest 6h"])
		_check(selected=={"type":"prepare_watch","duration":360} and simulation.snapshot()==before_preparation,"Preparation button failed to plan six hours without spending time")
		var watch_plan: Dictionary = simulation.preview(selected)
		_check(watch_plan.ok,"Six-hour preparation was rejected at the provisioned shelter")
		if watch_plan.ok:
			_check(int(watch_plan.water_cost)>0 and int(watch_plan.duration)>360,"Preparation omitted the necessary carried water or its time cost")
			_check(hud.materials.text.to_lower().contains("water"),"Preparation preview omitted its supply cost")
			await _commit()
			var after_preparation: Dictionary = simulation.snapshot()
			_check(int(after_preparation.minute)==int(before_preparation.minute)+int(watch_plan.duration),"Prepared rest did not spend its quoted preparation and rest minutes")
			_check(int(after_preparation.player.inventory.water)==int(before_preparation.player.inventory.water)-int(watch_plan.water_cost),"Prepared rest spent a different water amount than quoted")
			_check(int(after_preparation.player.inventory.ration)==int(before_preparation.player.inventory.ration)-int(watch_plan.ration_cost),"Prepared rest spent a different ration amount than quoted")
			_check(int(after_preparation.player.hydration)==int(watch_plan.projected_hydration) and int(after_preparation.player.nutrition)==int(watch_plan.projected_nutrition),"Prepared rest disagrees with its projected condition")
	_check(SaveStore.load_into(simulation,output+"/rain-watch.json").ok,"Benchmark watch did not reload after the preparation experiment")
	selected.clear()
	view.show_path([])
	view.sync(simulation.snapshot())
	hud.update_state(simulation.snapshot())
	hud.clear_plan()
	_check(simulation.snapshot()==camp and int(simulation.state.minute)==674,"Preparation experiment altered the retained minute674 visual benchmark")
	_check(hud.layout_fits(),"Prepared-watch controls clip or overlap the benchmark HUD")
	hud.show_notice("THE ROOF HOLDS  /  Rain gathers while the watch rests.")
	for i in range(5):
		await get_tree().process_frame
	await _capture(output+"/witness-nine-rain.png")
	var report := {"checks":smoke_checks,"failures":smoke_errors,"engine":Engine.get_version_info().string,"renderer":RenderingServer.get_current_rendering_method(),"device":RenderingServer.get_video_adapter_name(),"resolution":[get_viewport().size.x,get_viewport().size.y],"seed":81733,"baseline_minute":baseline_minute,"final_minute":simulation.state.minute,"roof_repaired":simulation.state.world.roof_repaired,"cistern_water":simulation.state.world.cistern_water,"frame_sample_count":samples.size(),"frame_p50_ms":samples[int(samples.size()*0.5)],"frame_p95_ms":samples[int(samples.size()*0.95)],"draw_calls":baseline_draw_calls,"primitives":baseline_primitives,"note":"Frame diagnostics sample the high-water baseline at minute127 before the provisioning scenario. Software timing is not a target-GPU performance claim."}
	var file := FileAccess.open(output+"/render-smoke.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"\t"))
	file.close()
	print("RENDER_SMOKE "+JSON.stringify(report))
	get_tree().quit(0 if smoke_errors.is_empty() else 1)
