extends Control
## An accurate north-up field chart derived from authoritative terrain, not a
## second geographic model. The waypoint is a navigation aid, never a move order.

signal waypoint_selected(point: Vector2)
const World = preload("res://src/content/expedition_world.gd")
var terrain_texture: ImageTexture
var player_position := Vector2.ZERO
var discovered: Array = []
var waypoint := Vector2.ZERO
var has_waypoint := false
var map_rect := Rect2()

func _ready() -> void:
	custom_minimum_size = Vector2(520, 440)
	mouse_default_cursor_shape = Control.CURSOR_CROSS
	var image := Image.create(192, 192, false, Image.FORMAT_RGB8)
	for z in range(192):
		for x in range(192):
			var px: float = lerpf(-World.BOUND, World.BOUND, float(x) / 191.0)
			var pz: float = lerpf(-World.BOUND, World.BOUND, float(z) / 191.0)
			var height: float = World.height_m(px, pz)
			var color: Color = Color("172e33") if height < 0.3 else Color("293b37").lerp(Color("7d8069"), clampf(height / 38.0, 0.0, 1.0))
			var contour: float = absf(fposmod(height + 0.3, 4.0) - 0.3)
			if contour < 0.28 and height > 1.5:
				color = color.lightened(0.14)
			image.set_pixel(x, z, color)
	terrain_texture = ImageTexture.create_from_image(image)

func update_map(position_m: Vector3, known: Array) -> void:
	player_position = Vector2(position_m.x, position_m.z)
	discovered = known.duplicate()
	queue_redraw()

func _draw() -> void:
	var side: float = minf(size.x - 30.0, size.y - 40.0)
	map_rect = Rect2(Vector2((size.x - side) * 0.5, 12), Vector2(side, side))
	if terrain_texture:
		draw_texture_rect(terrain_texture, map_rect, false)
	draw_rect(map_rect, Color("74877b"), false, 1.0)
	for division in range(1, 8):
		var t: float = float(division) / 8.0
		draw_line(map_rect.position + Vector2(side * t, 0), map_rect.position + Vector2(side * t, side), Color(0.65, 0.75, 0.70, 0.10))
		draw_line(map_rect.position + Vector2(0, side * t), map_rect.position + Vector2(side, side * t), Color(0.65, 0.75, 0.70, 0.10))
	var font: Font = ThemeDB.fallback_font
	draw_string(font, map_rect.position + Vector2(side - 22, 24), "N ↑", HORIZONTAL_ALIGNMENT_RIGHT, 40, 16, Color("ece8cf"))
	for id in World.SITES:
		var site: Dictionary = World.SITES[id]
		var point := Vector2(float(site.position[0]), float(site.position[1]))
		var screen: Vector2 = _project(point)
		var known: bool = id in discovered or id in ["shelter", "mast", "cargo", "reeds"]
		var color := Color("d8bf83") if known else Color("aab4a7")
		draw_circle(screen, 3.5, color)
		if id in ["ridge", "relay", "marsh", "quarry"]:
			draw_string(font, screen + Vector2(8, -6), str(site.name) if known else "Unvisited landmark", HORIZONTAL_ALIGNMENT_LEFT, 160, 14, color)
		elif id == "shelter":
			draw_string(font, screen + Vector2(-115, -12), "Witness Nine", HORIZONTAL_ALIGNMENT_LEFT, 130, 15, Color("e6d9b3"))
	var player: Vector2 = _project(player_position)
	draw_circle(player, 7, Color(0.40, 0.88, 0.84, 0.20))
	draw_circle(player, 3, Color("a4eee1"))
	if has_waypoint:
		var target: Vector2 = _project(waypoint)
		draw_line(player, target, Color(0.9, 0.8, 0.55, 0.65), 1.0)
		draw_arc(target, 7, 0, TAU, 24, Color("e5c985"), 1.5)
	var scale_length: float = side * 100.0 / (World.BOUND * 2.0)
	var scale_start: Vector2 = map_rect.position + Vector2(14, side - 20)
	draw_line(scale_start, scale_start + Vector2(scale_length, 0), Color("e0dfcd"), 2.0)
	draw_string(font, scale_start + Vector2(0, -7), "100 m", HORIZONTAL_ALIGNMENT_LEFT, 100, 14, Color("e0dfcd"))

func _project(point: Vector2) -> Vector2:
	return map_rect.position + (point + Vector2.ONE * World.BOUND) / (2.0 * World.BOUND) * map_rect.size

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and map_rect.has_point(event.position):
		waypoint = (event.position - map_rect.position) / map_rect.size * (2.0 * World.BOUND) - Vector2.ONE * World.BOUND
		has_waypoint = true
		waypoint_selected.emit(waypoint)
		queue_redraw()
