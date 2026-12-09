extends "res://src/simulation/simulation.gd"
## Authoritative, fixed-step exploration. Call step exactly once per 50 ms of
## unpaused play. Rendering supplies a direction, never a position or elapsed
## world time. All movement, work and completed-minute effects happen here.

const Region = preload("res://src/content/expedition_world.gd")
const Weather = preload("res://src/simulation/weather.gd")
const Fieldwork = preload("res://src/simulation/fieldwork.gd")
const Atlas = preload("res://src/content/expedition_atlas.gd")
const TICK_SECONDS := 0.05
const TICKS_PER_SECOND := 20
const TICKS_PER_MINUTE := 40
const WALK_MM_PER_TICK := 180
const SPRINT_MM_PER_TICK := 285
const MAX_MINUTE := 10000000
const JOB_KINDS := ["salvage", "survey", "rest", "forage", "bandage", "drink", "repair_roof", "draw_water", "harvest", "cook", "eat", "recover_cache", "repair_camp", "survey_landmark", "file_report"]
const MOBILE_ACTIONS := ["drink", "eat"]

func new_game(seed_value: int = DEFAULT_SEED) -> Dictionary:
	super.new_game(seed_value)
	state.exploration = {
		"x_mm": int(round(Region.START_POSITION.x * 1000.0)),
		"z_mm": int(round(Region.START_POSITION.y * 1000.0)),
		"tick": 0, "heading_mdeg": 180000, "stamina": 1000,
		"sprint_recovery": false, "wetness": 0, "ground_wetness": 0,
		"job": {}, "discovered": ["shelter"], "max_depth_mm": 0,
		"moving_ticks": 0, "sheltered_ticks": 0, "rest_ticks": 0, "rain_units": 0,
	}
	state.fieldwork = Fieldwork.initial_state()
	state.log.clear()
	_events.clear()
	_log("Witness Nine. Follow the upland paths; the basin keeps its own time.", "discovery")
	_project_cell()
	return snapshot()

func position_m() -> Vector3:
	var x: float = float(state.exploration.x_mm) / 1000.0
	var z: float = float(state.exploration.z_mm) / 1000.0
	return Vector3(x, Region.height_m(x, z), z)

func clock_minutes() -> float:
	return float(state.minute) + float(state.exploration.tick) / float(TICKS_PER_MINUTE)

func weather() -> Dictionary:
	return Weather.sample(clock_minutes(), int(state.seed))

func nearest_site(max_distance: float = 1000000.0) -> Dictionary:
	var point: Vector3 = position_m()
	var id := ""
	var distance: float = max_distance
	for site_id in Region.SITES:
		var target: Vector3 = Region.site_position(site_id)
		var separation: float = Vector2(point.x - target.x, point.z - target.z).length()
		if separation < distance:
			distance = separation
			id = site_id
	if id.is_empty():
		return {}
	var site: Dictionary = Region.SITES[id]
	var action: String = str(site.action)
	if id in Atlas.WAYSTATIONS and state.fieldwork.camps[id].repaired:
		action = "rest"
	elif id == "mast" and Fieldwork.report_ready(state) and not state.fieldwork.report_filed:
		action = "file_report"
	elif id in Atlas.SURVEYS and state.fieldwork.surveys[id]:
		action = "recover_cache" if Atlas.CACHES.has(id) and not Fieldwork.cache_empty(state, id) else "discover"
	elif Atlas.CACHES.has(id) and Fieldwork.cache_empty(state, id) and not id in Atlas.SURVEYS:
		action = "discover"
	return {"id": id, "name": site.name, "distance": distance, "action": action, "description": site.description, "reachable": Region.at_site(point, id), "status": site_status(id), "actions": Fieldwork.actions_at(id)}

func job_progress() -> float:
	var job: Dictionary = state.exploration.job
	return 0.0 if job.is_empty() else float(job.elapsed_ticks) / float(job.duration_ticks)

static func action_definition(kind: String) -> Dictionary:
	return Fieldwork.ACTIONS[kind] if Fieldwork.ACTIONS.has(kind) else ACTIONS[kind]

