extends Node3D
## Read-only scene projection. Cosmetic variation has its own seed, never the simulation RNG.
const World = preload("res://src/content/world_definition.gd")
const Terrain = preload("res://src/presentation/terrain_view.gd")
var terrain: Node3D
var player: Node3D
var wildlife: Dictionary = {}
var route: Node3D
var marker: MeshInstance3D
var animation_player: AnimationPlayer
var sun: DirectionalLight3D
var movement: Tween
var cargo: Node3D
var lantern: OmniLight3D
var environment: Environment
var sky_material: ProceduralSkyMaterial
var gutter_broken: Node3D
var gutter_repaired: Node3D
var cistern_marker: Node3D
var rainfall: MeshInstance3D
var current_minute: int = 0
var review_lighting := false
var visual_rng := RandomNumberGenerator.new()
var _model_cache: Dictionary = {}

func build(state: Dictionary) -> void:
	visual_rng.seed = 90173
	terrain = Terrain.new()
	add_child(terrain)
	terrain.build()
	_lighting()
	_assets()
	_add_rain()
	player = _asset("surveyor",Terrain.cell_position(state.player.cell),0.0,Vector3.ONE)
	player.name = "Surveyor"
	animation_player = _find_animation(player)
	if animation_player and animation_player.has_animation("idle"):
		animation_player.play("idle")
	for animal in state.world.wildlife:
		var actor: Node3D = _asset("grazer",Terrain.cell_position(animal.cell),visual_rng.randf_range(-PI,PI),Vector3.ONE)
		wildlife[animal.id] = actor
	route = Node3D.new()
	route.name = "PlannedRoute"
	add_child(route)
	marker = _ring(0.58,Color("c9ac77"))
	marker.position = player.position+Vector3(0,0.045,0)
	add_child(marker)
	sync(state)

func _lighting() -> void:
	var world_environment := WorldEnvironment.new()
	environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("394849")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("9bb6c1")
	environment.ambient_light_energy = 0.55
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 1.05
	environment.fog_enabled = true
	environment.fog_light_color = Color("435a60")
	environment.fog_density = 0.0015
	## Reflections have a coherent overcast source without changing the authored
	## background or diffuse ambient light. No screen-space reflection dependency.
	sky_material = ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("43555d")
	sky_material.sky_horizon_color = Color("85877a")
	sky_material.ground_bottom_color = Color("242b25")
	sky_material.ground_horizon_color = Color("626c61")
	sky_material.sky_energy_multiplier = 0.7
	sky_material.ground_energy_multiplier = 0.45
	sky_material.sun_angle_max = 5.0
	var reflection_sky := Sky.new()
	reflection_sky.radiance_size = Sky.RADIANCE_SIZE_128
	reflection_sky.sky_material = sky_material
	environment.sky = reflection_sky
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		environment.ssao_enabled = true
		environment.ssao_radius = 1.1
		environment.ssao_intensity = 1.3
		environment.glow_enabled = true
		environment.volumetric_fog_enabled = true
		environment.volumetric_fog_density = 0.0025
		environment.volumetric_fog_albedo = Color("a1b8b4")
	world_environment.environment = environment
	add_child(world_environment)
	sun = DirectionalLight3D.new()
	sun.name = "LowWesternSun"
	sun.rotation_degrees = Vector3(-31,-38,0)
	sun.light_color = Color("ead9bc")
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 100.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.shadow_bias = 0.16
	sun.shadow_normal_bias = 1.7
	sun.light_angular_distance = 0.7
	add_child(sun)
	lantern = OmniLight3D.new()
	lantern.position = Vector3(-8,4.0,-3.65)
	lantern.light_color = Color("ffb561")
	lantern.light_energy = 1.6
	lantern.omni_range = 5.5
	add_child(lantern)

