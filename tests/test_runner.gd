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
	_test_provisioning_requirements()
	_test_roof_cistern_and_rain()
	_test_rain_exposure()
	_test_food_and_long_rest()
	_test_prepare_watch()
	_test_schema_migration()
	_test_portable_restore()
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
	envelope.version = Save.VERSION + 1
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

func _sheltered() -> RefCounted:
	var sim := _fresh()
	sim.state.player.cell = World.POIS.shelter.cell.duplicate()
	return sim

func _set_fixture_time(sim: RefCounted, minute: int) -> void:
	## Isolated boundary fixture, never used by the real first-week policy test.
	sim.state.minute = minute
	sim.state.world.brine_mm = World.water_at(minute)

func _test_provisioning_requirements() -> void:
	var away := _fresh()
	var before: String = _fingerprint(away.state)
	for command in [{"type":"repair_roof"}, {"type":"draw_water"}, {"type":"harvest"}, {"type":"cook"}, {"type":"rest","duration":360}]:
		_check(not away.dispatch(command).ok and _fingerprint(away.state)==before, "Location requirement rejects new work without spending time: %s" % command.type)
	var sim := _sheltered()
	for duration in [0, 60, 121, 360.5, -30, "120"]:
		before = _fingerprint(sim.state)
		_check(not sim.dispatch({"type":"rest","duration":duration}).ok and _fingerprint(sim.state)==before, "Unsupported rest duration is rejected without mutation")
	_check(sim.preview({"type":"rest"}).duration == 30, "Omitted rest duration retains the 30-minute contract")
	_check(sim.preview({"type":"rest","duration":120}).ok and sim.preview({"type":"rest","duration":360}).ok, "Supported long watches are available in shelter")
	sim.state.player.inventory.scrap = 3
	sim.state.player.inventory.reed = 1
	before = _fingerprint(sim.state)
	_check(not sim.dispatch({"type":"repair_roof"}).ok and _fingerprint(sim.state)==before, "Incomplete repair recipe consumes no unique scrap")
	sim.state.player.inventory.raw_roots = 2
	sim.state.player.inventory.reed = 0
	_check(not sim.preview({"type":"cook"}).ok, "Cooking requires fuel as well as raw roots")
	sim.state.player.inventory.ration = 0
	_check(not sim.preview({"type":"eat"}).ok, "Raw roots cannot silently substitute for a prepared ration")
	sim.state.player.inventory.water = World.CARRIED_WATER_DRAW_CAP
	_check(not sim.preview({"type":"draw_water"}).ok, "Draw cannot exceed the carried-water allowance")
	sim.state.player.inventory.water = 0
	sim.state.world.cistern_water = 0
	_check(not sim.preview({"type":"draw_water"}).ok, "An empty cistern cannot produce an instant refill")
	var prepared := _sheltered()
	prepared.state.player.inventory.scrap = 3
	prepared.state.player.inventory.reed = 3
	prepared.state.player.inventory.raw_roots = 2
	for kind in ["repair_roof", "draw_water", "cook", "eat", "rest"]:
		before = _fingerprint(prepared.state)
		var plan: Dictionary = prepared.preview({"type":kind})
		_check(plan.ok and not plan.cost_text.is_empty() and not plan.outcome_text.is_empty(), "Recipe/recovery preview describes costs and outcome: %s" % kind)
		_check(_fingerprint(prepared.state)==before, "Provisioning preview remains read-only")

