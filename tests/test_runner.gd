extends SceneTree
## Dependency-free deterministic regression suite. Exit 1 on any failure.

const Sim = preload("res://src/simulation/simulation.gd")
const Save = preload("res://src/persistence/save_store.gd")
const World = preload("res://src/content/world_definition.gd")
const Pathfinder = preload("res://src/simulation/pathfinder.gd")
var checks: int = 0
var failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		printerr("FAIL: ", message)

func _fresh(seed: int = 81733) -> RefCounted:
	var sim := Sim.new()
	sim.new_game(seed)
	return sim

func _fingerprint(state: Dictionary) -> String:
	return JSON.stringify(state, "", true).sha256_text()

func _run() -> void:
	_test_preview_and_validation()
	_test_time_and_replay()
	_test_movement()
	_test_interaction_and_interruptions()
	_test_life_and_ecology()
	_test_persistence()
	_test_atomic_storage()
	print("SIMULATION TESTS: %d checks, %d failures" % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)

func _test_preview_and_validation() -> void:
	var sim := _fresh()
	_check(sim.state.seed == 81733, "Positive seed identity is preserved")
	var before: String = _fingerprint(sim.state)
	for command in [{}, {"type": "unknown"}, {"type": "wait", "duration": 1000000000}, {"type": "wait", "duration": 15.5}, {"type": "move", "target": "east"}, {"type": "move", "target": [999,0]}, {"type": "move", "target": [1.5,2]}, {"type": "move", "target": [-2,3]}, {"type": "salvage"}, {"type": "bandage"}]:
		var result: Dictionary = sim.dispatch(command)
		_check(not result.ok and result.elapsed == 0, "Invalid command rejects without time: %s" % command)
		_check(_fingerprint(sim.state) == before, "Invalid command leaves all state unchanged")
	for repeat in range(10):
		sim.preview({"type": "move", "target": [1,-1]})
		sim.preview({"type": "wait", "duration": 60})
	_check(_fingerprint(sim.state) == before, "Repeated preview does not alter time, random stream or state")
	var snapshot: Dictionary = sim.snapshot()
	snapshot.player.health = 1
	_check(sim.state.player.health == 1000, "Snapshot does not alias live state")

func _test_time_and_replay() -> void:
	_check(World.water_at(0) == -150 and World.water_at(120) == 1350 and World.water_at(240) == -150, "Tide reaches documented extrema")
	_check(World.water_at(17) == World.water_at(257), "Tide repeats exactly")
	_check(World.clock_text(0) == "16:10" and World.clock_text(480) == "00:10", "Clock wraps across midnight")
	var a := _fresh(42)
	var b := _fresh(42)
	var commands: Array = [{"type":"move","target":[1,-1]}, {"type":"survey"}, {"type":"move","target":[-4,-1]}, {"type":"rest"}, {"type":"wait","duration":60}, {"type":"drink"}, {"type":"rest"}]
	for command in commands:
		var ra: Dictionary = a.dispatch(command)
		var rb: Dictionary = b.dispatch(command)
		_check(ra.ok and rb.ok, "Replay command is valid: %s" % command)
		_check(_fingerprint(a.state) == _fingerprint(b.state), "Equal seeds and commands produce identical complete state")
	var c := _fresh(43)
	c.dispatch({"type":"wait","duration":15})
	var d := _fresh(42)
	d.dispatch({"type":"wait","duration":15})
	_check(c.state.rng_state != d.state.rng_state, "Different seeds preserve separate ecological streams")

func _test_movement() -> void:
	var sim := _fresh()
	var plan: Dictionary = sim.preview({"type":"move","target":[1,-1]})
	_check(plan.ok and plan.path.size() > 1, "Path exists to sounding mast")
	for i in range(1, plan.path.size()):
		_check(World.distance(plan.path[i-1], plan.path[i]) == 1, "Movement uses adjacent grid cells")
		_check(not World.is_solid(plan.path[i]), "Path avoids structural footprint")
	var result: Dictionary = sim.dispatch({"type":"move","target":[1,-1]})
	_check(result.ok and not result.interrupted and sim.state.player.cell == [1,-1], "Valid route completes at requested cell")
	_check(result.elapsed == plan.duration and sim.state.minute == plan.duration, "Route time equals read-only preview")
	var blocked: Dictionary = sim.preview({"type":"move","target":[-4,-3]})
	_check(not blocked.ok, "Gauge-house wall rejects movement")
	var safe_path: Array = Pathfinder.find_path([-7,-3], [-2,-3], -150)
	_check(not safe_path.is_empty(), "A* routes around a closed building")
	for cell in safe_path:
		_check(not World.is_solid(cell), "A* route never enters footprint")
	_check(Pathfinder.find_path([-2,3], [5,4], 1350).is_empty(), "Deep brine blocks a submerged target")
	var escaping: Array = Pathfinder.find_path([2,4], [0,0], 1350)
	_check(not escaping.is_empty(), "A flooded starting cell can seek a safe adjacent route when available")
	var crossing := _fresh()
	crossing.state.player.cell = [4,4]
	var wet_route: Dictionary = crossing.dispatch({"type":"move","target":[8,4]})
	_check(wet_route.ok and not wet_route.interrupted and wet_route.elapsed == 1, "One-minute crossing starts and ends on dry banks")
	_check(World.height_mm([4,4]) > World.water_at(0) and World.height_mm([8,4]) > World.water_at(1), "Crossing regression endpoints are genuinely dry")
	_check(crossing.state.player.warmth == 791 and crossing.state.player.bleeding == 6 and crossing.state.player.health < 1000, "Wet intermediate cells cause cold and abrasion even when minute ends dry")

