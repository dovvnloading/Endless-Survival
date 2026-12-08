extends SceneTree
## Actual native gallery of expanded locations. Positions are declared save
## fixtures, not claims of walking there; journey acceptance is a separate test.
const World = preload("res://src/content/expedition_world.gd")
const Store = preload("res://src/persistence/expedition_store.gd")
var game: Node3D
var output := "res://reports/local/atlas-gallery"
var run_id := ""
var checks := 0
var failures: Array[String] = []
var captures: Array[Dictionary] = []

func _initialize() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--output="): output = argument.trim_prefix("--output=")
		if argument.begins_with("--run-id="): run_id = argument.trim_prefix("--run-id=")
	_run.call_deferred()

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game._controlled_test = true
	game.set_process(false)
	game.hud.notice.hide()
	await _settle()
	game._pause("map")
	game.hud._select_chart_site("ash_waystation")
	await _capture("atlas-overview.png", "The full expanded chart, public trails, named locations and field commission; ordinary map UI.")
	game._resume()
	_place("ash_waystation", 0.50, 0.35, 18.0)
	await _capture("atlas-refuge-damaged.png", "Declared position fixture at Ashbound Refuge, with one fitting and two reeds supplied for the repair interaction check.")
	var before: Dictionary = game.simulation.snapshot()
	var repair: Dictionary = game.simulation.start_action("repair_camp", 0, "ash_waystation")
	_check(bool(repair.ok), "The rendered refuge accepts ordinary timed repair")
	if repair.ok:
		for tick in range(1200): game.simulation.step()
	game._after_restore()
	_check(game.simulation.state.fieldwork.camps.ash_waystation.repaired, "The restored refuge is driven by completed authoritative work")
	_check(int(game.simulation.state.player.inventory.scrap) == int(before.player.inventory.scrap) - 1 and int(game.simulation.state.player.inventory.reed) == int(before.player.inventory.reed) - 2, "The rendered repair spends its actual finite materials once")
	await _capture("atlas-refuge-restored.png", "Same refuge after 1,200 public fixed steps completed its repair; roof, cistern and shelter state project from the simulation.")
	for spec in [["ash_crown", -0.7, 0.32, 22.0], ["glass_spire", 0.65, 0.34, 24.0], ["reed_observatory", -0.5, 0.32, 22.0], ["basalt_archive", 0.5, 0.32, 22.0]]:
		_place(spec[0], spec[1], spec[2], spec[3])
		await _capture("atlas-" + str(spec[0]).replace("_", "-") + ".png", "Declared position fixture at " + str(World.SITES[spec[0]].name) + "; normal saved-clock rendering and ordinary HUD. This gallery does not establish route traversal.")
	var report := {"status": "passed" if failures.is_empty() else "failed", "checks": checks, "failures": failures, "run_id": run_id,
		"renderer": RenderingServer.get_current_rendering_method(), "device": RenderingServer.get_video_adapter_name(), "display": DisplayServer.get_name(),
		"engine": Engine.get_version_info().string, "resolution": [int(root.size.x), int(root.size.y)], "seed": 81733, "captures": captures,
		"scope": "Actual native frames from declared position fixtures and one public timed repair. Normal game materials and lighting. Not a human journey, target-hardware frame benchmark, or production-art acceptance."}
	var file := FileAccess.open(output.path_join("atlas-gallery.json"), FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(report, "\t", true))
		file.close()
	else: _check(false, "The atlas gallery report writes")
	print("ATLAS GALLERY: %d checks, %d failures" % [checks, failures.size()])
	for failure in failures: print("FAIL: " + failure)
	game.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)

func _place(id: String, azimuth: float, elevation: float, distance: float) -> void:
	var fixture: Dictionary = game.simulation.snapshot()
	var point: Vector3 = World.site_position(id)
	fixture.exploration.x_mm = roundi(point.x * 1000.0)
	fixture.exploration.z_mm = roundi(point.z * 1000.0)
	fixture.player.cell = [roundi(point.x / 2.0), roundi(point.z / 2.0)]
	fixture.exploration.tick = 0
	fixture.exploration.job = {}
	for key in ["moving_ticks", "sheltered_ticks", "rest_ticks", "rain_units", "max_depth_mm"]: fixture.exploration[key] = 0
	fixture.player.inventory.scrap = maxi(1, int(fixture.player.inventory.scrap))
	fixture.player.inventory.reed = maxi(2, int(fixture.player.inventory.reed))
	if not id in fixture.exploration.discovered: fixture.exploration.discovered.append(id)
	var encoded: Dictionary = Store.encode(fixture)
	_check(bool(encoded.ok), id + " capture fixture passes complete save validation")
	if not encoded.ok: return
	var restored: Dictionary = Store.restore_text(game.simulation, encoded.text)
	_check(bool(restored.ok), id + " capture fixture restores through the production boundary")
	game.camera.azimuth = azimuth
	game.camera.elevation = elevation
	game.camera.target_distance = distance
	game._after_restore()
	game.hud.notice.hide()