func _test_roof_cistern_and_rain() -> void:
	for case in [[359,false,1],[360,true,360],[719,true,1],[720,false,360],[1079,false,1],[1080,true,240],[1319,true,1],[1320,false,480],[1440,false,360]]:
		_check(World.is_raining(case[0])==case[1] and World.minutes_to_rain_change(case[0])==case[2], "Rain windows and strictly positive forecast agree at boundary %d" % case[0])
	_check(World.minutes_to_rain(720)==360 and World.minutes_to_rain(400)==0, "Time-to-rain distinguishes dry and active windows")
	var broken := _sheltered()
	_set_fixture_time(broken, 360)
	broken.dispatch({"type":"wait","duration":60})
	_check(broken.state.world.cistern_water==2 and broken.state.world.catchment_progress==0, "Broken roof collects no rain")
	var repaired := _sheltered()
	repaired.state.player.inventory.scrap = 3
	repaired.state.player.inventory.reed = 2
	_set_fixture_time(repaired, 400)
	var work: Dictionary = repaired.dispatch({"type":"repair_roof"})
	_check(work.ok and not work.interrupted and work.elapsed==45 and repaired.state.world.roof_repaired, "One repair restores the catchment after its full work time")
	_check(repaired.state.player.inventory.scrap==0 and repaired.state.player.inventory.reed==0, "Completed repair consumes exactly its unique components")
	_check(repaired.state.world.cistern_water==2 and repaired.state.world.catchment_progress==0, "Rain during unfinished repair creates no retroactive collection")
	var before: String = _fingerprint(repaired.state)
	_check(not repaired.dispatch({"type":"repair_roof"}).ok and _fingerprint(repaired.state)==before, "Completed roof cannot be repaired repeatedly")
	var injured := _sheltered()
	injured.state.player.inventory.scrap = 3
	injured.state.player.inventory.reed = 2
	injured.state.player.health = 151
	injured.state.player.bleeding = 80
	var stopped: Dictionary = injured.dispatch({"type":"repair_roof"})
	_check(stopped.interrupted and stopped.elapsed==1 and not injured.state.world.roof_repaired, "Severe injury interrupts roof work at the actual minute")
	_check(injured.state.player.inventory.scrap==3 and injured.state.player.inventory.reed==2, "Interrupted repair retains unused components and grants no repair")
	var collector := _sheltered()
	collector.state.world.roof_repaired = true
	collector.state.world.cistern_water = 0
	_set_fixture_time(collector, 360)
	collector.dispatch({"type":"wait","duration":60})
	_check(collector.state.world.cistern_water==0 and collector.state.world.catchment_progress==60, "Sixty completed rainy minutes retain partial collection")
	collector.dispatch({"type":"wait","duration":30})
	_check(collector.state.minute==450 and collector.state.world.cistern_water==1 and collector.state.world.catchment_progress==0, "Exactly ninety completed rainy minutes yield one water")
	collector.state.world.catchment_progress = 20
	_set_fixture_time(collector, 720)
	collector.dispatch({"type":"wait","duration":60})
	_check(collector.state.world.cistern_water==1 and collector.state.world.catchment_progress==20, "Dry minutes preserve partial collection without advancing it")
	var full := _sheltered()
	full.state.world.roof_repaired = true
	full.state.world.cistern_water = 6
	full.state.player.inventory.water = 0
	_set_fixture_time(full, 360)
	full.dispatch({"type":"wait","duration":60})
	_check(full.state.world.cistern_water==6 and full.state.world.catchment_progress==0, "Full cistern discards overflow without hidden reserves")
	full.dispatch({"type":"draw_water"})
	full.dispatch({"type":"wait","duration":60})
	_check(full.state.world.cistern_water==3 and full.state.world.catchment_progress==60, "Drawing after saturation must earn another ninety rainy minutes")
	var draw := _sheltered()
	draw.state.world.cistern_water = 4
	draw.state.player.inventory.water = 5
	var quoted: Dictionary = draw.preview({"type":"draw_water"})
	_check(quoted.transfer_count==1, "Draw preview quotes the remaining carrying capacity")
	draw.dispatch({"type":"draw_water"})
	_check(draw.state.world.cistern_water==3 and draw.state.player.inventory.water==6, "Drawing conserves finite water and respects carrying capacity")
	var rain_during_draw := _sheltered()
	rain_during_draw.state.world.roof_repaired = true
	rain_during_draw.state.world.cistern_water = 1
	rain_during_draw.state.world.catchment_progress = 89
	rain_during_draw.state.player.inventory.water = 0
	_set_fixture_time(rain_during_draw, 360)
	rain_during_draw.dispatch({"type":"draw_water"})
	_check(rain_during_draw.state.world.cistern_water==1 and rain_during_draw.state.player.inventory.water==1, "Rain during a draw does not silently increase its quoted transfer")