static func action_allows_movement(kind: String) -> bool:
	## Carried food and water can be used on the trail. Treatment and physical
	## work still need a steady position; none of these actions stops world time.
	return kind in MOBILE_ACTIONS

func available_actions() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var nearby: Dictionary = nearest_site(3.21)
	if not nearby.is_empty() and bool(nearby.reachable):
		for kind in Fieldwork.actions_at(str(nearby.id)):
			result.append({"kind": kind, "site_id": nearby.id, "quote": preview_action(kind, 30 if kind == "rest" else 0, str(nearby.id))})
	for kind in Fieldwork.PORTABLE_ACTIONS:
		result.append({"kind": kind, "site_id": "", "quote": preview_action(kind)})
	return result

func site_status(id: String) -> Dictionary:
	if not Region.SITES.has(id):
		return {}
	var result: Dictionary = {"id": id, "label": "Unvisited", "detail": str(Region.SITES[id].description), "complete": false,
		"discovered": id in state.exploration.discovered, "repaired": false, "cache_taken": false, "surveyed": false, "water": 0}
	var details: PackedStringArray = []
	if id in Atlas.WAYSTATIONS:
		var camp: Dictionary = state.fieldwork.camps[id]
		result.repaired = camp.repaired
		result.complete = camp.repaired
		result.water = int(camp.water)
		result.label = "Restored refuge" if camp.repaired else "Restoration needed"
		details.append("Shelter, hearth and cistern ready" if camp.repaired else "Needs 1 fitting + 2 reed bundles")
		details.append("Clean water %d/%d" % [int(camp.water), Atlas.CAMP_CAPACITY])
	if state.fieldwork.surveys.has(id):
		result.surveyed = state.fieldwork.surveys[id]
		result.complete = result.surveyed
		result.label = "Observation recorded" if result.surveyed else "Observation needed"
		details.append("Field record complete" if result.surveyed else "Approach the marker to record its evidence")
	if state.fieldwork.caches.has(id):
		result.cache_taken = Fieldwork.cache_empty(state, id)
		if not state.fieldwork.surveys.has(id):
			result.complete = result.cache_taken
			result.label = "Cache emptied" if result.cache_taken else "Field supplies"
		details.append("Cache: " + Fieldwork.items_text(state.fieldwork.caches[id]))
	if id == "shelter":
		result.repaired = state.world.roof_repaired
		result.water = int(state.world.cistern_water)
		result.label = "Public refuge"
		details.append("Catchment repaired" if state.world.roof_repaired else "Damaged catchment · shelter remains usable")
		details.append("Clean water %d/%d" % [int(state.world.cistern_water), World.CISTERN_CAPACITY])
	elif id == "mast":
		result.complete = state.fieldwork.report_filed
		result.label = "Survey filed" if state.fieldwork.report_filed else ("Ready to file survey" if Fieldwork.report_ready(state) else "Witness ledger")
		details.append("The outer circuit is recorded" if state.fieldwork.report_filed else "Return after restoring four waystations and observing four outer sites")
	if not details.is_empty():
		result.detail = " · ".join(details)
	return result