func _settle() -> void:
	for frame in range(36):
		game._project(0.05, 1.0)
		await process_frame
		await RenderingServer.frame_post_draw
		var metrics: Dictionary = game.view.metrics()
		if frame >= 5 and int(metrics.pending_chunks) == 0 and int(metrics.pending_scenery) == 0: return
	_check(false, "Streaming queues settle before a gallery capture")

func _capture(filename: String, note: String) -> void:
	var snapshot: Dictionary = game.simulation.snapshot()
	print("EXPEDITION PROGRESS: " + JSON.stringify({"atlas_capture": filename, "stage": "settling"}))
	await _settle()
	game._refresh_hud()
	await process_frame
	await RenderingServer.frame_post_draw
	var catalog: Dictionary = _catalog_state() if game.hud.map_panel.visible else {}
	if not catalog.is_empty():
		_check(bool(catalog.selection_visible), filename + " shows its selected catalog row fully inside the list viewport")
	var frame: Image = root.get_texture().get_image()
	_check(frame != null and not frame.is_empty(), filename + " has rendered pixels")
	if frame == null or frame.is_empty(): return
	_check(frame.save_png(output.path_join(filename)) == OK, filename + " writes successfully")
	var metrics: Dictionary = game.view.metrics()
	_check(int(metrics.resident_chunks) <= 25 and int(metrics.scenery_chunks) <= 9 and bool(metrics.complete_visible_coverage), filename + " retains bounded complete terrain")
	_check(int(metrics.horizon_chunks) <= 144 and bool(metrics.complete_horizon_coverage), filename + " retains bounded complete horizon coverage")
	_check(game.simulation.snapshot() == snapshot, filename + " capture cannot mutate gameplay")
	captures.append({"file": filename, "note": note, "normal_build_appearance": true,
		"minute": snapshot.minute, "tick": snapshot.exploration.tick, "position_mm": [snapshot.exploration.x_mm, snapshot.exploration.z_mm],
		"weather": game.simulation.weather(), "fieldwork": snapshot.fieldwork, "pixels": [frame.get_width(), frame.get_height()],
		"camera_position": [game.camera.position.x, game.camera.position.y, game.camera.position.z],
		"camera_rotation": [game.camera.rotation.x, game.camera.rotation.y, game.camera.rotation.z], "residency": metrics, "catalog": catalog})
	print("EXPEDITION PROGRESS: " + JSON.stringify({"atlas_capture": filename, "stage": "written"}))

func _catalog_state() -> Dictionary:
	var list: ItemList = game.hud.site_list
	var id: String = game.hud._selected_site
	var index: int = game.hud._listed_sites.find(id)
	var selected: PackedInt32Array = list.get_selected_items()
	var offset := Vector2(list.get_h_scroll_bar().value, list.get_v_scroll_bar().value)
	var row: Rect2 = list.get_item_rect(index) if index >= 0 else Rect2()
	var visible_row := Rect2(row.position - offset, row.size)
	var visible: bool = index >= 0 and selected == PackedInt32Array([index]) and visible_row.has_area() \
		and Rect2(Vector2.ZERO, list.size).encloses(visible_row) \
		and list.get_item_at_position(visible_row.get_center(), true) == index
	return {"selected_site": id, "selected_index": index, "selected_items": Array(selected),
		"scroll_offset": [offset.x, offset.y], "list_size": [list.size.x, list.size.y],
		"item_rect": [row.position.x, row.position.y, row.size.x, row.size.y],
		"visible_item_rect": [visible_row.position.x, visible_row.position.y, visible_row.size.x, visible_row.size.y],
		"selection_visible": visible}

func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition: failures.append(message)
