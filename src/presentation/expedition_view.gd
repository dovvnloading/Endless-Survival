extends Node3D
## Read-only expedition projection. Residency and cosmetic motion own no survival state.
const World = preload("res://src/content/expedition_world.gd")
const FoundingWorld = preload("res://src/content/world_definition.gd")
const Terrain = preload("res://src/presentation/expedition_terrain.gd")
const Atlas = preload("res://src/content/expedition_atlas.gd")
const Landmarks = preload("res://src/presentation/expedition_landmarks.gd")
const Graphics = preload("res://src/presentation/graphics_quality.gd")
var graphics_quality := Graphics.QUALITY
var field_landmarks: Node3D
const GRASS_SHADER = preload("res://src/presentation/shaders/expedition_grass.gdshader")
var terrain: Node3D
var player: Node3D
var environment: Environment
var sun: DirectionalLight3D
var moon: DirectionalLight3D
var rainfall: MeshInstance3D
var lantern: OmniLight3D
var gutter_broken: Node3D
var gutter_repaired: Node3D
var cistern_marker: Node3D
var cargo: Node3D
var cargo_tally: MeshInstance3D
var wildlife: Dictionary = {}
var animation_player: AnimationPlayer
var _sky_material: ShaderMaterial
var _rain_material: ShaderMaterial
var _grass_material: ShaderMaterial
var _grass_mesh: ArrayMesh
var _reed_material: ShaderMaterial
var _reed_mesh: ArrayMesh
var _models: Dictionary = {}
var _model_meshes: Dictionary = {}
var _scenery: Dictionary = {}
var _scatter_centre := Vector2i(100000, 100000)
var _last_position := Vector3.ZERO
var _animation := ""
var _last_minute := -1
var _light_timer := 0.0
var _pending_scenery: Array[Vector2i] = []
var _scatter_instances := 0
var _last_sky_clock := -INF
var _sky_updates := 0
const SKY_UPDATE_MINUTES := 0.5

func build(state: Dictionary) -> void:
	## A new session begins with the existing reference presentation. This also
	## restores the global shadow atlas if another scene previously changed it.
	set_graphics_quality(Graphics.QUALITY)
	var start := Vector3(World.START_POSITION.x, World.height_m(World.START_POSITION.x, World.START_POSITION.y), World.START_POSITION.y)
	if state.has("exploration"):
		start = Vector3(float(state.exploration.x_mm) / 1000.0, 0.0, float(state.exploration.z_mm) / 1000.0)
		start.y = World.height_m(start.x, start.z)
	terrain = Terrain.new()
	add_child(terrain)
	terrain.build(start)
	_lighting()
	_landmarks()
	field_landmarks = Landmarks.new()
	add_child(field_landmarks)
	field_landmarks.build(state)
	_grass_mesh = _make_grass()
	_reed_mesh = _make_reeds()
	_scatter_centre = _chunk_at(start)
	for z in range(_scatter_centre.y - 1, _scatter_centre.y + 2):
		for x in range(_scatter_centre.x - 1, _scatter_centre.x + 2):
			_scatter_chunk(Vector2i(x, z))
	_make_rain()
	player = _asset("surveyor", start, 0.0, Vector3.ONE)
	player.name = "Surveyor"
	_last_position = start
	animation_player = _find_animation(player)
	_set_animation("idle")
	for animal in state.world.wildlife:
		var point := Vector3(float(animal.cell[0]) * 2.0, 0.0, float(animal.cell[1]) * 2.0)
		point.y = World.height_m(point.x, point.z)
		wildlife[animal.id] = _asset("grazer", point, 0.4, Vector3.ONE)