func _assets() -> void:
	for key in ["shelter","mast","cargo"]:
		var poi: Dictionary = World.POIS[key]
		var p: Array = poi.render_position
		var name_id: String = {"shelter":"gauge_house","mast":"sounding_mast","cargo":"cargo"}[key]
		var node: Node3D = _asset(name_id,Vector3(p[0],World.height_m(p[0],p[1]),p[1]),PI if key == "shelter" else -0.3,Vector3.ONE)
		if key == "cargo":
			cargo = node
		elif key == "shelter":
			gutter_broken = _asset("gutter_broken",node.position,PI,Vector3.ONE)
			gutter_repaired = _asset("gutter_repaired",node.position,PI,Vector3.ONE)
			cistern_marker = node.find_child("CisternLevelMarker",true,false) as Node3D
			var lamp_position: Vector3 = node.position + Vector3(0,2.05,2.35)
			_asset("watch_lantern",lamp_position,PI,Vector3.ONE)
			lantern.position = lamp_position
	## Explicit solid outcrops correspond to World.BLOCKED_CELLS; other large geology is outside playable bounds.
	_asset("rock_01",Vector3(-21,World.height_m(-21,-13),-13),0.3,Vector3(1.2,1.2,1.2))
	_asset("rock_02",Vector3(17,World.height_m(17,-15),-15),-0.3,Vector3(0.9,0.9,0.9))
	_add_cliff()
	for i in range(13):
		var x: float = -35+i*5.6
		var z: float = -30.5+sin(i*1.3)*0.7
		var h: float = World.height_m(x,z)-0.3
		_asset("rock_%02d"%(i%3+1),Vector3(x,h,z),visual_rng.randf_range(-0.25,0.25),Vector3(1.7,visual_rng.randf_range(0.6,1.4),1.5))
	for i in range(9):
		var z: float = -26+i*5.0
		_asset("rock_%02d"%(i%3+1),Vector3(-35,World.height_m(-35,z)-0.3,z),i*0.9,Vector3(2.6,1.2,1.7))
	var reeds: Array[Transform3D] = []
	var stones: Array[Transform3D] = []
	for i in range(600):
		var x: float = visual_rng.randf_range(-31,30)
		var z: float = visual_rng.randf_range(-26,27)
		var h: float = World.height_m(x,z)
		if _near_important(x,z) or h < 0.25:
			continue
		var factor: float = visual_rng.randf_range(0.50,1.1)
		var basis := Basis(Vector3.UP,visual_rng.randf()*TAU).scaled(Vector3(factor,factor,factor))
		if x > 0 and x < 21 and h < 1.35 and i%2 == 0:
			reeds.append(Transform3D(basis,Vector3(x,h,z)))
		elif i%3 == 0:
			stones.append(Transform3D(basis.scaled(Vector3(0.24,0.12,0.24)),Vector3(x,h-0.05,z)))
	_scatter("reed_clump",reeds)
	_scatter("rock_03",stones)
	var trees: Array[Transform3D] = []
	for p in [Vector2(-19,-7),Vector2(-16,-18),Vector2(-24,5),Vector2(-19,16),Vector2(24,-16),Vector2(25,14),Vector2(21,25),Vector2(-29,-20),Vector2(-4,-24)]:
		var scale_factor: float = visual_rng.randf_range(0.8,1.35)
		trees.append(Transform3D(Basis(Vector3.UP,visual_rng.randf()*TAU).scaled(Vector3.ONE*scale_factor),Vector3(p.x,World.height_m(p.x,p.y),p.y)))
	_scatter("dead_ash",trees)
	_add_grass()
	_add_markers()

func _add_rain() -> void:
	## Sparse cosmetic streaks follow the authoritative weather flag. Their phase
	## uses presentation time and never determines collection or exposure.
	var rain_rng := RandomNumberGenerator.new()
	rain_rng.seed = 928499
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(420):
		var x: float = rain_rng.randf_range(-30,30)
		var z: float = rain_rng.randf_range(-26,26)
		var base := Vector3(x,World.height_m(x,z)+0.1,z)
		var phase: float = rain_rng.randf()
		for uv in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
			st.set_uv(uv)
			st.set_color(Color(phase,0,0,1))
			st.set_normal(Vector3.FORWARD)
			st.add_vertex(base+Vector3((uv.x-0.5)*0.025+uv.y*0.16,uv.y*0.55,uv.y*0.04))
	rainfall = MeshInstance3D.new()
	rainfall.name = "RainStreaks"
	rainfall.mesh = st.commit()
	var material := ShaderMaterial.new()
	material.shader = preload("res://src/presentation/shaders/rain.gdshader")
	rainfall.material_override = material
	rainfall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rainfall.extra_cull_margin = 10.0
	add_child(rainfall)

func _near_important(x: float,z: float) -> bool:
	for key in World.POIS:
		var p: Array = World.POIS[key].render_position
		if Vector2(x-p[0],z-p[1]).length() < (5.0 if key == "shelter" else 2.1):
			return true
	return absf(x+4.5+z*0.16) < 1.4 or absf(z+1.7-x*0.12) < 1.3

