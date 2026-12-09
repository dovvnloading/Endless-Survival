extends SceneTree
## Headless application integration. Actual InputEvents traverse the composition
## root; fixed steps are delivered explicitly. This does not claim visual review.
const Store = preload("res://src/persistence/expedition_store.gd")
const World = preload("res://src/content/expedition_world.gd")
const Expedition = preload("res://src/simulation/expedition.gd")
const Graphics = preload("res://src/presentation/graphics_quality.gd")
var checks := 0
var failures: Array[String] = []
var game: Node3D

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	# Headless Window starts at 100 × 100. Exercise an explicit desktop window,
	# then real compact sizes below; do not rely on a scaled design viewport.
	root.size = Vector2i(1600, 1000)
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
	await _verify_initial_atlas_layout()
	var initial: Vector3 = game.simulation.position_m()
	await _key(KEY_W, true)
	for tick in range(20):
		game._step()
	await _key(KEY_W, false)
	_check(game.simulation.position_m().distance_to(initial) > 2.0, "W input walks continuously through core")
	_check(int(game.simulation.state.exploration.tick) == 20, "movement accumulates real-time ticks")
	await _key(KEY_M, true)
	_check(game.paused and game.hud.map_panel.visible, "M opens map and pauses")
	await _verify_atlas_controls()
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
	await _key(KEY_W, true)
	await _key(KEY_SHIFT, true)
	var before_drinking: Vector3 = game.simulation.position_m()
	await _key(KEY_1, true)
	_check(not game.simulation.state.exploration.job.is_empty(), "quick-use starts asynchronous work")
	_check(int(game.simulation.state.player.inventory.water) == water - 1, "quick-use spends once at acceptance")
	_check(game.held.has(KEY_W) and game.held.has(KEY_SHIFT), "starting a carried drink preserves held walking and sprint intent")
	for tick in range(13): game._step()
	var drinking_distance: float = game.simulation.position_m().distance_to(before_drinking)
	_check(drinking_distance > 1.0 and drinking_distance <= 13.0 * Expedition.WALK_MM_PER_TICK / 1000.0 + 0.1
		and game.simulation.state.exploration.job.get("kind", "") == "drink",
		"held movement continues during drinking at walking speed even with sprint held")
	await _key(KEY_W, false)
	await _key(KEY_SHIFT, false)
	game._save()
	var saved: Dictionary = game.simulation.snapshot()
	for tick in range(11): game._step()
	game._load()
	_check(game.simulation.snapshot() == saved, "application save/load restores active job and partial minute")
	game._web_action("import", "{bad-json")
	_check(game.simulation.snapshot() == saved, "invalid portable import preserves entire live expedition")
	await _verify_graphics_controls()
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
	await _verify_field_context()
	await _key(KEY_B, true)
	_check(game.hud.work_panel.visible and not game.paused, "site work remains a live-world panel")
	var encoded: Dictionary = Store.encode(game.simulation.snapshot())
	_check(bool(encoded.ok), "integrated expedition remains save-valid")
	var metrics: Dictionary = game.view.metrics()
	_check(int(metrics.get("scenery_chunks", 100)) <= 9, "presentation obeys scenery residency bound")
	await _verify_compact_hud()
	print("EXPEDITION INTEGRATION: %d checks, %d failures" % [checks, failures.size()])
	for failure in failures: print("FAIL: " + failure)
	game.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)

