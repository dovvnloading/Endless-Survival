extends CanvasLayer
## UI emits intent; it never writes authoritative state or advances time.
signal command_selected(command: Dictionary)
signal location_selected(id: String)
signal commit_requested
signal save_requested
signal load_requested
signal restart_requested
signal mute_requested

const World = preload("res://src/content/world_definition.gd")
const INK := Color("111c1e")
const PAPER := Color("dedacb")
const MUTED := Color("a7b0a6")
const GOLD := Color("ceb17d")
const RUST := Color("bf7654")
var root: Control
var clock: Label
var tide: Label
var forecast: Label
var weather: Label
var condition: Label
var meters: Dictionary = {}
var inventory: Label
var journal: Label
var journal_scroll: ScrollContainer
var action_title: Label
var action_detail: Label
var materials: Label
var cost: Label
var commit: Button
var notice: Label
var poi_buttons: Dictionary = {}
var tide_graph: Control
var journal_panel: PanelContainer
var help_panel: PanelContainer
var latest_state: Dictionary = {}
var mode_label: Label
var actions_panel: PanelContainer
var conditions_panel: PanelContainer
var site_panel: PanelContainer
var site_title: Label
var site_detail: Label
var site_grids: Dictionary = {}
var site_buttons: Dictionary = {}
var intent_buttons: Array[Button] = []
var active_site := "shelter"
var compact_layout := false
var _is_busy := false

func _ready() -> void:
	layer = 10
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var theme := Theme.new()
	theme.default_font_size = 16
	theme.set_color("font_color","Label",PAPER)
	theme.set_color("font_color","Button",PAPER)
	theme.set_color("font_hover_color","Button",Color("fff0ce"))
	theme.set_color("font_disabled_color","Button",Color("64706a"))
	for state in ["normal","hover","pressed","disabled","focus"]:
		var style := _style(Color(0.06,0.09,0.095,0.88),Color(0.37,0.43,0.39,0.5))
		if state == "hover" or state == "focus":
			style.border_color = GOLD
			style.bg_color = Color("273533")
		if state == "pressed":
			style.bg_color = Color("3d4235")
		theme.set_stylebox(state,"Button",style)
	root.theme = theme
	_header()
	_conditions()
	_actions()
	_journal()
	_site_actions()
	_help()
	var footer := _label("LMB  plan route     ENTER  commit     1–4  landmarks     MMB / RMB  pan     Q E  orbit     WHEEL  zoom     F  follow     J  notes     H  field guide",13,MUTED)
	footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	footer.offset_left = 34
	footer.offset_top = -34
	footer.offset_bottom = -10
	root.add_child(footer)
	notice = _label("The ground is borrowed. Watch what the water gives back.",16,GOLD)
	notice.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	notice.offset_left = -330
	notice.offset_right = 330
	notice.offset_top = 126
	notice.offset_bottom = 190
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.clip_text = true
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	root.add_child(notice)
	get_viewport().size_changed.connect(_layout_panels)
	_layout_panels.call_deferred()

func _header() -> void:
	var brand := VBoxContainer.new()
	brand.position = Vector2(34,26)
	brand.add_theme_constant_override("separation",2)
	root.add_child(brand)
	brand.add_child(_label("E N D L E S S   S U R V I V A L",13,GOLD))
	var title := _label("Witness Nine",36,PAPER)
	title.add_theme_font_override("font",load("res://assets/fonts/NotoSerif-Regular.ttf"))
	brand.add_child(title)
	brand.add_child(_label("THE RILL BASIN  /  PUBLIC SOUNDING 09",12,MUTED))
	var top := _panel(Vector2(418,132))
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	top.offset_left = -452
	top.offset_right = -34
	top.offset_top = 24
	top.offset_bottom = 158
	root.add_child(top)
	var box := VBoxContainer.new()
	top.add_child(box)
	var row := HBoxContainer.new()
	box.add_child(row)
	clock = _label("16:10",29,PAPER)
	clock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(clock)
	mode_label = _label("PLANNING · TIME HELD",12,GOLD)
	row.add_child(mode_label)
	tide = _label("PRESSURE TIDE   /   RISING",14,MUTED)
	box.add_child(tide)
	forecast = _label("Read the mast for a calibrated forecast.",13,MUTED)
	box.add_child(forecast)
	weather = _label("OVERCAST  /  THE CATCHMENT IS DRY",12,MUTED)
	box.add_child(weather)
	var tools_row := HBoxContainer.new()
	tools_row.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	tools_row.offset_left = -452
	tools_row.offset_right = -34
	tools_row.offset_top = 170
	tools_row.offset_bottom = 204
	root.add_child(tools_row)
	for item in [["Save watch" if OS.has_feature("web") else "F5  Save",save_requested],["Load watch" if OS.has_feature("web") else "F9  Load",load_requested],["M  Sound",mute_requested]]:
		var button := _button(item[0])
		button.custom_minimum_size = Vector2(132,34)
		button.add_theme_font_size_override("font_size",13)
		button.pressed.connect(func() -> void: item[1].emit())
		tools_row.add_child(button)

