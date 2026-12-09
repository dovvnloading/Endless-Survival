extends Control
## Terrain-derived, north-up chart. Chart gestures only change navigation aids.
signal waypoint_selected(point: Vector2)
signal site_selected(id: String)
const World = preload("res://src/content/expedition_world.gd")
const Atlas = preload("res://src/content/expedition_atlas.gd")
var terrain_texture: ImageTexture
var player_position := Vector2.ZERO
var player_heading := 0.0
var discovered: Array = []
var fieldwork: Dictionary = {}
var waypoint := Vector2.ZERO
var has_waypoint := false
var selected_site := "shelter"
var map_rect := Rect2()
var zoom := 1.0
var chart_center := Vector2.ZERO
var _panning := false

func _ready() -> void:
	custom_minimum_size = Vector2(440, 400)
	mouse_default_cursor_shape = Control.CURSOR_CROSS
	clip_contents = true
	var resolution := 256
	var image := Image.create(resolution, resolution, false, Image.FORMAT_RGB8)
	for z in range(resolution):
		for x in range(resolution):
			var px: float = lerpf(-World.BOUND, World.BOUND, float(x) / float(resolution - 1))
			var pz: float = lerpf(-World.BOUND, World.BOUND, float(z) / float(resolution - 1))
			var height: float = World.height_m(px, pz)
			var color: Color = Color("152f39") if height < 0.3 else Color("293d38").lerp(Color("92917b"), clampf(height / 68.0, 0.0, 1.0))
			if absf(fposmod(height + 0.3, 6.0) - 0.3) < 0.4 and height > 1.5:
				color = color.lightened(0.13)
			image.set_pixel(x, z, color)
	terrain_texture = ImageTexture.create_from_image(image)

func update_map(position_m: Vector3, known: Array, progress: Dictionary = {}, heading_mdeg: int = 0) -> void:
	player_position = Vector2(position_m.x, position_m.z)
	player_heading = -deg_to_rad(float(heading_mdeg) / 1000.0)
	discovered = known.duplicate()
	fieldwork = progress
	queue_redraw()

func select_site(id: String, mark: bool = false) -> void:
	if not World.SITES.has(id): return
	selected_site = id
	var point := Vector2(float(World.SITES[id].position[0]), float(World.SITES[id].position[1]))
	if zoom > 1.0:
		chart_center = point
		_clamp_center()
	if mark:
		waypoint = point
		has_waypoint = true
		waypoint_selected.emit(point)
	queue_redraw()

func reset_chart() -> void:
	zoom = 1.0
	chart_center = Vector2.ZERO
	queue_redraw()