func exploration_objectives() -> Dictionary:
	var rows: Array[Dictionary] = []
	var completed := 0
	for id in Atlas.WAYSTATIONS:
		var done: bool = state.fieldwork.camps[id].repaired
		rows.append({"id": "repair_" + id, "label": "Restore " + str(Region.SITES[id].name), "complete": done, "site_id": id})
		completed += 1 if done else 0
	for id in Atlas.SURVEY_SITES:
		var done: bool = state.fieldwork.surveys[id]
		rows.append({"id": "observe_" + id, "label": "Observe " + str(Region.SITES[id].name), "complete": done, "site_id": id})
		completed += 1 if done else 0
	rows.append({"id": "file_report", "label": "File the survey at Witness Nine", "complete": state.fieldwork.report_filed, "site_id": "mast"})
	completed += 1 if state.fieldwork.report_filed else 0
	var next_id := ""
	var recommendation := "Your field circuit is recorded. Restored refuges and their cisterns remain available for further journeys."
	if not state.fieldwork.report_filed:
		if Fieldwork.report_ready(state):
			next_id = "mast"
			recommendation = "Return to the sounding mast at Witness Nine and file the completed basin survey."
		else:
			var closest := INF
			for row in rows:
				if row.complete or row.id == "file_report":
					continue
				var distance: float = position_m().distance_squared_to(Region.site_position(str(row.site_id)))
				if distance < closest:
					closest = distance
					next_id = str(row.site_id)
			if next_id in Atlas.WAYSTATIONS:
				var has_materials: bool = int(state.player.inventory.scrap) >= int(Atlas.REPAIR_COST.scrap) and int(state.player.inventory.reed) >= int(Atlas.REPAIR_COST.reed)
				if has_materials:
					recommendation = "Restore %s to establish shelter, cooking and stored water for the next leg." % Region.SITES[next_id].name
				else:
					var cache_distance := INF
					var supply_id := ""
					for cache_id in Atlas.CACHES:
						var stock: Dictionary = state.fieldwork.caches[cache_id]
						if int(state.player.inventory.scrap) + int(stock.get("scrap", 0)) < int(Atlas.REPAIR_COST.scrap) or int(state.player.inventory.reed) + int(stock.get("reed", 0)) < int(Atlas.REPAIR_COST.reed):
							continue
						var distance: float = position_m().distance_squared_to(Region.site_position(cache_id))
						if distance < cache_distance:
							cache_distance = distance
							supply_id = cache_id
					if not supply_id.is_empty():
						next_id = supply_id
						recommendation = "Recover field supplies at %s. Waystation restoration needs 1 fitting and 2 reed bundles." % Region.SITES[next_id].name
					else:
						recommendation = "Bring 1 fitting and 2 reed bundles to %s. Inspect the remaining supplies in the atlas before setting out." % Region.SITES[next_id].name
			else:
				recommendation = "Record the instruments at %s, then plan a return through a restored waystation." % Region.SITES[next_id].name
	return {"title": "The Basin Circuit", "detail": recommendation, "completed": completed, "total": rows.size(),
		"report_filed": state.fieldwork.report_filed, "report_ready": Fieldwork.report_ready(state), "rows": rows,
		"next_site_id": next_id, "next_site": next_id, "recommendation": recommendation}

func _worksite_for(kind: String, requested: String) -> String:
	if kind in Fieldwork.PORTABLE_ACTIONS:
		return ""
	if not requested.is_empty():
		return requested
	var nearest := ""
	var distance := INF
	for id in Region.SITES:
		if not kind in Fieldwork.actions_at(id):
			continue
		var separation: float = position_m().distance_squared_to(Region.site_position(id))
		if separation < distance:
			distance = separation
			nearest = id
	return nearest

func _sheltered_here() -> bool:
	var position: Vector3 = position_m()
	for id in ["shelter"] + Atlas.WAYSTATIONS:
		if id != "shelter" and not state.fieldwork.camps[id].repaired:
			continue
		var anchor: Array = Region.SITES[id].position
		var radius: float = 3.2 if id == "shelter" else 3.0
		if Vector2(position.x - float(anchor[0]), position.z - float(anchor[1])).length_squared() > radius * radius:
			continue
		if Region.at_site(position, id, radius):
			return true
	return false

func preview(command: Dictionary) -> Dictionary:
	if not command.has("type") or not command.type is String:
		return _invalid("Choose a valid field action.")
	var duration_value: Variant = command.get("duration", 0)
	if not _integer_number(duration_value):
		return _invalid("Action duration must be a whole number of world minutes.")
	if not command.get("site_id", "") is String:
		return _invalid("Choose a valid worksite.")
	return preview_action(command.type, int(duration_value), str(command.get("site_id", "")))

func dispatch(_command: Dictionary) -> Dictionary:
	## Prevent callers accidentally retaining the synchronous long-turn route.
	return {"ok": false, "reason": "Expedition actions start with start_action and progress through fixed steps.", "elapsed": 0, "interrupted": false, "events": []}

