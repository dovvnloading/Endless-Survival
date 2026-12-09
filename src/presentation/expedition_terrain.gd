extends Node3D
## Bounded rendering residency. Simulation geography never loads or unloads.
const World = preload("res://src/content/expedition_world.gd")
const DETAIL_RADIUS := 1
const VISIBLE_RADIUS := 2
const OUTER_SPACING := 4
const HORIZON_RADIUS := 6
const HORIZON_SPACING := 16
const MAX_HORIZON_CHUNKS := 144
## A single immutable 64 m mesh carries the actual basin and its boundary hills
## beyond the local streaming ring. The rectangle always covers a 1,400 m view
## from any playable position, without sampling a new far field while walking.
const DISTANT_SPACING := 64
const DISTANT_BOUND := 2304
const MAX_DISTANT_TRIANGLES := 10368
const MAX_DISTANT_SEAM_TRIANGLES := 832
## Twenty 64 m perimeter edges, sixteen 4 m spans each, at most four triangles
## per span including the reverse faces. World area cannot increase this count.
const MAX_HORIZON_SEAM_TRIANGLES := 1280
const GROUND_SHADER = preload("res://src/presentation/shaders/expedition_ground.gdshader")
const DISTANT_GROUND_SHADER = preload("res://src/presentation/shaders/expedition_distant_ground.gdshader")
const WATER_SHADER = preload("res://src/presentation/shaders/expedition_brine.gdshader")
const MAX_WATER_LEVEL: float = World.FoundingWorld.HIGH_WATER_MM / 1000.0
const WATER_TILE_SIZE := 4
var ground_material: ShaderMaterial
var chunks: Dictionary = {}
var centre := Vector2i(100000, 100000)
var horizon: MeshInstance3D
var distant_landscape: MeshInstance3D
var distant_seams: MeshInstance3D
var _distant_material: ShaderMaterial
var _distant_builds := 0
var _distant_seam_triangles := 0
var horizon_tiles: Dictionary = {}
var _horizon_builds := 0
var _horizon_seam_triangles := 0
var _water_level := -0.15
var _wetness := 0.0
var _weather: Dictionary = {"wind_mps": 3.0, "wind_angle": 0.0, "rain": 0.0}
var _pending: Array[Vector2i] = []
var _mesh_builds := 0
var _water_builds := 0

func build(position: Vector3) -> void:
	ground_material = ShaderMaterial.new()
	ground_material.shader = GROUND_SHADER
	centre = _chunk_at(position)
	## Initial residency is synchronous; subsequent crossings replace one chunk
	## per render frame while the previous coarse surface remains visible.
	for z in range(centre.y - VISIBLE_RADIUS, centre.y + VISIBLE_RADIUS + 1):
		for x in range(centre.x - VISIBLE_RADIUS, centre.x + VISIBLE_RADIUS + 1):
			_make_chunk(Vector2i(x, z))
	_build_distant_landscape()
	_build_horizon()

func update_environment(position: Vector3, water_level: float, wetness: float, weather: Dictionary) -> void:
	_water_level = water_level
	_wetness = wetness
	_weather = weather
	ground_material.set_shader_parameter("water_level", water_level)
	ground_material.set_shader_parameter("ground_wetness", wetness)
	_distant_material.set_shader_parameter("water_level", water_level)
	_distant_material.set_shader_parameter("ground_wetness", wetness)
	var next: Vector2i = _chunk_at(position)
	if next != centre:
		centre = next
		_pending.clear()
		for key in chunks.keys():
			if maxi(absi(key.x - centre.x), absi(key.y - centre.y)) > VISIBLE_RADIUS:
				chunks[key].node.queue_free()
				chunks.erase(key)
		for radius in range(VISIBLE_RADIUS + 1):
			for z in range(centre.y - radius, centre.y + radius + 1):
				for x in range(centre.x - radius, centre.x + radius + 1):
					if maxi(absi(x - centre.x), absi(z - centre.y)) != radius:
						continue
					var key := Vector2i(x, z)
					if not chunks.has(key):
						## Fill the complete visible footprint before the horizon
						## relinquishes it. Fine detail can stream; coverage cannot.
						_make_chunk(key, OUTER_SPACING)
					if int(chunks[key].step) != _step_for(key):
						_pending.append(key)
		_build_horizon()
	if not _pending.is_empty():
		_make_chunk(_pending.pop_front())
	for record in chunks.values():
		_update_water(record)

