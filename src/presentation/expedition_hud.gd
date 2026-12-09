extends CanvasLayer
## Read-only field instruments and intent signals. Menus never mutate simulation.

signal action_requested(kind: String, duration: int)
signal resume_requested
signal save_requested
signal load_requested
signal restart_requested
signal waypoint_selected(point: Vector2)
signal graphics_quality_selected(index: int)

const World = preload("res://src/content/expedition_world.gd")
const Atlas = preload("res://src/content/expedition_atlas.gd")
const LegacyWorld = preload("res://src/content/world_definition.gd")
const FieldMap = preload("res://src/presentation/field_map.gd")
const Graphics = preload("res://src/presentation/graphics_quality.gd")
const Expedition = preload("res://src/simulation/expedition.gd")
const INK := Color("e4e6d8")
const MUTED := Color("a7b8b0")
const ACCENT := Color("d4bb86")
const DANGER := Color("eea28b")
const ACTION_LABELS := {
	"survey": "Read the sounding", "salvage": "Recover cargo", "forage": "Gather reeds",
	"harvest": "Harvest roots", "repair_roof": "Repair catchment", "draw_water": "Draw clean water",
	"cook": "Cook two rations", "rest": "Rest in shelter", "drink": "Drink", "eat": "Eat", "bandage": "Dress wound",
	"recover_cache": "Recover field supplies", "repair_camp": "Restore waystation", "survey_landmark": "Record field observation", "file_report": "File the basin survey"
}

var root: Control
var location_label: Label
var district_label: Label
var objective_label: Label
var objective_detail: Label
var clock_label: Label
var weather_label: Label
var compass_label: Label
var navigation_label: Label
var notice: Label
var prompt: Label
var job_label: Label
var job_bar: ProgressBar
var inventory_label: Label
var controls_label: Label
var warning_label: Label
var context_panel: PanelContainer
var _place_panel: PanelContainer
var _sky_panel: PanelContainer
var _compass_panel: PanelContainer
var quick_buttons: Dictionary = {}
var _instruments: Array[Control] = []
var _modal_backdrop: ColorRect
var _modal_sizes: Dictionary = {}
var _map_catalog: VBoxContainer
var _map_body: HBoxContainer
var vitals: Dictionary = {}
var pause_panel: PanelContainer
var pause_title: Label
var graphics_selector: OptionButton
var graphics_detail: Label
var help_panel: PanelContainer
var map_panel: PanelContainer
var journal_panel: PanelContainer
var work_panel: PanelContainer
var map_view: Control
var site_list: ItemList
var site_filter: OptionButton
var site_title: Label
var site_description: RichTextLabel
var map_progress: Label
var _listed_sites: Array[String] = []
var _selected_site := "shelter"
var _latest_state: Dictionary = {}
var _site_statuses: Dictionary = {}
var _objectives: Dictionary = {}
var journal_text: RichTextLabel
var work_title: Label
var work_hint: Label
var work_buttons: Dictionary = {}
var _latest_previews: Dictionary = {}
var _inspected_action := ""
var modal_panels: Array[PanelContainer] = []
var _notice_seconds := 0.0

func _ready() -> void:
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = _theme()
	add_child(root)
	_build_instruments()
	_build_menus()
	root.resized.connect(_layout)
	_layout.call_deferred()

func _theme() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 18
	theme.set_color("font_color", "Label", INK)
	theme.set_color("default_color", "RichTextLabel", INK)
	theme.set_color("font_shadow_color", "Label", Color(0.01, 0.02, 0.025, 0.88))
	theme.set_constant("shadow_offset_y", "Label", 2)
	theme.set_constant("shadow_outline_size", "Label", 2)
	for type_name in ["PanelContainer", "Panel"]:
		theme.set_stylebox("panel", type_name, _box(Color(0.035, 0.054, 0.056, 0.97), Color(0.41, 0.51, 0.47, 0.24)))
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var color := Color(0.10, 0.15, 0.15, 0.95)
		var border := Color(0.38, 0.48, 0.43, 0.65)
		if state in ["hover", "focus"]:
			color = Color(0.18, 0.23, 0.21, 0.98)
			border = ACCENT
		if state == "disabled":
			color = Color(0.07, 0.10, 0.11, 0.85)
		theme.set_stylebox(state, "Button", _box(color, border, 12))
	theme.set_color("font_color", "Button", INK)
	theme.set_color("font_disabled_color", "Button", Color("77857e"))
	theme.set_stylebox("background", "ProgressBar", _box(Color(0.6, 0.7, 0.65, 0.13), Color.TRANSPARENT, 0))
	theme.set_stylebox("fill", "ProgressBar", _box(Color("92b4a4"), Color.TRANSPARENT, 0))
	return theme

