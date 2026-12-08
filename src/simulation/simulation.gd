extends RefCounted
## All gameplay state changes here, on integer simulation minutes, never on render frames.
## Commands are intent. Preview is read-only. Dispatch validates, advances, then rewards.

const World = preload("res://src/content/world_definition.gd")
const Pathfinder = preload("res://src/simulation/pathfinder.gd")
const Provisioning = preload("res://src/simulation/provisioning.gd")
const MAX_LOG := 32
const DEFAULT_SEED := 81733
const ACTIONS := {
	"salvage": {"duration": 20, "poi": "cargo", "label": "Recover stranded cargo"},
	"survey": {"duration": 10, "poi": "mast", "label": "Read the sounding"},
	"rest": {"duration": 30, "poi": "shelter", "label": "Rest in the gauge house"},
	"forage": {"duration": 15, "poi": "reeds", "label": "Gather salt reeds"},
	"bandage": {"duration": 5, "poi": "", "label": "Dress the wound"},
	"drink": {"duration": 2, "poi": "", "label": "Drink clean water"},
	"repair_roof": {"duration": 45, "poi": "shelter", "label": "Repair the roof catchment"},
	"draw_water": {"duration": 5, "poi": "shelter", "label": "Draw cistern water"},
	"harvest": {"duration": 20, "poi": "reeds", "label": "Harvest accessible roots"},
	"cook": {"duration": 15, "poi": "shelter", "label": "Cook two rations"},
	"eat": {"duration": 4, "poi": "", "label": "Eat a prepared ration"},
	"prepare_watch": {"duration": 30, "poi": "shelter", "label": "Prepare + rest"}
}

var state: Dictionary = {}
var _events: Array = []

func new_game(seed_value: int = DEFAULT_SEED) -> Dictionary:
	_events.clear()
	var normalized_seed: int = posmod(seed_value, 2147483647)
	if normalized_seed == 0:
		normalized_seed = 1
	state = {
		"seed": normalized_seed, "rng_state": normalized_seed, "minute": 0, "turn": 0,
		"player": {
			"cell": World.START_CELL.duplicate(), "health": 1000, "warmth": 800,
			"hydration": 820, "fatigue": 180, "stress": 140, "bleeding": 0,
			"inventory": {"water": 2, "dressing": 2, "scrap": 0, "ration": 1, "reed": 0},
			"alive": true
		},
		"world": {
			"brine_mm": World.water_at(0), "cargo_salvaged": false,
			"mast_surveyed": false, "reeds_remaining": 4,
			"wildlife": [
				{"id": "grazer-01", "cell": [2, 8], "behavior": "grazing", "reserve": 700},
				{"id": "grazer-02", "cell": [0, 9], "behavior": "grazing", "reserve": 620}
			]
		},
		"log": []
	}
	Provisioning.install_defaults(state)
	_log("The sounding is low. The abandoned watch still has a dry room.", "discovery")
	return snapshot()

func snapshot() -> Dictionary:
	return state.duplicate(true)

