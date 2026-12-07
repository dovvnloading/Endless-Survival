extends RefCounted
## All gameplay state changes here, on integer simulation minutes, never on render frames.
## Commands are intent. Preview is read-only. Dispatch validates, advances, then rewards.

const World = preload("res://src/content/world_definition.gd")
const Pathfinder = preload("res://src/simulation/pathfinder.gd")
const MAX_LOG := 32
const DEFAULT_SEED := 81733
const ACTIONS := {
	"salvage": {"duration": 20, "poi": "cargo", "label": "Recover stranded cargo"},
	"survey": {"duration": 10, "poi": "mast", "label": "Read the sounding"},
	"rest": {"duration": 30, "poi": "shelter", "label": "Rest in the gauge house"},
	"forage": {"duration": 15, "poi": "reeds", "label": "Gather salt reeds"},
	"bandage": {"duration": 5, "poi": "", "label": "Dress the wound"},
	"drink": {"duration": 2, "poi": "", "label": "Drink clean water"}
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
		if kind in ["salvage", "forage"] and int(state.world.brine_mm) - World.height_mm(state.player.cell) > 120:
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
		duration = int(action.duration)
		label = action.label
	else:
		return _invalid("Unknown action.")
	var risk: String = "Conditions are stable for the planned watch."
	var peak_water: int = int(state.world.brine_mm)
	for offset in range(1, duration + 1):
		peak_water = maxi(peak_water, World.water_at(int(state.minute) + offset))
	var lowest: int = World.height_mm(state.player.cell)
	for cell in path:
		lowest = mini(lowest, World.height_mm(cell))
	if peak_water - lowest > 180:
		risk = "Rising brine may interrupt this action. Exposure persists after retreat."
	elif state.player.warmth < 300:
		risk = "You are cold. A long watch outside will damage your health."
	elif state.player.hydration < 250:
		risk = "Your water deficit is becoming dangerous."
	return {"ok": true, "reason": "", "duration": duration, "path": path, "risk": risk, "action_label": label}

func dispatch(command: Dictionary) -> Dictionary:
	var plan: Dictionary = preview(command)
	if not plan.ok:
		return {"ok": false, "reason": plan.reason, "elapsed": 0, "interrupted": false, "events": []}
	var kind: String = command.type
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
	for tick in range(duration):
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
		_ecology()
		if not state.player.alive:
			interrupted = true
			reason = "Your watch ended in the sounding basin."
		elif int(state.world.brine_mm) - World.height_mm(state.player.cell) > 180 and kind != "move":
			interrupted = true
			reason = "Cold brine reaches your working position. The unfinished action is abandoned."
		elif int(state.player.health) < 150 and kind in ["rest", "salvage", "forage", "survey", "wait"]:
			interrupted = true
			reason = "Your injuries demand attention. The long action is interrupted."
		if interrupted:
			break
	## Terrain effort can leave unused minute budgets; finish only if actually at destination.
	if kind == "move" and path_index < path.size() and not interrupted:
		interrupted = true
		reason = "The crossing needs another decision. Your progress is preserved."
	if not interrupted:
		_complete(kind)
		_log("%s · %d min." % [plan.action_label, elapsed], "action")
	else:
		_log(reason, "danger")
	state.turn += 1
	return {"ok": true, "reason": reason, "elapsed": elapsed, "interrupted": interrupted, "events": _events.duplicate(true)}

func _complete(kind: String) -> void:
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
			_log("The mast agrees with the stone: this basin reaches its crest every four hours.", "discovery")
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
	var sheltered: bool = World.at_poi(p.cell, "shelter") and wet_depth <= 0
	p.hydration = maxi(0, int(p.hydration) - (2 if action == "move" else 1))
	p.fatigue = clampi(int(p.fatigue) + (-6 if action == "rest" and sheltered else (3 if action == "move" else 1)), 0, 1000)
	p.warmth = clampi(int(p.warmth) + (7 if sheltered else (-9 if wet_depth > 0 else -1)), 0, 1000)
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
	if int(p.health) == 0:
		p.alive = false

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