func _box(fill: Color, border: Color, padding: int = 18) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(3)
	box.content_margin_left = padding
	box.content_margin_right = padding
	box.content_margin_top = padding
	box.content_margin_bottom = padding
	return box

func _label(text: String, size: int = 18, color: Color = INK) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _instrument(left: float, top: float, right: float, bottom: float, anchor: Vector2) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.anchor_left = anchor.x
	panel.anchor_right = anchor.x
	panel.anchor_top = anchor.y
	panel.anchor_bottom = anchor.y
	panel.offset_left = left
	panel.offset_top = top
	panel.offset_right = right
	panel.offset_bottom = bottom
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if anchor.y == 1.0: panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	root.add_child(panel)
	_instruments.append(panel)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 4)
	panel.add_child(column)
	return column

func _edge_shade(bottom: bool) -> void:
	# A soft edge treatment keeps small instruments legible without framing the
	# country as a collection of opaque dashboard cards.
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.015, 0.025, 0.025, 0.63))
	gradient.set_color(1, Color(0.015, 0.025, 0.025, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0, 1 if bottom else 0)
	texture.fill_to = Vector2(0, 0 if bottom else 1)
	var shade := TextureRect.new()
	shade.texture = texture
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.anchor_right = 1.0
	shade.anchor_top = 1.0 if bottom else 0.0
	shade.anchor_bottom = shade.anchor_top
	shade.offset_top = -210.0 if bottom else 0.0
	shade.offset_bottom = 0.0 if bottom else 190.0
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	root.add_child(shade)
	_instruments.append(shade)

func _build_instruments() -> void:
	_edge_shade(false)
	_edge_shade(true)
	var place := _instrument(30, 26, 350, 89, Vector2.ZERO)
	_place_panel = place.get_parent()
	location_label = _label("Witness Nine", 27)
	location_label.clip_text = true
	location_label.add_theme_font_override("font", preload("res://assets/fonts/NotoSerif-Regular.ttf"))
	place.add_child(location_label)
	district_label = _label("Rill Basin", 15, MUTED)
	district_label.clip_text = true
	place.add_child(district_label)
	var expedition := _instrument(30, 112, 350, 183, Vector2.ZERO)
	objective_label = _label("The Basin Circuit", 16, ACCENT)
	expedition.add_child(objective_label)
	objective_detail = _label("", 15, MUTED)
	objective_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Ellipsis permits Label to report a 1 px minimum. Reserve real line space
	# inside the VBox so truncation cannot collapse the objective to nothing.
	objective_detail.custom_minimum_size.y = 66
	objective_detail.max_lines_visible = 3
	objective_detail.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	expedition.add_child(objective_detail)
	var sky := _instrument(-310, 28, -30, 102, Vector2(1, 0))
	_sky_panel = sky.get_parent()
	clock_label = _label("DAY 01   16:10", 18)
	clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sky.add_child(clock_label)
	weather_label = _label("", 15, MUTED)
	weather_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	weather_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sky.add_child(weather_label)
	var compass := _instrument(-185, 24, 185, 81, Vector2(0.5, 0))
	_compass_panel = compass.get_parent()
	compass_label = _label("N  000°", 17, INK)
	compass_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	compass.add_child(compass_label)
	navigation_label = _label("M  Atlas", 14, ACCENT)
	navigation_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	compass.add_child(navigation_label)
	var conditions := _instrument(30, -174, 290, -30, Vector2(0, 1))
	warning_label = _label("", 15, DANGER)
	warning_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	conditions.add_child(warning_label)
	for spec in [["health", "Health"], ["stamina", "Stamina"], ["hydration", "Water"], ["nutrition", "Food"], ["warmth", "Warmth"]]:
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 10)
		var label := _label(spec[1], 15, MUTED)
		label.custom_minimum_size.x = 70
		row.add_child(label)
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(132, 4)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.max_value = 1000
		bar.show_percentage = false
		row.add_child(bar)
		var value := _label("100", 14)
		value.custom_minimum_size.x = 30
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(value)
		conditions.add_child(row)
		vitals[spec[0]] = {"bar": bar, "text": value, "label": label}
	var context := _instrument(-245, -154, 245, -74, Vector2(0.5, 1))
	context_panel = context.get_parent()
	prompt = _label("", 20)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	context.add_child(prompt)
	job_label = _label("", 15, MUTED)
	job_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	job_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	context.add_child(job_label)
	job_bar = ProgressBar.new()
	job_bar.custom_minimum_size.y = 4
	job_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	job_bar.show_percentage = false
	job_bar.max_value = 1.0
	context.add_child(job_bar)
	var supplies := _instrument(-334, -130, -30, -30, Vector2(1, 1))
	var shortcuts := HBoxContainer.new()
	shortcuts.add_theme_constant_override("separation", 8)
	supplies.add_child(shortcuts)
	for spec in [["drink", "1", "Water"], ["eat", "2", "Food"], ["bandage", "3", "Dressing"]]:
		var kind: String = spec[0]
		var button := _button("", func(): action_requested.emit(kind, 0))
		button.add_theme_font_size_override("font_size", 15)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size = Vector2(96, 58)
		button.tooltip_text = "%s · %s" % [spec[1], ACTION_LABELS[kind]]
		shortcuts.add_child(button)
		quick_buttons[kind] = {"button": button, "key": spec[1], "label": spec[2]}
	inventory_label = _label("", 14, MUTED)
	inventory_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	supplies.add_child(inventory_label)
	controls_label = _label("WASD  Move   ·   Shift  Sprint   ·   E  Interact   ·   M  Atlas   ·   Esc  Pause", 14, MUTED)
	controls_label.anchor_left = 0.5
	controls_label.anchor_right = 0.5
	controls_label.anchor_top = 1.0
	controls_label.anchor_bottom = 1.0
	controls_label.offset_left = -360
	controls_label.offset_right = 360
	controls_label.offset_top = -43
	controls_label.offset_bottom = -22
	controls_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(controls_label)
	_instruments.append(controls_label)
	notice = _label("", 17, ACCENT)
	notice.anchor_left = 0.5
	notice.anchor_right = 0.5
	notice.offset_left = -310
	notice.offset_right = 310
	notice.offset_top = 108
	notice.offset_bottom = 176
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(notice)
	_modal_backdrop = ColorRect.new()
	_modal_backdrop.color = Color(0.015, 0.025, 0.027, 0.48)
	_modal_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_backdrop.hide()
	root.add_child(_modal_backdrop)

