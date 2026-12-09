extends SceneTree
## Behavioral evidence for the real-time authority. Fixtures below deliberately
## isolate rules; they are not claimed human playtests or runtime state grants.
const Expedition = preload("res://src/simulation/expedition.gd")
const Save = preload("res://src/persistence/expedition_store.gd")
const LegacySave = preload("res://src/persistence/save_store.gd")
const Legacy = preload("res://src/simulation/simulation.gd")
const Region = preload("res://src/content/expedition_world.gd")
const World = preload("res://src/content/world_definition.gd")
const Weather = preload("res://src/simulation/weather.gd")
var checks := 0
var failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func _fresh(seed_value: int = 81733) -> RefCounted:
	var sim := Expedition.new()
	sim.new_game(seed_value)
	return sim

func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		printerr("FAIL: ", message)

func _fingerprint(sim: RefCounted) -> String:
	return JSON.stringify(sim.snapshot(), "", true)

func _ticks(sim: RefCounted, count: int, direction: Vector2 = Vector2.ZERO, sprint: bool = false) -> void:
	for index in range(count):
		sim.step(direction, sprint)

func _place(sim: RefCounted, x: float, z: float) -> void:
	sim.state.exploration.x_mm = int(round(x * 1000.0))
	sim.state.exploration.z_mm = int(round(z * 1000.0))
	sim.state.player.cell = [int(round(x / 2.0)), int(round(z / 2.0))]

func _set_minute(sim: RefCounted, minute: int) -> void:
	sim.state.minute = minute
	sim.state.world.brine_mm = World.water_at(minute)

func _run() -> void:
	_test_clock_and_input()
	_test_render_partition()
	_test_continuous_movement()
	_test_tasks()
	_test_mobile_consumption()
	_test_weather_and_exposure()
	_test_persistence()
	_test_invalid_snapshots()
	_test_finite_provision_loop()
	print("EXPEDITION TESTS: %d checks, %d failures" % [checks, failures.size()])
	var output := "res://reports/local/expedition-tests.json"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--output="):
			output = arg.trim_prefix("--output=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output.get_base_dir()))
	var file := FileAccess.open(output, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"status": "passed" if failures.is_empty() else "failed", "checks": checks, "failures": failures, "tick_hz": 20, "ticks_per_world_minute": 40, "renderer": "headless", "human_playtest": false}, "\t", true))
		file.close()
	else:
		_check(false, "Real-time test report can be written")
	quit(0 if failures.is_empty() else 1)

func _test_clock_and_input() -> void:
	var sim := _fresh()
	var before: String = _fingerprint(sim)
	_check(not sim.dispatch({"type": "wait", "duration": 60}).ok, "Synchronous legacy dispatch cannot advance an expedition")
	_check(not sim.step(Vector2(NAN, 0)).ok, "Non-finite movement input is rejected")
	_check(_fingerprint(sim) == before, "Invalid movement and legacy dispatch preserve complete state")
	_check(not sim.start_action("salvage").ok, "Distant salvage rejects")
	_check(not sim.start_action("unknown").ok, "Unknown field work rejects")
	_check(not sim.start_action("rest", 999).ok, "Invalid rest rejects")
	_check(_fingerprint(sim) == before, "Rejected work has no time, inventory, RNG or journal side effects")
	_ticks(sim, 39)
	_check(sim.state.minute == 0 and sim.state.exploration.tick == 39, "Subminute time persists before the minute boundary")
	_check(sim.state.player.hydration == 820, "Physiology resolves only a completed minute")
	sim.step()
	_check(sim.state.minute == 1 and sim.state.exploration.tick == 0 and sim.state.player.hydration == 819, "Idle play advances world time and needs automatically")
	_ticks(sim, 14 * 40)
	_check(sim.state.rng_state != sim.state.seed, "Wildlife evolves during idle play")
	_check(sim.state.world.brine_mm == World.water_at(15), "Autonomous tide matches the authoritative clock")
	var snapshot: Dictionary = sim.snapshot()
	snapshot.exploration.x_mm = 100
	_check(sim.state.exploration.x_mm == -4000, "Snapshots do not alias fine position")
	_check(Save.encode(sim.snapshot()).ok, "Ordinary idle state satisfies schema 3")