func preview(command: Dictionary) -> Dictionary:
	if state.is_empty():
		return _invalid("No watch is in progress.")
	if not state.player.alive:
		return _invalid("This watch has ended. Start a new watch.")
	if not command.has("type") or not command.type is String:
		return _invalid("A command needs a valid action type.")
	var kind: String = command.type
	var duration: int = 0
	var path: Array = []
	var label: String = ""
	var watch: Dictionary = {}
	if kind == "move":
		if not command.has("target") or not _valid_cell_argument(command.target):
			return _invalid("Select a ground cell within the sounding basin.")
		var target: Array = [int(command.target[0]), int(command.target[1])]
		if target == state.player.cell:
			return _invalid("You are already there.")
		path = Pathfinder.find_path(state.player.cell, target, int(state.world.brine_mm))
		if path.is_empty():
			return _invalid("No safe route: deep brine, stone or a steep ledge blocks passage.")
		var effort: int = 0
		for i in range(1, path.size()):
			effort += _step_effort(path[i - 1], path[i])
		duration = maxi(1, int(ceil(float(effort) / 6.0)))
		label = "Cross the basin"
	elif kind == "wait":
		if not command.has("duration") or not _integer_number(command.duration) or not int(command.duration) in [15, 30, 60]:
			return _invalid("Wait in watches of 15, 30 or 60 minutes.")
		duration = int(command.duration)
		label = "Hold position"
	elif ACTIONS.has(kind):
		var action: Dictionary = ACTIONS[kind]
		if action.poi != "" and not World.at_poi(state.player.cell, action.poi):
			return _invalid("Move beside %s first." % World.POIS[action.poi].name.to_lower())
		if kind in ["salvage", "forage", "harvest"] and int(state.world.brine_mm) - World.height_mm(state.player.cell) > 120:
			return _invalid("The brine is too deep to work here. Return on the ebb.")
		if kind == "salvage" and state.world.cargo_salvaged:
			return _invalid("The survey crate has already been recovered.")
		if kind == "forage" and int(state.world.reeds_remaining) == 0:
			return _invalid("These reeds have been exhausted. Growth will take another tide.")
		if kind == "bandage" and int(state.player.inventory.dressing) == 0:
			return _invalid("You have no clean dressing.")
		if kind == "bandage" and int(state.player.bleeding) == 0:
			return _invalid("There is no active bleeding to dress.")
		if kind == "drink" and int(state.player.inventory.water) == 0:
			return _invalid("Your clean water is gone. Basin brine cannot replace it.")
		var requirement_error: String = Provisioning.requirement_error(kind, state)
		if not requirement_error.is_empty():
			return _invalid(requirement_error)
		duration = int(action.duration)
		if kind in ["rest", "prepare_watch"]:
			var requested: Variant = command.get("duration", 30)
			if not _integer_number(requested) or not int(requested) in World.REST_DURATIONS:
				return _invalid("Sheltered rest supports 30, 120 or 360 minutes.")
			duration = int(requested)
			if kind == "prepare_watch":
				watch = Provisioning.plan_watch(state, duration)
				if not watch.ok:
					return _invalid(watch.reason)
				duration = int(watch.duration)
		label = action.label
	else:
		return _invalid("Unknown action.")
	var risks: Array[String] = []
	var peak_water: int = int(state.world.brine_mm)
	for offset in range(1, duration + 1):
		peak_water = maxi(peak_water, World.water_at(int(state.minute) + offset))
	var lowest: int = World.height_mm(state.player.cell)
	for cell in path:
		lowest = mini(lowest, World.height_mm(cell))
	if peak_water - lowest > 180:
		risks.append("Rising brine may interrupt this action. Exposure persists after retreat.")
	if int(state.player.warmth) < 300:
		risks.append("You are cold. Further exposure can damage your health.")
	if kind == "prepare_watch":
		if int(state.player.bleeding) > 0:
			risks.append("Active bleeding continues during preparation and rest; treat it first.")
		if int(state.player.hydration) < 120 or int(state.player.nutrition) < 120:
			risks.append("Urgent needs already cause harm; preparation still takes time.")
	if int(state.player.health) < 150:
		if kind in ["rest", "prepare_watch"]:
			risks.append("Critical injury: rest continues only while dry, sheltered and stable. Bleeding or further health loss will interrupt.")
		elif kind in ["salvage", "forage", "harvest", "repair_roof", "survey", "wait"]:
			risks.append("Critical injury will stop this action after one minute. Recover at shelter first.")
	var water_after: int = int(state.player.hydration) - duration * (2 if kind == "move" else 1)
	var nutrition_ticks: int = int((int(state.minute) + duration) / 2) - int(int(state.minute) / 2)
	var nutrition_after: int = int(state.player.nutrition) - nutrition_ticks
	if kind == "prepare_watch":
		water_after = int(watch.projected_hydration)
		nutrition_after = int(watch.projected_nutrition)
	if water_after < 120:
		risks.append("Urgent thirst will interrupt this rest." if kind == "rest" and int(state.player.hydration) >= 120 else "Your water deficit is becoming dangerous.")
	elif int(state.player.hydration) < 250:
		risks.append("Your water reserve is low.")
	if nutrition_after < 120:
		risks.append("Urgent hunger will interrupt this rest." if kind == "rest" and int(state.player.nutrition) >= 120 else "Your food deficit is becoming dangerous.")
	var result: Dictionary = {"ok": true, "reason": "", "duration": duration, "path": path, "risk": " ".join(risks) if not risks.is_empty() else "Conditions are stable for the planned watch.", "action_label": label}
	result.merge(Provisioning.preview_details(kind, state))
	if kind == "prepare_watch":
		result.merge(watch, true)
	return result