func _layout() -> void:
	var available: Vector2 = root.size - Vector2(48, 48)
	if available.x <= 0.0 or available.y <= 0.0: return
	if is_instance_valid(_map_catalog):
		_map_catalog.custom_minimum_size.x = clampf(available.x * 0.27, 230.0, 310.0)
		site_description.custom_minimum_size.x = 0
		site_description.custom_minimum_size.y = 82 if root.size.y < 780 else (112 if root.size.y < 900 else 128)
		site_list.custom_minimum_size.y = 92 if root.size.y < 900 else 140
		map_view.custom_minimum_size = Vector2(280, 250)
	for panel in _modal_sizes:
		var requested: Vector2 = _modal_sizes[panel]
		var fitted := Vector2(minf(requested.x, available.x), minf(requested.y, available.y))
		panel.offset_left = -fitted.x * 0.5
		panel.offset_right = fitted.x * 0.5
		panel.offset_top = -fitted.y * 0.5
		panel.offset_bottom = fitted.y * 0.5
	if is_instance_valid(work_panel):
		var work_width: float = minf(408.0, root.size.x * 0.44)
		work_panel.anchor_left = 1.0
		work_panel.anchor_right = 1.0
		work_panel.anchor_top = 0.5
		work_panel.anchor_bottom = 0.5
		work_panel.offset_left = -work_width - 28
		work_panel.offset_right = -28
		var work_height: float = minf(610.0, available.y - 100.0)
		work_panel.offset_top = -work_height * 0.5
		work_panel.offset_bottom = work_height * 0.5
	# Compact desktop windows retain distinct left/right survival instruments.
	var compact: bool = root.size.x < 1280
	controls_label.text = "WASD  Move  ·  Shift  Sprint  ·  H  Help" if compact else "WASD  Move   ·   Shift  Sprint   ·   E  Interact   ·   M  Atlas   ·   Esc  Pause"
	controls_label.offset_left = -195 if compact else -360
	controls_label.offset_right = 195 if compact else 360
	_place_panel.offset_right = 310 if compact else 350
	_compass_panel.offset_left = -170 if compact else -185
	_compass_panel.offset_right = 170 if compact else 185
	_sky_panel.offset_left = -280 if compact else -310
	var context_width: float = minf(490.0, maxf(300.0, root.size.x - 700.0))
	context_panel.offset_left = -context_width * 0.5
	context_panel.offset_right = context_width * 0.5
	notice.offset_top = 194 if compact else 108
	notice.offset_bottom = 262 if compact else 176

