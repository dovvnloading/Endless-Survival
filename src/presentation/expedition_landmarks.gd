extends Node3D
## Original runtime-built field architecture. Shared physical part records own
## its footprints; this projection never changes expedition state or supplies.
## These structures remain foundation art pending close-view/motion acceptance.
const World = preload("res://src/content/expedition_world.gd")
const Atlas = preload("res://src/content/expedition_atlas.gd")
const VIEW_DISTANCE := 360.0
const SURVEY_VIEW_DISTANCE := 1250.0
var sites: Dictionary = {}
var materials: Dictionary = {}
var _source_materials: Dictionary = {}
var _mesh_count := 0

func build(state: Dictionary) -> void:
	_make_materials()
	for id in Atlas.SITES:
		if Atlas.SITES[id].category not in ["camp", "supply", "survey"]:
			continue
		_build_site(id)
	var position := Vector3(float(state.exploration.x_mm) / 1000.0, 0.0, float(state.exploration.z_mm) / 1000.0)
	update_state(state, position, float(state.minute))

func update_state(state: Dictionary, position: Vector3, clock_minutes: float) -> void:
	var fieldwork: Dictionary = state.get("fieldwork", {})
	var camps: Dictionary = fieldwork.get("camps", {})
	var caches: Dictionary = fieldwork.get("caches", {})
	var surveys: Dictionary = fieldwork.get("surveys", {})
	var hour: float = fposmod(970.0 + clock_minutes, 1440.0) / 60.0
	var night: bool = hour < 6.5 or hour > 18.5
	for id in sites:
		var record: Dictionary = sites[id]
		var anchor: Vector3 = record.node.position
		var view_distance: float = SURVEY_VIEW_DISTANCE if id in Atlas.SURVEY_SITES else VIEW_DISTANCE
		record.node.visible = Vector2(anchor.x - position.x, anchor.z - position.z).length() < view_distance
		if record.has("roof"):
			var camp: Dictionary = camps.get(id, {})
			var repaired: bool = bool(camp.get("repaired", false))
			record.roof.visible = repaired
			record.torn_cover.visible = not repaired
			record.lantern.visible = repaired and night
			record.light.visible = repaired and night and record.node.visible
			record.water_mark.position.y = 0.48 + float(camp.get("water", Atlas.CAMP_INITIAL_WATER)) / float(Atlas.CAMP_CAPACITY) * 1.15
		if record.has("seal"):
			var remaining: Dictionary = caches.get(id, Atlas.CACHES.get(id, {}))
			var intact := true
			var depleted := true
			for item in Atlas.CACHES.get(id, {}):
				intact = intact and int(remaining.get(item, 0)) == int(Atlas.CACHES[id][item])
				depleted = depleted and int(remaining.get(item, 0)) == 0
			record.seal.visible = intact
			record.provisions.visible = not depleted
		if record.has("survey_tally"):
			record.survey_tally.visible = bool(surveys.get(id, false))

func metrics() -> Dictionary:
	var active := 0
	for record in sites.values():
		active += 1 if record.node.visible else 0
	return {"authored_sites": sites.size(), "visible_sites": active, "maximum_sites": 12, "baked_meshes": _mesh_count, "material_count": materials.size(), "visibility_distance_m": VIEW_DISTANCE, "survey_visibility_distance_m": SURVEY_VIEW_DISTANCE}