func _test_render_partition() -> void:
	var reference := _fresh(91)
	for tick in range(240):
		reference.step(_scripted_direction(tick), tick < 30)
	for fps in [30, 60, 144]:
		var sim := _fresh(91)
		var accumulator := 0.0
		var delivered := 0
		for frame in range(fps * 12):
			accumulator += 1.0 / float(fps)
			while accumulator + 0.00000001 >= Expedition.TICK_SECONDS:
				sim.step(_scripted_direction(delivered), delivered < 30)
				delivered += 1
				accumulator -= Expedition.TICK_SECONDS
		_check(delivered == 240, "%d Hz frame delivery produces 240 fixed ticks" % fps)
		_check(_fingerprint(sim) == _fingerprint(reference), "%d Hz delivery preserves complete deterministic state" % fps)
	var paused := _fresh()
	var before: String = _fingerprint(paused)
	for ignored_frame in range(100):
		paused.snapshot()
		paused.weather()
		paused.preview_action("drink")
	_check(_fingerprint(paused) == before, "A paused driver may inspect state without advancing time or RNG")

func _scripted_direction(tick: int) -> Vector2:
	if tick < 30:
		return Vector2.LEFT
	if tick < 55:
		return Vector2(0, 1)
	if tick < 85:
		return Vector2(1, -1)
	return Vector2.ZERO

func _test_continuous_movement() -> void:
	var cardinal := _fresh()
	var diagonal := _fresh()
	var clipped := _fresh()
	var start: Vector3 = cardinal.position_m()
	_ticks(cardinal, 20, Vector2.RIGHT)
	_ticks(diagonal, 20, Vector2(1, 1))
	_ticks(clipped, 20, Vector2(100, 0))
	var cardinal_distance: float = Vector2(cardinal.position_m().x - start.x, cardinal.position_m().z - start.z).length()
	var diagonal_distance: float = Vector2(diagonal.position_m().x - start.x, diagonal.position_m().z - start.z).length()
	_check(absf(cardinal_distance - 3.6) < 0.005, "Walking advances continuously at 3.6 metres per real second")
	_check(diagonal_distance <= cardinal_distance + 0.01 and absf(diagonal_distance - cardinal_distance) < 0.02, "Diagonal input has normalized speed")
	_check(clipped.position_m().is_equal_approx(cardinal.position_m()), "Oversized input cannot increase speed")
	_check(cardinal.state.player.cell != World.START_CELL and cardinal.state.minute == 0, "Subcell traversal updates position before any whole-minute boundary")
	var blocked := _fresh()
	_place(blocked, -8, -2)
	_ticks(blocked, 50, Vector2(0, -1))
	_check(blocked.position_m().z > -2.6 and Region.can_stand(blocked.state.exploration.x_mm, blocked.state.exploration.z_mm), "Swept capsule cannot enter the gauge-house")
	_check(not Region.can_step(Vector2(-8, -2), Vector2(-8, -6), -150), "Long teleport requests cannot bypass swept traversal")
	_check(not Region.can_stand(roundi(Region.BOUND * 1000.0), 0), "Player radius cannot cross the authored world boundary")
	_check(not Region.can_step(Vector2(10, 12), Vector2(10.18, 12), 1350), "Deep brine blocks movement farther into the channel")
	_check(not Region.at_site(Vector3(-8, 2, -9), "shelter", 12.0), "Work reach cannot pass through the sealed building")
	var runner := _fresh()
	_ticks(runner, 20, Vector2.RIGHT, true)
	_check(runner.position_m().x > cardinal.position_m().x and runner.state.exploration.stamina < 1000, "Sprinting costs stamina and moves faster")
	var drained: int = int(runner.state.exploration.stamina)
	_ticks(runner, 10)
	_check(int(runner.state.exploration.stamina) > drained, "Stamina recovers while resting from movement")
	_check(absf(runner.position_m().y - Region.height_m(runner.position_m().x, runner.position_m().z)) < 0.0001, "Foot height comes from the shared rendered triangle field")
	var crossing := _fresh()
	_set_minute(crossing, 80)
	_ticks(crossing, 20, Vector2(0, -1))
	_check(crossing._depth_mm() <= 0 and crossing.state.exploration.max_depth_mm > 0, "Leaving shallow brine retains the wet part of the traversed minute")
	var wet_save: Dictionary = Save.encode(crossing.snapshot())
	_check(wet_save.ok, "A wet crossing with pending exposure is a valid midminute save")
	var wet_copy := _fresh()
	if wet_save.ok:
		Save.restore_text(wet_copy, wet_save.text)
		_ticks(crossing, 20)
		_ticks(wet_copy, 20)
		_check(_fingerprint(crossing) == _fingerprint(wet_copy) and crossing.state.player.warmth == 791, "Reloading on a dry bank cannot erase the prior wet-crossing exposure")