func _modal(width: float, height: float) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -width * 0.5
	panel.offset_right = width * 0.5
	panel.offset_top = -height * 0.5
	panel.offset_bottom = height * 0.5
	panel.hide()
	root.add_child(panel)
	modal_panels.append(panel)
	_modal_sizes[panel] = Vector2(width, height)
	return panel

func _column(panel: PanelContainer, title: String, subtitle: String) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)
	column.add_child(_label(title, 27, ACCENT))
	var sub := _label(subtitle, 15, MUTED)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(sub)
	column.add_child(HSeparator.new())
	return column

func _button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 42
	button.pressed.connect(callback)
	return button

func _build_menus() -> void:
	pause_panel = _modal(460, 570)
	var pause_column := _column(pause_panel, "Paused", "Your expedition is held here.")
	pause_title = pause_column.get_child(0)
	pause_column.add_child(_button("Return to the basin  ·  Esc", func(): resume_requested.emit()))
	pause_column.add_child(_button("Save expedition", func(): save_requested.emit()))
	pause_column.add_child(_button("Load saved expedition", func(): load_requested.emit()))
	pause_column.add_child(HSeparator.new())
	pause_column.add_child(_label("Graphics  ·  G cycles while paused", 16, ACCENT))
	graphics_selector = OptionButton.new()
	graphics_selector.custom_minimum_size.y = 42
	graphics_selector.tooltip_text = "Choose presentation quality for this session. Interface text stays at full resolution."
	for settings in Graphics.PRESETS:
		graphics_selector.add_item(str(settings.label))
	graphics_selector.item_selected.connect(func(index: int): graphics_quality_selected.emit(index))
	pause_column.add_child(graphics_selector)
	graphics_detail = _label("", 14, MUTED)
	graphics_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pause_column.add_child(graphics_detail)
	set_graphics_quality(Graphics.QUALITY)
	pause_column.add_child(_label("F5 Save · F9 Load (native) · F10 Hide interface", 14, MUTED))
	pause_column.add_child(_button("Begin again after death", func(): restart_requested.emit()))
	help_panel = _modal(760, 600)
	var help_column := _column(help_panel, "Field guide", "Rill Basin expedition  ·  World paused while reading")
	var guide := RichTextLabel.new()
	guide.size_flags_vertical = Control.SIZE_EXPAND_FILL
	guide.bbcode_enabled = true
	guide.text = "[color=#d4bb86]MOVE THROUGH THE COUNTRY[/color]\nWASD or arrow keys walk in the camera's direction. Hold Shift to sprint; stamina recovers while walking or resting. Hold the right mouse button to look around. Mouse wheel changes distance; Home restores the camera.\n\n[color=#d4bb86]WORK WHERE YOU STAND[/color]\nE starts the nearby site's main task. B opens its work choices with time, supplies and risks. Work takes time while weather and needs continue. Walk away from a worksite or press X to cancel. Drinking and eating can continue while you walk; sprinting waits until you finish. Consumed supplies and elapsed effects remain; unfinished work grants no reward.\n\n[color=#d4bb86]KEEP YOURSELF SUPPLIED[/color]\n1 drinks carried clean water, 2 eats a prepared ration, 3 dresses bleeding. Recover cargo and gather reeds to repair the gauge-house catchment. Harvest roots, cook with reeds, and draw collected rainwater. B at the gauge-house opens these tasks. Wet clothes and wind increase cooling; dry shelter helps you recover.\n\n[color=#d4bb86]LOOK BEYOND WITNESS NINE[/color]\nM opens the terrain-derived map. Click a point to place a waypoint; it guides you without moving you. Explore five districts across 1,536 metres of country. The atlas shows public trails and destinations; scroll to zoom, right-drag to pan, or choose a location from its catalog. A waypoint is a bearing, not a promise that a straight line is safe. Visit the four outer waystations, recover finite field supplies, and record the distant benchmarks. Repair each waystation with one fitting and two reeds to unlock shelter, cooking, and its rain cistern. Complete all four outer observations and restore all four refuges, then file the basin survey at the Witness Nine mast. J records your commission and persistent progress. High routes are longer; low ground changes with the pressure tide.\n\n[color=#d4bb86]TIME & SAFETY[/color]\nThe world runs continuously: one world minute takes two real seconds. Esc, the map, journal, guide and loss of focus pause the watch. Returning never spends unattended time. Save preserves unfinished work and sub-minute progress. Save before leaving; portable files let you carry an expedition between devices.\n\n[color=#d4bb86]CONTROLS[/color]\nJ journal · H guide · M map · Esc pause/resume\nF5/F9 native save/load · F10 interface · F11 sound\nBrowser toolbar handles Save, Load, Export and Import."
	help_column.add_child(guide)
	help_column.add_child(_label("G opens graphics from play; G again cycles presets. Settings last for this session.", 14, MUTED))
	help_column.add_child(_button("Return to the basin", func(): resume_requested.emit()))
	map_panel = _modal(1220, 790)
	var map_column := _column(map_panel, "Rill Basin", "Five districts · 1.54 km across · World paused")
	var map_body := HBoxContainer.new()
	_map_body = map_body
	map_body.add_theme_constant_override("separation", 20)
	map_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_column.add_child(map_body)
	map_view = FieldMap.new()
	map_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_view.waypoint_selected.connect(func(point: Vector2): waypoint_selected.emit(point))
	map_view.site_selected.connect(_select_chart_site)
	map_body.add_child(map_view)
	var catalog := VBoxContainer.new()
	_map_catalog = catalog
	catalog.custom_minimum_size.x = 310
	catalog.add_theme_constant_override("separation", 8)
	map_body.add_child(catalog)
	map_progress = _label("", 14, ACCENT)
	catalog.add_child(map_progress)
	site_filter = OptionButton.new()
	for title in ["All destinations", "Waystations & refuge", "Survey locations", "Field supplies"]:
		site_filter.add_item(title)
	site_filter.item_selected.connect(func(_index: int): _refresh_catalog())
	catalog.add_child(site_filter)
	site_list = ItemList.new()
	site_list.custom_minimum_size.y = 140
	site_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	site_list.add_theme_font_size_override("font_size", 16)
	site_list.item_selected.connect(func(index: int): _select_chart_site(_listed_sites[index]))
	site_list.resized.connect(_reveal_catalog_selection, CONNECT_DEFERRED)
	map_panel.visibility_changed.connect(_reveal_catalog_selection, CONNECT_DEFERRED)
	catalog.add_child(site_list)
	site_title = _label("Witness Nine", 20, ACCENT)
	site_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	catalog.add_child(site_title)
	site_description = RichTextLabel.new()
	site_description.custom_minimum_size = Vector2(300, 128)
	site_description.bbcode_enabled = false
	site_description.add_theme_font_size_override("normal_font_size", 15)
	catalog.add_child(site_description)
	catalog.add_child(_button("Track this destination", func(): map_view.select_site(_selected_site, true)))
	catalog.add_child(_button("Show the whole basin", func(): map_view.reset_chart()))
	_refresh_catalog()
	map_column.add_child(_button("Continue exploring  ·  M", func(): resume_requested.emit()))
	journal_panel = _modal(740, 570)
	var journal_column := _column(journal_panel, "Field journal", "Observed events and discoveries  ·  World paused")
	journal_text = RichTextLabel.new()
	journal_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	journal_text.bbcode_enabled = false
	journal_column.add_child(journal_text)
	journal_column.add_child(_button("Return to the basin", func(): resume_requested.emit()))
	work_panel = _modal(610, 560)
	modal_panels.erase(work_panel)
	_modal_sizes.erase(work_panel)
	var work_column := _column(work_panel, "Nearby", "Choose work · B closes · World continues")
	work_title = work_column.get_child(0)
	work_title.add_theme_font_size_override("font_size", 23)
	work_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	work_column.add_child(scroll)
	var choices := VBoxContainer.new()
	choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choices.add_theme_constant_override("separation", 7)
	scroll.add_child(choices)
	for kind in ACTION_LABELS:
		var action: String = kind
		var button := _button(ACTION_LABELS[kind], func(): action_requested.emit(action, 30 if action == "rest" else 0))
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.add_theme_font_size_override("font_size", 16)
		button.mouse_entered.connect(func(): _inspected_action = action; _refresh_work_hint())
		button.focus_entered.connect(func(): _inspected_action = action; _refresh_work_hint())
		choices.add_child(button)
		work_buttons[kind] = button
	work_hint = _label("", 15, MUTED)
	work_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	work_hint.custom_minimum_size.y = 88
	work_hint.max_lines_visible = 4
	work_hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	work_column.add_child(work_hint)
	work_column.add_child(_button("Close site work  ·  B", func(): work_panel.hide()))

