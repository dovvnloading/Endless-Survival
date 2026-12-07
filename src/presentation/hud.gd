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
var condition: Label
var meters: Dictionary = {}
var inventory: Label
var journal: Label
var action_title: Label
var action_detail: Label
var cost: Label
var commit: Button
var notice: Label
var poi_buttons: Dictionary = {}
var tide_graph: Control
var journal_panel: PanelContainer
var help_panel: PanelContainer
var latest_state: Dictionary = {}
var mode_label: Label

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
	_help()
	var footer := _label("LMB  plan route     ENTER  commit     1–4  landmarks     MMB / RMB  pan     Q E  orbit     WHEEL  zoom     F  follow     J  notes     H  field guide",13,MUTED)
	footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	footer.offset_left = 34
	footer.offset_top = -34
	footer.offset_bottom = -10
	root.add_child(footer)
	notice = _label("The ground is borrowed. Watch what the water gives back.",16,GOLD)
	notice.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	notice.offset_left = -400
	notice.offset_right = 400
	notice.offset_top = 126
	notice.offset_bottom = 166
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(notice)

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
	var top := _panel(Vector2(418,110))
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	top.offset_left = -452
	top.offset_right = -34
	top.offset_top = 24
	top.offset_bottom = 134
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
	var tools_row := HBoxContainer.new()
	tools_row.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	tools_row.offset_left = -452
	tools_row.offset_right = -34
	tools_row.offset_top = 145
	tools_row.offset_bottom = 181
	root.add_child(tools_row)
	for item in [["F5  Save",save_requested],["F9  Load",load_requested],["M  Sound",mute_requested]]:
		var button := _button(item[0])
		button.custom_minimum_size = Vector2(132,34)
		button.add_theme_font_size_override("font_size",13)
		button.pressed.connect(func() -> void: item[1].emit())
		tools_row.add_child(button)

func _conditions() -> void:
	var panel := _panel(Vector2(278,245))
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	panel.offset_left = 34
	panel.offset_right = 312
	panel.offset_top = -314
	panel.offset_bottom = -60
	root.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",8)
	panel.add_child(box)
	box.add_child(_label("THE SURVEYOR",12,GOLD))
	condition = _label("Steady footing",21,PAPER)
	box.add_child(condition)
	for stat in [["health","CONDITION"],["warmth","WARMTH"],["hydration","WATER"],["fatigue","FATIGUE"]]:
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
	var panel := _panel(Vector2(488,282))
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	panel.offset_left = -522
	panel.offset_right = -34
	panel.offset_top = -348
	panel.offset_bottom = -60
	root.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",9)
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
	action_title = _label("Read the country",24,PAPER)
	box.add_child(action_title)
	action_detail = _label("Choose ground or a landmark. Review the time and exposure before you commit.",14,MUTED)
	action_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	action_detail.custom_minimum_size.y = 54
	box.add_child(action_detail)
	var row := HBoxContainer.new()
	box.add_child(row)
	cost = _label("NO TIME COMMITTED",12,GOLD)
	cost.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(cost)
	commit = _button("COMMIT   ↵")
	commit.custom_minimum_size = Vector2(174,40)
	commit.disabled = true
	commit.pressed.connect(func() -> void: commit_requested.emit())
	row.add_child(commit)
	var quick := HBoxContainer.new()
	box.add_child(quick)
	for item in [["Wait 15m",{"type":"wait","duration":15}],["Wait 60m",{"type":"wait","duration":60}],["Drink",{"type":"drink"}],["Dress wound",{"type":"bandage"}]]:
		var button := _button(item[0])
		button.add_theme_font_size_override("font_size",13)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(func() -> void: command_selected.emit(item[1]))
		quick.add_child(button)

func _journal() -> void:
	journal_panel = _panel(Vector2(340,164))
	journal_panel.position = Vector2(34,160)
	root.add_child(journal_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",8)
	journal_panel.add_child(box)
	box.add_child(_label("FIELD NOTES    /    J TO FOLD",11,GOLD))
	journal = _label("",14,PAPER)
	journal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	journal.custom_minimum_size = Vector2(300,96)
	box.add_child(journal)

func _help() -> void:
	help_panel = _panel(Vector2(640,490))
	help_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	help_panel.offset_left = -320
	help_panel.offset_right = 320
	help_panel.offset_top = -245
	help_panel.offset_bottom = 245
	help_panel.visible = false
	root.add_child(help_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",14)
	help_panel.add_child(box)
	box.add_child(_label("A COUNTRY BORROWED IN HOURS",12,GOLD))
	box.add_child(_label("Keep the watch",30,PAPER))
	var guide := _label("The pressure tide is rising. The gauge-house is safe, but the stranded cargo lies below the old high-water mark.\n\nClick ground to plan a crossing; press Enter to commit. Landmark buttons plan a route when distant and offer work when you arrive. Every minute you spend changes the water, your body, and the animals.\n\nRead the sounding mast for a calibrated forecast. Recover cargo before the brine makes work impossible. A dry room restores warmth; clean water and dressings are finite. Flood exposure can leave lasting abrasions.\n\nCamera and planning cost no time. F follows you; Home restores the benchmark view. J folds field notes; Tab moves button focus. F10 hides the interface. F5 saves, F9 loads, M mutes.\n\nFoundation build: body simulation and tide are active. Social encounters, combat, crafting and a sustainable food economy are future work.",16,PAPER)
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
	condition.text = "Watch ended" if not state.player.alive else ("Bleeding · dress wound" if state.player.bleeding > 0 else ("Cold to the bone" if state.player.warmth < 300 else "Holding steady"))
	for key in meters:
		meters[key].bar.value = state.player[key]
		meters[key].value.text = str(int(state.player[key]/10))
	var bag: Dictionary = state.player.inventory
	inventory.text = "%d water  ·  %d dressings\n%d scrap  ·  %d reeds  ·  stress %d%%"%[bag.water,bag.dressing,bag.scrap,bag.reed,int(state.player.stress/10)]
	var lines: PackedStringArray = []
	for i in range(maxi(0,state.log.size()-3),state.log.size()):
		lines.append("%s  %s"%[World.clock_text(int(state.log[i].minute)),state.log[i].text])
	journal.text = "\n\n".join(lines)
	if not state.player.alive:
		show_notice("The basin keeps its hours. Your watch has ended. Press N for a new watch.")

func show_plan(command: Dictionary,plan: Dictionary) -> void:
	commit.disabled = not plan.get("ok",false)
	if not plan.get("ok",false):
		action_title.text = "Cannot commit"
		action_detail.text = plan.get("reason","Choose a route or an action.")
		cost.text = "NO TIME SPENT"
		return
	action_title.text = plan.action_label
	action_detail.text = plan.risk
	cost.text = "%02d MIN  /  UNTIL %s"%[plan.duration,World.clock_text(int(latest_state.minute)+int(plan.duration))]
	if command.type == "move":
		action_detail.text = "%d m crossing. %s"%[maxi(0,plan.path.size()-1)*2,plan.risk]

func clear_plan() -> void:
	commit.disabled = true
	action_title.text = "Read the country"
	action_detail.text = "Choose ground or a landmark. Review the time and exposure before you commit."
	cost.text = "NO TIME COMMITTED"

func show_notice(message: String) -> void:
	notice.text = message

func set_busy(busy: bool) -> void:
	mode_label.text = "RESOLVING THE WATCH" if busy else "PLANNING · TIME HELD"

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_J: journal_panel.visible = not journal_panel.visible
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