func update_world(state: Dictionary, position: Vector3, weather: Dictionary, clock_minutes: float, delta: float, moving: bool) -> void:
	var direction: Vector3 = position - _last_position
	if direction.length_squared() > 0.00001:
		var heading: float = atan2(-direction.x, -direction.z)
		player.rotation.y = lerp_angle(player.rotation.y, heading, 1.0 - exp(-delta * 12.0))
	player.position = position
	_last_position = position
	player.visible = bool(state.player.alive)
	_set_animation("walk" if moving else "idle")
	if animation_player:
		animation_player.speed_scale = 1.25 if moving and direction.length() > delta * 4.0 else 1.0
	var wetness: float = float(state.exploration.get("ground_wetness", 0)) / 1000.0
	terrain.update_environment(position, float(state.world.brine_mm) / 1000.0, wetness, weather)
	_stream_scenery(position)
	field_landmarks.update_state(state, position, clock_minutes)
	var wind := Vector2(cos(float(weather.wind_angle)), sin(float(weather.wind_angle)))
	var wind_strength: float = clampf(float(weather.wind_mps) / 15.0, 0.0, 1.0)
	for material in [_grass_material, _reed_material]:
		material.set_shader_parameter("wind_direction", wind)
		material.set_shader_parameter("wind_strength", wind_strength)
		material.set_shader_parameter("ground_wetness", wetness)
	rainfall.position = position
	rainfall.visible = float(weather.rain) > 0.01
	_rain_material.set_shader_parameter("rain_intensity", float(weather.rain))
	_rain_material.set_shader_parameter("wind_direction", wind)
	_rain_material.set_shader_parameter("wind_strength", wind_strength)
	_light_timer += delta
	if _light_timer >= 0.10 or _last_minute < 0:
		_light_timer = 0.0
		_atmosphere(clock_minutes, weather)
	_last_minute = int(state.minute)
	gutter_broken.visible = not bool(state.world.roof_repaired)
	gutter_repaired.visible = bool(state.world.roof_repaired)
	if cistern_marker:
		cistern_marker.position.y = 0.95 + float(state.world.cistern_water) * 0.10
	## Salvage removes the contents, not the physical container. The shell stays
	## visible over its collision footprint; the intact tally disappears on recovery.
	cargo.visible = true
	cargo_tally.visible = not bool(state.world.cargo_salvaged)
	for animal in state.world.wildlife:
		var actor: Node3D = wildlife[animal.id]
		var destination := Vector3(float(animal.cell[0]) * 2.0, 0.0, float(animal.cell[1]) * 2.0)
		var flat := Vector3(destination.x - actor.position.x, 0.0, destination.z - actor.position.z)
		if flat.length() > 0.025:
			actor.rotation.y = lerp_angle(actor.rotation.y, atan2(-flat.x, -flat.z), 1.0 - exp(-delta * 6.0))
			actor.position += flat.limit_length(delta * 0.8)
		actor.position.y = World.height_m(actor.position.x, actor.position.z)

func metrics() -> Dictionary:
	var result: Dictionary = terrain.residency()
	result.merge({"scenery_chunks": _scenery.size(), "maximum_scenery_chunks": 9, "pending_scenery": _pending_scenery.size(), "scenery_instances": _scatter_instances, "model_cache_entries": _models.size(), "sky_updates": _sky_updates, "field_landmarks": field_landmarks.metrics()})
	var settings: Dictionary = Graphics.preset(graphics_quality)
	result["graphics"] = {"preset": settings.id, "scale": get_viewport().scaling_3d_scale,
		"msaa": get_viewport().msaa_3d, "requested_shadow_size": settings.shadow_size, "shadow_16_bits": false,
		"sun_shadows_enabled": sun.shadow_enabled}
	return result

func set_graphics_quality(index: int) -> bool:
	if not Graphics.apply(get_viewport(), index):
		return false
	graphics_quality = index
	## build() selects Quality before creating the sun. Later public selections
	## must explicitly restore shadows when leaving Minimum.
	if is_instance_valid(sun):
		sun.shadow_enabled = bool(Graphics.PRESETS[index].sun_shadows)
	return true

func restore_projection(state: Dictionary, weather: Dictionary, clock_minutes: float) -> void:
	## A restore is a discontinuity, not a movement to animate from a future state.
	var point := Vector3(float(state.exploration.x_mm) / 1000.0, 0.0, float(state.exploration.z_mm) / 1000.0)
	point.y = World.height_m(point.x, point.z)
	player.position = point
	player.rotation.y = deg_to_rad(float(state.exploration.heading_mdeg) / 1000.0)
	_last_position = point
	for animal in state.world.wildlife:
		var destination := Vector3(float(animal.cell[0]) * 2.0, 0.0, float(animal.cell[1]) * 2.0)
		destination.y = World.height_m(destination.x, destination.z)
		wildlife[animal.id].position = destination
	update_world(state, point, weather, clock_minutes, 0.0, false)
	_atmosphere(clock_minutes, weather, true)
	_light_timer = 0.0
	terrain.ensure_destination(point)