func _conditions() -> void:
	var panel := _panel(Vector2(278,286))
	conditions_panel = panel
	root.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",8)
	panel.add_child(box)
	box.add_child(_label("THE SURVEYOR",12,GOLD))
	condition = _label("Steady footing",21,PAPER)
	box.add_child(condition)
	for stat in [["health","CONDITION"],["warmth","WARMTH"],["hydration","WATER"],["nutrition","FOOD"],["fatigue","FATIGUE"]]:
		var row := HBoxContainer.new()
		box.add_child(row)
		var label := _label(stat[1],11,MUTED)
		label.custom_minimum_size.x = 80
		row.add_child(label)
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(115,8)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.show_percentage = false
		bar.max_value = 1000
		bar.add_theme_stylebox_override("background",_style(Color("26322f"),Color.TRANSPARENT))
		bar.add_theme_stylebox_override("fill",_style(GOLD,Color.TRANSPARENT))
		row.add_child(bar)
		var value := _label("100",12,PAPER)
		value.custom_minimum_size.x = 32
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(value)
		meters[stat[0]] = {"bar":bar,"value":value}
	inventory = _label("",12,MUTED)
	inventory.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(inventory)

func _actions() -> void:
	var panel := _panel(Vector2(488,310))
	actions_panel = panel
	root.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",7)
	panel.add_child(box)
	var landmarks := HBoxContainer.new()
	box.add_child(landmarks)
	for item in [["shelter","1  Shelter"],["mast","2  Sounding"],["cargo","3  Cargo"],["reeds","4  Reeds"]]:
		var button := _button(item[1])
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size",13)
		button.pressed.connect(func() -> void: location_selected.emit(item[0]))
		landmarks.add_child(button)
		poi_buttons[item[0]] = button
	box.add_child(_label("YOUR NEXT COMMITMENT",11,GOLD))
	action_title = _label("Read the country",22,PAPER)
	box.add_child(action_title)
	action_detail = _label("Choose ground or a landmark. Review the time and exposure before you commit.",14,MUTED)
	action_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	action_detail.custom_minimum_size.y = 36
	box.add_child(action_detail)
	materials = _label("Choose a site to inspect its work and stores.",12,GOLD)
	materials.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(materials)
	var row := HBoxContainer.new()
	box.add_child(row)
	cost = _label("NO TIME COMMITTED",12,GOLD)
	cost.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(cost)
	commit = _button("COMMIT Enter")
	commit.custom_minimum_size = Vector2(174,40)
	commit.disabled = true
	commit.pressed.connect(func() -> void: commit_requested.emit())
	row.add_child(commit)
	var quick := HBoxContainer.new()
	box.add_child(quick)
	for item in [["Wait 15m",{"type":"wait","duration":15}],["Wait 60m",{"type":"wait","duration":60}],["Drink",{"type":"drink"}],["Eat",{"type":"eat"}],["Dress wound",{"type":"bandage"}]]:
		var button := _button(item[0])
		button.add_theme_font_size_override("font_size",13)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(func() -> void: command_selected.emit(item[1]))
		quick.add_child(button)
		intent_buttons.append(button)
	panel.minimum_size_changed.connect(_layout_panels)