func _test_rain_exposure() -> void:
	## Matching tide phase, action and survivor state isolate weather's cooling cost.
	var dry := _fresh()
	var rainy := _fresh()
	dry.state.player.cell = [-8,0]
	rainy.state.player.cell = [-8,0]
	_set_fixture_time(dry, 120)
	_set_fixture_time(rainy, 360)
	dry.dispatch({"type":"wait","duration":60})
	rainy.dispatch({"type":"wait","duration":60})
	_check(dry.state.player.warmth==740 and rainy.state.player.warmth==680, "Dry-ground rain doubles exposed cooling at the same tide phase")
	var dry_player: Dictionary = dry.state.player.duplicate(true)
	var rainy_player: Dictionary = rainy.state.player.duplicate(true)
	dry_player.erase("warmth")
	rainy_player.erase("warmth")
	_check(_fingerprint(dry_player)==_fingerprint(rainy_player), "Rain's direct cooling cost does not change other survivor resources")
	var covered_dry := _sheltered()
	var covered_rain := _sheltered()
	_set_fixture_time(covered_dry, 120)
	_set_fixture_time(covered_rain, 360)
	covered_dry.dispatch({"type":"wait","duration":60})
	covered_rain.dispatch({"type":"wait","duration":60})
	_check(_fingerprint(covered_dry.state.player)==_fingerprint(covered_rain.state.player), "Shelter protects the same survivor from rain cooling")
	var brine_dry := _fresh()
	var brine_rain := _fresh()
	brine_dry.state.player.cell = [5,4]
	brine_rain.state.player.cell = [5,4]
	_set_fixture_time(brine_dry, 120)
	_set_fixture_time(brine_rain, 360)
	brine_dry.dispatch({"type":"wait","duration":15})
	brine_rain.dispatch({"type":"wait","duration":15})
	_check(brine_dry.state.player.warmth==791 and _fingerprint(brine_dry.state.player)==_fingerprint(brine_rain.state.player), "Brine retains its nine-point cooling without stacking rain twice")