func _lighting() -> void:
	var holder := WorldEnvironment.new()
	environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.ambient_light_color = Color("a7bac3")
	environment.ambient_light_energy = 0.65
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 1.10
	environment.fog_enabled = true
	environment.fog_density = 0.002
	environment.fog_light_color = Color("81938d")
	environment.fog_sun_scatter = 0.15
	environment.fog_sky_affect = 0.08
	_sky_material = ShaderMaterial.new()
	_sky_material.shader = preload("res://src/presentation/shaders/expedition_sky.gdshader")
	var sky := Sky.new()
	sky.sky_material = _sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	environment.sky = sky
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		environment.ssao_enabled = true
		environment.ssao_radius = 1.0
		environment.ssao_intensity = 0.8
		environment.glow_enabled = true
		environment.volumetric_fog_enabled = true
		environment.volumetric_fog_density = 0.0015
	holder.environment = environment
	add_child(holder)
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.shadow_enabled = bool(Graphics.PRESETS[graphics_quality].sun_shadows)
	sun.directional_shadow_max_distance = 100.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	## Fixed-pose native diagnostic B removed terrain self-shadow bands at 4.0
	## while keeping avatar/house contact. The 2.2 reference and plain-material
	## control retained bands; higher depth bias and shorter range were unnecessary.
	sun.shadow_bias = 0.14
	sun.shadow_normal_bias = 4.0
	sun.light_angular_distance = 0.8
	add_child(sun)
	moon = DirectionalLight3D.new()
	moon.name = "Moon"
	moon.light_color = Color("8ca9c5")
	moon.shadow_enabled = false
	add_child(moon)
	lantern = OmniLight3D.new()
	lantern.light_color = Color("ffb667")
	lantern.light_energy = 2.8
	lantern.omni_range = 9.0
	add_child(lantern)

func _atmosphere(clock_minutes: float, weather: Dictionary, force_sky: bool = false) -> void:
	## Caller passes elapsed fractional minutes; local opening clock is16:10.
	var hour: float = fposmod(float(FoundingWorld.START_CLOCK_MINUTES) + clock_minutes, 1440.0) / 60.0
	var solar_height: float = sin((hour - 6.0) * PI / 12.0)
	var daylight: float = smoothstep(-0.10, 0.26, solar_height)
	var dusk: float = (1.0 - smoothstep(0.0, 0.36, absf(solar_height))) * daylight
	var azimuth: float = (hour - 6.0) * PI / 12.0
	var altitude: float = asin(clampf(solar_height * 0.88, -0.99, 0.99))
	var sun_direction := Vector3(cos(azimuth) * cos(altitude), sin(altitude), sin(azimuth) * cos(altitude)).normalized()
	var moon_direction: Vector3 = -sun_direction
	sun.rotation = Vector3(-altitude, PI / 2.0 - azimuth, 0.0)
	sun.light_color = Color("f2c58c").lerp(Color("eee7ce"), smoothstep(0.0, 0.55, solar_height))
	sun.light_energy = maxf(0.0, solar_height) * 1.75 * (1.0 - float(weather.cloud) * 0.55)
	sun.visible = solar_height > -0.03
	moon.rotation = Vector3(altitude, -azimuth - PI / 2.0, 0.0)
	moon.light_energy = (1.0 - daylight) * 0.40 * (1.0 - float(weather.cloud) * 0.35)
	moon.visible = daylight < 0.9
	environment.ambient_light_color = Color("718ca8").lerp(Color("a7bac3"), daylight)
	environment.ambient_light_energy = lerpf(0.25, 0.66, daylight) * (1.0 - float(weather.cloud) * 0.18)
	environment.fog_light_color = Color("233344").lerp(Color("94a297"), daylight)
	environment.fog_density = clampf(float(weather.fog), 0.0012, 0.014)
	## Sky distance is effectively infinite. The default sky-affect of one
	## replaces the entire sky with fog color even during the clear-weather case.
	environment.fog_sky_affect = lerpf(0.08, 0.72, smoothstep(0.0014, 0.009, float(weather.fog)))
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		environment.volumetric_fog_density = environment.fog_density * 0.45
		environment.volumetric_fog_sky_affect = environment.fog_sky_affect * 0.5
	## Changing any sky uniform invalidates the reflection cubemap. Lighting
	## still follows the fractional saved clock at 10 Hz; the background and its
	## radiance update at most once per half world minute (one active second).
	## A restored snapshot always projects exactly, including its solar disc.
	if force_sky or absf(clock_minutes - _last_sky_clock) >= SKY_UPDATE_MINUTES:
		_sky_material.set_shader_parameter("daylight", daylight)
		_sky_material.set_shader_parameter("sunset", dusk)
		_sky_material.set_shader_parameter("cloud_cover", float(weather.cloud))
		_sky_material.set_shader_parameter("sun_direction", sun_direction)
		_sky_material.set_shader_parameter("moon_direction", moon_direction)
		_sky_material.set_shader_parameter("wind_direction", Vector2(cos(float(weather.wind_angle)), sin(float(weather.wind_angle))))
		_sky_material.set_shader_parameter("wind_strength", float(weather.wind_mps) / 15.0)
		_sky_material.set_shader_parameter("cloud_phase", fposmod(clock_minutes * 2.0, 3600.0))
		_last_sky_clock = clock_minutes
		_sky_updates += 1
	lantern.light_energy = lerpf(3.8, 1.4, daylight)

