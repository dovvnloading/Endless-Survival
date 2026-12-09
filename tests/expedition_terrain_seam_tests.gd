extends SceneTree
## Native gallery review exposed sky through the 4 m / 16 m terrain boundary.
## Probe the actual submitted triangles from both viewing directions; coverage
## counters alone cannot prove that adjacent rendered surfaces meet.
const World = preload("res://src/content/expedition_world.gd")
const Terrain = preload("res://src/presentation/expedition_terrain.gd")
var checks := 0
var failures: Array[String] = []
var positive_gaps := 0
var negative_gaps := 0
var tested_spans := 0
var maximum_gap := 0.0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var terrain := Terrain.new()
	root.add_child(terrain)
	terrain._build_distant_landscape()
	var background_mesh: Mesh = terrain.distant_landscape.mesh
	_verify_distant_surface(terrain)
	## Central terrain, all four waystations and all four outer survey sites.
	for position in [Vector2.ZERO, Vector2(-340, -300), Vector2(340, -320), Vector2(380, 330), Vector2(-380, 320), Vector2(-610, -540), Vector2(580, -590), Vector2(620, 570), Vector2(-610, 570)]:
		terrain.centre = Vector2i(floori(position.x / 64.0), floori(position.y / 64.0))
		terrain._build_horizon()
		_verify_ring(terrain)
		_verify_distant_join(terrain)
		_check(terrain.distant_landscape.mesh == background_mesh and int(terrain.residency().distant_terrain_builds) == 1, "Changing the viewpoint reuses the one bounded distant landscape mesh")
	_check(positive_gaps > 0 and negative_gaps > 0, "The rendered-boundary probes exercise both higher and lower coarse edges")
	terrain.queue_free()
	await process_frame
	var output := "res://reports/local/expedition-terrain-seams.json"
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--output="):
			output = argument.trim_prefix("--output=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output.get_base_dir()))
	var file := FileAccess.open(output, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"status": "passed" if failures.is_empty() else "failed", "checks": checks, "failures": failures,
			"positions": 9, "tested_spans": tested_spans, "higher_coarse_edges": positive_gaps, "lower_coarse_edges": negative_gaps,
			"maximum_edge_difference_m": maximum_gap, "scope": "Headless ray/triangle closure at both 4m/16m and 16m/64m edges, canonical distant heights and finite resident geometry; native images remain required."}, "\t", true))
		file.close()
	else:
		_check(false, "The rendered terrain seam report writes")
	print("EXPEDITION TERRAIN SEAMS: %d checks, %d failures" % [checks, failures.size()])
	for failure in failures:
		push_error(failure)
	quit(0 if failures.is_empty() else 1)

func _verify_ring(terrain: Node3D) -> void:
	var arrays: Array = terrain.horizon.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var minimum := Vector2((terrain.centre.x - 2) * 64, (terrain.centre.y - 2) * 64)
	var maximum := minimum + Vector2(320, 320)
	var corners: Array[Vector2] = [minimum, Vector2(maximum.x, minimum.y), maximum, Vector2(minimum.x, maximum.y)]
	var triangles: Array = [[], [], [], []]
	for offset in range(0, indices.size(), 3):
		var a: Vector3 = vertices[indices[offset]]
		var b: Vector3 = vertices[indices[offset + 1]]
		var c: Vector3 = vertices[indices[offset + 2]]
		if is_equal_approx(a.z, minimum.y) and is_equal_approx(b.z, minimum.y) and is_equal_approx(c.z, minimum.y): triangles[0].append([a, b, c])
		if is_equal_approx(a.x, maximum.x) and is_equal_approx(b.x, maximum.x) and is_equal_approx(c.x, maximum.x): triangles[1].append([a, b, c])
		if is_equal_approx(a.z, maximum.y) and is_equal_approx(b.z, maximum.y) and is_equal_approx(c.z, maximum.y): triangles[2].append([a, b, c])
		if is_equal_approx(a.x, minimum.x) and is_equal_approx(b.x, minimum.x) and is_equal_approx(c.x, minimum.x): triangles[3].append([a, b, c])
	var metrics: Dictionary = terrain.residency()
	var added_triangles: int = indices.size() / 3 - 144 * 32
	_check(terrain.horizon_tiles.size() == 144 and terrain._horizon_complete(), "%s retains the complete fixed horizon ring" % terrain.centre)
	_check(added_triangles > 0 and added_triangles <= 1280 and added_triangles == int(metrics.horizon_seam_triangles), "%s submitted seam geometry stays within its finite triangle budget" % terrain.centre)
	for corner in corners:
		var found := false
		var exact := true
		for point in vertices:
			if is_equal_approx(point.x, corner.x) and is_equal_approx(point.z, corner.y):
				found = true
				exact = exact and absf(point.y - World.height_m(corner.x, corner.y)) < 0.00001
		_check(found and exact, "%s shared corner %s is exactly the canonical surface" % [terrain.centre, corner])
	for edge in range(4):
		var direction: Vector2 = (corners[(edge + 1) % 4] - corners[edge]).normalized()
		var across := Vector3(-direction.y, 0.0, direction.x)
		for span in range(80):
			var a: Vector2 = corners[edge] + direction * span * 4
			var b: Vector2 = a + direction * 4
			var point: Vector2 = a.lerp(b, 0.5)
			var fine: float = (World.height_m(a.x, a.y) + World.height_m(b.x, b.y)) * 0.5
			var along: float = point.x if edge % 2 == 0 else point.y
			var base: float = floorf(along / 16.0) * 16
			var first := Vector2(base, point.y) if edge % 2 == 0 else Vector2(point.x, base)
			var last: Vector2 = first + (Vector2.RIGHT if edge % 2 == 0 else Vector2.DOWN) * 16
			var coarse: float = lerpf(World.height_m(first.x, first.y), World.height_m(last.x, last.y), (along - base) / 16.0)
			var difference: float = coarse - fine
			maximum_gap = maxf(maximum_gap, absf(difference))
			if absf(difference) < 0.0001:
				continue
			tested_spans += 1
			positive_gaps += 1 if difference > 0.0 else 0
			negative_gaps += 1 if difference < 0.0 else 0
			var middle := Vector3(point.x, (fine + coarse) * 0.5, point.y)
			_check(_blocks(triangles[edge], middle - across * 0.25, middle + across * 0.25) and _blocks(triangles[edge], middle + across * 0.25, middle - across * 0.25),
				"%s edge %d at %s closes the %.6f m rendered gap from both sides" % [terrain.centre, edge, point, difference])