func _verify_compact_hud() -> void:
	# Exercise actual small-window layout and public quick-use signals. These
	# geometry checks complement, rather than replace, native frame inspection.
	var original_state: Dictionary = game.simulation.snapshot()
	var original_size: Vector2i = root.size
	var original_scale: Vector2i = root.content_scale_size
	game.simulation.new_game(81733)
	game._after_restore()
	game._resume()
	game._refresh_hud()
	var hud: CanvasLayer = game.hud
	for frame in range(3): await process_frame
	_check(hud.objective_detail.get_visible_line_count() > 0 and hud.objective_detail.size.y >= 44.0
		and "0 / 9" in hud.objective_detail.text, "commission progress has visible line space instead of a collapsed ellipsis label")
	_check("1 place discovered" in hud.district_label.text, "one discovery uses a singular label")
	_check(not hud.context_panel.visible, "open country leaves the center clear when no work is in reach")
	_check(hud.quick_buttons.bandage.button.disabled and not hud.quick_buttons.drink.button.disabled,
		"quick slots distinguish usable water from an unnecessary dressing")
	var before: int = int(game.simulation.state.player.inventory.water)
	hud.quick_buttons.drink.button.pressed.emit()
	_check(game.simulation.state.exploration.job.get("kind", "") == "drink"
		and int(game.simulation.state.player.inventory.water) == before - 1,
		"clickable water slot routes through the same finite action boundary as the keyboard")
	_check(hud.quick_buttons.drink.button.disabled and hud.quick_buttons.eat.button.disabled
		and hud.context_panel.visible and "Keep walking" in hud.job_label.text,
		"active portable work disables replacement slots and shows movement-aware progress")
	game.simulation.cancel_action()
	game._refresh_hud()
	_check(root.content_scale_size == Vector2i.ZERO and root.content_scale_mode == Window.CONTENT_SCALE_MODE_CANVAS_ITEMS,
		"native runtime uses window-sized HUD coordinates without shrinking a fixed design canvas")
	var layout_state: Dictionary = game.simulation.snapshot()
	for dimensions in [Vector2i(1024, 720), Vector2i(1280, 800)]:
		game._pause("map")
		root.size = dimensions
		for frame in range(3): await process_frame
		var screen := Rect2(Vector2.ZERO, Vector2(dimensions))
		_check(root.get_visible_rect() == screen and root.get_stretch_transform().is_equal_approx(Transform2D.IDENTITY),
			"settled resize keeps native HUD coordinates aligned with the entire window")
		_check(screen.grow(1.0).encloses(hud.map_panel.get_global_rect()), "an already-open atlas follows a window resize")
		for modal in [["map", hud.map_panel], ["guide", hud.help_panel], ["journal", hud.journal_panel], ["pause", hud.pause_panel]]:
			game._pause(modal[0])
			for frame in range(3): await process_frame
			_check(screen.grow(1.0).encloses(modal[1].get_global_rect()), "%s fits a %d × %d viewport" % [modal[0], dimensions.x, dimensions.y])
			_check(not hud.controls_label.visible and hud._modal_backdrop.visible, "paused reading removes duplicate play instruments")
		game._resume()
		hud.work_panel.show()
		game._refresh_hud()
		hud.work_buttons.drink.grab_focus()
		for frame in range(3): await process_frame
		_check(screen.grow(1.0).encloses(hud.work_panel.get_global_rect())
			and hud.work_panel.get_global_rect().position.x > dimensions.x * 0.5,
			"live work stays beside the player view at %d × %d" % [dimensions.x, dimensions.y])
		_check(hud.work_hint.get_visible_line_count() > 0
			and hud.work_hint.text.begins_with(str(game.simulation.preview_action("drink").outcome_text)),
			"focused work outcomes and risks retain visible line space")
		hud.work_panel.hide()
	_check(game.simulation.snapshot() == layout_state, "display resizing and responsive menu layout leave the entire simulation unchanged")
	# Multiple simultaneous survival warnings must grow upward, never below the
	# bottom edge where the survivor could no longer read the urgent condition.
	game.simulation.state.player.health = 200
	game.simulation.state.player.hydration = 200
	game.simulation.state.player.nutrition = 200
	game.simulation.state.player.warmth = 200
	game.simulation.state.player.bleeding = 1
	game._refresh_hud()
	for frame in range(3): await process_frame
	var condition_panel: Control = hud.warning_label.get_parent().get_parent()
	_check(Rect2(Vector2.ZERO, Vector2(root.size)).encloses(condition_panel.get_global_rect())
		and "Bleeding" in hud.warning_label.text and "Hungry" in hud.warning_label.text,
		"simultaneous survival warnings remain readable inside the compact viewport")
	root.size = original_size
	root.content_scale_size = original_scale
	game.simulation.state = original_state
	game._after_restore()
	game._resume()
	for frame in range(3): await process_frame