func _site_actions() -> void:
	site_panel = _panel(Vector2(340,146))
	root.add_child(site_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",3)
	site_panel.add_child(box)
	site_title = _label("GAUGE HOUSE  /  STATION WORK",11,GOLD)
	box.add_child(site_title)
	site_detail = _label("The roof catchment is broken.",12,MUTED)
	site_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	site_detail.custom_minimum_size.y = 30
	box.add_child(site_detail)
	var groups := {
		"shelter": [["Draw water",{"type":"draw_water"}],["Repair roof",{"type":"repair_roof"}],["Cook roots",{"type":"cook"}],["Rest 30m",{"type":"rest","duration":30}],["Rest 2h",{"type":"rest","duration":120}],["Rest 6h",{"type":"rest","duration":360}]],
		"reeds": [["Gather fibre",{"type":"forage"}],["Harvest roots",{"type":"harvest"}]],
		"mast": [["Read the tables",{"type":"survey"}]],
		"cargo": [["Recover cargo",{"type":"salvage"}]]
	}
	for id in groups:
		var section := VBoxContainer.new()
		section.add_theme_constant_override("separation",4)
		box.add_child(section)
		site_grids[id] = section
		var grid := GridContainer.new()
		grid.columns = 3 if id == "shelter" else 2
		grid.add_theme_constant_override("h_separation",5)
		grid.add_theme_constant_override("v_separation",4)
		section.add_child(grid)
		for item in groups[id]:
			var command: Dictionary = item[1]
			var button := _button(item[0])
			button.custom_minimum_size.y = 30
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button.add_theme_font_size_override("font_size",12)
			button.pressed.connect(func() -> void: command_selected.emit(command.duplicate(true)))
			grid.add_child(button)
			site_buttons[item[0]] = button
			intent_buttons.append(button)
		if id == "shelter":
			section.add_child(_label("PREPARE + REST  /  CARRIED FOOD & WATER",10,GOLD))
			var routine_row := HBoxContainer.new()
			routine_row.add_theme_constant_override("separation",5)
			section.add_child(routine_row)
			for item in [["30 min",30,"Prepare + rest 30m"],["2 hours",120,"Prepare + rest 2h"],["6 hours",360,"Prepare + rest 6h"]]:
				var duration: int = item[1]
				var button := _button(item[0])
				button.custom_minimum_size.y = 30
				button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				button.add_theme_font_size_override("font_size",12)
				button.tooltip_text = "Quote the carried water and meal needed before this rest. Review the full time and supplies before committing."
				button.pressed.connect(func() -> void: command_selected.emit({"type":"prepare_watch","duration":duration}))
				routine_row.add_child(button)
				site_buttons[item[2]] = button
				intent_buttons.append(button)
	_refresh_site()

func focus_site(id: String) -> void:
	active_site = id
	if compact_layout:
		journal_panel.hide()
		site_panel.show()
	_refresh_site()

func _refresh_site() -> void:
	if site_panel == null:
		return
	for id in site_grids:
		site_grids[id].visible = id == active_site
	site_title.text = "%s  /  SITE WORK"%World.POIS[active_site].name.to_upper()
	if latest_state.is_empty():
		return
	var w: Dictionary = latest_state.world
	match active_site:
		"shelter":
			site_detail.text = "Cistern %d / 6 · %s\n%s"%[w.cistern_water,"catchment working" if w.roof_repaired else "catchment broken","Rain fills the sealed tank; draw up to 3." if w.roof_repaired else "Repair needs 3 fittings and 2 reed bundles."]
			site_buttons["Repair roof"].text = "Repaired" if w.roof_repaired else "Repair roof"
			site_buttons["Repair roof"].disabled = _is_busy or w.roof_repaired
		"reeds":
			site_detail.text = "Fibre patches %d / 4 · root plots %d / 2\nExposed work needs a safe tide window."%[w.reeds_remaining,w.roots_remaining]
		"mast":
			site_detail.text = "Pressure marks and the station's weather table.\nTen minutes reveals the local forecast."
		"cargo":
			site_detail.text = "The crate is empty. Its fittings can mend the roof." if w.cargo_salvaged else "A sealed survey crate below the high-water line.\nRecovery takes twenty minutes."
	_layout_panels.call_deferred()

func _layout_panels() -> void:
	if not is_instance_valid(actions_panel) or not is_instance_valid(site_panel):
		return
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	var next_compact: bool = viewport_size.y < 920
	if next_compact != compact_layout:
		compact_layout = next_compact
		journal_panel.visible = not compact_layout
		site_panel.show()
	journal_scroll.custom_minimum_size.y = 104 if compact_layout else 128
	journal_panel.custom_minimum_size.y = 164 if compact_layout else 188
	var action_size := Vector2(488,maxf(310,actions_panel.get_combined_minimum_size().y))
	actions_panel.size = action_size
	actions_panel.position = Vector2(viewport_size.x-34-action_size.x,viewport_size.y-60-action_size.y)
	var condition_size := Vector2(278,maxf(286,conditions_panel.get_combined_minimum_size().y))
	conditions_panel.size = condition_size
	conditions_panel.position = Vector2(34,viewport_size.y-60-condition_size.y)
	site_panel.size = Vector2(340,maxf(146,site_panel.get_combined_minimum_size().y))
	site_panel.position = Vector2(34,160 if compact_layout else 356)

func layout_fits() -> bool:
	var bounds := Rect2(Vector2.ZERO,get_viewport().get_visible_rect().size)
	for panel in [actions_panel,conditions_panel,site_panel,journal_panel]:
		if panel.visible and not bounds.encloses(panel.get_global_rect()):
			return false
	for panel in [site_panel,journal_panel]:
		if panel.visible and conditions_panel.get_global_rect().intersects(panel.get_global_rect()):
			return false
	return not (site_panel.visible and journal_panel.visible and site_panel.get_global_rect().intersects(journal_panel.get_global_rect()))

func _journal() -> void:
	journal_panel = _panel(Vector2(340,188))
	journal_panel.position = Vector2(34,160)
	root.add_child(journal_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",8)
	journal_panel.add_child(box)
	box.add_child(_label("FIELD NOTES    /    J TO FOLD",11,GOLD))
	journal_scroll = ScrollContainer.new()
	journal_scroll.custom_minimum_size = Vector2(300,128)
	journal_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(journal_scroll)
	journal = _label("",14,PAPER)
	journal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	journal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	journal.custom_minimum_size.x = 286
	journal_scroll.add_child(journal)

func _help() -> void:
	help_panel = _panel(Vector2(680,560))
	help_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	help_panel.offset_left = -340
	help_panel.offset_right = 340
	help_panel.offset_top = -280
	help_panel.offset_bottom = 280
	help_panel.visible = false
	root.add_child(help_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",14)
	help_panel.add_child(box)
	box.add_child(_label("A COUNTRY BORROWED IN HOURS",12,GOLD))
	box.add_child(_label("Keep the watch",30,PAPER))
	var save_help := "Use Save and Load to keep a watch in this browser. Export keeps a portable copy; Import opens it. Reloading starts a new watch until you Load." if OS.has_feature("web") else "F5 saves, F9 loads, M mutes and F10 hides the interface."
	var guide := _label("Witness Nine has a dry refuge and a broken roof catchment. Two canteen measures remain in its sealed tank. The pressure tide is rising around the stranded survey crate.\n\nChoose a landmark to inspect its work. Click ground to plan a crossing; Enter commits it. The mast's pressure and weather tables reveal the local forecast. Every minute spent working changes the water, your body and the animals.\n\nRecover the crate's fittings and gather reed bindings to mend the roof. Once repaired, rain fills the cistern up to six measures. Draw supplies before a long dry watch; the basin's brine is not drinking water.\n\nHarvest roots on exposed ground and cook them with a reed bundle at shelter. Prepare + rest quotes the carried water and meal needed before sleeping. The whole sequence spends real time and stops on danger. It does not draw from the cistern or dress bleeding. Ordinary rest remains available.\n\nPlanning and camera movement cost no time. Space plans a short wait. F follows you; Home restores the view. J opens field notes; Tab moves button focus. H closes this guide.\n\n"+save_help,15,PAPER)
	guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	guide.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(guide)
	var close := _button("RETURN TO THE WATCH   /   H")
	close.pressed.connect(func() -> void: help_panel.hide())
	box.add_child(close)

func update_state(state: Dictionary) -> void:
	latest_state = state
	clock.text = "DAY %02d   %s"%[1+int((World.START_CLOCK_MINUTES+int(state.minute))/1440),World.clock_text(int(state.minute))]
	tide.text = "PRESSURE TIDE   /   %s   /   %+.2f m"%[World.tide_phase(int(state.minute)),float(state.world.brine_mm)/1000.0]
	forecast.text = "Crest in %d min · +1.35 m datum"%World.minutes_to_crest(int(state.minute)) if state.world.mast_surveyed else "Read the mast for a calibrated forecast."
	var raining: bool = World.is_raining(int(state.minute))
	weather.text = "RAIN  /  WATCH THE CATCHMENT" if raining else "OVERCAST  /  THE ROOF IS DRY"
	if state.world.mast_surveyed:
		weather.text = "%s  /  %s IN %d MIN"%["RAIN" if raining else "DRY WATCH","CLEARING" if raining else "RAIN",World.minutes_to_rain_change(int(state.minute))]
	condition.text = "Holding steady"
	if not state.player.alive:
		condition.text = "Watch ended"
	elif state.player.bleeding > 0:
		condition.text = "Bleeding · dress wound"
	elif state.player.warmth < 300:
		condition.text = "Cold to the bone"
	elif state.player.hydration < 250:
		condition.text = "Clean water needed"
	elif state.player.nutrition < 250:
		condition.text = "A meal is overdue"
	elif state.player.fatigue > 800:
		condition.text = "Sleep before crossing"
	for key in meters:
		meters[key].bar.value = state.player[key]
		meters[key].value.text = str(int(state.player[key]/10))
	var bag: Dictionary = state.player.inventory
	inventory.text = "Water %d · Meals %d · Raw roots %d\nFittings %d · Reeds %d · Dressings %d\nStress %d%%"%[bag.water,bag.ration,bag.raw_roots,bag.scrap,bag.reed,bag.dressing,int(state.player.stress/10)]
	var lines: PackedStringArray = []
	for i in range(state.log.size()):
		lines.append("%s  %s"%[World.clock_text(int(state.log[i].minute)),state.log[i].text])
	journal.text = "\n\n".join(lines)
	journal_scroll.set_deferred("scroll_vertical",2147483647)
	_refresh_site()
	_layout_panels.call_deferred()
	if not state.player.alive:
		show_notice("The basin keeps its hours. Your watch has ended. Press N for a new watch.")

func show_plan(command: Dictionary,plan: Dictionary) -> void:
	commit.disabled = not plan.get("ok",false)
	if not plan.get("ok",false):
		action_title.text = "Cannot commit"
		action_detail.text = plan.get("reason","Choose a route or an action.")
		materials.text = "Nothing has been spent."
		cost.text = "NO TIME SPENT"
		_layout_panels.call_deferred()
		return
	action_title.text = plan.action_label
	action_detail.text = plan.risk
	var supplies: PackedStringArray = []
	for key in ["cost_text","outcome_text"]:
		if not str(plan.get(key,"")).is_empty():
			supplies.append(str(plan[key]))
	materials.text = " · ".join(supplies) if not supplies.is_empty() else "Weather and stores keep their own time."
	cost.text = "%02d MIN  /  UNTIL %s"%[plan.duration,World.clock_text(int(latest_state.minute)+int(plan.duration))]
	if command.type == "move":
		action_detail.text = "%d m crossing. %s"%[maxi(0,plan.path.size()-1)*2,plan.risk]
	_layout_panels.call_deferred()

func clear_plan() -> void:
	commit.disabled = true
	action_title.text = "Read the country"
	action_detail.text = "Choose ground or a landmark. Review the time and exposure before you commit."
	materials.text = "Choose a site to inspect its work and stores."
	cost.text = "NO TIME COMMITTED"
	_layout_panels.call_deferred()

func show_notice(message: String) -> void:
	notice.text = message

func set_busy(busy: bool) -> void:
	_is_busy = busy
	mode_label.text = "RESOLVING THE WATCH" if busy else "PLANNING · TIME HELD"
	for button in intent_buttons:
		button.disabled = busy
	for id in poi_buttons:
		poi_buttons[id].disabled = busy
	_refresh_site()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_J:
				journal_panel.visible = not journal_panel.visible
				if compact_layout:
					site_panel.visible = not journal_panel.visible
			KEY_H: help_panel.visible = not help_panel.visible
			KEY_F10: root.visible = not root.visible

func _label(text: String,size: int,color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size",size)
	label.add_theme_color_override("font_color",color)
	label.add_theme_color_override("font_shadow_color",Color(0,0,0,0.55))
	label.add_theme_constant_override("shadow_offset_y",1)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 34
	button.focus_mode = Control.FOCUS_ALL
	return button

func _panel(minimum: Vector2) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = minimum
	panel.add_theme_stylebox_override("panel",_style(Color(0.055,0.085,0.09,0.91),Color(0.44,0.48,0.40,0.50)))
	return panel

func _style(background: Color,border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style