func residency() -> Dictionary:
	var coverage := true
	for z in range(centre.y - VISIBLE_RADIUS, centre.y + VISIBLE_RADIUS + 1):
		for x in range(centre.x - VISIBLE_RADIUS, centre.x + VISIBLE_RADIUS + 1):
			coverage = coverage and chunks.has(Vector2i(x, z))
	var water_chunks := 0
	var water_tiles := 0
	for record in chunks.values():
		water_chunks += 1 if record.water != null else 0
		water_tiles += record.water_tiles.size()
	return {"resident_chunks": chunks.size(), "maximum_chunks": 25, "complete_visible_coverage": coverage, "pending_chunks": _pending.size(), "terrain_mesh_builds": _mesh_builds, "water_resource_builds": _water_builds, "water_chunks": water_chunks, "water_tiles": water_tiles, "detail_spacing_m": 1, "outer_spacing_m": OUTER_SPACING, "horizon_chunks": horizon_tiles.size(), "maximum_horizon_chunks": MAX_HORIZON_CHUNKS, "complete_horizon_coverage": _horizon_complete(), "horizon_tile_builds": _horizon_builds, "horizon_seam_triangles": _horizon_seam_triangles, "maximum_horizon_seam_triangles": MAX_HORIZON_SEAM_TRIANGLES, "distant_terrain_builds": _distant_builds, "distant_triangles": MAX_DISTANT_TRIANGLES if is_instance_valid(distant_landscape) else 0, "maximum_distant_triangles": MAX_DISTANT_TRIANGLES, "distant_extent_m": DISTANT_BOUND, "distant_seam_triangles": _distant_seam_triangles, "maximum_distant_seam_triangles": MAX_DISTANT_SEAM_TRIANGLES}

func ensure_destination(position: Vector3) -> void:
	## Loading a distant save must have the collision-matching surface under the
	## player immediately, even while surrounding presentation streams in.
	var key: Vector2i = _chunk_at(position)
	if not chunks.has(key) or int(chunks[key].step) != 1:
		_make_chunk(key)
	_pending.erase(key)

func _chunk_at(position: Vector3) -> Vector2i:
	return Vector2i(floori(position.x / World.CHUNK_SIZE), floori(position.z / World.CHUNK_SIZE))

func _step_for(key: Vector2i) -> int:
	return 1 if maxi(absi(key.x - centre.x), absi(key.y - centre.y)) <= DETAIL_RADIUS else OUTER_SPACING

func _make_chunk(key: Vector2i, spacing_override: int = 0) -> void:
	var origin := Vector2(float(key.x) * World.CHUNK_SIZE, float(key.y) * World.CHUNK_SIZE)
	var spacing: int = spacing_override if spacing_override > 0 else _step_for(key)
	if chunks.has(key):
		## LOD changes replace only ground geometry. The 1 m height texture and
		## conservative water mesh are invariant for this content chunk.
		chunks[key].ground.mesh = _grid_mesh(origin, 64, spacing)
		chunks[key].step = spacing
		_mesh_builds += 1
		return
	var node := Node3D.new()
	node.name = "Terrain_%d_%d" % [key.x, key.y]
	node.position = Vector3(origin.x, 0.0, origin.y)
	var ground := MeshInstance3D.new()
	ground.name = "Ground"
	ground.mesh = _grid_mesh(origin, 64, spacing)
	ground.material_override = ground_material
	node.add_child(ground)
	var record: Dictionary = _make_water(origin)
	if record.water:
		node.add_child(record.water)
	add_child(node)
	record.merge({"node": node, "ground": ground, "step": spacing})
	_update_water(record)
	chunks[key] = record
	_mesh_builds += 1