func preview_action(kind: String, requested_duration: int = 0, requested_site: String = "") -> Dictionary:
	if state.is_empty() or not state.has("exploration"):
		return _invalid("No expedition is in progress.")
	if not state.player.alive:
		return _invalid("This expedition has ended. Begin a new watch.")
	if not state.exploration.job.is_empty():
		return _invalid("Finish or cancel the current task first.")
	if not kind in JOB_KINDS:
		return _invalid("Choose a field action. Movement is continuous; use the movement controls.")
	var definition: Dictionary = action_definition(kind)
	if kind in Fieldwork.PORTABLE_ACTIONS and not requested_site.is_empty():
		return _invalid("Carried supplies do not use a fixed worksite.")
	var site: String = _worksite_for(kind, requested_site)
	if not kind in Fieldwork.PORTABLE_ACTIONS:
		if site.is_empty() or not Region.SITES.has(site):
			return _invalid("Choose a valid worksite for this action.")
		if not Region.at_site(position_m(), site):
			return _invalid("Move beside %s first." % Region.SITES[site].name.to_lower())
	var field_error: String = Fieldwork.requirement_error(kind, site, state)
	if not field_error.is_empty():
		return _invalid(field_error)
	if site in Atlas.WAYSTATIONS and kind in Fieldwork.SHELTER_ACTIONS and not Region.at_site(position_m(), site, 3.0):
		return _invalid("Step fully under the waystation roof to use its shelter, hearth or cistern.")
	var depth: int = _depth_mm()
	if depth > 180 or (kind in ["salvage", "forage", "harvest"] and depth > 120):
		return _invalid("The brine is too deep to work here. Find dry footing.")
	if kind == "salvage" and state.world.cargo_salvaged:
		return _invalid("The survey crate has already been recovered.")
	if kind == "forage" and int(state.world.reeds_remaining) == 0:
		return _invalid("These reeds have been exhausted. Return after another tide.")
	if kind == "bandage" and int(state.player.inventory.dressing) == 0:
		return _invalid("You have no clean dressing.")
	if kind == "bandage" and int(state.player.bleeding) == 0:
		return _invalid("There is no active bleeding to dress.")
	if kind == "drink" and int(state.player.inventory.water) == 0:
		return _invalid("Your clean water is gone. Basin brine cannot replace it.")
	var requirement: String = "" if kind == "draw_water" and site in Atlas.WAYSTATIONS else Provisioning.requirement_error(kind, state)
	if not requirement.is_empty():
		return _invalid(requirement)
	var duration: int = int(definition.duration)
	if kind == "rest":
		duration = 30 if requested_duration == 0 else requested_duration
		if not duration in World.REST_DURATIONS:
			return _invalid("Sheltered rest supports 30, 120 or 360 world minutes.")
	elif requested_duration != 0 and requested_duration != duration:
		return _invalid("This action has a fixed duration.")
	var risk: String = "The world keeps moving. Walk away or cancel to stop work."
	if action_allows_movement(kind):
		risk = "Keep walking while you use this supply. Sprinting waits until you finish; X cancels."
	var peak_water: int = int(state.world.brine_mm)
	for offset in range(duration + 1):
		peak_water = maxi(peak_water, World.water_at(int(state.minute) + offset))
	if peak_water - Region.height_mm_at(int(state.exploration.x_mm), int(state.exploration.z_mm)) > 180:
		risk = "Rising brine may interrupt the task. Elapsed exposure and spent supplies remain."
	elif int(state.player.warmth) < 300:
		risk = "You are cold. Wet clothing and wind increase heat loss."
	elif kind == "rest" and (int(state.player.hydration) - duration < 120 or int(state.player.nutrition) - int(ceil(duration / 2.0)) < 120):
		risk = "Low food or water may wake you before this rest is complete."
	var result: Dictionary = {"ok": true, "reason": "", "duration": duration, "duration_ticks": duration * TICKS_PER_MINUTE, "real_seconds": float(duration) * 2.0, "action_label": definition.label, "risk": risk, "path": []}
	result.merge(Provisioning.preview_details(kind, state))
	result.merge(Fieldwork.preview_details(kind, site, state), true)
	return result

