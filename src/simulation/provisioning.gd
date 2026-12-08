extends RefCounted
## Finite provisions and repaired infrastructure. No scene objects, clocks or random stream.
## Shared defaults are also the explicit schema-1 migration policy; do not apply retroactive yields.

const World = preload("res://src/content/world_definition.gd")
const INITIAL_NUTRITION := 800
const INITIAL_CISTERN_WATER := 2
const INITIAL_ROOT_STOCK := 1
## A bounded preparation policy, not a promise of full reserves or automatic survival.
const WATCH_RESERVE := 180
const MAX_WATCH_WATER := 2
const MAX_WATCH_RATIONS := 1

static func plan_watch(state: Dictionary, rest_duration: int) -> Dictionary:
	## Quotes a fixed order: the minimum necessary drinks, then a meal, then rest.
	## Project the same clamped consumption/completion arithmetic as the primitives.
	## No cistern access, cooking, treatment or repeated autonomous routine is implied.
	for water_count in range(MAX_WATCH_WATER + 1):
		for ration_count in range(MAX_WATCH_RATIONS + 1):
			var minute: int = int(state.minute)
			var hydration: int = int(state.player.hydration)
			var nutrition: int = int(state.player.nutrition)
			var steps: Array = []
			for item in range(water_count):
				hydration = mini(1000, maxi(0, hydration - 2) + 300)
				nutrition = _nutrition_after(nutrition, minute, 2)
				minute += 2
				steps.append({"type": "drink"})
			if ration_count > 0:
				hydration = maxi(0, hydration - 4)
				nutrition = mini(1000, _nutrition_after(nutrition, minute, 4) + 600)
				minute += 4
				steps.append({"type": "eat"})
			hydration = maxi(0, hydration - rest_duration)
			nutrition = _nutrition_after(nutrition, minute, rest_duration)
			if hydration < WATCH_RESERVE or nutrition < WATCH_RESERVE:
				continue
			if int(state.player.inventory.water) < water_count or int(state.player.inventory.ration) < ration_count:
				return {"ok": false, "reason": "This watch needs %d carried water and %d prepared ration. Draw water or cook first, or choose ordinary rest." % [water_count, ration_count]}
			steps.append({"type": "rest", "duration": rest_duration})
			return {
				"ok": true, "reason": "", "steps": steps, "rest_duration": rest_duration,
				"duration": minute - int(state.minute) + rest_duration,
				"water_cost": water_count, "ration_cost": ration_count,
				"projected_hydration": hydration, "projected_nutrition": nutrition,
				"cost_text": "As each step starts: %d carried water + %d ration" % [water_count, ration_count],
				"outcome_text": "Prepare, then rest %d min · Targets at least 18%% food/water, not full recovery" % rest_duration
			}
	return {"ok": false, "reason": "No bounded preparation can support that watch. Choose a shorter rest."}

static func _nutrition_after(nutrition: int, minute: int, duration: int) -> int:
	var ticks: int = int((minute + duration) / 2) - int(minute / 2)
	return maxi(0, nutrition - ticks)

static func install_defaults(state: Dictionary) -> void:
	state.player.nutrition = INITIAL_NUTRITION
	state.player.inventory.raw_roots = 0
	state.world.roof_repaired = false
	state.world.cistern_water = INITIAL_CISTERN_WATER
	state.world.catchment_progress = 0
	state.world.roots_remaining = INITIAL_ROOT_STOCK

static func requirement_error(kind: String, state: Dictionary) -> String:
	var bag: Dictionary = state.player.inventory
	match kind:
		"repair_roof":
			if state.world.roof_repaired:
				return "The roof catchment is already repaired."
			if int(bag.scrap) < 3 or int(bag.reed) < 2:
				return "Repair needs 3 scrap and 2 reed bundles. Recover cargo and gather reeds first."
		"draw_water":
			if int(bag.water) >= World.CARRIED_WATER_DRAW_CAP:
				return "Your six-water carrying allowance is full. Use some before drawing more."
			if int(state.world.cistern_water) == 0:
				return "The cistern is empty. A repaired roof can replenish it during rain."
		"harvest":
			if int(state.world.roots_remaining) == 0:
				return "The accessible root patches are exhausted. Replenishment takes another day."
		"cook":
			if int(bag.raw_roots) < 2 or int(bag.reed) < 1:
				return "Cooking needs 2 raw roots and 1 reed bundle for fuel."
		"eat":
			if int(bag.ration) == 0:
				return "You have no prepared ration. Harvest roots and cook them at the gauge-house."
	return ""