func _draw() -> void:
	var side: float = maxf(1.0, minf(size.x - 8.0, size.y - 54.0))
	map_rect = Rect2(Vector2((size.x - side) * 0.5, 2), Vector2(side, side))
	if terrain_texture:
		var uv: Vector2 = (chart_center - Vector2.ONE * World.BOUND / zoom + Vector2.ONE * World.BOUND) / (2.0 * World.BOUND)
		draw_texture_rect_region(terrain_texture, map_rect, Rect2(uv * terrain_texture.get_size(), terrain_texture.get_size() / zoom))
	draw_rect(map_rect, Color("7c9186"), false, 1.0)
	for grid in range(-6, 7):
		var value: float = grid * 128.0
		_draw_segment(Vector2(-World.BOUND, value), Vector2(World.BOUND, value), Color(0.7, 0.8, 0.72, 0.11), 1.0)
		_draw_segment(Vector2(value, -World.BOUND), Vector2(value, World.BOUND), Color(0.7, 0.8, 0.72, 0.11), 1.0)
	for route in World.ROUTES:
		for index in range(route.size() - 1):
			_draw_segment(Vector2(route[index][0], route[index][1]), Vector2(route[index + 1][0], route[index + 1][1]), Color(0.83, 0.72, 0.48, 0.48), 1.25)
	var font: Font = ThemeDB.fallback_font
	var occupied: Array[Rect2] = []
	for id in World.SITES:
		var site: Dictionary = World.SITES[id]
		var screen: Vector2 = _project(Vector2(site.position[0], site.position[1]))
		if not map_rect.grow(-9).has_point(screen): continue
		var known: bool = id in discovered or id in ["shelter", "mast", "cargo", "reeds"]
		var completed: bool = bool(fieldwork.get("surveys", {}).get(id, false))
		if fieldwork.get("camps", {}).has(id): completed = bool(fieldwork.camps[id].repaired)
		var color := Color("95d3bd") if completed else (Color("dfc590") if known else Color("9caea7"))
		if id == selected_site: draw_arc(screen, 10, 0, TAU, 32, Color("f0dbab"), 1.8)
		if id in Atlas.WAYSTATIONS or id == "shelter":
			var filled: bool = completed or id == "shelter"
			draw_rect(Rect2(screen - Vector2(4, 4), Vector2(8, 8)), color, filled, -1.0 if filled else 1.7)
		elif id in Atlas.SURVEY_SITES:
			draw_colored_polygon(PackedVector2Array([screen + Vector2(0, -6), screen + Vector2(5, 4), screen + Vector2(-5, 4)]), color)
		else: draw_circle(screen, 3.3, color)
		if id in ["mast", "cargo", "reeds"] and zoom < 3.0: continue
		# Public chart names are known; discovery/survey completion are separate.
		var label: String = str(site.name)
		var text_size: Vector2 = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
		var anchor: Vector2 = screen + Vector2(9, -7)
		if anchor.x + text_size.x > map_rect.end.x - 5: anchor.x = screen.x - text_size.x - 9
		anchor.y = clampf(anchor.y, map_rect.position.y + 18, map_rect.end.y - 8)
		var bounds := Rect2(anchor - Vector2(2, 14), text_size + Vector2(4, 4))
		var overlaps := false
		for prior in occupied:
			if prior.intersects(bounds): overlaps = true
		if not overlaps or id == selected_site:
			draw_rect(bounds, Color(0.04, 0.08, 0.08, 0.65))
			draw_string(font, anchor, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, color)
			occupied.append(bounds)
	var player: Vector2 = _project(player_position)
	if map_rect.has_point(player):
		draw_circle(player, 11, Color(0.4, 0.94, 0.85, 0.18))
		var forward := Vector2(sin(player_heading), -cos(player_heading))
		var right := Vector2(-forward.y, forward.x)
		draw_colored_polygon(PackedVector2Array([player + forward * 8, player - forward * 5 - right * 4, player - forward * 2, player - forward * 5 + right * 4]), Color("b8ffee"))
	if has_waypoint:
		_draw_segment(player_position, waypoint, Color(0.97, 0.85, 0.59, 0.72), 1.0)
		var target: Vector2 = _project(waypoint)
		if map_rect.grow(-7).has_point(target): draw_arc(target, 7, 0, TAU, 24, Color("f3d799"), 1.5)
	draw_string(font, map_rect.position + Vector2(side - 43, 25), "N ↑", HORIZONTAL_ALIGNMENT_LEFT, 40, 17, Color("ece8cf"))
	var scale_m := 200.0 if zoom < 2.0 else 100.0
	var scale_start: Vector2 = map_rect.position + Vector2(14, side - 19)
	draw_line(scale_start, scale_start + Vector2(side * scale_m * zoom / (World.BOUND * 2.0), 0), Color("e0dfcd"), 2.0)
	draw_string(font, scale_start + Vector2(0, -7), "%d m" % int(scale_m), HORIZONTAL_ALIGNMENT_LEFT, 100, 14, Color("e0dfcd"))
	draw_string(font, Vector2(map_rect.position.x, size.y - 25), "□ Shelter    ▲ Survey    ● Supplies", HORIZONTAL_ALIGNMENT_LEFT, size.x, 14, Color("d7dbce"))
	draw_string(font, Vector2(map_rect.position.x, size.y - 3), "Scroll to zoom · Right-drag to pan · Click to track", HORIZONTAL_ALIGNMENT_LEFT, size.x, 13, Color("aebfb4"))

func _draw_segment(a: Vector2, b: Vector2, color: Color, width: float) -> void:
	var start: Vector2 = _project(a)
	var delta: Vector2 = _project(b) - start
	var enter := 0.0
	var leave := 1.0
	for values in [[-delta.x, start.x - map_rect.position.x], [delta.x, map_rect.end.x - start.x], [-delta.y, start.y - map_rect.position.y], [delta.y, map_rect.end.y - start.y]]:
		var p: float = values[0]
		var q: float = values[1]
		if is_zero_approx(p):
			if q < 0.0: return
		else:
			var t: float = q / p
			if p < 0.0: enter = maxf(enter, t)
			else: leave = minf(leave, t)
	if enter <= leave: draw_line(start + delta * enter, start + delta * leave, color, width, true)

func _project(point: Vector2) -> Vector2:
	return map_rect.position + ((point - chart_center) * zoom / (2.0 * World.BOUND) + Vector2.ONE * 0.5) * map_rect.size

func _unproject(point: Vector2) -> Vector2:
	return (point - map_rect.position - map_rect.size * 0.5) / map_rect.size * (2.0 * World.BOUND) / zoom + chart_center

func _clamp_center() -> void:
	var limit: float = World.BOUND * (1.0 - 1.0 / zoom)
	chart_center = chart_center.clamp(Vector2.ONE * -limit, Vector2.ONE * limit)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_panning = event.pressed
			accept_event()
		elif event.pressed and map_rect.has_point(event.position):
			if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
				var before: Vector2 = _unproject(event.position)
				zoom = clampf(zoom * (1.25 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.8), 1.0, 5.0)
				chart_center += before - _unproject(event.position)
				_clamp_center()
			elif event.button_index == MOUSE_BUTTON_LEFT:
				var nearest := ""
				var distance := 14.0
				for id in World.SITES:
					var separation: float = _project(Vector2(World.SITES[id].position[0], World.SITES[id].position[1])).distance_to(event.position)
					if separation < distance:
						distance = separation
						nearest = id
				if not nearest.is_empty():
					select_site(nearest, true)
					site_selected.emit(nearest)
				else:
					waypoint = _unproject(event.position)
					has_waypoint = true
					waypoint_selected.emit(waypoint)
			accept_event()
			queue_redraw()
	elif event is InputEventMouseMotion and _panning:
		if not event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			_panning = false
			return
		chart_center -= event.relative / map_rect.size * (2.0 * World.BOUND) / zoom
		_clamp_center()
		accept_event()
		queue_redraw()