func show_modal(which: String, message: String = "The watch is paused") -> void:
	close_panels()
	notice.hide()
	_modal_backdrop.show()
	for instrument in _instruments: instrument.hide()
	_layout()
	match which:
		"map": map_panel.show()
		"guide": help_panel.show()
		"journal": journal_panel.show()
		_:
			pause_title.text = message
			pause_panel.show()

func set_graphics_quality(index: int) -> void:
	if not Graphics.valid(index):
		return
	var settings: Dictionary = Graphics.preset(index)
	graphics_selector.select(index)
	graphics_detail.text = str(settings.detail) + " Interface text stays at full resolution. This session only."

func close_panels() -> void:
	for panel in modal_panels:
		panel.hide()
	work_panel.hide()
	_modal_backdrop.hide()
	for instrument in _instruments: instrument.show()
	notice.show()

func show_notice(message: String) -> void:
	notice.text = message
	_notice_seconds = 7.0

func advance_presentation(delta: float) -> void:
	_notice_seconds = maxf(0.0, _notice_seconds - delta)
	notice.modulate.a = minf(1.0, _notice_seconds)

func update_state(state: Dictionary, weather: Dictionary, position_m: Vector3, nearest: Dictionary, previews: Dictionary, objectives: Dictionary = {}, statuses: Dictionary = {}) -> void:
	_latest_state = state
	_site_statuses = statuses
	_objectives = objectives
	var minute: int = int(state.minute)
	clock_label.text = "DAY %02d   %s" % [1 + int((LegacyWorld.START_CLOCK_MINUTES + minute) / 1440), LegacyWorld.clock_text(minute)]
	weather_label.text = "%s · %.0f°C\n%s tide · %d%% wet" % [weather.name, weather.temperature_c, LegacyWorld.tide_phase(minute).capitalize(), int(state.exploration.wetness) / 10]
	var nearby_name: String = str(nearest.get("name", "Open country"))
	var district: String = Atlas.district_at(position_m.x, position_m.z)
	var district_name: String = str(Atlas.DISTRICTS[district].name)
	location_label.text = nearby_name if float(nearest.get("distance", 999.0)) < 20.0 else district_name
	var discovered_count: int = state.exploration.discovered.size()
	district_label.text = district_name + " · %d %s discovered" % [discovered_count, "place" if discovered_count == 1 else "places"]
	objective_label.text = str(objectives.get("title", "Reconnect the basin"))
	objective_detail.text = "%d / %d  ·  J Journal\n%s" % [int(objectives.get("completed", 0)), int(objectives.get("total", 9)), str(objectives.get("detail", "Restore waystations and record the outer stations."))]
	for key in vitals:
		var value: int = int(state.exploration.stamina) if key == "stamina" else int(state.player[key])
		vitals[key].bar.value = value
		vitals[key].text.text = "%d" % int(value / 10)
		vitals[key].text.add_theme_color_override("font_color", DANGER if value < 250 else INK)
		vitals[key].label.add_theme_color_override("font_color", DANGER if value < 250 else MUTED)
		vitals[key].bar.modulate = DANGER if value < 250 else Color.WHITE
	var bag: Dictionary = state.player.inventory
	inventory_label.text = "Reeds %d · Fittings %d   |   B  Pack & work" % [bag.reed, bag.scrap]
	var job: Dictionary = state.exploration.job
	for item in [["drink", "water"], ["eat", "ration"], ["bandage", "dressing"]]:
		var shortcut: Dictionary = quick_buttons[item[0]]
		var count: int = int(bag[item[1]])
		shortcut.button.text = "%s  %s\n%d" % [shortcut.key, shortcut.label, count]
		shortcut.button.disabled = not state.player.alive or count <= 0 or not job.is_empty()
		shortcut.button.tooltip_text = "%s · %s" % [shortcut.key, ACTION_LABELS[item[0]]]
		if item[0] == "bandage" and int(state.player.bleeding) <= 0:
			shortcut.button.disabled = true
			shortcut.button.tooltip_text = "No bleeding wound to dress."
	var warnings := PackedStringArray()
	if int(state.player.bleeding) > 0: warnings.append("Bleeding · 3 to dress")
	elif int(state.player.health) < 250: warnings.append("Badly hurt · find shelter")
	if int(state.player.hydration) < 250: warnings.append("Thirsty · 1 to drink")
	if int(state.player.warmth) < 250: warnings.append("Cold · find shelter")
	if int(state.player.nutrition) < 250: warnings.append("Hungry · 2 to eat")
	warning_label.text = "\n".join(warnings)
	warning_label.visible = not warnings.is_empty()
	job_bar.visible = not job.is_empty()
	var in_reach: bool = float(nearest.get("distance", 999.0)) <= 3.2 and bool(nearest.get("reachable", false))
	context_panel.visible = (not state.player.alive or not job.is_empty() or in_reach) and not _modal_backdrop.visible
	if not state.player.alive:
		prompt.text = "Your watch has ended"
		job_label.text = "Load a saved expedition or press N to begin again."
	elif not job.is_empty():
		prompt.text = str(ACTION_LABELS.get(job.kind, str(job.kind).capitalize()))
		job_bar.value = float(job.elapsed_ticks) / maxf(1.0, float(job.duration_ticks))
		var seconds: int = int(ceil(float(int(job.duration_ticks) - int(job.elapsed_ticks)) / 20.0))
		job_label.text = "%ds · Keep walking · X cancels" % seconds if Expedition.action_allows_movement(str(job.kind)) else "%ds · Stay here to finish · X cancels" % seconds
	elif in_reach:
		var kind: String = str(nearest.get("action", ""))
		if kind in ACTION_LABELS:
			prompt.text = "E  %s" % str(ACTION_LABELS[kind])
			var primary: Dictionary = previews.get(kind, {})
			if bool(primary.get("ok", false)):
				job_label.text = "%ds · %s · B more actions" % [int(primary.duration) * 2, str(primary.get("cost_text", ""))]
			elif not primary.is_empty():
				job_label.text = str(primary.get("reason", "")) + " · B more actions"
			else:
				job_label.text = "B  More actions & supplies"
		else:
			prompt.text = "E  Inspect %s" % nearby_name
			job_label.text = "J  Journal  ·  M  Atlas"
	else:
		prompt.text = ""
		job_label.text = ""
	map_view.update_map(position_m, state.exploration.discovered, state.get("fieldwork", {}), int(state.exploration.heading_mdeg))
	if map_panel.visible:
		map_progress.text = "%d / %d discovered  ·  %d / %d objectives" % [state.exploration.discovered.size(), World.SITES.size(), int(objectives.get("completed", 0)), int(objectives.get("total", 8))]
		_update_site_details()
	if journal_panel.visible:
		var lines := PackedStringArray()
		lines.append("FIELD COMMISSION — " + str(objectives.get("title", "Reconnect the basin")))
		lines.append(str(objectives.get("detail", "Restore four waystations, observe the outer country, and file your findings at Witness Nine.")))
		for row in objectives.get("rows", []):
			lines.append(("✓  " if bool(row.complete) else "○  ") + str(row.label))
		lines.append("OBSERVED EVENTS")
		for entry in state.log:
			lines.append("%s   %s" % [LegacyWorld.clock_text(int(entry.minute)), str(entry.text)])
		journal_text.text = "\n\n".join(lines)
	if work_panel.visible:
		work_title.text = nearby_name if in_reach else "Your pack"
		_latest_previews = previews
		var relevant: Array = ["drink", "eat", "bandage"]
		var site_id: String = str(nearest.get("id", ""))
		if in_reach and nearest.has("actions"):
			relevant.append_array(nearest.actions)
		match site_id if in_reach else "":
			"shelter": relevant.append_array(["rest", "draw_water", "repair_roof", "cook"])
			"mast": relevant.append_array(["survey", "file_report"])
			"cargo": relevant.append("salvage")
			"reeds": relevant.append_array(["forage", "harvest"])
		for kind in work_buttons:
			var button: Button = work_buttons[kind]
			button.visible = kind in relevant
			var plan: Dictionary = previews.get(kind, {"ok": false, "reason": "Unavailable"})
			button.disabled = not bool(plan.ok)
			var duration: int = int(plan.get("duration", 0))
			button.text = "%s  ·  %ds\n%s" % [ACTION_LABELS[kind], duration * 2, str(plan.get("cost_text", ""))] if plan.ok else "%s\n%s" % [ACTION_LABELS[kind], str(plan.reason)]
			button.tooltip_text = str(plan.get("risk", "")) + "\n" + str(plan.get("outcome_text", ""))
		if not _inspected_action in relevant:
			_inspected_action = ""
		_refresh_work_hint()