func dispatch(command: Dictionary) -> Dictionary:
	var plan: Dictionary = preview(command)
	if not plan.ok:
		return {"ok": false, "reason": plan.reason, "elapsed": 0, "interrupted": false, "events": []}
	var kind: String = command.type
	if kind == "prepare_watch":
		return _dispatch_watch(plan)
	var duration: int = int(plan.duration)
	var elapsed: int = 0
	var interrupted: bool = false
	var reason: String = ""
	var path: Array = plan.path
	var path_index: int = 1
	var move_budget: int = 0
	_events.clear()
	## Consumables are committed when work starts. Interruptions do not duplicate items.
	if kind == "drink":
		state.player.inventory.water -= 1
	elif kind == "bandage":
		state.player.inventory.dressing -= 1
	Provisioning.spend_at_start(kind, state)
	for tick in range(duration):
		var health_before: int = int(state.player.health)
		var hydration_before: int = int(state.player.hydration)
		var nutrition_before: int = int(state.player.nutrition)
		state.minute += 1
		state.world.brine_mm = World.water_at(int(state.minute))
		elapsed += 1
		## One-minute exposure is conservative: crossing wet ground cannot be hidden
		## by ending that minute on a dry cell. Presentation never supplies this value.
		var exposure_depth: int = int(state.world.brine_mm) - World.height_mm(state.player.cell)
		if kind == "move":
			move_budget += 6
			while path_index < path.size():
				var next: Array = path[path_index]
				var effort: int = _step_effort(state.player.cell, next)
				if effort > move_budget:
					break
				if not Pathfinder.passable(next, int(state.world.brine_mm)):
					interrupted = true
					reason = "The route flooded before you could cross. Choose higher ground."
					break
				move_budget -= effort
				state.player.cell = next.duplicate()
				exposure_depth = maxi(exposure_depth, int(state.world.brine_mm) - World.height_mm(next))
				path_index += 1
		_physiology(kind, exposure_depth)
		for message in Provisioning.advance_minute(state):
			_log(message, "world")
		_ecology()
		if not state.player.alive:
			interrupted = true
			reason = "Your watch ended in the sounding basin."
		elif int(state.world.brine_mm) - World.height_mm(state.player.cell) > 180 and kind != "move":
			interrupted = true
			reason = "Cold brine reaches your working position. The unfinished action is abandoned."
		elif kind == "rest" and hydration_before >= 120 and int(state.player.hydration) < 120:
			interrupted = true
			reason = "Urgent thirst wakes you. Elapsed rest is preserved; drink before the next watch."
		elif kind == "rest" and nutrition_before >= 120 and int(state.player.nutrition) < 120:
			interrupted = true
			reason = "Urgent hunger wakes you. Elapsed rest is preserved; eat before the next watch."
		elif int(state.player.health) < 150 and kind in ["rest", "salvage", "forage", "harvest", "repair_roof", "survey", "wait"]:
			## Stable recovery must not require repeated one-minute rest commands.
			## Active bleeding or continuing health loss still demands a new decision.
			var stable_sheltered_rest: bool = (
				kind == "rest" and World.at_poi(state.player.cell, "shelter")
				and exposure_depth <= 0 and int(state.player.bleeding) == 0
				and int(state.player.health) >= health_before
			)
			if not stable_sheltered_rest:
				interrupted = true
				reason = "Your injuries demand attention. The long action is interrupted."
		if interrupted:
			break
	## Terrain effort can leave unused minute budgets; finish only if actually at destination.
	if kind == "move" and path_index < path.size() and not interrupted:
		interrupted = true
		reason = "The crossing needs another decision. Your progress is preserved."
	if not interrupted:
		_complete(kind, plan)
		_log("%s · %d min." % [plan.action_label, elapsed], "action")
	else:
		_log(reason, "danger")
	state.turn += 1
	return {"ok": true, "reason": reason, "elapsed": elapsed, "interrupted": interrupted, "events": _events.duplicate(true)}