func _landmarks() -> void:
	var house_position := Vector3(-8.0, World.height_m(-8.0, -6.0), -6.0)
	var house: Node3D = _asset("gauge_house", house_position, PI, Vector3.ONE)
	gutter_broken = _asset("gutter_broken", house_position, PI, Vector3.ONE)
	gutter_repaired = _asset("gutter_repaired", house_position, PI, Vector3.ONE)
	cistern_marker = house.find_child("CisternLevelMarker", true, false) as Node3D
	var lamp_position: Vector3 = house_position + Vector3(0.0, 2.05, 2.35)
	_asset("watch_lantern", lamp_position, PI, Vector3.ONE)
	lantern.position = lamp_position
	_asset_ground("sounding_mast", 2.0, -3.1, -0.3, 1.0)
	var crate: Dictionary = World.CARGO_PROPS[0]
	cargo = _asset_ground("cargo", crate.position.x, crate.position.y, float(crate.yaw), 1.0)
	cargo_tally = MeshInstance3D.new()
	cargo_tally.name = "UnbrokenSurveyTally"
	var tally := BoxMesh.new()
	tally.size = Vector3(0.24, 0.035, 0.15)
	cargo_tally.mesh = tally
	var tally_material := StandardMaterial3D.new()
	tally_material.albedo_color = Color("9b694c")
	tally_material.roughness = 0.78
	cargo_tally.material_override = tally_material
	cargo.add_child(cargo_tally)
	cargo_tally.position = Vector3(0.15, 1.12, -0.15)
	_asset_ground("sounding_mast", 88.0, -112.0, 0.5, 1.25)
	var marsh_cache: Dictionary = World.CARGO_PROPS[1]
	_asset_ground("cargo", marsh_cache.position.x, marsh_cache.position.y, float(marsh_cache.yaw), 1.0)
	for record in World.LANDMARK_ROCKS:
		_asset_ground(record.id, float(record.x), float(record.z), float(record.yaw), float(record.scale))
	## Cairn clusters use the existing authored stone family, with deliberate scale.
	for i in range(3):
		var x: float = -101.5 + i * 2.5
		var z: float = -87.5
		var point := Vector3(x, World.height_m(x, z), z)
		for tier in range(3):
			_asset("rock_03", point + Vector3(0.0, tier * 0.24, 0.0), i * 1.4 + tier * 0.7, Vector3.ONE * (0.8 - tier * 0.16))
	_make_stakes()

func _make_stakes() -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("9c987b")
	wood.roughness = 0.9
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.035
	mesh.bottom_radius = 0.045
	mesh.height = 0.9
	mesh.radial_segments = 6
	mesh.material = wood
	var positions: Array[Transform3D] = []
	for route in World.ROUTES:
		for segment in range(route.size() - 1):
			var a := Vector2(route[segment][0], route[segment][1])
			var b := Vector2(route[segment + 1][0], route[segment + 1][1])
			var normal: Vector2 = (b - a).normalized().orthogonal() * 2.0
			var count: int = maxi(1, int(a.distance_to(b) / 14.0))
			for index in range(count):
				var p: Vector2 = a.lerp(b, (float(index) + 0.5) / float(count)) + normal
				positions.append(Transform3D(Basis.IDENTITY, Vector3(p.x, World.height_m(p.x, p.y) + 0.43, p.y)))
	_batch(self, mesh, positions, Transform3D.IDENTITY, false)

