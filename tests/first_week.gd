extends SceneTree
## A sustained provisioning experiment, not a claim of seven days of authored content.
## Policies use public commands only. No test writes simulation state or invents supplies.
## Run through tools/validate.py, or with -- --output=reports/local/first-week.json.

const Sim = preload("res://src/simulation/simulation.gd")
const Save = preload("res://src/persistence/save_store.gd")
const World = preload("res://src/content/world_definition.gd")
const TARGET_MINUTES := 7 * 1440
const CHECKPOINT_MINUTE := 3 * 1440
const MAX_COMMANDS := 600
const MAX_SUCCESS_COMMANDS := 280
const SAFE_WORK_DEPTH_MM := 120
const EXIT_MARGIN_MINUTES := 5

var checks: int = 0
var failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		printerr("FAIL: ", message)

static func _fingerprint(value: Dictionary) -> String:
	return JSON.stringify(value, "", true).sha256_text()

func _run() -> void:
	var scenarios: Array = []
	scenarios.append(_run_scenario("survey-first", 81733, true, false, 400))
	scenarios.append(_run_scenario("cargo-first", 29271, true, true, 470))
	scenarios.append(_run_scenario("neglected-roof", 81733, false, false, 400))
	_check(scenarios[0].opening != scenarios[1].opening, "Successful policies use different opening choices")
	_check(scenarios[0].trace_sha256 != scenarios[1].trace_sha256, "Successful policies are distinct command histories")
	var routine_manual: Dictionary = _run_scenario("routine-manual", 81733, true, false, 400, true, true)
	var routine_batched: Dictionary = _run_scenario("routine-batched", 81733, true, false, 400, true, false)
	_check(routine_manual.physical_state_sha256==routine_batched.physical_state_sha256, "Paired routine policies end with identical physical state, journal and RNG")
	_check(_fingerprint(routine_manual.accounting)==_fingerprint(routine_batched.accounting) and _fingerprint(routine_manual.primitive_counts)==_fingerprint(routine_batched.primitive_counts), "Batching preserves the exact resource budget and primitive work")
	_check(int(routine_batched.commands)<int(routine_manual.commands) and int(routine_batched.command_counts.get("prepare_watch",0))>0, "Bounded preparation measurably reduces committed intents")
	var comparison: Dictionary = {
		"manual": routine_manual, "batched": routine_batched,
		"commands_saved": int(routine_manual.commands)-int(routine_batched.commands),
		"identical_physical_state": routine_manual.physical_state_sha256==routine_batched.physical_state_sha256,
		"scope": "The same decisions and quoted primitive steps; only commitment grouping differs. Physical-state comparison excludes accepted-turn count."
	}
	var successful_policies: int = 0
	var demonstrated_counterfactuals: int = 0
	for scenario in scenarios:
		if scenario.repair_policy and scenario.outcome == "survived":
			successful_policies += 1
		elif not scenario.repair_policy and scenario.outcome == "expected_provision_failure":
			demonstrated_counterfactuals += 1
	var report: Dictionary = {
		"scenario": "witness-nine-first-week-v2", "engine": Engine.get_version_info().string,
		"content_id": World.CONTENT_ID, "target_minutes": TARGET_MINUTES,
		"checkpoint_target_minute": CHECKPOINT_MINUTE, "checks": checks,
		"failures": failures.duplicate(), "status": "passed" if failures.is_empty() else "failed",
		"successful_policies": successful_policies, "counterfactual_policies": demonstrated_counterfactuals,
		"horizon": "Stop at the first complete command boundary at or after seven days; report the actual bounded overshoot.",
		"scope": "Continuous simulation, bounded provisioning, public-command decisions, resource accounting and disk save/load continuation.",
		"limitations": "Scripted policies are not human playtests. Committed intents are not physical mouse clicks. This does not approve M1 art, hardware performance, long-term ecology or seven days of authored content.",
		"scenarios": scenarios, "routine_comparison": comparison
	}
	var output: String = ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--output="):
			output = argument.trim_prefix("--output=")
	if not output.is_empty():
		var directory: String = output.get_base_dir()
		if not directory.is_empty():
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
		var file := FileAccess.open(output, FileAccess.WRITE)
		if file == null:
			printerr("Could not write first-week report: ", output)
			quit(1)
			return
		file.store_string(JSON.stringify(report, "\t", true) + "\n")
		file.close()
	var displayed_scenarios: Array = scenarios.duplicate()
	displayed_scenarios.append_array([routine_manual, routine_batched])
	for scenario in displayed_scenarios:
		print("FIRST-WEEK POLICY: %s · %s · %d min · %d commands · water captured/drawn/drunk %d/%d/%d · harvests %d · continuation checks %d" % [
			scenario.name, scenario.outcome, scenario.elapsed_minutes, scenario.commands,
			scenario.accounting.water_captured, scenario.accounting.water_drawn,
			int(scenario.primitive_counts.get("drink", 0)), int(scenario.primitive_completed.get("harvest", 0)),
			scenario.continuation_commands])
	print("PREPARED WATCH COMPARISON: %d fewer intents; identical physical state %s" % [comparison.commands_saved, comparison.identical_physical_state])
	print("FIRST-WEEK TESTS: %d checks, %d failures" % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)