func _refresh_work_hint() -> void:
	if not is_instance_valid(work_hint): return
	var plan: Dictionary = _latest_previews.get(_inspected_action, {})
	if not plan.is_empty():
		work_hint.text = str(plan.get("outcome_text", plan.get("reason", ""))) + "\n" + str(plan.get("risk", ""))
	else:
		work_hint.text = "Food and water can be used while walking. Site work and dressing a wound need you to stay still."

func update_navigation(azimuth: float, position_m: Vector3, waypoint: Vector2, active: bool) -> void:
	## North is -Z. The camera looks along (-sin(azimuth), -cos(azimuth)),
	## so a positive boom azimuth turns the viewing bearing west of north.
	var heading: float = fposmod(-rad_to_deg(azimuth), 360.0)
	var labels: Array = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
	compass_label.text = "—   %s  %03d°   —" % [labels[int(round(heading / 45.0)) % 8], int(heading)]
	if active:
		var delta := waypoint - Vector2(position_m.x, position_m.z)
		var bearing: float = fposmod(rad_to_deg(atan2(delta.x, -delta.y)), 360.0)
		navigation_label.text = "%d m  ·  %03d° %s" % [int(delta.length()), int(bearing), labels[int(round(bearing / 45.0)) % 8]]
	else:
		navigation_label.text = "M  Atlas"

