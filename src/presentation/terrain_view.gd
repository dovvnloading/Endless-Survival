extends Node3D
## Continuous ground derived from the same height field as authoritative navigation.
const World = preload("res://src/content/world_definition.gd")
const STEP := 0.5
var ground_material: ShaderMaterial
var water: MeshInstance3D

func build() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in range(192):
		for ix in range(216):
			var x: float = -54.0 + ix * STEP
			var z: float = -48.0 + iz * STEP
			for corner in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
				var px: float = x + corner.x * STEP
				var pz: float = z + corner.y * STEP
				var normal := Vector3(World.height_m(px-0.1,pz)-World.height_m(px+0.1,pz),0.2,World.height_m(px,pz-0.1)-World.height_m(px,pz+0.1)).normalized()
				surface.set_normal(normal)
				surface.set_uv(Vector2(px,pz)*0.25)
				surface.add_vertex(Vector3(px,World.height_m(px,pz),pz))
	surface.index()
	var mesh: ArrayMesh = surface.commit()
	ground_material = ShaderMaterial.new()
	ground_material.shader = preload("res://src/presentation/shaders/ground.gdshader")
	var ground := MeshInstance3D.new()
	ground.name = "SharedHeightfield"
	ground.mesh = mesh
	ground.material_override = ground_material
	add_child(ground)
	ground.create_trimesh_collision()
	water = MeshInstance3D.new()
	water.name = "PressureTide"
	var plane := PlaneMesh.new()
	plane.size = Vector2(108,96)
	water.mesh = plane
	var water_material := ShaderMaterial.new()
	water_material.shader = preload("res://src/presentation/shaders/brine.gdshader")
	## Exact sampled geography drives absorption/shallow color as the tide moves.
	var heights := Image.create(217,193,false,Image.FORMAT_RF)
	for iz in range(193):
		for ix in range(217):
			heights.set_pixel(ix,iz,Color(World.height_m(-54.0+ix*STEP,-48.0+iz*STEP),0,0))
	water_material.set_shader_parameter("terrain_height",ImageTexture.create_from_image(heights))
	water.material_override = water_material
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	set_water(-0.15)

func set_water(level: float) -> void:
	water.position.y = level
	ground_material.set_shader_parameter("water_level",level)

func set_rain(raining: bool) -> void:
	ground_material.set_shader_parameter("rain_wetness",0.55 if raining else 0.0)

static func cell_position(cell: Array) -> Vector3:
	var x: float = float(cell[0])*World.CELL_SIZE
	var z: float = float(cell[1])*World.CELL_SIZE
	return Vector3(x,World.height_m(x,z),z)
