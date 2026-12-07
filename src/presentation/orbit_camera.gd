extends Camera3D
## Presentation-only camera. Every control is free of simulation time.
var focus_point := Vector3(-1.0,0.8,1.0)
var azimuth := 0.58
var elevation := 0.73
var distance := 60.0
var dragging := false

func _ready() -> void:
	projection = Camera3D.PROJECTION_ORTHOGONAL
	size = 34.0
	near = 0.2
	far = 220.0
	current = true
	refresh()

func refresh() -> void:
	position = focus_point + Vector3(sin(azimuth)*cos(elevation),sin(elevation),cos(azimuth)*cos(elevation))*distance
	look_at(focus_point,Vector3.UP)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_MIDDLE or event.button_index == MOUSE_BUTTON_RIGHT:
			dragging = event.pressed
		if event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			size = maxf(18.0,size-2.0)
		if event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			size = minf(54.0,size+2.0)
	if event is InputEventMouseMotion and dragging:
		var right := global_basis.x
		var forward := Vector3(global_basis.z.x,0,global_basis.z.z).normalized()
		focus_point -= right*event.relative.x*size/1000.0
		focus_point -= forward*event.relative.y*size/1000.0
		focus_point.x = clampf(focus_point.x,-18,18)
		focus_point.z = clampf(focus_point.z,-16,16)
		refresh()
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_Q:
			azimuth -= PI/12.0
		if event.physical_keycode == KEY_E:
			azimuth += PI/12.0
		if event.physical_keycode == KEY_HOME:
			focus_point = Vector3(-1.0,0.8,1.0)
			azimuth = 0.58
			size = 34.0
		refresh()