func _refresh_catalog() -> void:
	if not is_instance_valid(site_list): return
	site_list.clear()
	_listed_sites.clear()
	for id in World.SITES:
		var filter: int = site_filter.selected
		if filter == 1 and not (id in Atlas.WAYSTATIONS or id == "shelter"): continue
		if filter == 2 and not (id in Atlas.SURVEYS or id == "mast"): continue
		if filter == 3 and not (Atlas.CACHES.has(id) or id in ["cargo", "reeds"]): continue
		_listed_sites.append(id)
		site_list.add_item(str(World.SITES[id].name))
	if _listed_sites.is_empty(): return
	if not _selected_site in _listed_sites:
		_selected_site = _listed_sites[0]
	_select_chart_site(_selected_site)

func _select_chart_site(id: String) -> void:
	if not World.SITES.has(id): return
	_selected_site = id
	# A chart click can name a destination excluded by the current catalog. Show
	# that selection in the all-sites list so Track never targets a hidden row.
	if not id in _listed_sites:
		site_filter.select(0)
		_refresh_catalog()
		return
	map_view.select_site(id)
	var index: int = _listed_sites.find(id)
	if index >= 0:
		site_list.select(index)
		_reveal_catalog_selection()
	_update_site_details()

func _reveal_catalog_selection() -> void:
	if not is_instance_valid(site_list) or not site_list.is_visible_in_tree() or site_list.size.x <= 0.0: return
	# First map show starts with a zero-width list. Reveal after container layout
	# and after rebuilding items, so a valid selected row cannot remain offscreen.
	site_list.force_update_list_size()
	site_list.ensure_current_is_visible()

func _update_site_details() -> void:
	if not World.SITES.has(_selected_site) or _latest_state.is_empty(): return
	var site: Dictionary = World.SITES[_selected_site]
	site_title.text = str(site.name)
	var known: bool = _selected_site in _latest_state.exploration.discovered
	var status: Dictionary = _site_statuses.get(_selected_site, {})
	var px: float = float(_latest_state.exploration.x_mm) / 1000.0
	var pz: float = float(_latest_state.exploration.z_mm) / 1000.0
	var distance: int = roundi(Vector2(px, pz).distance_to(Vector2(site.position[0], site.position[1])))
	var detail: String = str(status.get("detail", "Visited; recorded in your field journal.")) if known else "Unvisited · A location marked on the public chart. Inspect its condition on arrival."
	# The authored chart describes conditions before this expedition. Keep its
	# history, but label it separately from current repaired/depleted site state.
	site_description.text = "%d m direct distance\n%s\n\nOriginal chart note:\n%s" % [distance, detail, str(site.description)]