func start_action(kind: String, requested_duration: int = 0, site_id: String = "") -> Dictionary:
	var quote: Dictionary = preview_action(kind, requested_duration, site_id)
	if not quote.ok:
		return {"ok": false, "reason": quote.reason}
	_events.clear()
	if kind == "drink":
		state.player.inventory.water -= 1
	elif kind == "bandage":
		state.player.inventory.dressing -= 1
	Provisioning.spend_at_start(kind, state)
	state.exploration.job = {
		"kind": kind, "duration_ticks": int(quote.duration_ticks), "elapsed_ticks": 0,
		"started_tick": _absolute_tick(), "transfer_count": int(quote.get("transfer_count", 0)),
		"site_id": str(quote.site_id), "quoted_items": quote.quoted_items.duplicate(true),
	}
	state.turn += 1
	return {"ok": true, "reason": "%s started." % quote.action_label}

func cancel_action() -> Dictionary:
	if state.is_empty() or not state.has("exploration"):
		return {"ok": false, "reason": "No expedition is in progress."}
	if state.exploration.job.is_empty():
		return {"ok": false, "reason": "No task is in progress."}
	var kind: String = state.exploration.job.kind
	state.exploration.job = {}
	_log("%s cancelled. Elapsed time and spent supplies remain." % action_definition(kind).label, "action")
	return {"ok": true, "reason": "Task cancelled."}

func step(direction: Vector2 = Vector2.ZERO, sprint: bool = false) -> Dictionary:
	## Invalid input is rejected atomically, including the clock. Paused callers
	## simply do not invoke step; no wall-clock backlog is ever stored here.
	if state.is_empty() or not state.has("exploration"):
		return {"ok": false, "reason": "No expedition is in progress.", "moved": false, "events": []}
	if not is_finite(direction.x) or not is_finite(direction.y):
		return {"ok": false, "reason": "Movement direction must be finite.", "moved": false, "events": []}
	if not state.player.alive or int(state.minute) >= MAX_MINUTE:
		return {"ok": false, "reason": "The expedition has ended.", "moved": false, "events": []}
	_events.clear()
	var e: Dictionary = state.exploration
	e.max_depth_mm = maxi(int(e.max_depth_mm), maxi(0, _depth_mm()))
	var job_before: String = str(e.job.get("kind", ""))
	var completed := false
	var input_direction: Vector2 = direction.limit_length(1.0)
	if input_direction.length_squared() > 0.0001 and not e.job.is_empty() and not action_allows_movement(str(e.job.kind)):
		cancel_action()
	var moved: bool = false
	if input_direction.length_squared() > 0.0001:
		## Consumption retains its full duration and starting cost while walking.
		## It cannot be combined with sprinting; held sprint resumes next tick
		## after completion or explicit cancellation, without a second input path.
		var mobile_work: bool = not e.job.is_empty() and action_allows_movement(str(e.job.kind))
		moved = _move(input_direction, sprint and not mobile_work)
	if not moved:
		e.stamina = mini(1000, int(e.stamina) + 2)
	if int(e.stamina) >= 250:
		e.sprint_recovery = false
	var depth: int = _depth_mm()
	e.max_depth_mm = maxi(int(e.max_depth_mm), maxi(0, depth))
	e.moving_ticks += 1 if moved else 0
	var sheltered: bool = _sheltered_here() and depth <= 0
	e.sheltered_ticks += 1 if sheltered else 0
	e.rest_ticks += 1 if not e.job.is_empty() and e.job.kind == "rest" else 0
	var conditions: Dictionary = weather()
	e.rain_units += int(round(float(conditions.rain) * 1000.0))
	e.tick += 1
	if not e.job.is_empty():
		e.job.elapsed_ticks += 1
	if int(e.tick) >= TICKS_PER_MINUTE:
		e.tick = 0
		_advance_expedition_minute()
	## Tide boundaries and work hazards are checked before any completion reward.
	if not e.job.is_empty():
		if not state.player.alive:
			_interrupt("The expedition ended before the task was complete.")
		elif _depth_mm() > 180:
			_interrupt("Cold brine reaches the worksite. The unfinished task is abandoned.")
		elif int(e.job.elapsed_ticks) >= int(e.job.duration_ticks):
			var finished: Dictionary = e.job.duplicate(true)
			e.job = {}
			_complete(finished.kind, finished)
			_log("%s completed." % action_definition(finished.kind).label, "action")
			completed = true
	_discover()
	var interrupted: bool = not job_before.is_empty() and e.job.is_empty() and not completed
	var reason := ""
	if interrupted or completed:
		for index in range(_events.size() - 1, -1, -1):
			if _events[index].kind in ["action", "danger"]:
				reason = _events[index].text
				break
	return {"ok": true, "reason": reason, "moved": moved, "completed": completed, "interrupted": interrupted, "events": _events.duplicate(true)}