func _dispatch_watch(plan: Dictionary) -> Dictionary:
	## Reuse primitive dispatches so every item, elapsed minute, ecology tick and
	## interruption has exactly the same effects as committing the quoted steps.
	## Only the accepted-intent counter is folded into this one bounded command.
	var initial_turn: int = int(state.turn)
	var elapsed: int = 0
	var completed: int = 0
	var interrupted: bool = false
	var reason: String = ""
	var events: Array = []
	var step_results: Array = []
	for step in plan.steps:
		var result: Dictionary = dispatch(step)
		if not result.ok:
			interrupted = true
			reason = result.reason
			break
		elapsed += int(result.elapsed)
		events.append_array(result.events)
		step_results.append({"command": step.duplicate(true), "elapsed": int(result.elapsed), "interrupted": bool(result.interrupted)})
		if result.interrupted:
			interrupted = true
			reason = result.reason
			break
		completed += 1
	state.turn = initial_turn + 1
	_events = events.duplicate(true)
	return {
		"ok": true, "reason": reason, "elapsed": elapsed, "interrupted": interrupted,
		"events": events, "steps_started": step_results.size(), "steps_completed": completed,
		"step_results": step_results
	}

func _complete(kind: String, plan: Dictionary) -> void:
	var provision_event: String = Provisioning.complete(kind, state, plan)
	if not provision_event.is_empty():
		_log(provision_event, "discovery")
	match kind:
		"salvage":
			state.world.cargo_salvaged = true
			state.player.inventory.scrap += 3
			state.player.inventory.water += 1
			state.player.inventory.dressing += 1
			_log("A sealed canteen, three fittings and a clean dressing. The crate bears a recent tally.", "discovery")
		"survey":
			state.world.mast_surveyed = true
			state.player.stress = maxi(0, int(state.player.stress) - 35)
			_log("The pressure gauge and station weather tables agree: a four-hour tide and two daily rain windows.", "discovery")
		"forage":
			state.world.reeds_remaining -= 1
			state.player.inventory.reed += 2
			state.player.inventory.dressing += 1
			_log("Two reed bundles and a field dressing. The grazers leave the cut bed.", "discovery")
		"drink":
			state.player.hydration = mini(1000, int(state.player.hydration) + 300)
		"bandage":
			state.player.bleeding = 0
			state.player.stress = maxi(0, int(state.player.stress) - 25)