func _stream_scenery(position: Vector3) -> void:
	var next: Vector2i = _chunk_at(position)
	if next != _scatter_centre:
		_scatter_centre = next
		_pending_scenery.clear()
		for radius in range(2):
			for z in range(next.y - radius, next.y + radius + 1):
				for x in range(next.x - radius, next.x + radius + 1):
					if maxi(absi(x - next.x), absi(z - next.y)) != radius:
						continue
					var key := Vector2i(x, z)
					if not _scenery.has(key):
						_pending_scenery.append(key)
		for key in _scenery.keys():
			if maxi(absi(key.x - next.x), absi(key.y - next.y)) > 1:
				_scatter_instances -= int(_scenery[key].count)
				_scenery[key].node.queue_free()
				_scenery.erase(key)
	if not _pending_scenery.is_empty():
		_scatter_chunk(_pending_scenery.pop_front())

func _scatter_chunk(key: Vector2i) -> void:
	var node := Node3D.new()
	node.name = "Scenery_%d_%d" % [key.x, key.y]
	add_child(node)
	var groups: Dictionary = {}
	var count := 0
	for item in World.scenery_in_chunk(key):
		if not groups.has(item.id):
			groups[item.id] = []
		var transform := Transform3D(Basis(Vector3.UP, float(item.yaw)).scaled(Vector3.ONE * float(item.scale)), Vector3(item.x, World.height_m(item.x, item.z), item.z))
		groups[item.id].append(transform)
		count += 1
	var grasses: Array[Transform3D] = []
	var reeds: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = posmod(key.x * 73856093 + key.y * 19349663 + 928441, 2147483647)
	if World.playable_chunk(key):
		for i in range(650):
			var x: float = (key.x + rng.randf()) * 64.0
			var z: float = (key.y + rng.randf()) * 64.0
			var h: float = World.height_m(x, z)
			if h < 0.25 or World.route_distance(x, z) < 1.4 or World.near_site(x, z, 2.0):
				continue
			if World.normal_at(x, z).y < 0.80 or not World.can_stand(roundi(x * 1000), roundi(z * 1000), 0):
				continue
			var scale_factor: float = rng.randf_range(0.7, 1.35)
			var transform := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * scale_factor), Vector3(x, h, z))
			var district: String = Atlas.district_at(x, z)
			if (h < 1.5 and i % 4 == 0) or (district == "reed" and h < 3.2 and i % 2 == 0):
				reeds.append(transform)
			elif h > 0.65 and sin(x * 0.12) + cos(z * 0.1) > -0.8:
				grasses.append(transform)
	for id in groups:
		_scatter_model(node, id, groups[id])
	_batch(node, _reed_mesh, reeds, Transform3D.IDENTITY, false)
	_batch(node, _grass_mesh, grasses, Transform3D.IDENTITY, false)
	count += grasses.size() + reeds.size()
	_scatter_instances += count
	_scenery[key] = {"node": node, "count": count}

func _make_grass() -> ArrayMesh:
	_grass_material = ShaderMaterial.new()
	_grass_material.shader = GRASS_SHADER
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(7):
		var angle: float = i * 2.4
		var base := Vector3(cos(angle), 0.0, sin(angle)) * 0.15
		var side := Vector3(cos(angle), 0.0, sin(angle)) * 0.023
		var tip: Vector3 = base + Vector3(-sin(angle) * 0.07, 0.27 + i * 0.04, cos(angle) * 0.07)
		var normal: Vector3 = (tip - base).cross(side).normalized()
		for vertex in [base - side, base + side, tip]:
			surface.set_normal(normal)
			surface.add_vertex(vertex)
	var mesh: ArrayMesh = surface.commit()
	mesh.surface_set_material(0, _grass_material)
	return mesh