func _run_scenario(name: String, seed_value: int, repair: bool, cargo_first: bool, drink_threshold: int, use_watch: bool = false, manual_watch: bool = false) -> Dictionary:
	var simulation: RefCounted = Sim.new()
	simulation.new_game(seed_value)
	var initial: Dictionary = simulation.snapshot()
	var restored: RefCounted = null
	var checkpoint_minute: int = -1
	var continuation_commands: int = 0
	var opening: Array[String] = []
	if cargo_first:
		opening.assign(["salvage", "forage", "harvest", "forage", "survey"])
	else:
		opening.assign(["survey", "salvage", "forage", "forage", "harvest"])
	if repair:
		opening.append("repair_roof")
	var original_opening: Array = opening.duplicate()
	var trace: Array = []
	var counts: Dictionary = {}
	var completed: Dictionary = {}
	var primitive_counts: Dictionary = {}
	var primitive_completed: Dictionary = {}
	var pending_steps: Array = []
	var totals: Dictionary = {"water_drawn": 0, "water_captured": 0, "repaired_rain_minutes": 0, "rain_minutes_lost_to_capacity": 0, "roots_replenished": 0, "reeds_replenished": 0}
	var minimums: Dictionary = {"health": 1000, "warmth": 1000, "hydration": 1000, "nutrition": 1000}
	var interruptions: int = 0
	var tide_delays: int = 0
	var delay_minutes: int = 0
	var save_path: String = "user://first-week-%s.json" % name
	var outcome: String = "incomplete"
	while trace.size() < MAX_COMMANDS:
		var before: Dictionary = simulation.snapshot()
		if not before.player.alive:
			outcome = "dead"
			break
		if int(before.minute) >= TARGET_MINUTES and pending_steps.is_empty():
			outcome = "survived"
			break
		if not repair and int(before.player.hydration) < 120 and int(before.player.inventory.water) == 0 and int(before.world.cistern_water) == 0:
			outcome = "expected_provision_failure"
			break
		var choice: Dictionary
		if not pending_steps.is_empty():
			choice = _choice(pending_steps.pop_front(), "Commit the next quoted preparation step manually")
		else:
			choice = _choose_command(simulation, opening, drink_threshold, cargo_first, use_watch)
			if manual_watch and choice.command.type == "prepare_watch":
				var quoted: Dictionary = simulation.preview(choice.command)
				pending_steps = quoted.steps.duplicate(true)
				choice = _choice(pending_steps.pop_front(), "Commit the first quoted preparation step manually")
		var command: Dictionary = choice.command
		var preview: Dictionary = simulation.preview(command)
		_check(preview.ok, "%s: policy selected a valid %s command" % [name, command.type])
		if not preview.ok:
			outcome = "invalid_policy_command"
			break
		var result: Dictionary = simulation.dispatch(command)
		var after: Dictionary = simulation.snapshot()
		_check(result.ok and int(result.elapsed) > 0, "%s: accepted work advances time" % name)
		if not result.ok or int(result.elapsed) <= 0:
			outcome = "stalled"
			break
		var kind: String = command.type
		counts[kind] = int(counts.get(kind, 0)) + 1
		if result.interrupted:
			interruptions += 1
			pending_steps.clear()
		else:
			completed[kind] = int(completed.get(kind, 0)) + 1
			if not opening.is_empty() and kind == opening[0]:
				opening.pop_front()
		var physical_steps: Array = result.step_results if kind == "prepare_watch" else [{"command":command,"elapsed":result.elapsed,"interrupted":result.interrupted}]
		for step in physical_steps:
			var primitive: String = step.command.type
			primitive_counts[primitive] = int(primitive_counts.get(primitive,0)) + 1
			if not step.interrupted:
				primitive_completed[primitive] = int(primitive_completed.get(primitive,0)) + 1
		if choice.tide_delay:
			tide_delays += 1
			delay_minutes += int(result.elapsed)
		_account(name, before, after, command, preview, result, totals)
		_check_invariants(name, initial, after, primitive_counts, primitive_completed, totals)
		for stat in minimums:
			minimums[stat] = mini(int(minimums[stat]), int(after.player[stat]))
		trace.append({
			"minute_before": int(before.minute), "minute_after": int(after.minute),
			"command": command.duplicate(true), "choice": choice.reason,
			"interrupted": result.interrupted, "hydration": int(after.player.hydration),
			"nutrition": int(after.player.nutrition), "carried_water": int(after.player.inventory.water),
			"cistern_water": int(after.world.cistern_water), "rations": int(after.player.inventory.ration)
		})
		if restored != null:
			var replay_result: Dictionary = restored.dispatch(command)
			_check(_fingerprint(replay_result) == _fingerprint(result), "%s: restored command result matches uninterrupted run" % name)
			_check(_fingerprint(restored.snapshot()) == _fingerprint(after), "%s: restored full state and RNG match uninterrupted run" % name)
			continuation_commands += 1
		elif repair and int(after.minute) >= CHECKPOINT_MINUTE:
			var saved: Dictionary = Save.save(simulation, save_path)
			_check(saved.ok, "%s: day-three checkpoint is written and verified on disk" % name)
			restored = Sim.new()
			var loaded: Dictionary = Save.load_into(restored, save_path)
			_check(loaded.ok, "%s: day-three checkpoint reloads through normal persistence" % name)
			_check(_fingerprint(restored.snapshot()) == _fingerprint(after), "%s: checkpoint preserves the entire state" % name)
			checkpoint_minute = int(after.minute)
	var final_state: Dictionary = simulation.snapshot()
	if repair:
		_check(outcome == "survived" and final_state.player.alive, "%s: public-command policy survives seven days" % name)
		_check(int(final_state.minute) >= TARGET_MINUTES and int(final_state.minute) < TARGET_MINUTES + (368 if use_watch else 360), "%s: seven-day horizon has bounded command-boundary overshoot" % name)
		_check(int(completed.get("repair_roof", 0)) == 1 and final_state.world.roof_repaired, "%s: finite materials produce exactly one durable repair" % name)
		_check(int(totals.water_captured) > 0 and int(primitive_counts.get("eat", 0)) > 0 and int(completed.get("harvest", 0)) > 0, "%s: success actually uses renewable water and prepared food" % name)
		_check(checkpoint_minute >= CHECKPOINT_MINUTE and continuation_commands >= 20, "%s: substantial continuation follows the mid-run disk reload" % name)
		_check(trace.size() <= MAX_SUCCESS_COMMANDS, "%s: committed-intent burden remains below the declared regression ceiling" % name)
		_check(int(final_state.player.hydration) >= 120 and int(final_state.player.nutrition) >= 120, "%s: seven-day success retains usable condition, not only a positive life flag" % name)
	else:
		_check(outcome == "expected_provision_failure" and int(final_state.minute) < TARGET_MINUTES, "Neglecting repair exhausts clean-water provision before day seven")
		_check(not final_state.world.roof_repaired and int(totals.water_captured) == 0, "Neglected catchment creates no replacement water")
		_check(int(final_state.player.inventory.water) == 0 and int(final_state.world.cistern_water) == 0 and int(final_state.player.hydration) < 120, "Counterfactual failure is observable depletion and thirst")
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	var maintenance: int = 0
	var primitive_maintenance: int = 0
	for kind in ["drink", "eat", "draw_water", "harvest", "cook", "forage", "bandage"]:
		maintenance += int(counts.get(kind, 0))
		primitive_maintenance += int(primitive_counts.get(kind, 0))
	maintenance += int(counts.get("prepare_watch",0))
	var physical_state: Dictionary = final_state.duplicate(true)
	physical_state.erase("turn")
	return {
		"name": name, "seed": seed_value, "repair_policy": repair, "opening": original_opening,
		"drink_threshold": drink_threshold, "outcome": outcome, "elapsed_minutes": int(final_state.minute),
		"overshoot_minutes": maxi(0, int(final_state.minute) - TARGET_MINUTES), "commands": trace.size(),
		"command_counts": counts, "completed_counts": completed, "interruptions": interruptions,
		"primitive_counts": primitive_counts, "primitive_completed": primitive_completed,
		"routine_policy": use_watch, "manual_routine_steps": manual_watch,
		"maintenance_primitive_actions": primitive_maintenance,
		"maintenance_commands": maintenance, "maintenance_commands_per_day": maintenance * 1440.0 / maxi(1, int(final_state.minute)),
		"tide_delay_decisions": tide_delays, "tide_delay_minutes": delay_minutes,
		"checkpoint_minute": checkpoint_minute, "continuation_commands": continuation_commands,
		"minimum_conditions_at_command_boundaries": minimums, "accounting": totals,
		"final_player": final_state.player, "final_cistern": int(final_state.world.cistern_water),
		"final_root_stock": int(final_state.world.roots_remaining), "final_state_sha256": _fingerprint(final_state),
		"physical_state_sha256": _fingerprint(physical_state),
		"trace_sha256": JSON.stringify(trace, "", true).sha256_text(), "trace": trace
	}