func _test_tasks() -> void:
	var sim := _fresh()
	var water: int = int(sim.state.player.inventory.water)
	_check(sim.start_action("drink").ok, "Carried drink begins without advancing the clock")
	_check(sim.state.minute == 0 and sim.state.player.inventory.water == water - 1, "Consumable is spent once at task start")
	var started: String = _fingerprint(sim)
	_check(not sim.start_action("eat").ok and _fingerprint(sim) == started, "A second simultaneous action rejects atomically")
	_ticks(sim, 50)
	_check(sim.job_progress() > 0.5 and sim.state.player.hydration == 819, "Work progresses over real ticks and grants no early reward")
	var hydrated_before: int = int(sim.state.player.hydration)
	var cancel_result: Dictionary = sim.cancel_action()
	_check(sim.state.exploration.job.is_empty() and sim.state.player.inventory.water == water - 1, "Explicit cancellation stops consumption without refunding spent water")
	_check(cancel_result.ok and not cancel_result.reason.is_empty(), "Explicit consumption cancellation reports its outcome")
	_check(sim.state.player.hydration == hydrated_before, "Cancelled drink grants no completion hydration")
	_check(sim.start_action("drink").ok, "Another carried drink remains possible")
	_ticks(sim, 80)
	_check(sim.state.exploration.job.is_empty() and sim.state.player.hydration == 1000, "Completed drink rewards only at the final tick")
	_check(sim.state.player.inventory.water == 0, "Completed action does not spend its item twice")
	var partial := _fresh()
	_ticks(partial, 17)
	partial.start_action("drink")
	_ticks(partial, 79)
	_check(not partial.state.exploration.job.is_empty() and partial.state.exploration.job.elapsed_ticks == 79, "A job started midminute retains its own full duration")
	var completion: Dictionary = partial.step()
	_check(completion.completed and not completion.interrupted and partial.state.minute == 2 and partial.state.exploration.tick == 17, "Midminute work finishes after exactly its own ticks, independent of global minute boundaries")
	_check(Save.encode(partial.snapshot()).ok, "Midminute completion leaves a valid snapshot with its exposure history")
	var rest_boundary := _fresh()
	_place(rest_boundary, -8, -2)
	_ticks(rest_boundary, 39)
	rest_boundary.start_action("rest", 30)
	rest_boundary.step()
	var rest_checkpoint: Dictionary = Save.encode(rest_boundary.snapshot())
	var restored_rest := _fresh()
	_check(rest_checkpoint.ok and Save.restore_text(restored_rest, rest_checkpoint.text).ok, "Rest starting at tick39 saves after its first elapsed tick")
	_ticks(rest_boundary, 1198)
	_ticks(restored_rest, 1198)
	_check(not rest_boundary.state.exploration.job.is_empty() and rest_boundary.state.exploration.job.elapsed_ticks == 1199, "Rest cannot finish one tick early across a global minute boundary")
	rest_boundary.step()
	restored_rest.step()
	_check(_fingerprint(rest_boundary) == _fingerprint(restored_rest), "A restored boundary-started rest continues with exactly the same consequences")
	_check(rest_boundary.state.exploration.job.is_empty() and rest_boundary.state.minute == 30 and rest_boundary.state.exploration.tick == 39 and rest_boundary.state.player.fatigue == 122, "Exact30-minute rest conservatively credits29 whole recovery minutes at a fractional start")
	var salvage := _fresh()
	_place(salvage, 8, 8)
	_check(salvage.start_action("salvage").ok, "Nearby cargo can be recovered")
	_ticks(salvage, 799)
	_check(not salvage.state.world.cargo_salvaged and salvage.state.player.inventory.scrap == 0, "Last unfinished salvage tick still grants nothing")
	salvage.step()
	_check(salvage.state.world.cargo_salvaged and salvage.state.player.inventory.scrap == 3, "Completed cargo yields its finite contents")
	var after: String = _fingerprint(salvage)
	_check(not salvage.start_action("salvage").ok and _fingerprint(salvage) == after, "Depleted cargo cannot be duplicated")
	var flood := _fresh()
	_place(flood, 8, 8)
	_set_minute(flood, 30)
	if flood.start_action("salvage").ok:
		_ticks(flood, 800)
		_check(not flood.state.world.cargo_salvaged and flood.state.player.inventory.scrap == 0 and flood.state.exploration.job.is_empty(), "Rising water interrupts exposed work before any cargo reward")
	else:
		_check(flood._depth_mm() > 120, "Flooded salvage rejects before spending time")
	var rest := _fresh()
	_place(rest, -8, -2)
	rest.state.player.hydration = 121
	_check(rest.start_action("rest", 30).ok, "A rest with known needs risk is an explicit choice")
	_ticks(rest, 80)
	_check(rest.state.player.hydration == 119 and rest.state.exploration.job.is_empty(), "Urgent thirst interrupts rest at its crossing minute")