func _make_materials() -> void:
	## Source PNGs are deliberately .gdignore'd. Reuse the imported GLBs' named
	## compressed materials instead of duplicating texture payloads or importing
	## the archival source-image folder into the shipped resource pack.
	for asset in ["gauge_house", "rock_01", "surveyor"]:
		var scene: PackedScene = load("res://assets/models/%s.glb" % asset)
		var template: Node = scene.instantiate()
		_collect_source_materials(template)
		template.free()
	_material("wood", "waterlogged_ash", Color("c2c0ab"), 0.91, 0.0)
	_material("boards", "split_heartwood", Color("b4ac90"), 0.9, 0.0)
	_material("iron", "oxidized_iron", Color("929b9a"), 0.7, 0.65)
	_material("roof", "weathered_zinc", Color("a1aaa1"), 0.74, 0.45)
	_material("basalt", "basalt_lamination", Color("858b85"), 0.88, 0.0)
	_material("chalk", "chalk_limestone", Color("a6b6ab"), 0.92, 0.0)
	_material("cloth", "tanned_leather", Color("918363"), 0.96, 0.0)
	_material("brass", "oxidized_iron", Color("c0a170"), 0.66, 0.45)
	var lamp := StandardMaterial3D.new()
	lamp.albedo_color = Color("d9ac66")
	lamp.emission_enabled = true
	lamp.emission = Color("b98943")
	lamp.emission_energy_multiplier = 1.7
	materials.lamp = lamp

func _material(id: String, texture_name: String, tint: Color, roughness: float, metallic: float) -> void:
	var material: StandardMaterial3D = _source_materials[texture_name].duplicate()
	material.albedo_color = tint
	material.roughness = roughness
	material.metallic = metallic
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE * 0.65
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	material.normal_scale = 0.55
	materials[id] = material

func _collect_source_materials(node: Node) -> void:
	if node is MeshInstance3D:
		for surface in range(node.mesh.get_surface_count()):
			var material: Material = node.get_active_material(surface)
			if material is StandardMaterial3D and not _source_materials.has(material.resource_name):
				_source_materials[material.resource_name] = material
	for child in node.get_children():
		_collect_source_materials(child)

func _build_site(id: String) -> void:
	var node := Node3D.new()
	node.name = id.to_pascal_case()
	node.position = World.site_position(id)
	add_child(node)
	var body := Node3D.new()
	body.name = "Structure"
	node.add_child(body)
	var record := {"node": node}
	for part in World.structure_parts(id):
		var origin := Vector3(float(part.x), float(part.get("bottom", 0.0)), float(part.z))
		match str(part.purpose):
			"roof":
				_make_roof(node, body, record)
			"wall":
				for board in range(18):
					_box(body, Vector3(-3.4 + board * 0.4, 0.8, -3.55), Vector3(0.39, 1.6, 0.22), "boards")
			"cistern":
				_make_cistern(body, node, origin, record)
			"cache":
				_make_cache(body, node, origin, record)
			"needle":
				_stone(body, origin, float(part.radius), float(part.height), int(sites.size()) + int(part.x * 19.0))
			"tower_leg":
				_beam(body, origin, Vector3(0.0, 10.4, -1.1), 0.25, "iron")
				_cylinder(body, origin + Vector3.UP * 0.28, 0.40, 0.55, "chalk", 6)
			"tower_crown":
				_box(body, origin + Vector3.UP * 0.08, Vector3(4.8, 0.16, 4.8), "iron")
				_cylinder(body, Vector3(0.0, 11.2, -1.1), 0.12, 2.2, "brass", 8)
				_beam(body, Vector3(-1.8, 11.8, -1.1), Vector3(1.8, 11.8, -1.1), 0.12, "brass")
			"tablets":
				for slab in range(7):
					var px: float = -4.3 + slab * 1.43
					_box(body, Vector3(px, 1.8, -5.8), Vector3(1.36, 3.6 + float(slab % 3) * 0.10, 0.85), "basalt")
					for line in range(8):
						_box(body, Vector3(px, 0.65 + line * 0.32, -5.36), Vector3(0.72 + float(line % 3) * 0.09, 0.025, 0.012), "chalk")
			"gauge":
				_cylinder(body, origin + Vector3.UP * float(part.height) * 0.5, float(part.radius), float(part.height), "iron", 12)
				for mark in range(10):
					_box(body, origin + Vector3(-0.02, 0.25 + mark * 0.25, 0.49), Vector3(0.36, 0.035, 0.02), "chalk")
			_:
				if part.shape == "box":
					_box(body, origin + Vector3.UP * float(part.height) * 0.5, Vector3(float(part.width), float(part.height), float(part.depth)), part.material)
				else:
					_cylinder(body, origin + Vector3.UP * float(part.height) * 0.5, float(part.radius), float(part.height), part.material, 10)
	if id in Atlas.WAYSTATIONS:
		_camp_braces(body)
		_sign(body, Atlas.SITES[id].name.to_upper(), Vector3(0.0, 2.92, 3.64), 0.009)
		var glass: MeshInstance3D = _cylinder(node, Vector3(3.17, 2.65, 3.17), 0.13, 0.26, "lamp", 8)
		record.lantern = glass
		for y in [2.48, 2.82]:
			_cylinder(body, Vector3(3.17, y, 3.17), 0.18, 0.055, "iron", 8)
		var light := OmniLight3D.new()
		light.name = "RestoredRefugeLamp"
		light.position = Vector3(2.7, 2.5, 2.7)
		light.omni_range = 10.0
		light.light_energy = 2.3
		light.light_color = Color("e9b974")
		node.add_child(light)
		record.light = light
	elif id == "glass_spire":
		_tower_braces(body)
	elif id == "reed_observatory":
		for x in [-2.5, 2.5]:
			_beam(body, Vector3(x, 6.0, -3.8), Vector3(x, 4.9, -3.8), 0.065, "iron")
			var bell := CylinderMesh.new()
			bell.top_radius = 0.33
			bell.bottom_radius = 0.72
			bell.height = 0.9
			bell.radial_segments = 16
			_mesh(body, bell, Vector3(x, 4.55, -3.8), "brass")
			_cylinder(body, Vector3(x, 4.02, -3.8), 0.09, 0.35, "iron", 8)
		for x in [-4.6, 4.6]:
			_beam(body, Vector3(x, 4.5, -3.8), Vector3(x * 0.60, 5.95, -3.8), 0.25, "wood")
	elif id == "basalt_archive":
		_sign(body, "PUBLIC WATER REGISTER", Vector3(0.0, 5.24, -2.23), 0.013)
	if id in Atlas.SURVEY_SITES:
		var tally: MeshInstance3D = _box(node, Vector3(0.0, 0.025, 0.0), Vector3(0.42, 0.035, 0.28), "brass")
		tally.name = "CompletedSurveyTally"
		record.survey_tally = tally
	_bake_meshes(body)
	sites[id] = record