func _test_food_and_long_rest() -> void:
	var harvester := _fresh()
	harvester.state.player.cell = World.POIS.reeds.cell.duplicate()
	var harvest: Dictionary = harvester.dispatch({"type":"harvest"})
	_check(harvest.ok and not harvest.interrupted and harvester.state.world.roots_remaining==0 and harvester.state.player.inventory.raw_roots==2, "Finished harvest consumes one finite patch for two raw roots")
	var before: String = _fingerprint(harvester.state)
	_check(not harvester.dispatch({"type":"harvest"}).ok and _fingerprint(harvester.state)==before, "Exhausted root patches cannot be repeatedly harvested")
	var wet := _fresh()
	wet.state.player.cell = World.POIS.reeds.cell.duplicate()
	var dangerous_minute: int = 0
	while World.water_at(dangerous_minute)-World.height_mm(wet.state.player.cell)<=180:
		dangerous_minute += 1
	_set_fixture_time(wet, dangerous_minute-7)
	var unfinished: Dictionary = wet.dispatch({"type":"harvest"})
	_check(unfinished.ok and unfinished.interrupted and wet.state.world.roots_remaining==1 and wet.state.player.inventory.raw_roots==0, "Flood-interrupted harvest gives no roots and consumes no completed patch")
	var renewal := _sheltered()
	renewal.state.world.roots_remaining = 0
	_set_fixture_time(renewal, 1439)
	renewal.dispatch({"type":"wait","duration":15})
	_check(renewal.state.world.roots_remaining==1, "Root access replenishes on world-day boundaries")
	_set_fixture_time(renewal, 2879)
	renewal.dispatch({"type":"wait","duration":15})
	_set_fixture_time(renewal, 4319)
	renewal.dispatch({"type":"wait","duration":15})
	_check(renewal.state.world.roots_remaining==2, "Unharvested root stock remains capped at two")
	var cook := _sheltered()
	cook.state.player.inventory.raw_roots = 2
	cook.state.player.inventory.reed = 1
	var cooked: Dictionary = cook.dispatch({"type":"cook"})
	_check(cooked.ok and not cooked.interrupted and cook.state.player.inventory.raw_roots==0 and cook.state.player.inventory.reed==0 and cook.state.player.inventory.ration==3, "Cooking converts two roots and one fuel into two rations once")
	var doomed := _sheltered()
	doomed.state.player.inventory.raw_roots = 2
	doomed.state.player.inventory.reed = 1
	doomed.state.player.health = 1
	doomed.state.player.bleeding = 80
	var interrupted: Dictionary = doomed.dispatch({"type":"cook"})
	_check(interrupted.interrupted and doomed.state.player.inventory.raw_roots==0 and doomed.state.player.inventory.reed==0 and doomed.state.player.inventory.ration==1, "Interrupted cooking spends start inputs and grants no finished meal")
	var eater := _fresh()
	eater.state.player.nutrition = 100
	eater.dispatch({"type":"eat"})
	_check(eater.state.player.inventory.ration==0 and eater.state.player.nutrition==698, "Eating spends one ration and restores six hundred after elapsed nutrition cost")
	var starving := _sheltered()
	starving.state.player.health = 500
	starving.state.player.nutrition = 119
	starving.dispatch({"type":"wait","duration":15})
	_check(starving.state.player.health==497 and starving.state.player.nutrition==112, "Starvation tuning uses five-minute damage and absolute even-minute nutrition ticks")
	var rescue := _sheltered()
	rescue.state.player.health = 100
	rescue.state.player.nutrition = 119
	rescue.state.player.inventory.raw_roots = 2
	rescue.state.player.inventory.reed = 1
	var rescue_cook: Dictionary = rescue.dispatch({"type":"cook"})
	var rescue_eat: Dictionary = rescue.dispatch({"type":"eat"})
	_check(rescue_cook.ok and not rescue_cook.interrupted and rescue_eat.ok and rescue.state.player.nutrition>600, "Cooking and eating remain available to rescue an already hungry survivor")
	var rest := _sheltered()
	rest.state.player.health = 500
	rest.state.player.hydration = 1000
	rest.state.player.nutrition = 1000
	rest.state.player.fatigue = 800
	var long_rest: Dictionary = rest.dispatch({"type":"rest","duration":360})
	_check(long_rest.elapsed==360 and not long_rest.interrupted and rest.state.player.fatigue==80, "Six-hour sheltered rest recovers fatigue at the revised per-minute rate")
	_check(rest.state.player.health==524 and rest.state.player.hydration==640 and rest.state.player.nutrition==820, "Long rest heals slowly and preserves food/water costs")
	var critical := _sheltered()
	critical.state.player.health = 100
	critical.state.player.hydration = 1000
	critical.state.player.nutrition = 1000
	critical.state.player.fatigue = 800
	var stable_start: Dictionary = critical.snapshot()
	var recovery_preview: Dictionary = critical.preview({"type":"rest","duration":360})
	_check(recovery_preview.ok and recovery_preview.risk.contains("Critical injury") and recovery_preview.risk.contains("Bleeding or further health loss") and _fingerprint(critical.state)==_fingerprint(stable_start), "Critical recovery preview explains its continuation conditions without changing state")
	var critical_worker := _sheltered()
	critical_worker.state.player.health = 100
	critical_worker.state.player.inventory.scrap = 3
	critical_worker.state.player.inventory.reed = 2
	var work_before: String = _fingerprint(critical_worker.state)
	var work_preview: Dictionary = critical_worker.preview({"type":"repair_roof"})
	_check(work_preview.ok and work_preview.risk.contains("stop this action after one minute") and _fingerprint(critical_worker.state)==work_before, "Critical work preview warns about its deterministic interruption without spending components or time")
	var critical_recovery: Dictionary = critical.dispatch({"type":"rest","duration":360})
	_check(critical_recovery.ok and not critical_recovery.interrupted and critical_recovery.elapsed==360 and critical.state.player.health==124 and critical.state.player.fatigue==80, "Stable critical injury permits a full sheltered rest with slow healing")
	var critical_bleeding := _fresh()
	critical_bleeding.state = stable_start.duplicate(true)
	critical_bleeding.state.player.bleeding = 80
	var bleeding_rest: Dictionary = critical_bleeding.dispatch({"type":"rest","duration":360})
	_check(bleeding_rest.ok and bleeding_rest.interrupted and bleeding_rest.elapsed==1 and critical_bleeding.state.player.health==98 and critical_bleeding.state.player.bleeding==80, "Adding active bleeding to the same critical survivor still interrupts rest after its harmful minute")
	var critical_thirst := _fresh()
	critical_thirst.state = stable_start.duplicate(true)
	critical_thirst.state.player.hydration = 119
	var deteriorating_rest: Dictionary = critical_thirst.dispatch({"type":"rest","duration":30})
	_check(deteriorating_rest.ok and deteriorating_rest.interrupted and deteriorating_rest.elapsed==1 and critical_thirst.state.player.health==97, "Continuing health loss interrupts critical rest even without bleeding or a newly crossed need")
	var ordinary_thirst := _fresh()
	ordinary_thirst.state = stable_start.duplicate(true)
	ordinary_thirst.state.player.health = 500
	ordinary_thirst.state.player.hydration = 119
	var ordinary_rest: Dictionary = ordinary_thirst.dispatch({"type":"rest","duration":30})
	_check(ordinary_rest.ok and not ordinary_rest.interrupted and ordinary_rest.elapsed==30 and ordinary_thirst.state.player.health==410, "Already-low needs retain their existing rest behavior outside critical health")
	var poor_rest := _sheltered()
	poor_rest.state.player.health = 500
	poor_rest.state.player.hydration = 349
	poor_rest.dispatch({"type":"rest"})
	_check(poor_rest.state.player.health==500, "Rest without enough hydration does not heal")
	var thirst := _sheltered()
	thirst.state.player.hydration = 130
	_check(thirst.preview({"type":"rest","duration":120}).risk.contains("thirst"), "Long-rest preview warns about a known urgent need")
	var waking: Dictionary = thirst.dispatch({"type":"rest","duration":120})
	_check(waking.interrupted and waking.elapsed==11 and thirst.state.player.hydration==119 and thirst.state.player.health==997, "New urgent thirst interrupts rest after the exact harmful minute")
	var hunger := _sheltered()
	hunger.state.player.nutrition = 124
	hunger.state.player.hydration = 1000
	var hungry_wake: Dictionary = hunger.dispatch({"type":"rest","duration":120})
	_check(hungry_wake.interrupted and hungry_wake.elapsed==10 and hunger.state.player.nutrition==119 and hunger.state.player.health==999, "New urgent hunger interrupts rest without erasing elapsed starvation damage")