func _test_mobile_consumption() -> void:
	## A bounded out-and-back trail keeps the fixture on ordinary dry ground.
	## Compare it with independent walking and save mid-stride, not just idle use.
	for kind in ["drink", "eat"]:
		var sim := _fresh()
		var walking := _fresh()
		var restored := _fresh()
		for subject in [sim, walking]:
			subject.state.player.hydration = 400
			subject.state.player.nutrition = 400
			_ticks(subject, 17)
		var item: String = "water" if kind == "drink" else "ration"
		var initial_stock: int = int(sim.state.player.inventory[item])
		var duration: int = int(sim.preview_action(kind).duration_ticks)
		_check(sim.start_action(kind).ok, "%s starts while prepared to travel" % kind)
		var saved_ok := false
		for tick in range(duration - 1):
			var direction: Vector2 = Vector2.RIGHT if tick % 40 < 20 else Vector2.LEFT
			sim.step(direction, true)
			walking.step(direction, false)
			if tick == 23:
				var saved: Dictionary = Save.encode(sim.snapshot())
				saved_ok = saved.ok and Save.restore_text(restored, saved.text).ok
			elif tick > 23 and saved_ok:
				restored.step(direction, true)
		_check(saved_ok, "%s saves and restores partway through moving consumption" % kind)
		_check(not sim.state.exploration.job.is_empty() and int(sim.state.exploration.job.elapsed_ticks) == duration - 1,
			"%s continues walking without cancellation or early completion" % kind)
		_check(sim.position_m() == walking.position_m() and sim.state.exploration.stamina == walking.state.exploration.stamina,
			"%s with held sprint follows ordinary walking speed and stamina" % kind)
		_check(sim.state.player.hydration == walking.state.player.hydration and sim.state.player.nutrition == walking.state.player.nutrition,
			"%s charges moving survival needs and grants no reward before its final tick" % kind)
		var last_direction: Vector2 = Vector2.RIGHT if (duration - 1) % 40 < 20 else Vector2.LEFT
		var completed: Dictionary = sim.step(last_direction, true)
		walking.step(last_direction, false)
		if saved_ok:
			restored.step(last_direction, true)
		_check(completed.completed and not completed.interrupted and sim.state.exploration.job.is_empty(),
			"%s completes on its exact tick while moving" % kind)
		_check(sim.position_m() == walking.position_m(), "%s completion tick remains at walking speed" % kind)
		_check(int(sim.state.player.inventory[item]) == initial_stock - 1, "%s spends its carried supply exactly once" % kind)
		var condition: String = "hydration" if kind == "drink" else "nutrition"
		_check(int(sim.state.player[condition]) > int(walking.state.player[condition]), "%s grants its completion effect after moving" % kind)
		_check(saved_ok and _fingerprint(sim) == _fingerprint(restored), "%s moving continuation is identical after restore" % kind)
		var stamina: int = int(sim.state.exploration.stamina)
		var before: Vector3 = sim.position_m()
		sim.step(Vector2.RIGHT, true)
		_check(absf(sim.position_m().x - before.x - 0.285) < 0.001 and int(sim.state.exploration.stamina) == stamina - 4,
			"%s releases held sprint immediately after completion" % kind)
	var treatment := _fresh()
	treatment.state.player.bleeding = 1
	var dressings: int = int(treatment.state.player.inventory.dressing)
	_check(treatment.start_action("bandage").ok, "Stationary wound treatment remains available")
	_ticks(treatment, 12)
	var interrupted: Dictionary = treatment.step(Vector2.RIGHT)
	_check(interrupted.interrupted and not interrupted.completed and not interrupted.reason.is_empty(),
		"Movement still interrupts stationary treatment with explicit feedback")
	_check(treatment.state.exploration.job.is_empty() and int(treatment.state.player.bleeding) == 1
		and int(treatment.state.player.inventory.dressing) == dressings - 1,
		"Interrupted treatment withholds its reward and retains its spent dressing")
	var work := _fresh()
	_place(work, 8, 8)
	_check(work.start_action("salvage").ok, "Stationary salvage starts at its physical site")
	_ticks(work, 12)
	var abandoned: Dictionary = work.step(Vector2.LEFT)
	_check(abandoned.interrupted and work.state.exploration.job.is_empty() and not work.state.world.cargo_salvaged,
		"Walking away from a site still cancels unfinished physical work without reward")
	var wading := _fresh()
	_set_minute(wading, 20)
	_check(wading.start_action("drink").ok, "A moving drink can start on dry ground before approaching the brine")
	_ticks(wading, 75, Vector2.RIGHT)
	_check(not wading.state.exploration.job.is_empty(), "Consumption remains active on the approach to unsafe footing")
	var hydration_before: int = int(wading.state.player.hydration)
	var flooded: Dictionary = wading.step(Vector2.RIGHT)
	_check(flooded.interrupted and not flooded.completed and wading._depth_mm() > 180,
		"Entering deep brine interrupts moving consumption before any completion reward")
	_check(wading.state.player.hydration == hydration_before and wading.state.player.inventory.water == 1,
		"An interrupted moving drink retains its spent supply and withholds hydration")
	_check(Save.encode(wading.snapshot()).ok, "Water interruption preserves a valid saved exposure record")