func _test_interaction_and_interruptions() -> void:
	var sim := _fresh()
	sim.dispatch({"type":"move","target":World.POIS.cargo.cell})
	var before: int = sim.state.player.inventory.scrap
	var salvage: Dictionary = sim.dispatch({"type":"salvage"})
	_check(salvage.ok and not salvage.interrupted, "Cargo recovery succeeds on low sounding")
	_check(sim.state.world.cargo_salvaged and sim.state.player.inventory.scrap == before + 3, "Completed recovery grants one finite reward")
	var minute: int = sim.state.minute
	_check(not sim.dispatch({"type":"salvage"}).ok and sim.state.minute == minute, "Recovered cargo cannot be farmed")
	var rising := _fresh()
	rising.state.player.cell = World.POIS.cargo.cell.duplicate()
	var cargo_height: int = World.height_mm(rising.state.player.cell)
	var flood_minute: int = 0
	while World.water_at(flood_minute) - cargo_height <= 180:
		flood_minute += 1
	## Start just before exposure; work must be initially eligible, then interrupt.
	rising.state.minute = maxi(0, flood_minute - 7)
	rising.state.world.brine_mm = World.water_at(rising.state.minute)
	var recovery: Dictionary = rising.dispatch({"type":"salvage"})
	_check(recovery.ok and recovery.interrupted and recovery.elapsed < 20, "Rising brine interrupts work at causal depth")
	_check(not rising.state.world.cargo_salvaged and rising.state.player.inventory.scrap == 0, "Interrupted salvage grants no completion reward")
	_check(rising.state.minute > flood_minute - 7, "Interrupted work preserves elapsed time")
	var drinker := _fresh()
	drinker.state.player.cell = [5,4]
	drinker.state.minute = 120
	drinker.state.world.brine_mm = World.water_at(120)
	var water: int = drinker.state.player.inventory.water
	var drink: Dictionary = drinker.dispatch({"type":"drink"})
	_check(drink.interrupted and drinker.state.player.inventory.water == water - 1, "Interrupted consumable is spent once at start")
	_check(drinker.state.player.hydration < 820, "Interrupted drink gives no final hydration reward")
	var medic := _fresh()
	medic.state.player.bleeding = 80
	var bandage: Dictionary = medic.dispatch({"type":"bandage"})
	_check(bandage.ok and not bandage.interrupted and medic.state.player.bleeding == 0, "Completed bandage stops persistent bleeding")
	_check(medic.state.player.health < 1000 and medic.state.player.inventory.dressing == 1, "Bandaging costs material and does not undo prior blood loss")

func _test_life_and_ecology() -> void:
	var sim := _fresh()
	var wildlife_before: String = _fingerprint({"wildlife":sim.state.world.wildlife})
	sim.dispatch({"type":"wait","duration":15})
	_check(_fingerprint({"wildlife":sim.state.world.wildlife}) != wildlife_before, "Wildlife evolves while player waits")
	_check(sim.state.player.warmth < 800 and sim.state.player.hydration < 820, "Time creates exposure and resource consequences")
	var shelter := _fresh()
	shelter.state.player.cell = World.POIS.shelter.cell.duplicate()
	shelter.state.player.warmth = 300
	shelter.state.player.fatigue = 700
	shelter.dispatch({"type":"rest"})
	_check(shelter.state.player.warmth > 300 and shelter.state.player.fatigue < 700, "Dry shelter changes rest consequences")
	var ecology := _fresh()
	ecology.state.player.cell = World.POIS.shelter.cell.duplicate()
	ecology.state.world.reeds_remaining = 1
	for i in range(4):
		ecology.dispatch({"type":"wait","duration":60})
	_check(ecology.state.minute == 240 and ecology.state.world.reeds_remaining == 2, "Regrowth is tied to world time, not player visits")
	var dying := _fresh()
	dying.state.player.health = 1
	dying.state.player.warmth = 0
	var death: Dictionary = dying.dispatch({"type":"wait","duration":60})
	_check(death.interrupted and death.elapsed == 1 and not dying.state.player.alive, "Fatal exposure interrupts at the actual fatal minute")
	var final: String = _fingerprint(dying.state)
	_check(not dying.dispatch({"type":"drink"}).ok and _fingerprint(dying.state) == final, "Death blocks further gameplay state changes")
	for i in range(70):
		shelter.dispatch({"type":"rest"})
	_check(shelter.state.log.size() <= 32, "Journal remains bounded after sustained play")