func _add_grass() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(5):
		var angle: float = j*2.4
		var base := Vector3(cos(angle)*0.12,0,sin(angle)*0.12)
		var side := Vector3(cos(angle),0,sin(angle))*0.016
		var bend := Vector3(-sin(angle),0,cos(angle))*0.055
		var h: float = 0.18+j*0.035
		var vertices: Array[Vector3] = [base-side,base+side,base+bend+Vector3.UP*h]
		## Clockwise triangle winding: use the actual blade plane, not an upward
		## terrain normal that made every upright blade glow uniformly.
		var normal: Vector3 = (vertices[2]-vertices[0]).cross(vertices[1]-vertices[0]).normalized()
		for v in vertices:
			st.set_normal(normal)
			st.add_vertex(v)
	var grass_mesh: ArrayMesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("424b32")
	mat.roughness = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	grass_mesh.surface_set_material(0,mat)
	## This field is cosmetic only. It makes sheltered patches and bare ground
	## instead of an even screen of grass; it never enters gameplay state.
	var patches := FastNoiseLite.new()
	patches.seed = 19303
	patches.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	patches.frequency = 0.14
	patches.fractal_type = FastNoiseLite.FRACTAL_FBM
	patches.fractal_octaves = 2
	patches.fractal_gain = 0.45
	var positions: Array[Transform3D] = []
	for i in range(2500):
		var x: float = visual_rng.randf_range(-31,31)
		var z: float = visual_rng.randf_range(-28,28)
		var h: float = World.height_m(x,z)
		if h < 0.7 or _near_important(x,z):
			continue
		if patches.get_noise_2d(x,z) < -0.10:
			continue
		if absf(World.height_m(x+0.4,z)-h) > 0.22 or absf(World.height_m(x,z+0.4)-h) > 0.22:
			continue
		var s: float = visual_rng.randf_range(0.7,1.4)
		positions.append(Transform3D(Basis(Vector3.UP,visual_rng.randf()*TAU).scaled(Vector3.ONE*s),Vector3(x,h,z)))
	_batch_mesh(grass_mesh,positions,Transform3D.IDENTITY)

func _add_markers() -> void:
	## Survey stakes establish scale and the historic high-water line without a gameplay grid.
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("a69970")
	wood.roughness = 0.9
	for i in range(9):
		var x: float = -2.0+i*1.3
		var z: float = -9.0+i*1.65
		var stake := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.085,0.85,0.09)
		stake.mesh = box
		stake.material_override = wood
		stake.position = Vector3(x,World.height_m(x,z)+0.42,z)
		stake.rotation.z = sin(i*8.0)*0.09
		add_child(stake)

func _asset(id: String,pos: Vector3,yaw: float,scaling: Vector3) -> Node3D:
	var scene: PackedScene = _load_model(id)
	var node: Node3D = scene.instantiate()
	add_child(node)
	node.position = pos
	node.rotation.y = yaw
	node.scale = scaling
	return node

func _load_model(id: String) -> PackedScene:
	if not _model_cache.has(id):
		_model_cache[id] = load("res://assets/models/%s.glb"%id)
	return _model_cache[id]

func _scatter(id: String,transforms: Array[Transform3D]) -> void:
	var template: Node3D = _load_model(id).instantiate()
	_collect_meshes(template,Transform3D.IDENTITY,transforms)
	template.free()

func _collect_meshes(node: Node3D,parent_transform: Transform3D,transforms: Array[Transform3D]) -> void:
	var local: Transform3D = parent_transform*node.transform
	if node is MeshInstance3D:
		_batch_mesh(node.mesh,transforms,local)
	for child in node.get_children():
		if child is Node3D:
			_collect_meshes(child,local,transforms)

func _batch_mesh(mesh: Mesh,transforms: Array[Transform3D],offset: Transform3D) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = transforms.size()
	for i in range(transforms.size()):
		batch.set_instance_transform(i,transforms[i]*offset)
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = batch
	add_child(instance)