func _make_roof(node: Node3D, body: Node3D, record: Dictionary) -> void:
	var patch := Node3D.new()
	patch.name = "RepairedRoofCover"
	node.add_child(patch)
	## One surviving sheet and exposed rafters communicate the broken state.
	## The repair fills both missing bays; the entire radius3 refuge is covered.
	for bay in range(3):
		var parent: Node3D = body if bay == 0 else patch
		var x: float = -2.5 + bay * 2.5
		var panel: MeshInstance3D = _box(parent, Vector3(x, 3.55, 0.0), Vector3(2.53, 0.09, 7.6), "roof")
		panel.rotation.x = -0.035
		for seam in range(5):
			var rib: MeshInstance3D = _box(parent, Vector3(x - 1.0 + seam * 0.5, 3.62, 0.0), Vector3(0.035, 0.075, 7.6), "roof")
			rib.rotation.x = -0.035
	for x in [-3.45, -1.15, 1.15, 3.45]:
		_beam(body, Vector3(x, 3.35, -3.6), Vector3(x, 3.35, 3.6), 0.16, "wood")
	for z in [-3.45, 3.45]:
		_beam(body, Vector3(-3.65, 3.3, z), Vector3(3.65, 3.3, z), 0.24, "wood")
	var torn := Node3D.new()
	torn.name = "BrokenRoofLashings"
	node.add_child(torn)
	for x in [0.65, 2.2]:
		var strip: MeshInstance3D = _box(torn, Vector3(x, 3.15, 3.1), Vector3(0.34, 0.025, 1.2), "cloth")
		strip.rotation.x = 0.75
	_bake_meshes(patch)
	_bake_meshes(torn)
	record.roof = patch
	record.torn_cover = torn
	_beam(patch, Vector3(-3.75, 3.35, 3.65), Vector3(4.65, 3.35, 3.65), 0.09, "iron")
	_beam(patch, Vector3(4.65, 3.35, 3.65), Vector3(4.65, 2.1, 1.4), 0.075, "iron")