func _test_persistence() -> void:
	var sim := _fresh(19)
	sim.dispatch({"type":"wait","duration":15})
	var encoded: Dictionary = Save.encode(sim.snapshot())
	_check(encoded.ok, "Valid state encodes")
	var decoded: Dictionary = Save.decode(encoded.text)
	_check(decoded.ok and _fingerprint(decoded.state) == _fingerprint(sim.state), "Save round trip preserves exact authoritative state")
	if decoded.ok:
		var restored := _fresh()
		restored.state = decoded.state
		sim.dispatch({"type":"wait","duration":15})
		restored.dispatch({"type":"wait","duration":15})
		_check(_fingerprint(restored.state) == _fingerprint(sim.state), "PRNG resumes identically after save/load")
	var invalid_texts: Array = ["", "[1,2]", "{}", "{ broken", "x".repeat(Save.MAX_BYTES + 1)]
	for value in invalid_texts:
		_check(not Save.decode(value).ok, "Malformed or oversized envelope rejects safely")
	var envelope: Dictionary = JSON.parse_string(encoded.text)
	envelope.version = 2
	_check(not Save.decode(JSON.stringify(envelope)).ok, "Future schema versions reject")
	envelope = JSON.parse_string(encoded.text)
	envelope.content_id = "unknown-basin"
	_check(not Save.decode(JSON.stringify(envelope)).ok, "World content mismatch rejects")
	envelope = JSON.parse_string(encoded.text)
	envelope.state.player.health = 900
	_check(not Save.decode(JSON.stringify(envelope)).ok, "Digest detects changed payload")
	var invalid_states: Array = []
	var s: Dictionary = sim.snapshot(); s.player.health = 1001; invalid_states.append(s)
	s = sim.snapshot(); s.player.cell = [1.2,0]; invalid_states.append(s)
	s = sim.snapshot(); s.player.cell = [-4,-3]; invalid_states.append(s)
	s = sim.snapshot(); s.player.inventory.water = -1; invalid_states.append(s)
	s = sim.snapshot(); s.player.alive = false; invalid_states.append(s)
	s = sim.snapshot(); s.world.brine_mm = 400; invalid_states.append(s)
	s = sim.snapshot(); s.world.wildlife[1].id = s.world.wildlife[0].id; invalid_states.append(s)
	s = sim.snapshot(); s.rng_state = 0; invalid_states.append(s)
	s = sim.snapshot(); s.player.health = "1000"; invalid_states.append(s)
	s = sim.snapshot(); s.extra = "unexpected"; invalid_states.append(s)
	s = sim.snapshot(); s.world.cargo_salvaged = "false"; invalid_states.append(s)
	s = sim.snapshot(); s.world.mast_surveyed = 1; invalid_states.append(s)
	s = sim.snapshot(); s.player.alive = 1; invalid_states.append(s)
	s = sim.snapshot(); s.seed = 2147483647; invalid_states.append(s)
	s = sim.snapshot(); s.rng_state = 2147483647; invalid_states.append(s)
	s = sim.snapshot(); s.turn = s.minute + 1; invalid_states.append(s)
	for candidate in invalid_states:
		_check(not Save.encode(candidate).ok, "Invalid field state rejects before encoding")

func _test_atomic_storage() -> void:
	var path: String = "user://regression-test-save.json"
	var sim := _fresh(99)
	sim.dispatch({"type":"wait","duration":15})
	_check(Save.save(sim, path).ok, "Save writes and verifies a staging file")
	var expected: String = _fingerprint(sim.state)
	sim.dispatch({"type":"wait","duration":15})
	_check(Save.load_into(sim, path).ok and _fingerprint(sim.state) == expected, "File load replaces state only after validation")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("{\"version\":999}")
	file.close()
	_check(not Save.load_into(sim, path).ok and _fingerprint(sim.state) == expected, "Corrupt load leaves active watch unchanged")
	_check(Save.save(sim, path).ok, "Atomic save replaces an existing corrupt destination")
	var good_bytes: String = FileAccess.get_file_as_string(path)
	var staging_path: String = ProjectSettings.globalize_path(path + ".tmp")
	DirAccess.make_dir_absolute(staging_path)
	_check(not Save.save(sim, path).ok, "A blocked staging path reports a save failure")
	_check(FileAccess.get_file_as_string(path) == good_bytes, "Failed staging never replaces the previous good save")
	DirAccess.remove_absolute(staging_path)
	file = FileAccess.open(path, FileAccess.WRITE)
	file.store_string("x".repeat(Save.MAX_BYTES + 1))
	file.close()
	_check(not Save.load_into(sim, path).ok and _fingerprint(sim.state) == expected, "Oversized on-disk save rejects without replacing live state")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