func _choose_command(simulation: RefCounted, opening: Array[String], drink_threshold: int, harvest_first: bool, use_watch: bool = false) -> Dictionary:
	var state: Dictionary = simulation.snapshot()
	var bag: Dictionary = state.player.inventory
	if int(state.player.bleeding) > 0 and int(bag.dressing) > 0:
		return _choice({"type": "bandage"}, "Treat existing bleeding before work")
	if use_watch and opening.is_empty() and World.at_poi(state.player.cell,"shelter"):
		var watch: Dictionary = {"type":"prepare_watch","duration":360}
		if simulation.preview(watch).ok:
			return _choice(watch, "Use finite carried provisions for one bounded sheltered watch")
	if int(state.player.hydration) <= drink_threshold and int(bag.water) > 0:
		return _choice({"type": "drink"}, "Drink carried water before another long commitment")
	if int(state.player.nutrition) <= 400 and int(bag.ration) > 0:
		return _choice({"type": "eat"}, "Eat when the full ration benefit fits")
	if not opening.is_empty():
		return _pursue(simulation, opening[0], "Opening: %s" % opening[0])
	if int(bag.water) <= 2 and (int(state.world.cistern_water) >= 2 or (int(bag.water) == 0 and int(state.world.cistern_water) > 0)):
		return _pursue(simulation, "draw_water", "Batch a bounded transfer from stored rainwater")
	if int(bag.raw_roots) >= 2 and int(bag.reed) >= 1 and int(bag.ration) <= 1:
		return _pursue(simulation, "cook", "Prepare a two-ration batch with recorded fuel")
	var needs_roots: bool = int(bag.ration) + int(bag.raw_roots) <= 1 and int(state.world.roots_remaining) > 0
	var needs_reeds: bool = int(bag.reed) < 2 and int(state.world.reeds_remaining) > 0
	if harvest_first and needs_roots:
		return _pursue(simulation, "harvest", "Use an accessible root patch while the tide permits")
	if needs_reeds:
		return _pursue(simulation, "forage", "Keep limited reed fuel for the next cooking batch")
	if needs_roots:
		return _pursue(simulation, "harvest", "Use an accessible root patch while the tide permits")
	return _sheltered_pause(simulation, false, "Hold a long sheltered watch while resources and ecology advance")