func _camp_braces(body: Node3D) -> void:
	for x in [-3.45, 3.45]:
		for z in [-3.45, 3.45]:
			_beam(body, Vector3(x, 2.4, z), Vector3(x * 0.67, 3.3, z), 0.14, "wood")
			_beam(body, Vector3(x, 2.4, z), Vector3(x, 3.3, z * 0.67), 0.14, "wood")
	for x in [-3.45, 3.45]:
		for z in [-3.45, 3.45]:
			for y in [0.2, 2.95]:
				_box(body, Vector3(x, y, z), Vector3(0.31, 0.10, 0.31), "iron")

func _make_cistern(body: Node3D, node: Node3D, origin: Vector3, record: Dictionary) -> void:
	_cylinder(body, origin + Vector3.UP * 0.93, 0.75, 1.75, "iron", 16)
	for y in [0.18, 0.55, 1.36, 1.75]:
		_cylinder(body, origin + Vector3.UP * y, 0.78, 0.07, "iron", 16)
	_cylinder(body, origin + Vector3.UP * 1.86, 0.78, 0.09, "roof", 16)
	_box(body, origin + Vector3(0.0, 1.0, 0.77), Vector3(0.16, 1.35, 0.035), "chalk")
	for tick in range(7):
		_box(body, origin + Vector3(0.02, 0.48 + tick * 1.15 / 6.0, 0.80), Vector3(0.12, 0.02, 0.02), "iron")
	var marker: MeshInstance3D = _box(node, origin + Vector3(0.0, 0.8, 0.83), Vector3(0.19, 0.035, 0.04), "brass")
	record.water_mark = marker
	_beam(body, origin + Vector3(0.0, 0.4, 0.78), origin + Vector3(0.0, 0.4, 1.03), 0.07, "iron")

func _make_cache(body: Node3D, node: Node3D, origin: Vector3, record: Dictionary) -> void:
	for x in [-1.08, 1.08]:
		for z in [-0.65, 0.65]:
			_box(body, origin + Vector3(x, 0.23, z), Vector3(0.18, 0.46, 0.18), "wood")
	_box(body, origin + Vector3(0.0, 0.46, 0.0), Vector3(2.5, 0.15, 1.7), "boards")
	for row in range(4):
		for z in [-0.8, 0.8]:
			_box(body, origin + Vector3(0.0, 0.66 + row * 0.24, z), Vector3(2.5, 0.23, 0.1), "boards")
		for x in [-1.2, 1.2]:
			_box(body, origin + Vector3(x, 0.66 + row * 0.24, 0.0), Vector3(0.1, 0.23, 1.5), "boards")
	for x in [-0.88, 0.88]:
		_box(body, origin + Vector3(x, 1.02, 0.86), Vector3(0.08, 1.1, 0.035), "iron")
		_box(body, origin + Vector3(x, 1.02, -0.86), Vector3(0.08, 1.1, 0.035), "iron")
	var provisions := Node3D.new()
	provisions.name = "RemainingFieldProvisions"
	node.add_child(provisions)
	for x in [-0.7, 0.0, 0.7]:
		_cylinder(provisions, origin + Vector3(x, 1.22, 0.0), 0.24, 0.68, "cloth", 8)
	_box(provisions, origin + Vector3(0.0, 1.56, 0.0), Vector3(2.54, 0.06, 1.72), "cloth")
	_bake_meshes(provisions)
	var seal: MeshInstance3D = _box(node, origin + Vector3(0.0, 1.31, 0.89), Vector3(0.22, 0.28, 0.045), "brass")
	seal.name = "IntactReserveSeal"
	record.seal = seal
	record.provisions = provisions
	_sign(body, "PUBLIC SURVEY RESERVE", origin + Vector3(0.0, 1.03, 0.91), 0.005)