func _verify_graphics_controls() -> void:
	## Exercise the public shortcut and the focused OptionButton through actual
	## GUI key events while an already-spent drink job is unfinished. Headless
	## checks validate settings and isolation; they do not measure GPU speed.
	var before: Dictionary = game.simulation.snapshot()
	var encoded_before: Dictionary = Store.encode(before)
	var viewport: Viewport = game.get_viewport()
	var viewport_size: Vector2 = viewport.get_visible_rect().size
	var hud_size: Vector2 = game.hud.root.size
	var before_metrics: Dictionary = game.view.metrics()
	var sun_geometry := [game.view.sun.directional_shadow_max_distance,
		game.view.sun.directional_shadow_mode, game.view.sun.shadow_bias, game.view.sun.shadow_normal_bias]
	_check(game.view.graphics_quality == Graphics.QUALITY and viewport.scaling_3d_scale == 1.0
		and viewport.scaling_3d_mode == Viewport.SCALING_3D_MODE_BILINEAR and viewport.msaa_3d == Viewport.MSAA_4X
		and int(before_metrics.graphics.requested_shadow_size) == 4096 and not before_metrics.graphics.shadow_16_bits
		and game.view.sun.shadow_enabled and before_metrics.graphics.sun_shadows_enabled,
		"new sessions preserve reference Quality: native 3D resolution, 4x MSAA, 4096 shadows and full depth precision")
	await _key(KEY_W, true)
	_check(game.held.has(KEY_W), "graphics shortcut fixture begins with real held movement input")
	await _key(KEY_G, true)
	await _key(KEY_G, false)
	await _key(KEY_W, false)
	_check(game.paused and game.pause_kind == "pause" and game.hud.pause_panel.visible
		and game.view.graphics_quality == Graphics.QUALITY and game.view.sun.shadow_enabled
		and game.held.is_empty() and not game.looking,
		"G from play opens graphics without changing Quality and clears held movement")
	_check(game.simulation.snapshot() == before, "opening graphics preserves the entire midtask expedition")
	await _key(KEY_G, true)
	await _key(KEY_G, false)
	_check(game.view.graphics_quality == Graphics.BALANCED and game.hud.graphics_selector.selected == Graphics.BALANCED
		and is_equal_approx(viewport.scaling_3d_scale, 0.75) and viewport.msaa_3d == Viewport.MSAA_2X
		and int(game.view.metrics().graphics.requested_shadow_size) == 2048
		and game.view.sun.shadow_enabled and game.view.metrics().graphics.sun_shadows_enabled,
		"paused G selects Balanced with 75 percent 3D resolution, 2x MSAA and 2048 shadows")
	await _key(KEY_G, true)
	await _key(KEY_G, false)
	_check(game.view.graphics_quality == Graphics.PERFORMANCE and game.hud.graphics_selector.selected == Graphics.PERFORMANCE
		and is_equal_approx(viewport.scaling_3d_scale, 0.5) and viewport.msaa_3d == Viewport.MSAA_DISABLED
		and int(game.view.metrics().graphics.requested_shadow_size) == 1024
		and game.view.sun.shadow_enabled and game.view.metrics().graphics.sun_shadows_enabled,
		"paused G selects Performance with half-resolution 3D, no MSAA and 1024 shadows")
	await _key(KEY_G, true)
	await _key(KEY_G, false)
	_check(game.view.graphics_quality == Graphics.MINIMUM and game.hud.graphics_selector.selected == Graphics.MINIMUM
		and is_equal_approx(viewport.scaling_3d_scale, 0.25) and viewport.msaa_3d == Viewport.MSAA_DISABLED
		and int(game.view.metrics().graphics.requested_shadow_size) == 512
		and not game.view.metrics().graphics.shadow_16_bits
		and not game.view.sun.shadow_enabled and not game.view.metrics().graphics.sun_shadows_enabled,
		"paused G selects Minimum with quarter-resolution 3D, no MSAA or sun shadows, and the 512 atlas at full depth precision")
	_check(viewport.get_visible_rect().size == viewport_size and game.hud.root.size == hud_size
		and "Interface text stays at full resolution" in game.hud.graphics_detail.text
		and "This session only" in game.hud.graphics_detail.text
		and "sun shadows off" in game.hud.graphics_selector.get_item_text(Graphics.MINIMUM)
		and "no antialiasing or sun shadows" in game.hud.graphics_detail.text,
		"presets keep the interface resolution and communicate their session-only tradeoff")
	var after_metrics: Dictionary = game.view.metrics()
	var same_geometry := true
	for key in ["resident_chunks", "scenery_chunks", "scenery_instances", "terrain_mesh_builds", "water_resource_builds", "horizon_tile_builds"]:
		same_geometry = same_geometry and before_metrics[key] == after_metrics[key]
	_check(same_geometry and sun_geometry == [game.view.sun.directional_shadow_max_distance,
		game.view.sun.directional_shadow_mode, game.view.sun.shadow_bias, game.view.sun.shadow_normal_bias],
		"graphics presets leave terrain, foliage, water residency and the established sun shadow geometry unchanged")
	for tick in range(20): game._step()
	var encoded_after: Dictionary = Store.encode(game.simulation.snapshot())
	_check(game.paused and game.held.is_empty() and game.simulation.snapshot() == before
		and encoded_before.ok and encoded_after.ok and encoded_before.text == encoded_after.text,
		"all graphics changes remain paused and produce byte-identical saved expedition state")
	game._set_graphics_quality(-1)
	game._set_graphics_quality(4)
	_check(game.view.graphics_quality == Graphics.MINIMUM and viewport.scaling_3d_scale == 0.25
		and not game.view.sun.shadow_enabled
		and game.view.metrics().graphics == after_metrics.graphics and game.paused and game.held.is_empty()
		and game.simulation.snapshot() == before, "invalid graphics selections leave presentation and the expedition intact")
	game.hud.graphics_selector.grab_focus()
	await _key(KEY_SPACE, true)
	await _key(KEY_SPACE, false)
	_check(game.hud.graphics_selector.get_popup().visible, "focused graphics selector opens its real GUI popup from the keyboard")
	for selection in range(3):
		await _key(KEY_UP, true)
		await _key(KEY_UP, false)
	await _key(KEY_ENTER, true)
	await _key(KEY_ENTER, false)
	_check(game.view.graphics_quality == Graphics.QUALITY and game.hud.graphics_selector.selected == Graphics.QUALITY
		and viewport.scaling_3d_scale == 1.0 and viewport.msaa_3d == Viewport.MSAA_4X
		and game.view.sun.shadow_enabled and game.view.metrics().graphics == before_metrics.graphics
		and sun_geometry == [game.view.sun.directional_shadow_max_distance, game.view.sun.directional_shadow_mode,
			game.view.sun.shadow_bias, game.view.sun.shadow_normal_bias],
		"ordinary GUI arrows and Enter restore the exact reference Quality rendering settings")
	_check(game.paused and game.held.is_empty() and game.simulation.snapshot() == before,
		"keyboard graphics navigation cannot resume, latch travel or alter unfinished work")
	game.hud.graphics_selector.grab_focus()
	await _key(KEY_SPACE, true)
	await _key(KEY_SPACE, false)
	for selection in range(3):
		await _key(KEY_DOWN, true)
		await _key(KEY_DOWN, false)
	await _key(KEY_ENTER, true)
	await _key(KEY_ENTER, false)
	var encoded_gui: Dictionary = Store.encode(game.simulation.snapshot())
	_check(game.view.graphics_quality == Graphics.MINIMUM and game.hud.graphics_selector.selected == Graphics.MINIMUM
		and viewport.scaling_3d_scale == 0.25 and viewport.msaa_3d == Viewport.MSAA_DISABLED
		and not game.view.sun.shadow_enabled
		and game.view.metrics().graphics == after_metrics.graphics and game.paused and game.held.is_empty()
		and game.simulation.snapshot() == before and encoded_gui.ok and encoded_gui.text == encoded_before.text,
		"ordinary GUI arrows and Enter select Minimum without changing paused midtask state or saved bytes")
	await _key(KEY_G, true)
	await _key(KEY_G, false)
	_check(game.view.graphics_quality == Graphics.QUALITY and game.hud.graphics_selector.selected == Graphics.QUALITY
		and game.view.sun.shadow_enabled
		and game.view.metrics().graphics == before_metrics.graphics and game.paused and game.held.is_empty()
		and game.simulation.snapshot() == before,
		"G cycles Minimum back to exact Quality defaults and leaves explicit resume required")
	_check(viewport.get_visible_rect().encloses(game.hud.pause_panel.get_global_rect()),
		"graphics controls remain inside the resolved pause panel viewport")
	game._resume()
	_check(not game.paused and game.held.is_empty() and game.simulation.snapshot() == before,
		"explicit resume after graphics selection preserves every prior gameplay value")