func _make_water(origin: Vector2) -> Dictionary:
	var heights := Image.create(65, 65, false, Image.FORMAT_RF)
	var minimum_height := INF
	for z in range(65):
		for x in range(65):
			var height: float = World.height_m(origin.x + x, origin.y + z)
			heights.set_pixel(x, z, Color(height, 0.0, 0.0))
			minimum_height = minf(minimum_height, height)
	var tiles: Array[Vector2i] = []
	var record := {"water": null, "material": null, "minimum_height": minimum_height, "water_tiles": tiles}
	## A heightfield is linear within its shared 1 m triangles. Its minimum is
	## therefore at a vertex, including the interior of a candidate 4 m tile.
	## Checking all 5 x 5 vertices conservatively covers every possible high-tide
	## depression; checking only tile corners would silently erase small pools.
	if minimum_height > MAX_WATER_LEVEL + 0.001:
		return record
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in range(0, 64, WATER_TILE_SIZE):
		for x in range(0, 64, WATER_TILE_SIZE):
			var tile_min := INF
			for dz in range(WATER_TILE_SIZE + 1):
				for dx in range(WATER_TILE_SIZE + 1):
					tile_min = minf(tile_min, heights.get_pixel(x + dx, z + dz).r)
			if tile_min > MAX_WATER_LEVEL + 0.001:
				continue
			tiles.append(Vector2i(x / WATER_TILE_SIZE, z / WATER_TILE_SIZE))
			for corner in [Vector2(0, 0), Vector2(4, 0), Vector2(0, 4), Vector2(4, 0), Vector2(4, 4), Vector2(0, 4)]:
				var point: Vector2 = Vector2(x, z) + corner
				surface.set_uv(point / World.CHUNK_SIZE)
				surface.set_normal(Vector3.UP)
				surface.add_vertex(Vector3(point.x, 0.0, point.y))
	surface.index()
	surface.generate_tangents()
	var water := MeshInstance3D.new()
	water.name = "PressureTide"
	water.mesh = surface.commit()
	water.position.y = _water_level
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = WATER_SHADER
	material.set_shader_parameter("chunk_origin", origin)
	material.set_shader_parameter("chunk_size", World.CHUNK_SIZE)
	material.set_shader_parameter("terrain_height", ImageTexture.create_from_image(heights))
	water.material_override = material
	record.water = water
	record.material = material
	_water_builds += 1
	return record

func _update_water(record: Dictionary) -> void:
	if record.water == null:
		return
	var water: MeshInstance3D = record.water
	water.visible = float(record.minimum_height) <= _water_level + 0.001
	water.position.y = _water_level
	if not water.visible:
		return
	var material: ShaderMaterial = record.material
	material.set_shader_parameter("wind_strength", clampf(float(_weather.wind_mps) / 15.0, 0.0, 1.0))
	material.set_shader_parameter("wind_direction", Vector2(cos(float(_weather.wind_angle)), sin(float(_weather.wind_angle))))
	material.set_shader_parameter("rain", float(_weather.rain))