func _tower_braces(body: Node3D) -> void:
	var feet: Array[Vector3] = [Vector3(-3.8, 0.0, -3.8), Vector3(3.8, 0.0, -3.8), Vector3(0.0, 0.0, 4.8)]
	var top := Vector3(0.0, 10.4, -1.1)
	for level in range(1, 4):
		var low: float = float(level - 1) / 4.0
		var high: float = float(level) / 4.0
		for index in range(3):
			var a: Vector3 = feet[index].lerp(top, high)
			var b: Vector3 = feet[(index + 1) % 3].lerp(top, high)
			_beam(body, a, b, 0.12, "iron")
			if level >= 2:
				_beam(body, feet[index].lerp(top, low + 0.08), b, 0.075, "iron")

func _stone(parent: Node3D, origin: Vector3, radius: float, height: float, seed_value: int) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array = []
	for level in range(5):
		var points: Array[Vector3] = []
		var fraction: float = float(level) / 4.0
		for side in range(7):
			var angle: float = float(side) / 7.0 * TAU
			var variation: float = 0.87 + 0.10 * sin(float(seed_value + side * 17 + level * 13))
			var width: float = radius * variation * lerpf(1.0, 0.57, fraction)
			points.append(Vector3(cos(angle) * width + fraction * radius * 0.15, height * fraction, sin(angle) * width))
		rings.append(points)
	for level in range(4):
		for side in range(7):
			var next: int = (side + 1) % 7
			for vertex in [rings[level][side], rings[level + 1][side], rings[level][next], rings[level][next], rings[level + 1][side], rings[level + 1][next]]:
				surface.add_vertex(vertex)
	for side in range(7):
		for vertex in [Vector3(radius * 0.15, height, 0.0), rings[4][(side + 1) % 7], rings[4][side]]:
			surface.add_vertex(vertex)
	surface.generate_normals()
	_mesh(parent, surface.commit(), origin, "basalt")

func _box(parent: Node3D, position: Vector3, size: Vector3, material: String) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _mesh(parent, mesh, position, material)

func _cylinder(parent: Node3D, position: Vector3, radius: float, height: float, material: String, sides: int) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	return _mesh(parent, mesh, position, material)

func _beam(parent: Node3D, from: Vector3, to: Vector3, width: float, material: String) -> MeshInstance3D:
	var beam: MeshInstance3D = _box(parent, (from + to) * 0.5, Vector3(width, from.distance_to(to), width), material)
	var up: Vector3 = (to - from).normalized()
	var right: Vector3 = up.cross(Vector3.FORWARD)
	if right.length_squared() < 0.001:
		right = up.cross(Vector3.RIGHT)
	right = right.normalized()
	beam.basis = Basis(right, up, right.cross(up)).orthonormalized()
	return beam

func _mesh(parent: Node3D, mesh: Mesh, position: Vector3, material: String) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = materials[material]
	instance.position = position
	parent.add_child(instance)
	return instance

func _sign(parent: Node3D, text: String, position: Vector3, pixel_size: float) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 40
	label.pixel_size = pixel_size
	label.modulate = Color("d9d3ad")
	label.outline_size = 0
	label.no_depth_test = false
	label.shaded = true
	label.position = position
	parent.add_child(label)

func _bake_meshes(parent: Node3D) -> void:
	## Join static pieces by shared material. Detailed construction does not add
	## one draw call per plank, brace, rivet or weather mark.
	var groups: Dictionary = {}
	for child in parent.get_children():
		if not child is MeshInstance3D:
			continue
		var material: Material = child.material_override
		if not groups.has(material):
			groups[material] = []
		groups[material].append(child)
	for material in groups:
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for instance in groups[material]:
			surface.append_from(instance.mesh, 0, instance.transform)
			parent.remove_child(instance)
			instance.free()
		surface.index()
		var batch := MeshInstance3D.new()
		batch.mesh = surface.commit()
		batch.material_override = material
		parent.add_child(batch)
		_mesh_count += 1