static func preview_details(kind: String, state: Dictionary) -> Dictionary:
	var details: Dictionary = {"cost_text": "", "outcome_text": ""}
	match kind:
		"repair_roof":
			details.cost_text = "On completion: 3 fittings + 2 reed bundles"
			details.outcome_text = "Rain collection: 1 water / 90 min · Cistern holds 6"
		"draw_water":
			var amount: int = mini(3, mini(int(state.world.cistern_water), World.CARRIED_WATER_DRAW_CAP - int(state.player.inventory.water)))
			details.transfer_count = maxi(0, amount)
			details.cost_text = "On completion: %d cistern water" % details.transfer_count
			details.outcome_text = "Carry %d water · Draw %d of %d stored" % [int(state.player.inventory.water) + details.transfer_count, details.transfer_count, int(state.world.cistern_water)]
		"harvest":
			details.cost_text = "On completion: 1 accessible root patch"
			details.outcome_text = "2 raw roots · Cook before eating"
		"cook":
			details.cost_text = "At start: 2 raw roots + 1 reed bundle"
			details.outcome_text = "On completion: 2 prepared rations"
		"eat":
			details.cost_text = "At start: 1 ration"
			details.outcome_text = "On completion: up to +60% nutrition"
		"rest":
			details.cost_text = "Food and water needs continue"
			details.outcome_text = "Recover fatigue · Slow healing with high reserves and no bleeding"
		"forage":
			details.cost_text = "On completion: 1 reed patch"
			details.outcome_text = "2 reed bundles + 1 field dressing"
		"salvage":
			details.cost_text = "On completion: 1 finite survey crate"
			details.outcome_text = "3 fittings + 1 water + 1 dressing"
		"drink":
			details.cost_text = "At start: 1 carried water"
			details.outcome_text = "On completion: up to +30% hydration"
		"bandage":
			details.cost_text = "At start: 1 dressing"
			details.outcome_text = "On completion: bleeding stops; injury remains"
	return details

static func spend_at_start(kind: String, state: Dictionary) -> void:
	if kind == "cook":
		state.player.inventory.raw_roots -= 2
		state.player.inventory.reed -= 1
	elif kind == "eat":
		state.player.inventory.ration -= 1

static func complete(kind: String, state: Dictionary, plan: Dictionary) -> String:
	match kind:
		"repair_roof":
			state.player.inventory.scrap -= 3
			state.player.inventory.reed -= 2
			state.world.roof_repaired = true
			return "The gutter holds. Rain can now reach the protected cistern."
		"draw_water":
			## Amount is quoted before the job; rain during it does not silently change the transfer.
			var amount: int = int(plan.transfer_count)
			state.world.cistern_water -= amount
			state.player.inventory.water += amount
			return "Drew %d clean water from the cistern." % amount
		"harvest":
			state.world.roots_remaining -= 1
			state.player.inventory.raw_roots += 2
			return "Two firm roots lifted from an accessible patch. They still need cooking."
		"cook":
			state.player.inventory.ration += 2
			return "The reed fire has cooked two rations. The fuel and raw roots are spent."
		"eat":
			state.player.nutrition = mini(1000, int(state.player.nutrition) + 600)
	return ""

static func advance_minute(state: Dictionary, raining_override: int = -1) -> Array[String]:
	var events: Array[String] = []
	## This tick completes [minute-1, minute). Rain beginning at360 yields its first
	## complete rainy minute at361, and its first 90-minute collection at450.
	var minute: int = int(state.minute)
	## -1 retains the historical authored schedule. The real-time expedition
	## supplies its completed interval's authoritative weather observation.
	var raining: bool = World.is_raining(minute - 1) if raining_override < 0 else raining_override > 0
	if state.world.roof_repaired:
		if int(state.world.cistern_water) >= World.CISTERN_CAPACITY:
			state.world.catchment_progress = 0
		elif raining:
			state.world.catchment_progress += 1
			if int(state.world.catchment_progress) >= World.RAIN_MINUTES_PER_WATER:
				state.world.catchment_progress = 0
				state.world.cistern_water += 1
				events.append("The roof collected one clean water. Cistern: %d/%d." % [state.world.cistern_water, World.CISTERN_CAPACITY])
	if minute % World.DAY_MINUTES == 0 and int(state.world.roots_remaining) < World.ROOT_STOCK_CAPACITY:
		state.world.roots_remaining += 1
		events.append("Another root patch is accessible after the basin's daily cycle.")
	if raining_override < 0 and World.is_raining(minute) != World.is_raining(minute - 1):
		events.append("Rain begins across the basin." if World.is_raining(minute) else "The rain passes. Stored water remains finite.")
	return events