func _verify_initial_atlas_layout() -> void:
	## Reproduce the native gallery's first-show sequence before the hidden
	## catalog has received a container layout. Selection alone is insufficient.
	var before: Dictionary = game.simulation.snapshot()
	game._pause("map")
	game.hud._select_chart_site("ash_waystation")
	for frame in range(3): await process_frame
	_check(_catalog_selection_visible("ash_waystation"),
		"first map opening reveals the selected Ashbound row after layout, not only its marker and title")
	_check(game.simulation.snapshot() == before, "deferred first-map layout cannot advance or mutate the expedition")
	game._resume()

func _catalog_selection_visible(id: String) -> bool:
	var list: ItemList = game.hud.site_list
	var index: int = game.hud._listed_sites.find(id)
	if index < 0 or not list.is_visible_in_tree() or list.get_selected_items() != PackedInt32Array([index]): return false
	var row: Rect2 = list.get_item_rect(index)
	row.position -= Vector2(list.get_h_scroll_bar().value, list.get_v_scroll_bar().value)
	return row.has_area() and Rect2(Vector2.ZERO, list.size).encloses(row) \
		and list.get_item_at_position(row.get_center(), true) == index

func _verify_atlas_controls() -> void:
	## Mouse fixtures use control-local InputEvents at the chart's actual layout;
	## keyboard fixtures traverse the application's input and Godot GUI dispatch.
	## These are composition checks, not evidence of browser gesture acceptance.
	var before: Dictionary = game.simulation.snapshot()
	var hud: CanvasLayer = game.hud
	var chart: Control = hud.map_view
	_check(hud.site_list.item_count == World.SITES.size(), "atlas catalog exposes every authored destination")
	hud._select_chart_site("glass_cache")
	hud.site_filter.select(1)
	hud.site_filter.item_selected.emit(1)
	var selected: String = hud._selected_site
	_check(hud._listed_sites.size() == 5 and selected in hud._listed_sites
		and hud.site_list.get_selected_items() == PackedInt32Array([hud._listed_sites.find(selected)])
		and chart.selected_site == selected and hud.site_title.text == str(World.SITES[selected].name),
		"changing catalog filter synchronizes selected row, title and chart instead of retaining a hidden destination")
	for frame in range(2): await process_frame
	_check(_catalog_selection_visible(selected), "rebuilt filtered catalog exposes the complete selected row")
	var tracked := false
	for button in hud.map_panel.find_children("*", "Button", true, false):
		if button.text == "Track this destination":
			button.pressed.emit()
			tracked = true
	var selected_point := Vector2(World.SITES[selected].position[0], World.SITES[selected].position[1])
	_check(tracked and game.has_waypoint and game.waypoint.is_equal_approx(selected_point),
		"Track button targets the visible filtered selection through the application signal")
	hud._select_chart_site("glass_cache")
	_check(hud.site_filter.selected == 0 and hud._selected_site == "glass_cache"
		and hud.site_list.get_selected_items() == PackedInt32Array([hud._listed_sites.find("glass_cache")]),
		"chart selection outside a filter opens the all-destinations catalog and shows that row")
	for frame in range(2): await process_frame
	_check(_catalog_selection_visible("glass_cache"), "chart selection outside the filter scrolls its restored catalog row fully into view")
	hud._select_chart_site(hud._listed_sites[0])
	hud.site_list.grab_focus()
	await _key(KEY_DOWN, true)
	await _key(KEY_DOWN, false)
	_check(hud.site_list.get_selected_items() == PackedInt32Array([1])
		and hud._selected_site == hud._listed_sites[1] and game.held.is_empty(),
		"paused Down key navigates the focused catalog without latching player movement")
	_check(chart.map_rect.size.x > 0.0 and chart.map_rect.size.y > 0.0,
		"chart input uses a nonempty resolved layout")
	if chart.map_rect.size.x > 0.0 and chart.map_rect.size.y > 0.0:
		chart.reset_chart()
		var anchor: Vector2 = chart.map_rect.position + chart.map_rect.size * Vector2(0.6, 0.4)
		var anchor_world: Vector2 = chart._unproject(anchor)
		_chart_button(chart, MOUSE_BUTTON_WHEEL_UP, true, anchor)
		_check(is_equal_approx(chart.zoom, 1.25) and chart._unproject(anchor).is_equal_approx(anchor_world),
			"atlas zoom keeps the terrain coordinate beneath the cursor")
		for repeat in range(20): _chart_button(chart, MOUSE_BUTTON_WHEEL_UP, true, anchor)
		_check(is_equal_approx(chart.zoom, 5.0), "atlas wheel zoom has a finite maximum")
		_chart_button(chart, MOUSE_BUTTON_RIGHT, true, anchor)
		var motion := InputEventMouseMotion.new()
		motion.position = anchor
		motion.relative = Vector2(100000.0, -100000.0)
		motion.button_mask = MOUSE_BUTTON_MASK_RIGHT
		chart._gui_input(motion)
		var limit: float = World.BOUND * (1.0 - 1.0 / float(chart.zoom))
		_check(chart.chart_center.is_equal_approx(Vector2(-limit, limit)),
			"atlas drag clamps both axes to the authored map extent")
		_chart_button(chart, MOUSE_BUTTON_RIGHT, false, anchor)
		var settled: Vector2 = chart.chart_center
		motion.relative = Vector2(24.0, 24.0)
		motion.button_mask = 0
		chart._gui_input(motion)
		_check(chart.chart_center == settled and not chart._panning, "released right-drag cannot leave the atlas panning")
		chart.reset_chart()
		var camp: Vector2 = Vector2(World.SITES.ash_waystation.position[0], World.SITES.ash_waystation.position[1])
		_chart_button(chart, MOUSE_BUTTON_LEFT, true, chart._project(camp))
		_check(hud._selected_site == "ash_waystation" and game.waypoint.is_equal_approx(camp)
			and chart.has_waypoint and chart.waypoint.is_equal_approx(camp),
			"clicking a chart marker selects its record and emits the same precise waypoint to the application")
		var country_point := Vector2(710.0, -690.0)
		_chart_button(chart, MOUSE_BUTTON_LEFT, true, chart._project(country_point))
		_check(game.waypoint.is_equal_approx(country_point), "an empty chart location sets a precise free waypoint")
		for repeat in range(20): _chart_button(chart, MOUSE_BUTTON_WHEEL_DOWN, true, anchor)
		_check(is_equal_approx(chart.zoom, 1.0) and chart.chart_center == Vector2.ZERO,
			"zooming out stops at the full basin without exposing nonexistent terrain")
	_check(game.simulation.snapshot() == before and game.paused,
		"catalog, keyboard, zoom, drag and waypoint interactions preserve the entire paused simulation")