func _test_portable_restore() -> void:
	var reference := _fresh(99)
	reference.dispatch({"type":"move","target":World.POIS.shelter.cell})
	reference.dispatch({"type":"rest","duration":120})
	var encoded: Dictionary = Save.encode(reference.snapshot())
	var restored := _fresh(123)
	var accepted: Dictionary = Save.restore_text(restored, encoded.text)
	_check(accepted.ok and accepted.migrated_from==0 and _fingerprint(restored.state)==_fingerprint(reference.state), "Portable restore accepts a complete valid schema2 snapshot")
	for command in [{"type":"prepare_watch","duration":120},{"type":"wait","duration":15}]:
		var expected: Dictionary = reference.dispatch(command)
		var actual: Dictionary = restored.dispatch(command)
		_check(_fingerprint(expected)==_fingerprint(actual) and _fingerprint(reference.state)==_fingerprint(restored.state), "Portable restore preserves subsequent results, complete state and RNG")
	var envelope: Dictionary = JSON.parse_string(encoded.text)
	var corrupt: Dictionary = envelope.duplicate(true)
	corrupt.sha256 = "0".repeat(64)
	var wrong_content: Dictionary = envelope.duplicate(true)
	wrong_content.content_id = "sounding-basin-v1"
	var future: Dictionary = envelope.duplicate(true)
	future.version = Save.VERSION + 1
	var incomplete: Dictionary = envelope.duplicate(true)
	incomplete.state.player.erase("nutrition")
	var invalid_inputs: Array = ["{", " ".repeat(Save.MAX_BYTES+1), JSON.stringify(corrupt), JSON.stringify(wrong_content), JSON.stringify(future), JSON.stringify(incomplete)]
	for invalid_text in invalid_inputs:
		var before: String = _fingerprint(restored.state)
		var rejected: Dictionary = Save.restore_text(restored, invalid_text)
		_check(not rejected.ok and rejected.migrated_from==0 and not rejected.reason.is_empty() and _fingerprint(restored.state)==before, "Invalid portable input preserves the live watch before replacement")
	var historical: String = FileAccess.get_file_as_string("res://tests/fixtures/schema1_content_v2.json")
	var migrated: Dictionary = Save.restore_text(restored, historical)
	var expected_legacy: Dictionary = Save.decode(historical)
	_check(migrated.ok and migrated.migrated_from==1 and _fingerprint(restored.state)==_fingerprint(expected_legacy.state), "Portable legacy restore uses the same validated historical migration")
	var legacy_reference := _fresh()
	legacy_reference.state = expected_legacy.state.duplicate(true)
	var expected_continuation: Dictionary = legacy_reference.dispatch({"type":"wait","duration":15})
	var actual_continuation: Dictionary = restored.dispatch({"type":"wait","duration":15})
	_check(_fingerprint(expected_continuation)==_fingerprint(actual_continuation) and _fingerprint(legacy_reference.state)==_fingerprint(restored.state), "Portable migration preserves deterministic continuation")