func _test_weather_and_exposure() -> void:
	var kinds: Dictionary = {}
	for minute in range(0, 2400, 30):
		var conditions: Dictionary = Weather.sample(float(minute), 81733)
		kinds[conditions.kind] = true
		_check(conditions.rain >= 0 and conditions.rain <= 1 and conditions.cloud >= 0 and conditions.cloud <= 1, "Weather remains inside its physical presentation range at %d" % minute)
	_check(kinds.size() == 5, "Seeded fronts include clear, overcast, rain, squall and mist")
	_check(Weather.sample(143.75, 81733) == Weather.sample(143.75, 81733), "Weather is a deterministic sample of saved time and seed")
	_check(Weather.sample(143.75, 81733) != Weather.sample(143.75, 81734), "Different seeds change future weather")
	var left: Dictionary = Weather.sample(120.0 - 0.001, 81733)
	var right: Dictionary = Weather.sample(120.0 + 0.001, 81733)
	_check(absf(float(left.rain) - float(right.rain)) < 0.001 and absf(float(left.cloud) - float(right.cloud)) < 0.001, "Weather fields blend continuously across front boundaries")
	var rain_minute := -1
	for minute in range(2400):
		if float(Weather.sample(minute, 81733).rain) > 0.65:
			rain_minute = minute
			break
	_check(rain_minute >= 0, "Default seed has a reproducible rainy interval")
	var exposed := _fresh()
	var sheltered := _fresh()
	_place(exposed, -4, 6)
	_place(sheltered, -8, -2)
	_set_minute(exposed, rain_minute)
	_set_minute(sheltered, rain_minute)
	_ticks(exposed, 400)
	_ticks(sheltered, 400)
	_check(exposed.state.exploration.wetness > 0 and sheltered.state.exploration.wetness == 0, "Rain wets exposed clothing while shelter protects it")
	_check(exposed.state.exploration.ground_wetness > 0 and sheltered.state.exploration.ground_wetness == exposed.state.exploration.ground_wetness, "Surface wetness persists as a regional condition independent of player shelter")
	_check(exposed.state.player.warmth < sheltered.state.player.warmth, "Rain, wind and wet clothing have actual survival consequences")
	var wet_before: int = int(exposed.state.exploration.wetness)
	_place(exposed, -8, -2)
	_ticks(exposed, 80)
	_check(int(exposed.state.exploration.wetness) < wet_before, "Wet clothing dries gradually at refuge")
	var collector := _fresh()
	_place(collector, -8, -2)
	collector.state.world.roof_repaired = true
	collector.state.world.cistern_water = 0
	_set_minute(collector, rain_minute)
	_ticks(collector, 40 * 100)
	_check(collector.state.world.cistern_water >= 1, "The same regional rainfall supplies a repaired finite cistern")