func _pursue(simulation: RefCounted, kind: String, reason: String) -> Dictionary:
	var state: Dictionary = simulation.snapshot()
	var poi: String = Sim.ACTIONS[kind].poi
	if not poi.is_empty() and not World.at_poi(state.player.cell, poi):
		var movement: Dictionary = {"type": "move", "target": World.POIS[poi].cell.duplicate()}
		if _safe(simulation, movement, 0):
			return _choice(movement, "Travel: " + reason)
		return _sheltered_pause(simulation, true, "Defer exposed travel until a safer tide window")
	var command: Dictionary = {"type": kind}
	var margin: int = EXIT_MARGIN_MINUTES if kind in ["salvage", "forage", "harvest"] else 0
	if _safe(simulation, command, margin):
		return _choice(command, reason)
	return _sheltered_pause(simulation, true, "Defer exposed work and retain time to retreat")

func _safe(simulation: RefCounted, command: Dictionary, margin: int) -> bool:
	var plan: Dictionary = simulation.preview(command)
	if not plan.ok:
		return false
	var state: Dictionary = simulation.snapshot()
	var lowest: int = World.height_mm(state.player.cell)
	for cell in plan.path:
		lowest = mini(lowest, World.height_mm(cell))
	for offset in range(0, int(plan.duration) + margin + 1):
		if World.water_at(int(state.minute) + offset) - lowest > SAFE_WORK_DEPTH_MM:
			return false
	return true

