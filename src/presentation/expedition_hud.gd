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
const INK := Color("e4e6d8")
const MUTED := Color("a7b8b0")
const ACCENT := Color("d4bb86")
const DANGER := Color("eea28b")
const ACTION_LABELS := {
	"survey": "Read the sounding", "salvage": "Recover cargo", "forage": "Gather reeds",
	"harvest": "Harvest roots", "repair_roof": "Repair catchment", "draw_water": "Draw clean water",
	"cook": "Cook two rations", "rest": "Rest for 30 minutes", "drink": "Drink", "eat": "Eat", "bandage": "Dress wound",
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

func _theme() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 18
	theme.set_color("font_color", "Label", INK)
	theme.set_color("default_color", "RichTextLabel", INK)
	for type_name in ["PanelContainer", "Panel"]:
		theme.set_stylebox("panel", type_name, _box(Color(0.035, 0.064, 0.067, 0.92), Color(0.41, 0.51, 0.47, 0.42)))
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
	panel.add_theme_stylebox_override("panel", _box(Color(0.027, 0.052, 0.056, 0.73), Color(0.5, 0.6, 0.55, 0.16), 15))
	root.add_child(panel)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 6)
	panel.add_child(column)
	return column

func _build_instruments() -> void:
	var place := _instrument(24, 24, 346, 121, Vector2.ZERO)
	place.add_child(_label("THE SOUNDING  /  RILL BASIN", 13, ACCENT))
	location_label = _label("Witness Nine", 26)
	location_label.add_theme_font_override("font", preload("res://assets/fonts/NotoSerif-Regular.ttf"))
	place.add_child(location_label)
	district_label = _label("Rill Basin · Public witness country", 14, MUTED)
	place.add_child(district_label)
	var expedition := _instrument(24, 151, 346, 255, Vector2.ZERO)
	expedition.add_child(_label("FIELD COMMISSION  /  J", 12, ACCENT))
	objective_label = _label("Reconnect the basin", 18)
	expedition.add_child(objective_label)
	objective_detail = _label("Restore waystations. Survey the outer country.", 14, MUTED)
	objective_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	expedition.add_child(objective_detail)
	var sky := _instrument(-330, 24, -24, 143, Vector2(1, 0))
	clock_label = _label("DAY 01   16:10", 22)
	sky.add_child(clock_label)
	weather_label = _label("Reading the weather…", 16, MUTED)
	weather_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sky.add_child(weather_label)
	var compass := _instrument(-158, 24, 158, 100, Vector2(0.5, 0))
	compass_label = _label("N   ·   NE   ·   E", 16, ACCENT)
	compass_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	compass.add_child(compass_label)
	navigation_label = _label("M  Field map", 14, MUTED)
	navigation_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	compass.add_child(navigation_label)
	var conditions := _instrument(24, -225, 310, -24, Vector2(0, 1))
	conditions.add_child(_label("CONDITION", 13, ACCENT))
	for spec in [["health", "Health"], ["warmth", "Warmth"], ["hydration", "Water"], ["nutrition", "Food"], ["stamina", "Stamina"]]:
		var row := HBoxContainer.new()
		var label := _label(spec[1], 15, MUTED)
		label.custom_minimum_size.x = 75
		row.add_child(label)
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(120, 7)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.max_value = 1000
		bar.show_percentage = false
		row.add_child(bar)
		var value := _label("100", 14)
		value.custom_minimum_size.x = 34
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(value)
		conditions.add_child(row)
		vitals[spec[0]] = {"bar": bar, "text": value}
	var context := _instrument(-245, -143, 245, -24, Vector2(0.5, 1))
	prompt = _label("WASD  Walk    Shift  Sprint", 19)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	context.add_child(prompt)
	job_label = _label("E  Interact   ·   B  Site work   ·   X  Cancel work", 14, MUTED)
	job_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	job_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	context.add_child(job_label)
	job_bar = ProgressBar.new()
	job_bar.custom_minimum_size.y = 5
	job_bar.show_percentage = false
	job_bar.max_value = 1.0
	context.add_child(job_bar)
	var supplies := _instrument(-330, -149, -24, -24, Vector2(1, 1))
	supplies.add_child(_label("PACK  /  QUICK USE", 13, ACCENT))
	inventory_label = _label("", 15)
	inventory_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	supplies.add_child(inventory_label)
	supplies.add_child(_label("M Map · J Journal · H Guide · Esc Pause", 13, MUTED))
	notice = _label("", 18, ACCENT)
	notice.anchor_left = 0.5
	notice.anchor_right = 0.5
	notice.offset_left = -360
	notice.offset_right = 360
	notice.offset_top = 266
	notice.offset_bottom = 340
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	notice.add_theme_constant_override("shadow_offset_x", 1)
	notice.add_theme_constant_override("shadow_offset_y", 2)
	root.add_child(notice)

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
	var pause_column := _column(pause_panel, "The watch is paused", "Time stops here. Your place in the country is held.")
	pause_title = pause_column.get_child(0)
	pause_column.add_child(_button("Return to the basin  ·  Esc", func(): resume_requested.emit()))
	pause_column.add_child(_button("Save expedition", func(): save_requested.emit()))
	pause_column.add_child(_button("Load saved expedition", func(): load_requested.emit()))
	pause_column.add_child(_button("Begin again after death", func(): restart_requested.emit()))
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
	help_panel = _modal(760, 600)
	var help_column := _column(help_panel, "Field guide", "Rill Basin expedition  ·  World paused while reading")
	var guide := RichTextLabel.new()
	guide.size_flags_vertical = Control.SIZE_EXPAND_FILL
	guide.bbcode_enabled = true
	guide.text = "[color=#d4bb86]MOVE THROUGH THE COUNTRY[/color]\nWASD or arrow keys walk in the camera's direction. Hold Shift to sprint; stamina recovers while walking or resting. Right-drag looks around. Mouse wheel changes distance. Home restores the camera.\n\n[color=#d4bb86]WORK WHERE YOU STAND[/color]\nE starts the nearby site's main task. B opens its work choices with time, supplies and risks. Work takes time while weather and needs continue. Walk away or press X to cancel. Consumed supplies and elapsed effects remain; unfinished work grants no reward.\n\n[color=#d4bb86]KEEP YOURSELF SUPPLIED[/color]\n1 drinks carried clean water, 2 eats a prepared ration, 3 dresses bleeding. Recover cargo and gather reeds to repair the gauge-house catchment. Harvest roots, cook with reeds, and draw collected rainwater. B at the gauge-house opens these tasks. Wet clothes and wind increase cooling; dry shelter helps you recover.\n\n[color=#d4bb86]LOOK BEYOND WITNESS NINE[/color]\nM opens the terrain-derived map. Click a point to place a waypoint; it guides you without moving you. Explore five districts across 1,536 metres of country. The atlas shows public trails and destinations; scroll to zoom, right-drag to pan, or choose a location from its catalog. A waypoint is a bearing, not a promise that a straight line is safe. Visit the four outer waystations, recover finite field supplies, and record the distant benchmarks. Repair each waystation with one fitting and two reeds to unlock shelter, cooking, and its rain cistern. Complete all four outer observations and restore all four refuges, then file the basin survey at the Witness Nine mast. J records your commission and persistent progress. High routes are longer; low ground changes with the pressure tide.\n\n[color=#d4bb86]TIME & SAFETY[/color]\nThe world runs continuously: one world minute takes two real seconds. Esc, the map, journal, guide and loss of focus pause the watch. Returning never spends unattended time. Save preserves unfinished work and sub-minute progress. Earlier turn-based watches use a different format and remain separate.\n\n[color=#d4bb86]CONTROLS[/color]\nJ journal · H guide · M map · Esc pause/resume\nF5/F9 native save/load · F10 interface · F11 sound\nBrowser toolbar handles Save, Load, Export and Import."
	help_column.add_child(guide)
	help_column.add_child(_label("G opens graphics from play; G again cycles presets. Settings last for this session.", 14, MUTED))
	help_column.add_child(_button("Return to the basin", func(): resume_requested.emit()))
	map_panel = _modal(1060, 700)
	var map_column := _column(map_panel, "The Rill Basin · Expedition atlas", "1,536 × 1,536 metres  ·  Five districts  ·  Public trails are guides; read conditions on the ground  ·  World paused")
	var map_body := HBoxContainer.new()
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
	var work_column := _column(work_panel, "Site work", "The world keeps moving while this panel is open. B closes it.")
	work_title = work_column.get_child(0)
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
		choices.add_child(button)
		work_buttons[kind] = button
	work_hint = _label("", 15, MUTED)
	work_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	work_column.add_child(work_hint)
	work_column.add_child(_button("Close site work  ·  B", func(): work_panel.hide()))