func _move(direction: Vector2, sprint: bool) -> bool:
	var e: Dictionary = state.exploration
	var from := Vector2(float(e.x_mm), float(e.z_mm)) / 1000.0
	var can_sprint: bool = sprint and not e.sprint_recovery and int(e.stamina) >= 4 and _depth_mm() <= 30
	var speed: int = SPRINT_MM_PER_TICK if can_sprint else WALK_MM_PER_TICK
	if _depth_mm() > 30:
		speed = int(speed * 0.55)
	var delta_mm := Vector2i(int(round(direction.x * speed)), int(round(direction.y * speed)))
	var target := Vector2(int(e.x_mm) + delta_mm.x, int(e.z_mm) + delta_mm.y) / 1000.0
	var water: int = int(state.world.brine_mm)
	var reached: Vector2 = from
	if Region.can_step(from, target, water):
		e.max_depth_mm = maxi(int(e.max_depth_mm), maxi(0, Region.maximum_depth_mm(from, target, water)))
		reached = target
	else:
		## Resolve axes in a stable order for wall sliding without corner tunnelling.
		var along_x := Vector2(target.x, from.y)
		if delta_mm.x != 0 and Region.can_step(from, along_x, water):
			e.max_depth_mm = maxi(int(e.max_depth_mm), maxi(0, Region.maximum_depth_mm(from, along_x, water)))
			reached = along_x
		var along_z := Vector2(reached.x, target.y)
		if delta_mm.y != 0 and Region.can_step(reached, along_z, water):
			e.max_depth_mm = maxi(int(e.max_depth_mm), maxi(0, Region.maximum_depth_mm(reached, along_z, water)))
			reached = along_z
	if reached.is_equal_approx(from):
		return false
	e.x_mm = int(round(reached.x * 1000.0))
	e.z_mm = int(round(reached.y * 1000.0))
	var actual: Vector2 = reached - from
	e.heading_mdeg = posmod(int(round(rad_to_deg(atan2(-actual.x, -actual.y)) * 1000.0)), 360000)
	if can_sprint:
		e.stamina = maxi(0, int(e.stamina) - 4)
		if int(e.stamina) < 4:
			e.sprint_recovery = true
	else:
		e.stamina = mini(1000, int(e.stamina) + 1)
	_project_cell()
	return true