func _test_persistence() -> void:
	var original := _fresh()
	_place(original, -8, -2)
	original.start_action("draw_water")
	_ticks(original, 57)
	var encoded: Dictionary = Save.encode(original.snapshot())
	_check(encoded.ok, "Midminute active water-transfer task is a valid complete save")
	if not encoded.ok:
		return
	var copy := _fresh(3)
	_check(Save.restore_text(copy, encoded.text).ok and _fingerprint(copy) == _fingerprint(original), "Midtask restore preserves every authoritative field")
	for index in range(160):
		original.step()
		copy.step()
	_check(_fingerprint(original) == _fingerprint(copy), "Restored active job continues with identical weather, RNG, costs and reward")
	_check(copy.state.player.inventory.water == 4 and copy.state.world.cistern_water == 0, "Restored transfer consumes the finite source only once")
	var path := "user://expedition-test-slot.json"
	_check(Save.save(original, path).ok, "Atomic native save succeeds")
	var saved: String = FileAccess.get_file_as_string(path)
	original.state.exploration.x_mm = 999999
	_check(not Save.save(original, path).ok and FileAccess.get_file_as_string(path) == saved, "Invalid state cannot overwrite the previous good save")
	_check(Save.load_into(original, path).ok and _fingerprint(original) == _fingerprint(copy), "Native file restore uses the same schema boundary")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var legacy := Legacy.new()
	legacy.new_game()
	var historic: Dictionary = LegacySave.encode(legacy.snapshot())
	_check(not Save.decode(historic.text).ok, "Historical turn-based saves explicitly reject rather than silently changing their semantics")
	var before: String = _fingerprint(copy)
	for bad in ["{", "[]", " ".repeat(Save.MAX_BYTES + 1), historic.text]:
		_check(not Save.restore_text(copy, bad).ok and _fingerprint(copy) == before, "Invalid portable import leaves the running expedition unchanged")