func _chart_button(chart: Control, button: MouseButton, pressed: bool, point: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	event.position = point
	chart._gui_input(event)

func _verify_field_context() -> void:
	## This validated position/inventory fixture isolates UI composition. The
	## separate expedition_journey suite establishes travel without teleporting.
	var original: Dictionary = Store.encode(game.simulation.snapshot())
	var fixture := Expedition.new()
	fixture.new_game(81733)
	fixture.state.exploration.x_mm = roundi(float(World.SITES.ash_waystation.position[0]) * 1000.0)
	fixture.state.exploration.z_mm = roundi(float(World.SITES.ash_waystation.position[1]) * 1000.0)
	fixture._project_cell()
	fixture.state.exploration.discovered.append("ash_waystation")
	fixture.state.player.inventory.scrap = 1
	fixture.state.player.inventory.reed = 2
	var encoded: Dictionary = Store.encode(fixture.snapshot())
	_check(original.ok and encoded.ok, "field interface fixture and original expedition both pass the actual save boundary")
	if not original.ok or not encoded.ok: return
	_check(Store.restore_text(game.simulation, encoded.text).ok, "field interface fixture enters through validated restore")
	game._after_restore()
	game._resume()
	await _key(KEY_B, true)
	_check(not game.paused and game.hud.work_panel.visible
		and game.hud.work_buttons.repair_camp.visible and not game.hud.work_buttons.repair_camp.disabled
		and game.hud.work_buttons.rest.visible and game.hud.work_buttons.rest.disabled,
		"unrepaired camp exposes repair and explains unavailable shelter work in a live panel")
	var before: Dictionary = game.simulation.snapshot()
	game._refresh_hud()
	_check(game.simulation.snapshot() == before, "live contextual work quotes and objective projection are read-only")
	game.hud.work_buttons.repair_camp.pressed.emit()
	_check(not game.hud.work_panel.visible and game.simulation.state.exploration.job.get("site_id", "") == "ash_waystation",
		"repair button starts the actual nearby asynchronous camp job through the composition root")
	for tick in range(30 * 40): game._step()
	await _key(KEY_B, true)
	_check(game.simulation.state.fieldwork.camps.ash_waystation.repaired
		and game.hud.work_buttons.repair_camp.disabled and not game.hud.work_buttons.rest.disabled
		and not game.hud.work_buttons.draw_water.disabled,
		"completed restoration immediately refreshes live rest and finite-cistern actions")
	_check("1 / 9" in game.hud.objective_detail.text and "Ash Uplands" in game.hud.district_label.text,
		"HUD progress and district use the authoritative completed camp and current position")
	game._pause("map")
	game.hud._select_chart_site("ash_waystation")
	var description: String = game.hud.site_description.text
	_check("Shelter, hearth and cistern ready" in description and "Original chart note:" in description
		and description.find("Shelter, hearth and cistern ready") < description.find("Original chart note:"),
		"restored camp description shows current functions before its clearly historical damaged-roof chart note")
	_check(game.hud.map_view.fieldwork == game.simulation.state.fieldwork,
		"atlas receives the actual top-level persistent fieldwork state")
	game._pause("journal")
	var first_label: String = str(game.simulation.exploration_objectives().rows[0].label)
	_check(("✓  " + first_label) in game.hud.journal_text.text,
		"paused journal marks the restored waystation's persistent objective complete")
	_check(Store.restore_text(game.simulation, original.text).ok, "UI fixture restores the complete original expedition afterward")
	game._after_restore()
	game._resume()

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