func _make_reeds() -> ArrayMesh:
	## Original runtime geometry: slender bent stems and narrow drooping blades.
	## The founding 772-triangle GLB remains unchanged for the historical scene.
	## Fine foliage receives light but does not repeat dense shadow-map passes.
	_reed_material = ShaderMaterial.new()
	_reed_material.shader = GRASS_SHADER
	_reed_material.set_shader_parameter("blade_height", 1.1)
	_reed_material.set_shader_parameter("root_color", Vector3(0.13, 0.15, 0.09))
	_reed_material.set_shader_parameter("tip_color", Vector3(0.28, 0.275, 0.17))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(8):
		var angle: float = i * 2.4
		var radial := Vector3(cos(angle), 0.0, sin(angle))
		var side: Vector3 = radial * 0.009
		var bend := Vector3(-sin(angle), 0.0, cos(angle)) * (0.08 + i * 0.006)
		var base: Vector3 = radial * (0.06 + float(i % 3) * 0.075)
		var height: float = 0.64 + float(i % 5) * 0.09
		for segment in range(3):
			var a: float = float(segment) / 3.0
			var b: float = float(segment + 1) / 3.0
			var lower: Vector3 = base + Vector3.UP * height * a + bend * a * a
			var upper: Vector3 = base + Vector3.UP * height * b + bend * b * b
			_reed_quad(surface, lower - side, lower + side, upper - side * 0.6, upper + side * 0.6)
		for leaf in range(2):
			var fraction: float = 0.34 + leaf * 0.23
			var stem: Vector3 = base + Vector3.UP * height * fraction + bend * fraction * fraction
			var reach: Vector3 = radial * (0.15 if leaf == 0 else -0.13)
			var middle: Vector3 = stem + reach * 0.55 + Vector3.UP * 0.085
			var tip: Vector3 = stem + reach + Vector3.UP * 0.02
			var width: Vector3 = bend.normalized() * 0.012
			_reed_quad(surface, stem, middle - width, middle + width, tip)
		var head: Vector3 = base + Vector3.UP * height + bend
		_reed_quad(surface, head - side, head + side, head + Vector3.UP * 0.09 - side * 0.7, head + Vector3.UP * 0.09 + side * 0.7)
	var mesh: ArrayMesh = surface.commit()
	mesh.surface_set_material(0, _reed_material)
	return mesh

func _reed_quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var normal: Vector3 = (c - a).cross(b - a).normalized()
	for vertex in [a, b, c, b, d, c]:
		surface.set_normal(normal)
		surface.add_vertex(vertex)

func _make_rain() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 193093
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(700):
		var point := Vector3(rng.randf_range(-26.0, 26.0), 0.0, rng.randf_range(-26.0, 26.0))
		var phase: float = rng.randf()
		for uv in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			surface.set_uv(uv)
			surface.set_color(Color(phase, 0, 0, 1))
			surface.set_normal(Vector3.FORWARD)
			surface.add_vertex(point + Vector3((uv.x - 0.5) * 0.022, uv.y * 0.72, 0.0))
	rainfall = MeshInstance3D.new()
	rainfall.name = "LocalRain"
	rainfall.mesh = surface.commit()
	_rain_material = ShaderMaterial.new()
	_rain_material.shader = preload("res://src/presentation/shaders/expedition_rain.gdshader")
	rainfall.material_override = _rain_material
	rainfall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rainfall.extra_cull_margin = 20.0
	add_child(rainfall)

func _asset_ground(id: String, x: float, z: float, yaw: float, size: float) -> Node3D:
	return _asset(id, Vector3(x, World.height_m(x, z), z), yaw, Vector3.ONE * size)

func _asset(id: String, position: Vector3, yaw: float, scaling: Vector3) -> Node3D:
	var node: Node3D = _model(id).instantiate()
	add_child(node)
	node.position = position
	node.rotation.y = yaw
	node.scale = scaling
	return node

func _model(id: String) -> PackedScene:
	if not _models.has(id):
		_models[id] = load("res://assets/models/%s.glb" % id)
	return _models[id]

func _scatter_model(parent: Node3D, id: String, transforms: Array) -> void:
	if transforms.is_empty():
		return
	if not _model_meshes.has(id):
		var template: Node3D = _model(id).instantiate()
		var records: Array = []
		_collect_meshes(template, Transform3D.IDENTITY, records)
		_model_meshes[id] = records
		template.free()
	for record in _model_meshes[id]:
		_batch(parent, record.mesh, transforms, record.transform, true)

func _collect_meshes(node: Node3D, transform: Transform3D, records: Array) -> void:
	var local: Transform3D = transform * node.transform
	if node is MeshInstance3D:
		records.append({"mesh": node.mesh, "transform": local})
	for child in node.get_children():
		if child is Node3D:
			_collect_meshes(child, local, records)

func _batch(parent: Node3D, mesh: Mesh, transforms: Array, offset: Transform3D, shadows: bool) -> void:
	if transforms.is_empty():
		return
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	for i in range(transforms.size()):
		multimesh.set_instance_transform(i, transforms[i] * offset)
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	if not shadows:
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)

func _find_animation(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var found: AnimationPlayer = _find_animation(child)
		if found:
			return found
	return null

func _set_animation(next: String) -> void:
	if next == _animation:
		return
	_animation = next
	if animation_player and animation_player.has_animation(next):
		animation_player.play(next, 0.15)

func _chunk_at(position: Vector3) -> Vector2i:
	return Vector2i(floori(position.x / 64.0), floori(position.z / 64.0))