func _find_animation(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var found: AnimationPlayer = _find_animation(child)
		if found:
			return found
	return null

func _ring(radius: float,color: Color) -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius-0.025
	mesh.outer_radius = radius+0.025
	mesh.rings = 32
	mesh.ring_segments = 6
	ring.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return ring

func show_path(path: Array) -> void:
	for child in route.get_children():
		child.queue_free()
	for i in range(1,path.size()):
		var dot := _ring(0.10 if i < path.size()-1 else 0.50,Color("d8bc84"))
		dot.position = Terrain.cell_position(path[i])+Vector3(0,0.07,0)
		route.add_child(dot)

func sync(state: Dictionary,path: Array = []) -> void:
	terrain.set_water(float(state.world.brine_mm)/1000.0)
	current_minute = int(state.minute)
	gutter_broken.visible = not state.world.roof_repaired
	gutter_repaired.visible = state.world.roof_repaired
	if cistern_marker:
		cistern_marker.position.y = 0.95+float(state.world.cistern_water)*0.10
	_update_atmosphere()
	var destination: Vector3 = Terrain.cell_position(state.player.cell)
	if movement and movement.is_running():
		movement.kill()
	## The authoritative destination may still be path[0] when the first step floods.
	## Only animate the prefix actually reached; never show a crossing that did not occur.
	var arrival_index: int = path.find(state.player.cell)
	if path.size() > 1 and arrival_index > 0:
		movement = create_tween()
		if animation_player and animation_player.has_animation("walk"):
			animation_player.play("walk")
		for i in range(1,arrival_index + 1):
			var step: Vector3 = Terrain.cell_position(path[i])
			var previous: Vector3 = Terrain.cell_position(path[i-1])
			var angle: float = atan2(-(step.x-previous.x),-(step.z-previous.z))
			movement.tween_callback(func() -> void: player.rotation.y = angle)
			movement.tween_method(_place_actor_on_ground.bind(previous,step),0.0,1.0,0.14)
		movement.tween_callback(func() -> void:
			player.position = destination
			if animation_player and animation_player.has_animation("idle"):
				animation_player.play("idle"))
	else:
		movement = null
		player.position = destination
		if animation_player and animation_player.has_animation("idle"):
			animation_player.play("idle")
	marker.position = destination+Vector3(0,0.05,0)
	player.visible = state.player.alive
	cargo.scale = Vector3.ONE*(0.80 if state.world.cargo_salvaged else 1.0)
	for animal in state.world.wildlife:
		var actor: Node3D = wildlife[animal.id]
		var next: Vector3 = Terrain.cell_position(animal.cell)
		if actor.position.distance_to(next) > 0.01:
			actor.look_at(Vector3(next.x,actor.position.y,next.z),Vector3.UP)
			create_tween().tween_property(actor,"position",next,0.6)

func _update_atmosphere() -> void:
	## A repeatable day/night art curve, not astronomical or meteorological simulation.
	## Time comes from the saved watch; shader TIME is reserved for cosmetic motion.
	var raining: bool = World.is_raining(current_minute)
	var hour: float = float(posmod(World.START_CLOCK_MINUTES+current_minute,1440))/60.0
	var solar_height: float = sin((hour-6.0)*PI/12.0)
	var daylight: float = smoothstep(-0.06,0.35,solar_height)
	if review_lighting:
		daylight = 1.0
		raining = false
		sun.rotation_degrees = Vector3(-42,-38,0)
	else:
		sun.rotation_degrees = Vector3(-maxf(12.0,solar_height*62.0),40.0-(hour-6.0)*8.0,0) if solar_height > 0.0 else Vector3(-32,45,0)
	sun.light_color = Color("9cb5c9").lerp(Color("ead9bc"),daylight)
	## Keep wet ground and channel margins readable through the overnight watch.
	sun.light_energy = lerpf(0.50,1.35,daylight)*(0.65 if raining else 1.0)
	environment.ambient_light_energy = lerpf(0.40,0.55,daylight)*(0.86 if raining else 1.0)
	environment.ambient_light_color = Color("829cb2").lerp(Color("9bb6c1"),daylight)
	environment.background_color = Color("17252e").lerp(Color("394849"),daylight)
	environment.fog_enabled = not review_lighting
	environment.fog_density = 0.0025 if raining else 0.0015
	sky_material.sky_energy_multiplier = lerpf(0.20,0.7,daylight)
	sky_material.ground_energy_multiplier = lerpf(0.10,0.45,daylight)
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		environment.volumetric_fog_enabled = not review_lighting
		environment.volumetric_fog_density = 0.0035 if raining else 0.0025
	rainfall.visible = raining
	terrain.set_rain(raining)

func set_review_lighting(enabled: bool) -> void:
	## Explicit neutral inspection mode for close asset review; never changes state.
	review_lighting = enabled
	_update_atmosphere()

func _place_actor_on_ground(weight: float,start: Vector3,end: Vector3) -> void:
	var pos: Vector3 = start.lerp(end,weight)
	pos.y = World.height_m(pos.x,pos.z)
	player.position = pos

func _add_cliff() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile := [Vector2(-29.5,0.0),Vector2(-30.1,1.0),Vector2(-31.8,1.2),Vector2(-32.3,3.4),Vector2(-34.0,3.65),Vector2(-34.7,6.2),Vector2(-37.0,6.5),Vector2(-37.5,8.8),Vector2(-46,9.0)]
	for column in range(44):
		for layer in range(profile.size()-1):
			for index in [Vector2i(0,0),Vector2i(1,0),Vector2i(0,1),Vector2i(1,0),Vector2i(1,1),Vector2i(0,1)]:
				var x: float = -44.0+(column+index.x)*2.0
				var point: Vector2 = profile[layer+index.y]
				var z: float = point.x+sin(x*0.17)*1.7+sin(x*0.71)*0.30
				var h: float = World.height_m(x,-30)+point.y+sin(x*0.37+layer*0.7)*0.25
				st.set_uv(Vector2(x*0.5,h*0.5))
				st.add_vertex(Vector3(x,h,z))
	st.generate_normals()
	st.index()
	var cliff := MeshInstance3D.new()
	cliff.mesh = st.commit()
	var material := ShaderMaterial.new()
	material.shader = preload("res://src/presentation/shaders/cliff.gdshader")
	cliff.material_override = material
	add_child(cliff)