func _test_prepare_watch() -> void:
	var prepared := _sheltered()
	_set_fixture_time(prepared, 100)
	prepared.state.player.hydration = 220
	prepared.state.player.nutrition = 190
	var initial: Dictionary = prepared.snapshot()
	var command: Dictionary = {"type":"prepare_watch", "duration":360}
	var plan: Dictionary = prepared.preview(command)
	_check(plan.ok and plan.duration==368 and plan.rest_duration==360 and plan.water_cost==2 and plan.ration_cost==1, "Watch preview quotes minimum finite supplies and includes their actual preparation time")
	_check(plan.steps==[{"type":"drink"},{"type":"drink"},{"type":"eat"},{"type":"rest","duration":360}] and plan.projected_hydration==452 and plan.projected_nutrition==606, "Watch preview fixes ordered primitive steps and conditional ending reserves")
	_check(_fingerprint(prepared.state)==_fingerprint(initial), "Watch planning never consumes supplies, minutes or RNG")
	var manual := _fresh()
	manual.state = initial.duplicate(true)
	for step in plan.steps:
		manual.dispatch(step)
	var result: Dictionary = prepared.dispatch(command)
	_check(result.ok and not result.interrupted and result.elapsed==368 and result.steps_started==4 and result.steps_completed==4 and prepared.state.turn==int(initial.turn)+1, "One watch commitment executes all quoted steps as one accepted intent")
	var prepared_physical: Dictionary = prepared.snapshot()
	var manual_physical: Dictionary = manual.snapshot()
	prepared_physical.erase("turn")
	manual_physical.erase("turn")
	_check(_fingerprint(prepared_physical)==_fingerprint(manual_physical), "Batched preparation exactly matches manual minute effects, journal and RNG apart from intent count")
	_check(prepared.state.player.inventory.water==0 and prepared.state.player.inventory.ration==0 and prepared.state.player.hydration==plan.projected_hydration and prepared.state.player.nutrition==plan.projected_nutrition, "A completed watch spends only quoted supplies and reaches its promised conditional reserves")
	var saved: Dictionary = Save.encode(prepared.snapshot())
	var loaded: Dictionary = Save.decode(saved.text)
	_check(saved.ok and loaded.ok and loaded.migrated_from==0 and _fingerprint(loaded.state)==_fingerprint(prepared.state), "Completed bounded routine remains exactly compatible with save schema2")
	var supplied := _sheltered()
	var enough: Dictionary = supplied.preview(command)
	_check(enough.ok and enough.water_cost==0 and enough.ration_cost==0 and enough.duration==360 and enough.steps==[{"type":"rest","duration":360}], "Already sufficient reserves do not spend unnecessary items")
	supplied.state.player.hydration = 400
	var modest: Dictionary = supplied.preview(command)
	_check(modest.ok and modest.water_cost==1 and modest.ration_cost==0 and modest.duration==362, "Preparation consumes one needed water rather than topping up every reserve")
	var missing := _sheltered()
	missing.state.player.hydration = 220
	missing.state.player.nutrition = 190
	missing.state.player.inventory.water = 1
	var before: String = _fingerprint(missing.state)
	var refused: Dictionary = missing.dispatch(command)
	_check(not refused.ok and refused.elapsed==0 and _fingerprint(missing.state)==before, "Insufficient carried supplies reject the entire watch before partial preparation")
	_check(missing.preview({"type":"rest","duration":360}).ok, "Ordinary rest remains a separate choice when preparation supplies are missing")
	var distant := _fresh()
	before = _fingerprint(distant.state)
	_check(not distant.dispatch(command).ok and _fingerprint(distant.state)==before, "Watch preparation is contextual to the shelter")
	for duration in [0, 60, 360.5, "360"]:
		before = _fingerprint(supplied.state)
		_check(not supplied.dispatch({"type":"prepare_watch","duration":duration}).ok and _fingerprint(supplied.state)==before, "Unsupported watch duration rejects without mutation")
	var dying := _fresh()
	dying.state = initial.duplicate(true)
	dying.state.player.health = 1
	dying.state.player.bleeding = 80
	var stopped: Dictionary = dying.dispatch(command)
	_check(stopped.ok and stopped.interrupted and stopped.elapsed==1 and stopped.steps_started==1 and stopped.steps_completed==0 and dying.state.player.inventory.water==1 and dying.state.player.inventory.ration==1, "Interruption spends only the begun item and leaves later drinks, meal and rest untouched")
	var wounded := _fresh()
	wounded.state = initial.duplicate(true)
	wounded.state.player.health = 200
	wounded.state.player.bleeding = 1
	var wounded_manual := _fresh()
	wounded_manual.state = wounded.snapshot()
	var wounded_plan: Dictionary = wounded.preview(command)
	_check(wounded_plan.risk.contains("Active bleeding"), "Routine preview exposes an existing injury instead of promising safe recovery")
	for step in wounded_plan.steps:
		var manual_result: Dictionary = wounded_manual.dispatch(step)
		if manual_result.interrupted:
			break
	var interrupted: Dictionary = wounded.dispatch(command)
	var wounded_physical: Dictionary = wounded.snapshot()
	var wounded_manual_physical: Dictionary = wounded_manual.snapshot()
	wounded_physical.erase("turn")
	wounded_manual_physical.erase("turn")
	_check(interrupted.interrupted and interrupted.elapsed==51 and interrupted.steps_completed==3 and _fingerprint(wounded_physical)==_fingerprint(wounded_manual_physical), "Interrupted rest keeps completed provisions and matches the same interrupted manual sequence")