func show_modal(which: String, message: String = "The watch is paused") -> void:
	close_panels()
	notice.hide()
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
	weather_label.text = "%s · %.0f°C · Wind %.0f m/s\n%s tide · Clothing %d%% wet" % [weather.name, weather.temperature_c, weather.wind_mps, LegacyWorld.tide_phase(minute).capitalize(), int(state.exploration.wetness) / 10]
	var nearby_name: String = str(nearest.get("name", "Open country"))
	var district: String = Atlas.district_at(position_m.x, position_m.z)
	var district_name: String = str(Atlas.DISTRICTS[district].name)
	location_label.text = nearby_name if float(nearest.get("distance", 999.0)) < 20.0 else district_name
	district_label.text = district_name + " · %d / %d places visited" % [state.exploration.discovered.size(), World.SITES.size()]
	objective_label.text = str(objectives.get("title", "Reconnect the basin"))
	objective_detail.text = "%d / %d field objectives · J for your commission\n%s" % [int(objectives.get("completed", 0)), int(objectives.get("total", 8)), str(objectives.get("detail", "Restore waystations and record the outer stations."))]
	for key in vitals:
		var value: int = int(state.exploration.stamina) if key == "stamina" else int(state.player[key])
		vitals[key].bar.value = value
		vitals[key].text.text = "%d" % int(value / 10)
		vitals[key].text.add_theme_color_override("font_color", DANGER if value < 250 else INK)
	var bag: Dictionary = state.player.inventory
	inventory_label.text = "1  Water %d     2  Rations %d\n3  Dressings %d   ·   Reeds %d   ·   Fittings %d" % [bag.water, bag.ration, bag.dressing, bag.reed, bag.scrap]
	var job: Dictionary = state.exploration.job
	job_bar.visible = not job.is_empty()
	if not state.player.alive:
		prompt.text = "Your watch has ended"
		job_label.text = "Load a saved expedition or press N to begin again."
	elif not job.is_empty():
		prompt.text = str(ACTION_LABELS.get(job.kind, str(job.kind).capitalize()))
		job_bar.value = float(job.elapsed_ticks) / maxf(1.0, float(job.duration_ticks))
		var seconds: int = int(ceil(float(int(job.duration_ticks) - int(job.elapsed_ticks)) / 20.0))
		job_label.text = "%ds remaining  ·  X or movement cancels" % seconds
	elif float(nearest.get("distance", 999.0)) <= 3.2 and bool(nearest.get("reachable", false)):
		var kind: String = str(nearest.get("action", ""))
		if kind in ACTION_LABELS:
			prompt.text = "E  %s" % str(ACTION_LABELS[kind])
			job_label.text = "B  Site work  ·  Review supplies and conditions"
		else:
			prompt.text = "E  Inspect %s" % nearby_name
			job_label.text = "J  Field journal  ·  M  Field map"
	else:
		prompt.text = "Explore the Rill Basin"
		job_label.text = "WASD  Walk  ·  Shift  Sprint  ·  Right-drag  Look"
	map_view.update_map(position_m, state.exploration.discovered, state.get("fieldwork", {}))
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
		work_title.text = nearby_name + " · Work"
		var relevant: Array = ["drink", "eat", "bandage"]
		var site_id: String = str(nearest.get("id", ""))
		if nearest.has("actions"):
			relevant.append_array(nearest.actions)
		match site_id:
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
		if site_id == "shelter":
			work_hint.text = "Cistern %d/6 · %s\nWork stops if you move or conditions become unsafe." % [state.world.cistern_water, "Catchment repaired" if state.world.roof_repaired else "Catchment needs 3 fittings + 2 reeds"]
		else:
			work_hint.text = str(nearest.get("status", {}).get("detail", nearest.get("description", ""))) + "\nWork stops if you move or conditions become unsafe."

func update_navigation(azimuth: float, position_m: Vector3, waypoint: Vector2, active: bool) -> void:
	## North is -Z. The camera looks along (-sin(azimuth), -cos(azimuth)),
	## so a positive boom azimuth turns the viewing bearing west of north.
	var heading: float = fposmod(-rad_to_deg(azimuth), 360.0)
	var labels: Array = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
	compass_label.text = "—   %s  %03d°   —" % [labels[int(round(heading / 45.0)) % 8], int(heading)]
	if active:
		var delta := waypoint - Vector2(position_m.x, position_m.z)
		var bearing: float = fposmod(rad_to_deg(atan2(delta.x, -delta.y)), 360.0)
		navigation_label.text = "Waypoint  %d m  ·  %03d° %s" % [int(delta.length()), int(bearing), labels[int(round(bearing / 45.0)) % 8]]
	else:
		navigation_label.text = "M  Expedition atlas  ·  1.54 km"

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
