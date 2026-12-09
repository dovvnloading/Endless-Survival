extends SceneTree
## A complete public-input field circuit, starting with ordinary new-game stores.
## No teleport, fixture inventory, invulnerability, or skipped work time. This
## proves one automated provisioning policy, not human balance or engagement.
const Expedition = preload("res://src/simulation/expedition.gd")
const World = preload("res://src/content/expedition_world.gd")
const Atlas = preload("res://src/content/expedition_atlas.gd")
const Store = preload("res://src/persistence/expedition_store.gd")
var sim = Expedition.new()
var checks := 0
var failures: Array[String] = []
var records: Array[Dictionary] = []
var fixed_steps := 0
var distance_m := 0.0
var lowest_health := 1000
var work_counts: Dictionary = {}

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	sim.new_game(81733)
	var initial: Dictionary = sim.snapshot()
	_check(_route(3), "Reach the quarry from the ordinary opening")
	_check(_work("recover_cache", "quarry"), "Recover finite starting repair materials at Old Quarry")
	_check(_work("survey_landmark", "quarry"), "Record the old quarry evidence")
	_check(_route(16), "Follow the haul road to the first waystation")
	_visit_camp("basalt_waystation", true)
	_district_loop("basalt", 17, 18, 19)
	_check(_route(23), "Cross the western ridge road into the Ash Uplands")
	_visit_camp("ash_waystation", true)
	_district_loop("ash", 5, 6, 7)
	_check(_route(20), "Traverse the northern road into Glasswash")
	_visit_camp("glass_waystation", true)
	_district_loop("glass", 9, 10, 11)
	_check(_route(21), "Follow the eastern high road into the Reed Sea")
	_visit_camp("reed_waystation", true)
	_district_loop("reed", 13, 14, 15)
	_check(_route(12, true), "Return to White Saltmarsh along the embankments")
	_check(_work("survey_landmark", "marsh"), "Record the returning saltmarsh observation")
	_check(_route(2, true), "Return through the original southern shelf")
	_check(_walk(Vector2(2, -2)), "Walk up to the Witness Nine sounding mast")
	_check(_work("file_report", "mast"), "File the complete basin survey through ordinary timed work")
	_check(bool(sim.state.fieldwork.report_filed) and bool(sim.state.player.alive), "The complete circuit ends alive with its report filed")
	_check(int(sim.exploration_objectives().completed) == int(sim.exploration_objectives().total), "All commission objectives have actual persistent completion")
	for id in Atlas.WAYSTATIONS:
		_check(bool(sim.state.fieldwork.camps[id].repaired), id + " retains its restored infrastructure after leaving the district")
	var final_save: Dictionary = Store.encode(sim.snapshot())
	_check(bool(final_save.ok), "The completed circuit is valid in the current portable format")
	var report := {"status": "passed" if failures.is_empty() else "failed", "checks": checks, "failures": failures,
		"seed": 81733, "fixed_steps": fixed_steps, "distance_m": distance_m, "elapsed_world_minutes": sim.state.minute,
		"active_real_minutes_at_20hz": float(fixed_steps) / 1200.0, "lowest_health": lowest_health,
		"initial_inventory": initial.player.inventory, "final_player": sim.state.player, "fieldwork": sim.state.fieldwork,
		"work_counts": work_counts, "checkpoints": records,
		"scope": "One automated public-step and public-action survival policy from unmodified new-game resources. Includes real elapsed survival, weather and validated save checkpoints; any interruption fails this policy. Interrupted-job behavior is exercised separately by the fieldwork suite. Not a human playtest or performance result."}
	var file := FileAccess.open("res://reports/local/expedition-journey.json", FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(report, "\t", true))
		file.close()
	else: _check(false, "Journey evidence can be written")
	print("EXPEDITION JOURNEY: %d checks, %d failures" % [checks, failures.size()])
	for failure in failures: print("FAIL: " + failure)
	quit(0 if failures.is_empty() else 1)