func _grid_mesh(origin: Vector2, size: int, spacing: int) -> ArrayMesh:
	var width: int = size / spacing + 1
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	vertices.resize(width * width)
	normals.resize(width * width)
	colors.resize(width * width)
	for z in range(width):
		for x in range(width):
			var px: float = origin.x + x * spacing
			var pz: float = origin.y + z * spacing
			var index: int = z * width + x
			vertices[index] = Vector3(x * spacing, World.height_m(px, pz), z * spacing)
			normals[index] = World.normal_at(px, pz)
			colors[index] = Color(1.0 - smoothstep(0.45, 1.5, World.route_distance(px, pz)), 0.0, 0.0, 1.0)
	for z in range(width - 1):
		for x in range(width - 1):
			var a: int = z * width + x
			indices.append_array(PackedInt32Array([a, a + 1, a + width, a + 1, a + width + 1, a + width]))
	## Skirts cover the geometric difference between a 1m near edge and its 4m
	## distant neighbour; the player's current chunk always uses the exact grid.
	for edge in range(4):
		for i in range(width - 1):
			var a: int
			var b: int
			match edge:
				0:
					a = i
					b = i + 1
				1:
					a = i * width + width - 1
					b = (i + 1) * width + width - 1
				2:
					a = width * width - 1 - i
					b = a - 1
				_:
					a = (width - 1 - i) * width
					b = a - width
			var bottom_a: int = vertices.size()
			vertices.append(vertices[a] - Vector3.UP * 3.0)
			vertices.append(vertices[b] - Vector3.UP * 3.0)
			normals.append(normals[a])
			normals.append(normals[b])
			colors.append(colors[a])
			colors.append(colors[b])
			indices.append_array(PackedInt32Array([a, bottom_a, b, b, bottom_a, bottom_a + 1]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

func _build_horizon() -> void:
	## Keep a fixed local ring, reusing canonical coarse tiles as the player moves.
	## World area no longer controls a synchronous full-horizon terrain resample.
	for key in horizon_tiles.keys():
		var radius: int = maxi(absi(key.x - centre.x), absi(key.y - centre.y))
		if radius > HORIZON_RADIUS or radius <= VISIBLE_RADIUS:
			horizon_tiles.erase(key)
	for z in range(centre.y - HORIZON_RADIUS, centre.y + HORIZON_RADIUS + 1):
		for x in range(centre.x - HORIZON_RADIUS, centre.x + HORIZON_RADIUS + 1):
			if maxi(absi(x - centre.x), absi(z - centre.y)) <= VISIBLE_RADIUS:
				continue
			var key := Vector2i(x, z)
			if not horizon_tiles.has(key):
				horizon_tiles[key] = _horizon_tile(key)
				_horizon_builds += 1
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for tile in horizon_tiles.values():
		var offset: int = vertices.size()
		vertices.append_array(tile.vertices)
		normals.append_array(tile.normals)
		for index in tile.indices:
			indices.append(int(index) + offset)
	## The 16 m horizon edge can lie above or below the 4 m visible edge. A
	## downward skirt on only the visible side leaves sky cracks when the coarse
	## edge is higher. Close their exact difference, with no terrain displacement.
	var seams: Dictionary = _horizon_seams()
	var seam_offset: int = vertices.size()
	vertices.append_array(seams.vertices)
	normals.append_array(seams.normals)
	for index in seams.indices:
		indices.append(int(index) + seam_offset)
	_horizon_seam_triangles = seams.indices.size() / 3
	colors.resize(vertices.size())
	colors.fill(Color(0.0, 0.0, 0.0, 1.0))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if not is_instance_valid(horizon):
		horizon = MeshInstance3D.new()
		horizon.name = "DistantBasin"
		horizon.material_override = ground_material
		horizon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(horizon)
	horizon.mesh = mesh
	if is_instance_valid(distant_landscape):
		_update_distant_seams()

func _build_distant_landscape() -> void:
	if is_instance_valid(distant_landscape):
		return
	var width: int = DISTANT_BOUND * 2 / DISTANT_SPACING + 1
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	vertices.resize(width * width)
	normals.resize(width * width)
	colors.resize(width * width)
	colors.fill(Color(0.0, 0.0, 0.0, 1.0))
	for z in range(width):
		for x in range(width):
			var px: float = -DISTANT_BOUND + x * DISTANT_SPACING
			var pz: float = -DISTANT_BOUND + z * DISTANT_SPACING
			vertices[z * width + x] = Vector3(px, World.height_m(px, pz), pz)
	for z in range(width):
		for x in range(width):
			## Reuse sampled heights for distant lighting; no extra five-point
			## height queries or per-frame mesh rebuilding at this scale.
			var left: int = maxi(0, x - 1)
			var right: int = mini(width - 1, x + 1)
			var north: int = maxi(0, z - 1)
			var south: int = mini(width - 1, z + 1)
			var dx: float = (vertices[z * width + left].y - vertices[z * width + right].y) / float((right - left) * DISTANT_SPACING)
			var dz: float = (vertices[north * width + x].y - vertices[south * width + x].y) / float((south - north) * DISTANT_SPACING)
			normals[z * width + x] = Vector3(dx, 1.0, dz).normalized()
	for z in range(width - 1):
		for x in range(width - 1):
			var a: int = z * width + x
			indices.append_array(PackedInt32Array([a, a + 1, a + width, a + 1, a + width + 1, a + width]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_distant_material = ShaderMaterial.new()
	_distant_material.shader = DISTANT_GROUND_SHADER
	distant_landscape = MeshInstance3D.new()
	distant_landscape.name = "BasinBeyondTheHorizon"
	distant_landscape.mesh = mesh
	distant_landscape.material_override = _distant_material
	distant_landscape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(distant_landscape)
	distant_seams = MeshInstance3D.new()
	distant_seams.name = "DistantTerrainJoin"
	distant_seams.material_override = ground_material
	distant_seams.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(distant_seams)
	_distant_builds += 1

func _update_distant_seams() -> void:
	var minimum := Vector2((centre.x - HORIZON_RADIUS) * World.CHUNK_SIZE, (centre.y - HORIZON_RADIUS) * World.CHUNK_SIZE)
	var maximum := Vector2((centre.x + HORIZON_RADIUS + 1) * World.CHUNK_SIZE, (centre.y + HORIZON_RADIUS + 1) * World.CHUNK_SIZE)
	## The immutable backdrop is clipped precisely where the closer landscape
	## takes over. It can never float above or occlude the player's fine terrain.
	_distant_material.set_shader_parameter("closer_terrain_min", minimum)
	_distant_material.set_shader_parameter("closer_terrain_max", maximum)
	var seams: Dictionary = _edge_seams(HORIZON_RADIUS, HORIZON_SPACING, DISTANT_SPACING)
	var colors := PackedColorArray()
	colors.resize(seams.vertices.size())
	colors.fill(Color(0.0, 0.0, 0.0, 1.0))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = seams.vertices
	arrays[Mesh.ARRAY_NORMAL] = seams.normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = seams.indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	distant_seams.mesh = mesh
	_distant_seam_triangles = seams.indices.size() / 3

func _horizon_seams() -> Dictionary:
	return _edge_seams(VISIBLE_RADIUS, OUTER_SPACING, HORIZON_SPACING)

func _edge_seams(radius: int, fine_spacing: int, coarse_spacing: int) -> Dictionary:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var minimum := Vector2((centre.x - radius) * World.CHUNK_SIZE, (centre.y - radius) * World.CHUNK_SIZE)
	var maximum := Vector2((centre.x + radius + 1) * World.CHUNK_SIZE, (centre.y + radius + 1) * World.CHUNK_SIZE)
	var corners: Array[Vector2] = [minimum, Vector2(maximum.x, minimum.y), maximum, Vector2(minimum.x, maximum.y)]
	var spans: int = (radius * 2 + 1) * World.CHUNK_SIZE / fine_spacing
	for edge in range(4):
		var direction: Vector2 = (corners[(edge + 1) % 4] - corners[edge]).normalized()
		for span in range(spans):
			var a: Vector2 = corners[edge] + direction * span * fine_spacing
			var b: Vector2 = a + direction * fine_spacing
			var fine_a := Vector3(a.x, World.height_m(a.x, a.y), a.y)
			var fine_b := Vector3(b.x, World.height_m(b.x, b.y), b.y)
			var coarse_a := Vector3(a.x, _coarse_edge_height(a, edge % 2 == 0, coarse_spacing), a.y)
			var coarse_b := Vector3(b.x, _coarse_edge_height(b, edge % 2 == 0, coarse_spacing), b.y)
			var difference_a: float = coarse_a.y - fine_a.y
			var difference_b: float = coarse_b.y - fine_b.y
			if difference_a * difference_b < 0.0:
				## Opposite signs cross inside this span. Split there instead of
				## drawing a folded quad that extends beyond either terrain edge.
				var crossing: Vector3 = fine_a.lerp(fine_b, difference_a / (difference_a - difference_b))
				_append_seam_triangle(vertices, normals, indices, fine_a, coarse_a, crossing)
				_append_seam_triangle(vertices, normals, indices, fine_b, crossing, coarse_b)
			else:
				_append_seam_triangle(vertices, normals, indices, fine_a, coarse_a, fine_b)
				_append_seam_triangle(vertices, normals, indices, fine_b, coarse_a, coarse_b)
	return {"vertices": vertices, "normals": normals, "indices": indices}

func _coarse_edge_height(point: Vector2, horizontal: bool, spacing: int = HORIZON_SPACING) -> float:
	var along: float = point.x if horizontal else point.y
	var base: float = floorf(along / spacing) * spacing
	var a := Vector2(base, point.y) if horizontal else Vector2(point.x, base)
	var b: Vector2 = a + (Vector2.RIGHT if horizontal else Vector2.DOWN) * spacing
	return lerpf(World.height_m(a.x, a.y), World.height_m(b.x, b.y), (along - base) / spacing)

func _append_seam_triangle(vertices: PackedVector3Array, normals: PackedVector3Array, indices: PackedInt32Array, a: Vector3, b: Vector3, c: Vector3) -> void:
	if (b - a).cross(c - a).length_squared() < 0.0000000001:
		return
	var offset: int = vertices.size()
	vertices.append_array(PackedVector3Array([a, b, c]))
	for point in [a, b, c]:
		normals.append(World.normal_at(point.x, point.z))
	## A higher or lower coarse edge is visible from opposite sides. Keep the
	## ground shader's culling policy and provide explicit faces for both views.
	indices.append_array(PackedInt32Array([offset, offset + 1, offset + 2, offset + 2, offset + 1, offset]))

func _horizon_tile(key: Vector2i) -> Dictionary:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var width: int = 64 / HORIZON_SPACING + 1
	for z in range(width):
		for x in range(width):
			var px: float = key.x * World.CHUNK_SIZE + x * HORIZON_SPACING
			var pz: float = key.y * World.CHUNK_SIZE + z * HORIZON_SPACING
			vertices.append(Vector3(px, World.height_m(px, pz), pz))
			normals.append(World.normal_at(px, pz))
	for z in range(width - 1):
		for x in range(width - 1):
			var a: int = z * width + x
			indices.append_array(PackedInt32Array([a, a + 1, a + width, a + 1, a + width + 1, a + width]))
	return {"vertices": vertices, "normals": normals, "indices": indices}

func _horizon_complete() -> bool:
	for z in range(centre.y - HORIZON_RADIUS, centre.y + HORIZON_RADIUS + 1):
		for x in range(centre.x - HORIZON_RADIUS, centre.x + HORIZON_RADIUS + 1):
			if maxi(absi(x - centre.x), absi(z - centre.y)) <= VISIBLE_RADIUS:
				continue
			if not horizon_tiles.has(Vector2i(x, z)):
				return false
	return true