func _test_invalid_snapshots() -> void:
	var sim := _fresh()
	var variants: Array = []
	var missing: Dictionary = sim.snapshot()
	missing.exploration.erase("tick")
	variants.append(missing)
	var fractional: Dictionary = sim.snapshot()
	fractional.exploration.x_mm = -4000.25
	variants.append(fractional)
	var misplaced: Dictionary = sim.snapshot()
	misplaced.exploration.x_mm = -8000
	misplaced.exploration.z_mm = -6000
	misplaced.player.cell = [-4, -3]
	variants.append(misplaced)
	var cell: Dictionary = sim.snapshot()
	cell.player.cell = [3, 3]
	variants.append(cell)
	var exposure: Dictionary = sim.snapshot()
	exposure.exploration.moving_ticks = 1
	variants.append(exposure)
	var duplicate: Dictionary = sim.snapshot()
	duplicate.exploration.discovered.append("shelter")
	variants.append(duplicate)
	var job: Dictionary = sim.snapshot()
	job.exploration.job = {"kind": "drink", "duration_ticks": 1, "elapsed_ticks": 0, "started_tick": 0, "transfer_count": 0}
	job.turn = 1
	variants.append(job)
	for index in range(variants.size()):
		_check(not Save.encode(variants[index]).ok, "Corrupt current-schema state rejects strictly: case %d" % index)
	_place(sim, -8, -2)
	sim.start_action("draw_water")
	var forged: Dictionary = sim.snapshot()
	forged.exploration.job.transfer_count = 3
	_check(not Save.encode(forged).ok, "A forged water-transfer quote cannot exceed the available cistern stock")
	var valid: Dictionary = Save.encode(sim.snapshot())
	var envelope: Dictionary = JSON.parse_string(valid.text)
	envelope.state.player.health = 1
	_check(not Save.decode(JSON.stringify(envelope)).ok, "Integrity mismatch cannot restore a changed payload")
	## JSON numbers become floats. Test the wire decoder with a valid digest so
	## integer-array/float-array equality cannot bypass structural exclusions.
	var impossible: Dictionary = sim.snapshot()
	impossible.world.wildlife[0].cell = [-5, -4]
	var wire: String = JSON.stringify({"version": Save.VERSION, "content_id": Region.CONTENT_ID, "sha256": JSON.stringify(impossible, "", true).sha256_text(), "state": impossible})
	_check(not Save.decode(wire).ok, "A correctly hashed JSON wildlife position inside a building still rejects")
	var legacy := Legacy.new()
	legacy.new_game()
	for actor in ["player", "wildlife"]:
		var old: Dictionary = legacy.snapshot()
		if actor == "player":
			old.player.cell = [-5, -4]
		else:
			old.world.wildlife[0].cell = [-5, -4]
		var old_wire: String = JSON.stringify({"version": 2, "content_id": World.CONTENT_ID, "sha256": JSON.stringify(old, "", true).sha256_text(), "state": old})
		_check(not LegacySave.decode(old_wire).ok, "Historical save validation also rejects JSON %s positions in solid cells" % actor)
	var continued := _fresh()
	_ticks(continued, 23, Vector2.RIGHT)
	var midmove: Dictionary = Save.encode(continued.snapshot())
	_check(midmove.ok, "Partial-minute movement/exertion history can be saved")
	var restored := _fresh()
	Save.restore_text(restored, midmove.text)
	_ticks(continued, 87)
	_ticks(restored, 87)
	_check(_fingerprint(continued) == _fingerprint(restored), "Subminute save preserves pending exertion and exposure through continuation")

func _test_finite_provision_loop() -> void:
	var sim := _fresh()
	_place(sim, 8, 8)
	sim.start_action("salvage")
	_ticks(sim, 800)
	_place(sim, 4, 12)
	_check(sim.start_action("forage").ok, "Reed gathering is available at its physical work point")
	_ticks(sim, 600)
	_place(sim, -8, -2)
	_check(sim.start_action("repair_roof").ok, "Recovered fittings and reeds permit catchment repair")
	_ticks(sim, 1800)
	_check(sim.state.world.roof_repaired and sim.state.player.inventory.scrap == 0 and sim.state.player.inventory.reed == 0, "Repair consumes exactly three fittings and two reed bundles once")
	_check(not sim.start_action("repair_roof").ok, "Completed infrastructure cannot be repaired for duplicate effects")
	_check(Save.encode(sim.snapshot()).ok, "Completed provisioning sequence produces a valid expedition snapshot")
