extends SceneTree
## Expanded-world acceptance through the shared geography and real projection.
## Route sweeps are geometry checks, not human journeys or performance evidence.
const World = preload("res://src/content/expedition_world.gd")
const Atlas = preload("res://src/content/expedition_atlas.gd")
const Expedition = preload("res://src/simulation/expedition.gd")
var checks := 0
var failures: Array[String] = []
var route_results: Array = []
var residency_results: Array = []
var swept_segments := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_graph_and_boundaries()
	_route_sweeps()
	_scenery_eviction()
	if "--geography-only" not in OS.get_cmdline_user_args():
		await _distant_projection()
	var report := {
		"checks": checks, "failures": failures,
		"status": "passed" if failures.is_empty() else "failed",
		"route_sweeps": route_results, "swept_segments": swept_segments,
		"residency": residency_results,
		"scope": "Headless geometry and projection fixtures; no browser, human-play, art or GPU acceptance."
	}
	var output := "res://reports/local/expedition-atlas.json"
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--output="):
			output = argument.trim_prefix("--output=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output.get_base_dir()))
	var file := FileAccess.open(output, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(report, "\t", true))
		file.close()
	else:
		_check(false, "Atlas report could not be written")
	print("EXPEDITION ATLAS: %d checks, %d failures; %d swept segments" % [checks, failures.size(), swept_segments])
	for failure in failures:
		push_error(failure)
	quit(0 if failures.is_empty() else 1)

func _graph_and_boundaries() -> void:
	_check(World.BOUND == 768.0, "The playable square reaches the promised 1,536 metre extent")
	_check(World.SITES.size() == 20 and Atlas.DISTRICTS.size() == 5, "The atlas contains the station and four distinct outer districts")
	_check(World.ROUTES.size() == Atlas.ROUTE_INFO.size(), "Every authored route has player-facing endpoint metadata")
	var graph: Dictionary = {}
	for i in range(World.ROUTES.size()):
		var route: Array = World.ROUTES[i]
		var valid := route.size() >= 2
		for j in range(route.size()):
			var point := _point(route[j])
			valid = valid and absf(point.x) < World.BOUND - 0.35 and absf(point.y) < World.BOUND - 0.35
			if j > 0:
				valid = valid and point.distance_squared_to(_point(route[j - 1])) > 0.01
		_check(valid, "Route %d has distinct, in-bounds navigation anchors" % i)
		if not valid:
			continue
		var start := _point(route.front())
		var finish := _point(route.back())
		if not graph.has(start):
			graph[start] = []
		if not graph.has(finish):
			graph[finish] = []
		graph[start].append(finish)
		graph[finish].append(start)
		if i >= Atlas.ROUTE_INFO.size():
			continue
		var info: Dictionary = Atlas.ROUTE_INFO[i]
		var expected_start: Vector2 = _point(World.SITES[info.from].position)
		_check(start.is_equal_approx(expected_start) and finish.is_equal_approx(_point(World.SITES[info.to].position)), "Route %s joins its advertised endpoints" % info.name)
	var home := _point(World.SITES.shelter.position)
	var visited: Dictionary = {home: true}
	var queue: Array[Vector2] = [home]
	while not queue.is_empty():
		var node: Vector2 = queue.pop_front()
		for next in graph.get(node, []):
			if not visited.has(next):
				visited[next] = true
				queue.append(next)
	for id in World.SITES:
		var position: Vector3 = World.site_position(id)
		_check(World.can_stand(roundi(position.x * 1000), roundi(position.z * 1000)), "%s work anchor fits the player capsule" % id)
		if id not in ["shelter", "mast", "cargo", "reeds"]:
			_check(visited.has(Vector2(position.x, position.z)), "%s is connected to Witness Nine by shared physical route endpoints" % id)
	## The opening is on the shore, while the public roads now meet on the dry
	## refuge porch. An already flooded traveler may leave the shore at high tide;
	## the authored return routes terminate at the safe porch instead of the brine.
	for water in [-150, 600, 1350]:
		var approach: Array[Vector2] = [World.START_POSITION, _point(World.ROUTES[0][1]), home]
		var reachable := true
		for edge in range(approach.size() - 1):
			var start: Vector2 = approach[edge]
			var finish: Vector2 = approach[edge + 1]
			var count: int = ceili(start.distance_to(finish))
			for sample in range(count):
				var a: Vector2 = start.lerp(finish, float(sample) / count)
				var b: Vector2 = start.lerp(finish, float(sample + 1) / count)
				reachable = reachable and World.can_step(a, b, water)
		_check(reachable, "The original shore opening can reach the dry road network at tide %d mm" % water)
	for id in Atlas.SURVEY_SITES:
		var point := _point(World.SITES[id].position)
		_check(maxf(absf(point.x), absf(point.y)) > 512.0, "%s requires a real journey beyond the original region" % id)
	for point in [Vector2(768, 0), Vector2(-768, 0), Vector2(0, 768), Vector2(0, -768), Vector2(900, 900), Vector2(-900, -900)]:
		_check(not World.can_stand(roundi(point.x * 1000), roundi(point.y * 1000)), "Expanded boundary rejects the capsule at %s" % point)

func _route_sweeps() -> void:
	for water in [-150, 600, 1350]:
		for route_index in range(World.ROUTES.size()):
			for reverse in [false, true]:
				var route: Array = World.ROUTES[route_index].duplicate(true)
				if reverse:
					route.reverse()
				var blocked := 0
				var first_failures: Array = []
				var segments := 0
				for edge in range(route.size() - 1):
					var start := _point(route[edge])
					var finish := _point(route[edge + 1])
					var count: int = ceili(start.distance_to(finish))
					for sample in range(count):
						var a: Vector2 = start.lerp(finish, float(sample) / count)
						var b: Vector2 = start.lerp(finish, float(sample + 1) / count)
						segments += 1
						if not World.can_step(a, b, water):
							blocked += 1
							if first_failures.size() < 6:
								first_failures.append({"from": [a.x, a.y], "to": [b.x, b.y], "height_from": World.height_m(a.x, a.y), "height_to": World.height_m(b.x, b.y)})
				swept_segments += segments
				var name: String = str(Atlas.ROUTE_INFO[route_index].name)
				route_results.append({"route": name, "index": route_index, "reverse": reverse, "water_mm": water, "segments": segments, "blocked": blocked, "first_failures": first_failures})
				_check(blocked == 0, "%s %s at tide %d mm has %d blocked swept segments: %s" % [name, "return" if reverse else "outward", water, blocked, str(first_failures)])

func _scenery_eviction() -> void:
	var first := Vector2i(-10, -9)
	var before: Array = World.scenery_in_chunk(first).duplicate(true)
	var maximum := World._scenery_cache.size()
	var half: int = ceili(World.BOUND / World.CHUNK_SIZE)
	for z in range(-half, half):
		for x in range(-half, half):
			World.scenery_in_chunk(Vector2i(x, z))
			maximum = maxi(maximum, World._scenery_cache.size())
	_check(maximum <= 96, "Visiting every playable chunk keeps generated scenery records bounded at 96")
	_check(not World._scenery_cache.has(first), "A full-region traversal evicts old scenery records")
	var regenerated: Array = World.scenery_in_chunk(first)
	_check(not before.is_empty() and regenerated == before, "Evicted scenery regenerates identically, without consuming gameplay RNG")
	var collision := true
	for item in regenerated:
		collision = collision and not World.can_stand(roundi(float(item.x) * 1000), roundi(float(item.z) * 1000), 0)
	_check(collision, "Regenerated scenery retains authoritative solid footprints")
	var count_before: int = World._scenery_cache.size()
	var outside: Array = World.scenery_in_chunk(Vector2i(half + 4, half + 4))
	_check(outside.is_empty() and World._scenery_cache.size() <= maxi(count_before, 96), "Out-of-region requests cannot grow unbounded scenery state")

func _distant_projection() -> void:
	var sim := Expedition.new()
	sim.new_game()
	var snapshot: Dictionary = sim.snapshot()
	var view = load("res://src/presentation/expedition_view.gd").new()
	root.add_child(view)
	view.build(snapshot)
	var initial_models: int = int(view.metrics().model_cache_entries)
	var original_heights: Dictionary = {}
	for point in [Vector2(-4.25, 6.75), Vector2(-608.3, -538.4), Vector2(582.2, -592.7), Vector2(621.4, 568.8), Vector2(-611.9, 572.5)]:
		original_heights[point] = World.height_m(point.x, point.y)
	for id in World.SITES:
		var point: Vector3 = World.site_position(id)
		if maxf(absf(point.x), absf(point.z)) < 256.0:
			continue
		var fixture: Dictionary = snapshot.duplicate(true)
		fixture.exploration.x_mm = roundi(point.x * 1000)
		fixture.exploration.z_mm = roundi(point.z * 1000)
		fixture.player.cell = [roundi(point.x / 2.0), roundi(point.z / 2.0)]
		view.restore_projection(fixture, sim.weather(), sim.clock_minutes())
		var key := Vector2i(floori(point.x / World.CHUNK_SIZE), floori(point.z / World.CHUNK_SIZE))
		_check(view.terrain.chunks.has(key) and int(view.terrain.chunks[key].step) == 1, "%s restore has exact destination terrain before control returns" % id)
		_check(view._scenery.has(key), "%s restore has its immediate destination scenery" % id)
		_check(view.player.position.is_equal_approx(point), "%s restore positions the visible player on the shared surface" % id)
		var bounded := true
		var covered := true
		for frame in range(32):
			var current: Dictionary = view.metrics()
			bounded = bounded and int(current.resident_chunks) <= 25 and int(current.scenery_chunks) <= 9 and int(current.get("horizon_chunks", 10000)) <= 144
			covered = covered and bool(current.complete_visible_coverage) and bool(current.get("complete_horizon_coverage", false))
			if int(current.pending_chunks) == 0 and int(current.pending_scenery) == 0:
				break
			view.update_world(fixture, point, sim.weather(), sim.clock_minutes(), 0.05, false)
			await process_frame
		await process_frame
		var settled: Dictionary = view.metrics()
		_check(bounded and covered, "%s streaming retains complete bounded terrain, horizon and scenery residency" % id)
		_check(int(settled.pending_chunks) == 0 and int(settled.pending_scenery) == 0, "%s streaming queues drain without leaving stale work" % id)
		_check(int(settled.model_cache_entries) == initial_models, "%s reuses the imported model cache" % id)
		var cache: Dictionary = World.cache_metrics()
		_check(int(cache.height_entries) <= 131072 and int(cache.scenery_entries) <= 96, "%s travel keeps authoritative presentation caches bounded" % id)
		residency_results.append({"site": id, "metrics": settled})
	view.restore_projection(snapshot, sim.weather(), sim.clock_minutes())
	_check(sim.snapshot() == snapshot, "Traversing every distant projection leaves authoritative state unchanged")
	_check(view.player.position.is_equal_approx(sim.position_m()), "Returning to the original snapshot clears distant actor interpolation")
	var same_heights := true
	for point in original_heights:
		same_heights = same_heights and is_equal_approx(World.height_m(point.x, point.y), float(original_heights[point]))
	_check(same_heights, "Height-cache eviction and regeneration preserve the same collision surface across districts")
	view.queue_free()
	await process_frame

func _point(value: Array) -> Vector2:
	return Vector2(float(value[0]), float(value[1]))

func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
