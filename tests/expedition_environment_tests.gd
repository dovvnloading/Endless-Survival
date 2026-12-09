extends SceneTree
## Physical geography, continuous journeys, collision/presentation agreement,
## and bounded rendering residency. This is not a GPU or art-acceptance test.
const Region = preload("res://src/content/expedition_world.gd")
const LegacyWorld = preload("res://src/content/world_definition.gd")
const Expedition = preload("res://src/simulation/expedition.gd")
const View = preload("res://src/presentation/expedition_view.gd")
const Weather = preload("res://src/simulation/weather.gd")
var checks := 0
var failures: Array[String] = []
var journeys: Array = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_collision_contract()
	_depth_oracle()
	_route_sweeps()
	_public_journeys()
	await _bounded_residency()
	var report := {"checks": checks, "failures": failures, "journeys": journeys, "status": "passed" if failures.is_empty() else "failed", "renderer_evidence": "Headless resource/residency only; no art or GPU acceptance."}
	var output := "res://reports/local/expedition-environment.json"
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--output="):
			output = argument.trim_prefix("--output=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output.get_base_dir()))
	var file := FileAccess.open(output, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(report, "\t", true))
		file.close()
	else:
		_check(false, "Environment report could not be written")
	print("EXPEDITION ENVIRONMENT: %d checks, %d failures" % [checks, failures.size()])
	for failure in failures:
		push_error(failure)
	quit(0 if failures.is_empty() else 1)

func _collision_contract() -> void:
	_check(not Region.can_stand(-8000, -6000), "The gauge-house visible interior is solid")
	_check(Region.can_stand(-8000, -2000), "The shelter work point is outside the solid building")
	_check(not Region.at_site(Vector3(-8, 2, -9), "shelter", 10.0), "A work request cannot cross the closed building")
	_check(not Region.can_stand(roundi(Region.BOUND * 1000.0), 0), "A capsule cannot straddle the surveyed world boundary")
	_check(not Region.can_step(Vector2(-4, 6), Vector2(-20, 6), -150), "The movement boundary rejects teleports")
	var solids_match := true
	for chunk_z in range(-4, 4):
		for chunk_x in range(-4, 4):
			for item in Region.scenery_in_chunk(Vector2i(chunk_x, chunk_z)):
				if Region.can_stand(roundi(float(item.x) * 1000), roundi(float(item.z) * 1000), 0):
					solids_match = false
	_check(solids_match, "Every large rendered scatter origin has authoritative collision")
	var landmarks_match := true
	for rock in Region.LANDMARK_ROCKS:
		landmarks_match = landmarks_match and not Region.can_stand(roundi(float(rock.x) * 1000), roundi(float(rock.z) * 1000), 0)
	_check(landmarks_match, "Authored landmark rock origins have authoritative collision")
	for id in Region.SITES:
		var point: Vector3 = Region.site_position(id)
		_check(Region.can_stand(roundi(point.x * 1000), roundi(point.z * 1000)), "%s interaction anchor has space for the player" % id)
	_check(is_equal_approx(Region.height_m(-8, -6), LegacyWorld.height_m(-8, -6)), "The original gauge-house foundation elevation is preserved")

func _depth_oracle() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 19443
	var agreement := true
	var stationary := true
	for i in range(240):
		var start := Vector2(rng.randf_range(-30, 30), rng.randf_range(-28, 28))
		var finish: Vector2 = start + Vector2(rng.randf_range(-0.285, 0.285), rng.randf_range(-0.285, 0.285))
		var exact: int = Region.maximum_depth_mm(start, finish, 1350)
		var sampled := -1000000
		for index in range(101):
			var p: Vector2 = start.lerp(finish, float(index) / 100.0)
			sampled = maxi(sampled, 1350 - roundi(Region.height_m(p.x, p.y) * 1000))
		agreement = agreement and exact >= sampled and exact - sampled <= 2
		stationary = stationary and Region.maximum_depth_mm(start, start, 1350) == 1350 - roundi(Region.height_m(start.x, start.y) * 1000)
	_check(agreement, "Exact triangle-breakpoint exposure agrees with a dense independent oracle within2mm")
	_check(stationary, "Zero-length exposure segments retain the actual standing depth")

func _route_sweeps() -> void:
	for water in [LegacyWorld.LOW_WATER_MM, LegacyWorld.HIGH_WATER_MM]:
		## Preserve the founding approach regressions. The atlas suite exercises
		## all expanded routes in both directions at low, middle and high tide.
		for route in Region.ROUTES.slice(0, 4):
			var blocked := 0
			for index in range(route.size() - 1):
				var from := Vector2(route[index][0], route[index][1])
				var to := Vector2(route[index + 1][0], route[index + 1][1])
				var count: int = ceili(from.distance_to(to) / 0.16)
				for sample in range(count):
					if not Region.can_step(from.lerp(to, float(sample) / count), from.lerp(to, float(sample + 1) / count), water):
						blocked += 1
			_check(blocked == 0, "Route to%s has no obstructed0.16m steps at tide%dmm (%d blocked)" % [str(route[-1]), water, blocked])

func _public_journeys() -> void:
	var destinations := ["ridge", "relay", "marsh", "quarry"]
	for start_minute in [0, 120]:
		for route_index in range(destinations.size()):
			var sim := Expedition.new()
			sim.new_game()
			## Controlled opening-time fixture for the crest trial only. Position,
			## resources and every subsequent movement/time transition use public
			## step(); no waypoint is reached by directly assigning its coordinates.
			sim.state.minute = start_minute
			sim.state.world.brine_mm = LegacyWorld.water_at(start_minute)
			var ticks := 0
			var stuck := 0
			var arrived := true
			var route: Array = Region.ROUTES[route_index]
			for index in range(1, route.size()):
				var target := Vector2(route[index][0], route[index][1])
				var attempts := 0
				while attempts < 5000:
					var point: Vector3 = sim.position_m()
					var remaining: Vector2 = target - Vector2(point.x, point.z)
					if remaining.length() < 0.20:
						break
					var result: Dictionary = sim.step(remaining.normalized(), false)
					ticks += 1
					attempts += 1
					stuck = 0 if bool(result.moved) else stuck + 1
					if stuck >= 30 or not bool(sim.state.player.alive):
						arrived = false
						break
				if attempts >= 5000 or not arrived:
					arrived = false
					break
			var id: String = destinations[route_index]
			var final_position: Vector3 = sim.position_m()
			arrived = arrived and Region.at_site(final_position, id)
			_check(arrived, "Public continuous journey reaches%s fromminute%d" % [id, start_minute])
			_check(id in sim.state.exploration.discovered, "Continuous arrival records%s discovery fromminute%d" % [id, start_minute])
			journeys.append({"destination": id, "start_minute": start_minute, "finish_minute": sim.state.minute, "ticks": ticks, "arrived": arrived, "alive": sim.state.player.alive, "health": sim.state.player.health, "position_m": [final_position.x, final_position.z]})

func _bounded_residency() -> void:
	var sim := Expedition.new()
	sim.new_game()
	var view := View.new()
	root.add_child(view)
	view.build(sim.state)
	var initial: Dictionary = view.metrics()
	_check(int(initial.resident_chunks) == 25 and int(initial.scenery_chunks) == 9, "Initial scene has the declared bounded terrain/scenery residency")
	_water_coverage(view.terrain)
	var retained_key := Vector2i(-1, 0)
	var water_before: MeshInstance3D = view.terrain.chunks[retained_key].water
	var water_builds_before: int = int(view.metrics().water_resource_builds)
	view.terrain._make_chunk(retained_key, 4)
	view.terrain._make_chunk(retained_key, 1)
	_check(view.terrain.chunks[retained_key].water == water_before and int(view.metrics().water_resource_builds) == water_builds_before, "Terrain LOD changes retain invariant water resources")
	var target := Vector3(72, Region.height_m(72, -84), -84)
	for frame in range(30):
		view.update_world(sim.state, target, Weather.sample(0, 81733), 0, 0.05, false)
		var current: Dictionary = view.metrics()
		_check(int(current.resident_chunks) <= 25 and int(current.scenery_chunks) <= 9, "Streaming frame%d stays within its residency budget" % frame)
		_check(bool(current.complete_visible_coverage), "Streaming frame%d has terrain coverage across the horizon exclusion" % frame)
		await process_frame
	var final: Dictionary = view.metrics()
	_check(int(final.pending_chunks) == 0 and int(final.pending_scenery) == 0, "Bounded streaming replacement drains its work queue")
	_check(int(final.model_cache_entries) == int(initial.model_cache_entries), "Crossing chunks reuses imported model resources")
	var pck_state: Dictionary = sim.snapshot()
	view.update_world(sim.state, target, Weather.sample(600, 81733), 600, 0.2, false)
	_check(sim.snapshot() == pck_state, "Rendering weather/time/streaming never mutates authoritative state")
	view.restore_projection(sim.state, sim.weather(), sim.clock_minutes())
	_check(view.player.position.is_equal_approx(sim.position_m()), "Restore snaps actor to the saved continuous position")
	_check(is_equal_approx(view.player.rotation.y, deg_to_rad(float(sim.state.exploration.heading_mdeg) / 1000.0)), "Restore uses saved heading without a future-state turn")
	var wildlife_snap := true
	for animal in sim.state.world.wildlife:
		var actor: Node3D = view.wildlife[animal.id]
		wildlife_snap = wildlife_snap and Vector2(actor.position.x, actor.position.z).is_equal_approx(Vector2(float(animal.cell[0]) * 2, float(animal.cell[1]) * 2))
	_check(wildlife_snap, "Restore snaps wildlife instead of replaying movement from the discarded state")
	var shader_sun: Vector3 = view._sky_material.get_shader_parameter("sun_direction")
	_check(view.sun.global_basis.z.dot(shader_sun) > 0.9999, "Visible solar disc and directional shadows share one direction")
	_check(int(view.terrain.chunks[Vector2i(-1, 0)].step) == 1, "Restored destination has its exact detailed terrain immediately")
	_check(view._scenery.has(Vector2i(-1, 0)), "Restored current scenery chunk is visible before control returns")
	var sky_before: int = int(view.metrics().sky_updates)
	for frame in range(8):
		view.update_world(sim.state, sim.position_m(), sim.weather(), 0.0, 0.2, false)
	_check(int(view.metrics().sky_updates) == sky_before, "Paused or repeated projection frames do not invalidate the sky radiance")
	view.update_world(sim.state, sim.position_m(), Weather.sample(0.24, 81733), 0.24, 0.2, false)
	_check(int(view.metrics().sky_updates) == sky_before, "Sub-interval atmospheric lighting does not rebuild sky radiance")
	view.update_world(sim.state, sim.position_m(), Weather.sample(0.5, 81733), 0.5, 0.2, false)
	_check(int(view.metrics().sky_updates) == sky_before + 1 and is_equal_approx(float(view._sky_material.get_shader_parameter("cloud_phase")), 1.0), "Sky updates once at its bounded saved-clock cadence")
	_check(view.environment.fog_sky_affect < 0.15, "Clear weather preserves the visible sky instead of replacing it with fog color")
	var salvaged: Dictionary = sim.snapshot()
	salvaged.world.cargo_salvaged = true
	view.restore_projection(salvaged, sim.weather(), sim.clock_minutes())
	_check(view.cargo.visible and not view.cargo_tally.visible and not Region.can_stand(8000, 9700), "Salvage removes the tally while the visible crate shell retains its solid footprint")
	view.queue_free()
	await process_frame

func _water_coverage(terrain: Node3D) -> void:
	var covered := true
	var dry_nodes := 0
	var candidates := 0
	for key in terrain.chunks:
		var record: Dictionary = terrain.chunks[key]
		if record.water == null:
			dry_nodes += 1
		for z in range(64):
			for x in range(64):
				## Every wet canonical vertex, including interior vertices between
				## the coarse water corners, must have its containing water tile.
				var height: float = Region.height_m(key.x * 64.0 + x, key.y * 64.0 + z)
				if height <= terrain.MAX_WATER_LEVEL:
					var tile := Vector2i(x / 4, z / 4)
					covered = covered and record.water != null and tile in record.water_tiles
		candidates += record.water_tiles.size()
	_check(covered, "Conservative water tiles cover every high-tide 1 m vertex, including interior depressions")
	_check(dry_nodes > 0 and candidates < 25 * 16 * 16, "Wholly dry terrain omits water nodes and avoids full-region discarded water fragments")

func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