func _advance_expedition_minute() -> void:
	var e: Dictionary = state.exploration
	var health_before: int = int(state.player.health)
	var hydration_before: int = int(state.player.hydration)
	var nutrition_before: int = int(state.player.nutrition)
	state.minute += 1
	state.world.brine_mm = World.water_at(int(state.minute))
	e.max_depth_mm = maxi(int(e.max_depth_mm), maxi(0, _depth_mm()))
	var average_rain: float = float(e.rain_units) / float(TICKS_PER_MINUTE * 1000)
	var fully_sheltered: bool = int(e.sheltered_ticks) == TICKS_PER_MINUTE and int(e.max_depth_mm) == 0
	if int(e.max_depth_mm) > 0:
		e.wetness = mini(1000, int(e.wetness) + 80)
	elif not fully_sheltered and average_rain > 0.05:
		e.wetness = mini(1000, int(e.wetness) + int(round(average_rain * 35.0)))
	else:
		e.wetness = maxi(0, int(e.wetness) - (24 if fully_sheltered else 5))
	if average_rain > 0.05:
		e.ground_wetness = mini(1000, int(e.ground_wetness) + int(round(average_rain * 50.0)))
	else:
		e.ground_wetness = maxi(0, int(e.ground_wetness) - 4)
	var physiology_action: String = "move" if int(e.moving_ticks) > 0 else "wait"
	## Survival remains a conservative whole-minute model: only a minute wholly
	## spent resting earns recovery, and any movement earns that minute's exertion.
	## Starting rest between boundaries can therefore forgo at most one recovery
	## minute. Work duration itself is exact to ticks; this is not continuous physiology.
	if int(e.rest_ticks) == TICKS_PER_MINUTE:
		physiology_action = "rest"
	_physiology(physiology_action, int(e.max_depth_mm))
	for message in Provisioning.advance_minute(state, 1 if average_rain >= 0.15 else 0):
		_log(message, "world")
	for message in Fieldwork.advance_minute(state, average_rain >= 0.15):
		_log(message, "world")
	_ecology()
	var before_front: Dictionary = Weather.sample(float(state.minute) - 1.0, int(state.seed))
	var after_front: Dictionary = Weather.sample(float(state.minute), int(state.seed))
	if before_front.kind != after_front.kind:
		_log("%s crosses the basin. Wind %.0f m/s." % [after_front.name, after_front.wind_mps], "world")
	if not e.job.is_empty():
		var kind: String = e.job.kind
		if kind == "rest" and hydration_before >= 120 and int(state.player.hydration) < 120:
			_interrupt("Urgent thirst wakes you. Drink before resting again.")
		elif kind == "rest" and nutrition_before >= 120 and int(state.player.nutrition) < 120:
			_interrupt("Urgent hunger wakes you. Eat before resting again.")
		elif int(state.player.health) < 150 and kind in ["rest", "salvage", "forage", "harvest", "repair_roof", "survey", "recover_cache", "repair_camp", "survey_landmark", "file_report"]:
			var stable_rest: bool = kind == "rest" and fully_sheltered and int(state.player.bleeding) == 0 and int(state.player.health) >= health_before
			if not stable_rest:
				_interrupt("Your injuries demand attention. Work is interrupted.")
	e.max_depth_mm = 0
	e.moving_ticks = 0
	e.sheltered_ticks = 0
	e.rest_ticks = 0
	e.rain_units = 0

func _physiology_sheltered(wet_depth: int) -> bool:
	return wet_depth <= 0 and int(state.exploration.sheltered_ticks) == TICKS_PER_MINUTE

func _physiology_cooling(minute: int) -> int:
	var conditions: Dictionary = Weather.sample(float(minute) - 0.5, int(state.seed))
	var wet: float = float(state.exploration.wetness) / 1000.0
	var wind: float = float(conditions.wind_mps)
	var cold: float = maxf(0.0, 10.0 - float(conditions.temperature_c))
	return maxi(1, int(round(1.0 + wet * (1.0 + wind * 0.18) + cold * 0.12)))

func _complete(kind: String, plan: Dictionary) -> void:
	var field_event: String = Fieldwork.complete(kind, str(plan.get("site_id", "")), state, plan)
	if not field_event.is_empty():
		_log(field_event, "discovery")
		return
	if kind == "survey":
		state.world.mast_surveyed = true
		state.player.stress = maxi(0, int(state.player.stress) - 35)
		_log("The mast confirms the four-hour pressure tide. Clouds and wind reveal the approaching front.", "discovery")
	else:
		super._complete(kind, plan)

func _interrupt(reason: String) -> void:
	state.exploration.job = {}
	_log(reason, "danger")

func _project_cell() -> void:
	state.player.cell = [int(round(float(state.exploration.x_mm) / 2000.0)), int(round(float(state.exploration.z_mm) / 2000.0))]

func _absolute_tick() -> int:
	return int(state.minute) * TICKS_PER_MINUTE + int(state.exploration.tick)

func _depth_mm() -> int:
	return int(state.world.brine_mm) - Region.height_mm_at(int(state.exploration.x_mm), int(state.exploration.z_mm))

func _discover() -> void:
	var location: Vector3 = position_m()
	for id in Region.SITES:
		if id in state.exploration.discovered:
			continue
		if location.distance_to(Region.site_position(id)) <= 12.0:
			state.exploration.discovered.append(id)
			_log("Discovered %s. %s" % [Region.SITES[id].name, Region.SITES[id].description], "discovery")