func _verify_distant_surface(terrain: Node3D) -> void:
	var arrays: Array = terrain.distant_landscape.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var exact := true
	for point in vertices:
		exact = exact and absf(point.y - World.height_m(point.x, point.z)) < 0.00001
	_check(exact, "Every distant vertex is sampled from the same authored geography as traversal")
	_check(indices.size() / 3 == 10368 and vertices.size() == 5329, "Distant coverage stays bounded at 10,368 triangles and 5,329 vertices")
	_check(terrain.distant_landscape.get_aabb().position.x <= -World.BOUND - 1400.0
		and terrain.distant_landscape.get_aabb().end.x >= World.BOUND + 1400.0
		and terrain.distant_landscape.get_aabb().position.z <= -World.BOUND - 1400.0
		and terrain.distant_landscape.get_aabb().end.z >= World.BOUND + 1400.0,
		"The distant surface covers a 1,400m view from every playable boundary")
	_check(terrain.distant_landscape.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
		"The distant background does not add a shadow-map pass")

func _verify_distant_join(terrain: Node3D) -> void:
	var arrays: Array = terrain.distant_seams.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var minimum := Vector2((terrain.centre.x - 6) * 64, (terrain.centre.y - 6) * 64)
	var maximum := minimum + Vector2(832, 832)
	var corners: Array[Vector2] = [minimum, Vector2(maximum.x, minimum.y), maximum, Vector2(minimum.x, maximum.y)]
	var triangles: Array = [[], [], [], []]
	for offset in range(0, indices.size(), 3):
		var a: Vector3 = vertices[indices[offset]]
		var b: Vector3 = vertices[indices[offset + 1]]
		var c: Vector3 = vertices[indices[offset + 2]]
		if is_equal_approx(a.z, minimum.y) and is_equal_approx(b.z, minimum.y) and is_equal_approx(c.z, minimum.y): triangles[0].append([a, b, c])
		if is_equal_approx(a.x, maximum.x) and is_equal_approx(b.x, maximum.x) and is_equal_approx(c.x, maximum.x): triangles[1].append([a, b, c])
		if is_equal_approx(a.z, maximum.y) and is_equal_approx(b.z, maximum.y) and is_equal_approx(c.z, maximum.y): triangles[2].append([a, b, c])
		if is_equal_approx(a.x, minimum.x) and is_equal_approx(b.x, minimum.x) and is_equal_approx(c.x, minimum.x): triangles[3].append([a, b, c])
	_check(indices.size() / 3 > 0 and indices.size() / 3 <= 832, "%s distant seam stays within its finite geometry budget" % terrain.centre)
	_check(terrain._distant_material.get_shader_parameter("closer_terrain_min") == minimum
		and terrain._distant_material.get_shader_parameter("closer_terrain_max") == maximum,
		"%s clips the background exactly around the full intermediate terrain ring" % terrain.centre)
	for edge in range(4):
		var direction: Vector2 = (corners[(edge + 1) % 4] - corners[edge]).normalized()
		var across := Vector3(-direction.y, 0.0, direction.x)
		for span in range(52):
			var a: Vector2 = corners[edge] + direction * span * 16
			var b: Vector2 = a + direction * 16
			var point: Vector2 = a.lerp(b, 0.5)
			var fine: float = (World.height_m(a.x, a.y) + World.height_m(b.x, b.y)) * 0.5
			var along: float = point.x if edge % 2 == 0 else point.y
			var base: float = floorf(along / 64.0) * 64
			var first := Vector2(base, point.y) if edge % 2 == 0 else Vector2(point.x, base)
			var last: Vector2 = first + (Vector2.RIGHT if edge % 2 == 0 else Vector2.DOWN) * 64
			var coarse: float = lerpf(World.height_m(first.x, first.y), World.height_m(last.x, last.y), (along - base) / 64.0)
			if absf(coarse - fine) < 0.0001:
				continue
			var middle := Vector3(point.x, (fine + coarse) * 0.5, point.y)
			_check(_blocks(triangles[edge], middle - across * 0.25, middle + across * 0.25)
				and _blocks(triangles[edge], middle + across * 0.25, middle - across * 0.25),
				"%s distant edge %d at %s closes its gap from both viewing directions" % [terrain.centre, edge, point])

func _blocks(triangles: Array, start: Vector3, end: Vector3) -> bool:
	for triangle in triangles:
		var a: Vector3 = triangle[0]
		var b: Vector3 = triangle[1]
		var c: Vector3 = triangle[2]
		## Match back-face culling as well as intersection, so an inside-out strip
		## cannot pass by relying on the geometry helper's two-sided intersection.
		if (b - a).cross(c - a).dot(end - start) >= 0.0:
			continue
		if Geometry3D.segment_intersects_triangle(start, end, a, b, c) != null:
			return true
	return false

func _check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures.append(label)