func _district_loop(district: String, to_cache: int, to_survey: int, to_camp: int) -> void:
	if not failures.is_empty(): return
	_check(_route(to_cache), "Reach the " + district + " field cache by walking")
	_check(_work("recover_cache", district + "_cache"), "Recover the finite " + district + " field cache")
	_check(_route(to_survey), "Walk to the outer " + district + " benchmark")
	var site: String = str(Atlas.ROUTE_INFO[to_survey].to)
	_check(_work("survey_landmark", site), "Complete the outer observation at " + site)
	_check(_route(to_camp), "Return by the distinct " + district + " circuit")
	_visit_camp(district + "_waystation", false)

func _visit_camp(id: String, needs_repair: bool) -> void:
	if not failures.is_empty(): return
	if needs_repair:
		_check(_work("repair_camp", id), "Restore " + id + " with legitimately recovered materials")
	for cycle in range(16):
		if not failures.is_empty() or not sim.state.player.alive: break
		_maintain()
		if int(sim.state.player.inventory.water) < 5 and sim.preview_action("draw_water", 0, id).ok:
			_check(_work("draw_water", id), "Transfer finite water at " + id)
		if int(sim.state.player.fatigue) <= 180 and int(sim.state.player.warmth) >= 900 and int(sim.state.exploration.wetness) <= 100: break
		_check(_work("rest", id, 30), "Recover during an ordinary sheltered watch at " + id)
	_check(int(sim.state.player.fatigue) <= 180 and int(sim.state.player.warmth) >= 900, "Leave " + id + " warm and rested")
	var snapshot: Dictionary = sim.snapshot()
	var encoded: Dictionary = Store.encode(snapshot)
	_check(bool(encoded.ok), "Checkpoint at " + id + " encodes")
	if encoded.ok:
		var restored: Dictionary = Store.restore_text(sim, encoded.text)
		_check(bool(restored.ok) and sim.snapshot() == snapshot, "Checkpoint at " + id + " restores without changing the world")
	records.append({"site": id, "minute": sim.state.minute, "position_mm": [sim.state.exploration.x_mm, sim.state.exploration.z_mm], "player": sim.state.player.duplicate(true)})
	print("JOURNEY CHECKPOINT: %s minute %d health %d" % [id, sim.state.minute, sim.state.player.health])

func _route(index: int, reverse: bool = false) -> bool:
	if not failures.is_empty(): return false
	var route: Array = World.ROUTES[index].duplicate(true)
	if reverse: route.reverse()
	for anchor in route:
		if not _walk(Vector2(anchor[0], anchor[1])): return false
	return true

func _walk(target: Vector2) -> bool:
	if not failures.is_empty(): return false
	for attempt in range(12000):
		if not sim.state.player.alive: return false
		if fixed_steps % 40 == 0 and not _maintain(): return false
		var current: Vector3 = sim.position_m()
		var remaining := target - Vector2(current.x, current.z)
		if remaining.length() <= 0.22: return true
		var result: Dictionary = sim.step(remaining.normalized(), false)
		fixed_steps += 1
		lowest_health = mini(lowest_health, int(sim.state.player.health))
		if not bool(result.moved):
			failures.append("Blocked during public journey at %s toward %s (minute %d)." % [str(sim.position_m()), str(target), sim.state.minute])
			return false
		distance_m += Vector2(sim.position_m().x - current.x, sim.position_m().z - current.z).length()
	return false

func _maintain() -> bool:
	if int(sim.state.player.bleeding) > 0 and not _work("bandage"): return false
	if int(sim.state.player.hydration) < 500 and not _work("drink"): return false
	if int(sim.state.player.nutrition) < 400 and not _work("eat"): return false
	return true

func _work(kind: String, site: String = "", duration: int = 0) -> bool:
	if not failures.is_empty(): return false
	var accepted: Dictionary = sim.start_action(kind, duration, site)
	if not accepted.ok:
		failures.append("Journey action %s at %s rejected: %s" % [kind, site, accepted.reason])
		return false
	work_counts[kind] = int(work_counts.get(kind, 0)) + 1
	while not sim.state.exploration.job.is_empty():
		var result: Dictionary = sim.step()
		fixed_steps += 1
		lowest_health = mini(lowest_health, int(sim.state.player.health))
		if bool(result.get("interrupted", false)) or not bool(result.ok):
			failures.append("Journey action %s interrupted: %s" % [kind, result.get("reason", "")])
			return false
	return bool(sim.state.player.alive)

func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition: failures.append(message)