func _sheltered_pause(simulation: RefCounted, tide_delay: bool, reason: String) -> Dictionary:
	var state: Dictionary = simulation.snapshot()
	if not World.at_poi(state.player.cell, "shelter"):
		## A retreat is always attempted through the public path preview. The policy
		## never teleports or refuses escape because the starting cell became wet.
		return _choice({"type": "move", "target": World.POIS.shelter.cell.duplicate()}, "Return to refuge: " + reason, tide_delay)
	var safe_minutes: int = mini(int(state.player.hydration) - 180, (int(state.player.nutrition) - 180) * 2)
	var duration: int = 30
	if not tide_delay:
		for candidate in [360, 120, 30]:
			if int(candidate) <= safe_minutes:
				duration = int(candidate)
				break
	return _choice({"type": "rest", "duration": duration}, reason, tide_delay)

static func _choice(command: Dictionary, reason: String, tide_delay: bool = false) -> Dictionary:
	return {"command": command, "reason": reason, "tide_delay": tide_delay}

func _account(name: String, before: Dictionary, after: Dictionary, command: Dictionary, plan: Dictionary, result: Dictionary, totals: Dictionary) -> void:
	var done: bool = not result.interrupted
	var kind: String = command.type
	var drawn: int = int(plan.get("transfer_count", 0)) if kind == "draw_water" and done else 0
	if kind == "draw_water":
		_check(int(after.player.inventory.water) - int(before.player.inventory.water) == drawn, "%s: drawing transfers exactly the quoted amount, only on completion" % name)
	var rainy_minutes: int = 0
	if before.world.roof_repaired:
		for minute in range(int(before.minute), int(after.minute)):
			if World.is_raining(minute):
				rainy_minutes += 1
	## No action withdraws cistern water before completion. This closed-form bound
	## independently checks minute scheduling and conservation without calling the
	## provisioning update function or reproducing its per-minute mutation loop.
	var available_capacity: int = World.CISTERN_CAPACITY - int(before.world.cistern_water)
	var collected_credit: int = int(before.world.catchment_progress) + rainy_minutes
	var expected_capture: int = mini(available_capacity, int(collected_credit / World.RAIN_MINUTES_PER_WATER)) if before.world.roof_repaired else 0
	var actual_capture: int = int(after.world.cistern_water) - int(before.world.cistern_water) + drawn
	_check(actual_capture == expected_capture, "%s: collected water agrees with elapsed rain, prior progress and physical capacity" % name)
	var full_before_draw: bool = int(before.world.cistern_water) + expected_capture == World.CISTERN_CAPACITY
	var expected_progress: int = 0 if full_before_draw or not before.world.roof_repaired else collected_credit % World.RAIN_MINUTES_PER_WATER
	_check(int(after.world.catchment_progress) == expected_progress, "%s: partial collection and overflow agree with bounded storage" % name)
	var root_boundaries: int = int(int(after.minute) / World.DAY_MINUTES) - int(int(before.minute) / World.DAY_MINUTES)
	var expected_roots: int = mini(World.ROOT_STOCK_CAPACITY - int(before.world.roots_remaining), root_boundaries)
	var reed_boundaries: int = int(int(after.minute) / World.TIDE_PERIOD) - int(int(before.minute) / World.TIDE_PERIOD)
	var expected_reeds: int = mini(4 - int(before.world.reeds_remaining), reed_boundaries)
	_check(int(after.world.roots_remaining) == int(before.world.roots_remaining) + expected_roots - (1 if kind == "harvest" and done else 0), "%s: root patch renewal follows crossed day boundaries and stock capacity" % name)
	_check(int(after.world.reeds_remaining) == int(before.world.reeds_remaining) + expected_reeds - (1 if kind == "forage" and done else 0), "%s: reed renewal follows crossed tide boundaries and stock capacity" % name)
	totals.water_drawn += drawn
	totals.water_captured += actual_capture
	totals.repaired_rain_minutes += rainy_minutes
	totals.rain_minutes_lost_to_capacity += collected_credit - expected_capture * World.RAIN_MINUTES_PER_WATER - expected_progress
	totals.roots_replenished += expected_roots
	totals.reeds_replenished += expected_reeds