func _physiology(action: String, wet_depth: int) -> void:
	var p: Dictionary = state.player
	var sheltered: bool = _physiology_sheltered(wet_depth)
	p.hydration = maxi(0, int(p.hydration) - (2 if action == "move" else 1))
	var minute: int = int(state.minute)
	if minute % 2 == 0:
		p.nutrition = maxi(0, int(p.nutrition) - 1)
	var fatigue_delta: int = 3 if action == "move" else (1 if minute % 2 == 0 else 0)
	if action == "rest" and sheltered:
		fatigue_delta = -2
	p.fatigue = clampi(int(p.fatigue) + fatigue_delta, 0, 1000)
	## Weather applies to the interval just completed, matching catchment collection.
	var dry_ground_cooling: int = _physiology_cooling(minute)
	p.warmth = clampi(int(p.warmth) + (7 if sheltered else (-9 if wet_depth > 0 else -dry_ground_cooling)), 0, 1000)
	p.stress = clampi(int(p.stress) + (-2 if sheltered else (3 if wet_depth > 0 else 0)), 0, 1000)
	if wet_depth > 250:
		p.bleeding = mini(1000, int(p.bleeding) + 6)
		p.health = maxi(0, int(p.health) - (24 if wet_depth > Pathfinder.MAX_WADING_MM else 4))
	if int(p.bleeding) > 0:
		p.health = maxi(0, int(p.health) - maxi(1, int(p.bleeding) / 40))
	if int(p.warmth) < 200:
		p.health = maxi(0, int(p.health) - 4)
	if int(p.hydration) < 120:
		p.health = maxi(0, int(p.health) - 3)
	if int(p.fatigue) > 900:
		p.health = maxi(0, int(p.health) - 2)
	## These are explicit game-tuning values, not medical measurements.
	if int(p.nutrition) < 120 and minute % 5 == 0:
		p.health = maxi(0, int(p.health) - 1)
	if int(p.health) > 0 and action == "rest" and sheltered and minute % 15 == 0:
		if int(p.warmth) >= 600 and int(p.hydration) >= 350 and int(p.nutrition) >= 350 and int(p.bleeding) == 0:
			p.health = mini(1000, int(p.health) + 1)
	if int(p.health) == 0:
		p.alive = false

func _physiology_sheltered(wet_depth: int) -> bool:
	## The expedition supplies continuous-position shelter/exposure context while
	## this historical command model retains its original cell-based behavior.
	return World.at_poi(state.player.cell, "shelter") and wet_depth <= 0

func _physiology_cooling(minute: int) -> int:
	return 2 if World.is_raining(minute - 1) else 1

func _ecology() -> void:
	if int(state.minute) % 15 == 0:
		for animal in state.world.wildlife:
			var depth: int = int(state.world.brine_mm) - World.height_mm(animal.cell)
			var fleeing: bool = depth > -120 or World.distance(animal.cell, state.player.cell) < 4
			animal.behavior = "seeking high ground" if fleeing else "grazing"
			animal.reserve = clampi(int(animal.reserve) + (-12 if fleeing else 8), 0, 1000)
			var choices: Array = []
			for offset in Pathfinder.NEIGHBORS:
				var candidate: Array = [int(animal.cell[0]) + int(offset[0]), int(animal.cell[1]) + int(offset[1])]
				if Pathfinder.passable(candidate, int(state.world.brine_mm)):
					choices.append(candidate)
			if choices.is_empty():
				continue
			var chosen: Array = choices[_random_int(choices.size())]
			if fleeing:
				for candidate in choices:
					if World.height_mm(candidate) > World.height_mm(chosen):
						chosen = candidate
			animal.cell = chosen.duplicate()
	if int(state.minute) % World.TIDE_PERIOD == 0:
		state.world.reeds_remaining = mini(4, int(state.world.reeds_remaining) + 1)
		_log("A full pressure tide has passed. One cut reed patch is usable again.", "world")
	if int(state.minute) % (World.TIDE_PERIOD / 2) == 0:
		_log("The sounding turns. The brine is now %s." % World.tide_phase(int(state.minute)).to_lower(), "world")

func _random_int(bound: int) -> int:
	state.rng_state = int((int(state.rng_state) * 48271) % 2147483647)
	return int(state.rng_state) % bound

func _log(message: String, kind: String) -> void:
	var event: Dictionary = {"minute": int(state.minute), "text": message, "kind": kind}
	state.log.append(event)
	_events.append(event.duplicate())
	while state.log.size() > MAX_LOG:
		state.log.pop_front()

static func _step_effort(from: Array, to: Array) -> int:
	return 1 + maxi(0, int((World.height_mm(to) - World.height_mm(from)) / 200))

static func _invalid(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason, "duration": 0, "path": [], "risk": "", "action_label": "Unavailable"}

static func _integer_number(value: Variant) -> bool:
	return value is int or (value is float and is_finite(value) and floor(value) == value)

static func _valid_cell_argument(value: Variant) -> bool:
	return value is Array and value.size() == 2 and _integer_number(value[0]) and _integer_number(value[1]) and World.in_bounds(value)