func _test_schema_migration() -> void:
	var historical_text: String = FileAccess.get_file_as_string("res://tests/fixtures/schema1_content_v2.json")
	var historical: Dictionary = JSON.parse_string(historical_text)
	var migrated: Dictionary = Save.decode(historical_text)
	_check(migrated.ok and migrated.get("migrated_from",0)==1, "Actual schema1/content-v2 historical bytes migrate")
	if not migrated.ok:
		return
	var old_fields: Dictionary = migrated.state.duplicate(true)
	old_fields.player.erase("nutrition")
	old_fields.player.inventory.erase("raw_roots")
	for key in ["roof_repaired","cistern_water","catchment_progress","roots_remaining"]:
		old_fields.world.erase(key)
	_check(_fingerprint(old_fields)==historical.sha256, "Migration preserves every old field, including time, RNG, inventories and journal")
	_check(migrated.state.player.nutrition==800 and migrated.state.player.inventory.raw_roots==0 and not migrated.state.world.roof_repaired and migrated.state.world.cistern_water==2 and migrated.state.world.catchment_progress==0 and migrated.state.world.roots_remaining==1, "Migration adds only explicit fresh-subsystem defaults without retroactive yields")
	var encoded: Dictionary = Save.encode(migrated.state)
	_check(encoded.ok and int(JSON.parse_string(encoded.text).version)==2, "The next save writes schema2")
	var again: Dictionary = Save.decode(encoded.text)
	_check(again.ok and again.migrated_from==0 and _fingerprint(again.state)==_fingerprint(migrated.state), "Schema2 reload never reapplies migration defaults")
	var wrong: Dictionary = historical.duplicate(true)
	wrong.content_id = "sounding-basin-v1"
	_check(not Save.decode(JSON.stringify(wrong)).ok, "Migration never accepts the incompatible v1 geography")
	wrong = historical.duplicate(true)
	wrong.state.player.health = 900
	_check(not Save.decode(JSON.stringify(wrong)).ok, "Legacy checksum is verified before migration")
	wrong = historical.duplicate(true)
	wrong.state.player.nutrition = 800
	_check(not Save.decode(JSON.stringify(wrong)).ok, "Hybrid legacy/new state is not silently treated as a valid historical save")
	var sim := _sheltered()
	var invalid_states: Array = []
	var candidate: Dictionary = sim.snapshot(); candidate.player.nutrition = 1001; invalid_states.append(candidate)
	candidate = sim.snapshot(); candidate.player.inventory.raw_roots = -1; invalid_states.append(candidate)
	candidate = sim.snapshot(); candidate.world.roof_repaired = 1; invalid_states.append(candidate)
	candidate = sim.snapshot(); candidate.world.catchment_progress = 1; invalid_states.append(candidate)
	candidate = sim.snapshot(); candidate.world.roof_repaired = true; candidate.world.catchment_progress = 90; invalid_states.append(candidate)
	candidate = sim.snapshot(); candidate.world.roof_repaired = true; candidate.world.cistern_water = 6; candidate.world.catchment_progress = 1; invalid_states.append(candidate)
	candidate = sim.snapshot(); candidate.world.cistern_water = 7; invalid_states.append(candidate)
	candidate = sim.snapshot(); candidate.world.roots_remaining = 3; invalid_states.append(candidate)
	for invalid in invalid_states:
		_check(not Save.encode(invalid).ok, "Schema2 rejects invalid provisions and hidden catchment reserves")
	var continuing := _sheltered()
	continuing.state.world.roof_repaired = true
	continuing.state.world.cistern_water = 0
	continuing.state.world.catchment_progress = 47
	_set_fixture_time(continuing, 400)
	var saved: Dictionary = Save.encode(continuing.snapshot())
	var loaded: Dictionary = Save.decode(saved.text)
	var resumed := _fresh()
	resumed.state = loaded.state
	continuing.dispatch({"type":"wait","duration":60})
	resumed.dispatch({"type":"wait","duration":60})
	_check(_fingerprint(continuing.state)==_fingerprint(resumed.state), "Partial rain collection and ecology resume exactly after schema2 save/load")