func _check_invariants(name: String, initial: Dictionary, state: Dictionary, counts: Dictionary, completed: Dictionary, totals: Dictionary) -> void:
	var bag: Dictionary = state.player.inventory
	var original: Dictionary = initial.player.inventory
	var salvage: int = int(completed.get("salvage", 0))
	var repair: int = int(completed.get("repair_roof", 0))
	var forage: int = int(completed.get("forage", 0))
	var harvested: int = int(completed.get("harvest", 0))
	var cooks_started: int = int(counts.get("cook", 0))
	_check(salvage <= 1 and repair <= 1, "%s: finite cargo and repair are not repeatable rewards" % name)
	_check(int(bag.water) == int(original.water) + salvage + int(totals.water_drawn) - int(counts.get("drink", 0)), "%s: carried water is conserved" % name)
	_check(int(state.world.cistern_water) == int(initial.world.cistern_water) + int(totals.water_captured) - int(totals.water_drawn), "%s: cistern transfers conserve stored water" % name)
	_check(int(totals.water_captured) >= 0 and int(totals.water_captured) <= int(totals.repaired_rain_minutes) / World.RAIN_MINUTES_PER_WATER, "%s: captured water has enough repaired rainy time behind it" % name)
	_check(int(bag.scrap) == int(original.scrap) + 3 * salvage - 3 * repair, "%s: repair consumes the finite recovered fittings" % name)
	_check(int(bag.reed) == int(original.reed) + 2 * forage - 2 * repair - cooks_started, "%s: reed repair/fuel costs are conserved" % name)
	_check(int(bag.raw_roots) == int(original.raw_roots) + 2 * harvested - 2 * cooks_started, "%s: raw roots are conserved" % name)
	_check(int(bag.ration) == int(original.ration) + 2 * int(completed.get("cook", 0)) - int(counts.get("eat", 0)), "%s: edible food exists only after completed cooking" % name)
	_check(int(bag.dressing) == int(original.dressing) + salvage + forage - int(counts.get("bandage", 0)), "%s: dressing stock is conserved" % name)
	_check(int(totals.roots_replenished) >= 0 and int(totals.roots_replenished) <= int(state.minute) / World.DAY_MINUTES, "%s: root access cannot replenish faster than the daily limit" % name)
	_check(int(state.world.roots_remaining) == int(initial.world.roots_remaining) + int(totals.roots_replenished) - harvested, "%s: harvested patch stock is conserved" % name)
	_check(int(state.world.reeds_remaining) == int(initial.world.reeds_remaining) + int(totals.reeds_replenished) - forage, "%s: cut reed stock is conserved" % name)
	_check(int(state.world.cistern_water) >= 0 and int(state.world.cistern_water) <= World.CISTERN_CAPACITY and int(bag.water) >= 0 and int(bag.water) <= World.CARRIED_WATER_DRAW_CAP, "%s: water storage stays bounded" % name)
	_check(int(state.world.roots_remaining) >= 0 and int(state.world.roots_remaining) <= World.ROOT_STOCK_CAPACITY, "%s: root storage stays bounded" % name)
	_check(int(state.world.catchment_progress) >= 0 and int(state.world.catchment_progress) < World.RAIN_MINUTES_PER_WATER, "%s: partial rain collection stays bounded" % name)
	if int(state.world.cistern_water) == World.CISTERN_CAPACITY or not state.world.roof_repaired:
		_check(int(state.world.catchment_progress) == 0, "%s: a full or broken collector cannot bank hidden overflow" % name)
