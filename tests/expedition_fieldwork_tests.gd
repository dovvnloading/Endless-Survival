extends SceneTree
## Behavior tests for the expanded circuit. Position fixtures isolate work rules;
## complete walking journeys are exercised by the atlas/environment suite.

const Expedition = preload("res://src/simulation/expedition.gd")
const Store = preload("res://src/persistence/expedition_store.gd")
const Fieldwork = preload("res://src/simulation/fieldwork.gd")
const Atlas = preload("res://src/content/expedition_atlas.gd")
const Region = preload("res://src/content/expedition_world.gd")
const LegacyRegion = preload("res://src/content/expedition_world_v1.gd")
const World = preload("res://src/content/world_definition.gd")
const Weather = preload("res://src/simulation/weather.gd")

var checks := 0
var failures: Array[String] = []

func _initialize() -> void:
	_test_preview_and_context()
	_test_finite_cache()
	_test_waystations()
	_test_observations_and_report()
	_test_schema4_rejection()
	_test_schema3_migration()
	print("EXPEDITION FIELDWORK: %d checks, %d failures" % [checks, failures.size()])
	for failure in failures:
		print("FAIL: " + failure)
	var report := {"checks": checks, "failures": failures, "suite": "expanded field circuit and strict migration"}
	DirAccess.make_dir_recursive_absolute("res://reports/local")
	var out := FileAccess.open("res://reports/local/expedition-fieldwork.json", FileAccess.WRITE)
	if out:
		out.store_string(JSON.stringify(report, "\t", true))
		out.close()
	quit(0 if failures.is_empty() else 1)

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)

func _new():
	var sim = Expedition.new()
	sim.new_game(81733)
	return sim

func _place(sim, id: String) -> void:
	var point: Array = Region.SITES[id].position
	sim.state.exploration.x_mm = roundi(float(point[0]) * 1000.0)
	sim.state.exploration.z_mm = roundi(float(point[1]) * 1000.0)
	sim._project_cell()

func _ticks(sim, count: int) -> void:
	for tick in range(count):
		sim.step()

func _finish(sim) -> void:
	if not sim.state.exploration.job.is_empty():
		_ticks(sim, int(sim.state.exploration.job.duration_ticks) - int(sim.state.exploration.job.elapsed_ticks))

func _test_preview_and_context() -> void:
	var sim = _new()
	var before: Dictionary = sim.snapshot()
	_check(not sim.start_action("recover_cache", 0, "ash_cache").ok, "Distant cache work rejects")
	_check(not sim.start_action("repair_camp", 0, "missing").ok, "Unknown site rejects")
	_check(not sim.start_action("drink", 0, "mast").ok, "Portable action rejects a forged fixed anchor")
	_check(not sim.preview({"type": "drink", "site_id": 3}).ok, "Non-string worksite input rejects")
	_check(sim.snapshot() == before, "Invalid site requests preserve every authoritative field")
	_place(sim, "ash_cache")
	before = sim.snapshot()
	var quote: Dictionary = sim.preview_action("recover_cache")
	_check(quote.ok and quote.site_id == "ash_cache" and int(quote.duration_ticks) == 320, "Nearby cache resolves an exact eight-minute job")
	_check(sim.snapshot() == before, "Field preview is read-only")
	var kinds: Array[String] = []
	for offered in sim.available_actions():
		kinds.append(offered.kind)
	_check("recover_cache" in kinds and "drink" in kinds and not "repair_roof" in kinds, "Site action list matches actual context and carried actions")
	var objectives: Dictionary = sim.exploration_objectives()
	_check(objectives.total == 9 and objectives.completed == 0 and not str(objectives.next_site_id).is_empty(), "Circuit presents nine persistent obligations and a useful destination")
	_check(Store.encode(sim.snapshot()).ok, "Expanded-site position and initial field state are save-valid")
	_place(sim, "ash_waystation")
	for cache_id in sim.state.fieldwork.caches:
		for item in sim.state.fieldwork.caches[cache_id]:
			sim.state.fieldwork.caches[cache_id][item] = 0
	objectives = sim.exploration_objectives()
	_check(objectives.next_site_id == "ash_waystation" and "Bring 1 fitting and 2 reed bundles" in objectives.detail
		and not "Recover field supplies" in objectives.detail, "Depleted supplies never make an unrepaired refuge masquerade as a material cache")

func _test_finite_cache() -> void:
	var sim = _new()
	_place(sim, "ash_cache")
	sim.state.player.inventory.water = 5
	var original_stock: Dictionary = sim.state.fieldwork.caches.ash_cache.duplicate(true)
	var quote: Dictionary = sim.preview_action("recover_cache")
	_check(quote.ok and int(quote.quoted_items.water) == 1, "Cache quote honors six carried water and retains the excess")
	_check(sim.start_action("recover_cache").ok, "Finite cache recovery starts")
	_ticks(sim, 37)
	var saved: Dictionary = Store.encode(sim.snapshot())
	var copy = _new()
	_check(saved.ok and Store.restore_text(copy, saved.text).ok, "Cache midtask quote and partial minute survive restore")
	_ticks(sim, 22)
	_ticks(copy, 22)
	_check(sim.snapshot() == copy.snapshot(), "Cache continuation after restore has identical full state")
	_check(sim.cancel_action().ok and sim.state.fieldwork.caches.ash_cache == original_stock and sim.state.player.inventory.water == 5, "Cancelled recovery grants no supplies and keeps the source intact")
	_check(sim.start_action("recover_cache").ok, "Cancelled cache recovery can be restarted")
	_ticks(sim, 319)
	_check(sim.state.fieldwork.caches.ash_cache == original_stock, "Cache remains unchanged until its last exact tick")
	var result: Dictionary = sim.step()
	_check(result.completed and sim.state.player.inventory.water == 6 and sim.state.fieldwork.caches.ash_cache.water == original_stock.water - 1, "Cache completion transfers one water and retains overflow")
	_check(sim.state.player.inventory.scrap == original_stock.scrap and sim.state.fieldwork.caches.ash_cache.scrap == 0, "Finite repair materials transfer once")
	var after: Dictionary = sim.snapshot()
	_check(not sim.start_action("recover_cache").ok and sim.snapshot() == after, "Full water allowance prevents an empty or duplicated recovery")
	for remaining in range(int(original_stock.water) - 1):
		_check(sim.start_action("drink").ok, "A carried drink frees a cache-water allowance")
		_finish(sim)
		_check(sim.start_action("recover_cache").ok, "Remaining finite cache water can be collected later")
		_finish(sim)
	_check(Fieldwork.cache_empty(sim.state, "ash_cache") and sim.site_status("ash_cache").cache_taken, "Cache becomes depleted only after every retained supply is collected")
	_check(sim.state.player.inventory.scrap == original_stock.scrap and not sim.start_action("recover_cache").ok, "Repeated cache visits cannot duplicate depleted materials")
	_check(Store.encode(sim.snapshot()).ok, "Partial and complete cache transfers preserve valid saves")

func _test_waystations() -> void:
	var sim = _new()
	_place(sim, "ash_waystation")
	_check(not sim.start_action("rest", 30).ok and not sim.start_action("draw_water").ok, "Unrestored waystation does not grant shelter work or its sealed water")
	_check(not sim.start_action("repair_camp").ok, "Waystation restoration requires actual carried materials")
	sim.state.player.inventory.scrap = 1
	sim.state.player.inventory.reed = 2
	_check(sim.start_action("repair_camp").ok, "Waystation restoration accepts its physical materials")
	_ticks(sim, 57)
	_check(sim.cancel_action().ok and not sim.state.fieldwork.camps.ash_waystation.repaired and sim.state.player.inventory.scrap == 1, "Interrupted restoration retains unspent completion materials")
	_check(sim.start_action("repair_camp").ok, "Restoration restarts with the same finite materials")
	var saved: Dictionary = Store.encode(sim.snapshot())
	var copy = _new()
	_check(saved.ok and Store.restore_text(copy, saved.text).ok, "Active restoration validates and restores")
	_finish(sim)
	_finish(copy)
	_check(sim.snapshot() == copy.snapshot(), "Restored repair finishes with identical resources, time and history")
	_check(sim.state.fieldwork.camps.ash_waystation.repaired and sim.state.player.inventory.scrap == 0 and sim.state.player.inventory.reed == 0, "Repair consumes one fitting and two reed bundles exactly once")
	_check(not sim.start_action("repair_camp").ok and sim.nearest_site().action == "rest", "Restored refuge cannot repeat its repair and main interaction changes to rest")
	sim.state.exploration.z_mm += 3100
	sim._project_cell()
	_check(not sim.start_action("rest", 30).ok, "Rest cannot begin just beyond the camp's actual roof coverage")
	_place(sim, "ash_waystation")
	var warmth: int = int(sim.state.player.warmth)
	_check(sim.start_action("rest", 30).ok, "Rest is available under the restored waystation roof")
	_finish(sim)
	_check(int(sim.state.player.warmth) > warmth and sim.state.exploration.wetness == 0, "A restored remote roof gives real warmth and dry recovery")
	var water_before: int = int(sim.state.fieldwork.camps.ash_waystation.water)
	var quote: Dictionary = sim.preview_action("draw_water")
	_check(quote.ok and int(quote.transfer_count) == 3, "Remote drawing quotes its own cistern rather than Witness Nine")
	_check(sim.start_action("draw_water").ok, "Remote water transfer starts")
	_finish(sim)
	_check(sim.state.fieldwork.camps.ash_waystation.water == water_before - 3 and sim.state.player.inventory.water == 5 and sim.state.world.cistern_water == 2, "Remote draw conserves the correct finite cistern and leaves Witness Nine unchanged")
	sim.state.player.inventory.raw_roots = 2
	sim.state.player.inventory.reed = 1
	_check(sim.start_action("cook").ok and sim.state.player.inventory.raw_roots == 0, "Cooking at a restored remote hearth spends ingredients at acceptance")
	_finish(sim)
	_check(sim.state.player.inventory.ration == 3, "Completed remote cooking yields the ordinary two rations")
	var rain = _new()
	_place(rain, "shelter")
	rain.state.fieldwork.camps.ash_waystation.repaired = true
	var start := -1
	for minute in range(0, 4000, 20):
		var wet := true
		for offset in range(91):
			if float(Weather.sample(float(minute + offset), 81733).rain) < 0.20:
				wet = false
				break
		if wet:
			start = minute
			break
	_check(start >= 0, "Fixture identifies ninety complete rainy minutes from the actual weather model")
	if start >= 0:
		rain.state.minute = start
		rain.state.world.brine_mm = World.water_at(start)
		_ticks(rain, 90 * Expedition.TICKS_PER_MINUTE)
		_check(rain.state.fieldwork.camps.ash_waystation.water == 4, "A repaired distant waystation collects the same authoritative rain while the player is elsewhere")
		_check(rain.state.fieldwork.camps.glass_waystation.water == Atlas.CAMP_INITIAL_WATER, "An unrestored distant waystation receives no retroactive collection")
		for minute in range(500):
			Fieldwork.advance_minute(rain.state, true)
		_check(rain.state.fieldwork.camps.ash_waystation.water == Atlas.CAMP_CAPACITY and rain.state.fieldwork.camps.ash_waystation.catchment_progress == 0, "Full remote cistern discards excess collection rather than banking hidden overflow")
		_check(Store.encode(rain.snapshot()).ok, "Distant progression leaves a fully valid persistent state")

func _test_observations_and_report() -> void:
	var sim = _new()
	_place(sim, "ridge")
	_check(sim.start_action("survey_landmark").ok, "Original scenic destinations now support actual field work")
	_finish(sim)
	_check(sim.state.fieldwork.surveys.ridge and not sim.start_action("survey_landmark").ok, "Original observation is persistent and cannot repeat its reward")
	_place(sim, "mast")
	_check(not sim.start_action("file_report").ok, "Report rejects an incomplete outer circuit")
	sim.state.player.inventory.scrap = Atlas.WAYSTATIONS.size()
	sim.state.player.inventory.reed = Atlas.WAYSTATIONS.size() * 2
	for id in Atlas.WAYSTATIONS:
		_place(sim, id)
		_check(sim.start_action("repair_camp").ok, "Circuit repair starts at " + id)
		_finish(sim)
	for id in Atlas.SURVEY_SITES:
		_place(sim, id)
		_check(sim.start_action("survey_landmark").ok, "Outer observation starts at " + id)
		_finish(sim)
	var progress: Dictionary = sim.exploration_objectives()
	_check(progress.completed == 8 and progress.report_ready and progress.next_site_id == "mast", "Completed circuit sends the player back to Witness Nine")
	_place(sim, "mast")
	_check(sim.nearest_site().action == "file_report" and sim.start_action("file_report").ok, "Witness mast offers report filing when obligations are fulfilled")
	_ticks(sim, 45)
	_check(sim.cancel_action().ok and not sim.state.fieldwork.report_filed, "Interrupted report filing does not complete the circuit")
	_check(sim.start_action("file_report").ok, "Report filing can be explicitly restarted")
	_finish(sim)
	_check(sim.state.fieldwork.report_filed and sim.exploration_objectives().completed == 9, "Completed report persists all nine circuit obligations")
	_check(not sim.start_action("file_report").ok, "Filed report cannot grant repeated completion rewards")
	_check(Store.encode(sim.snapshot()).ok, "Completed regional progression is save-valid")

func _test_schema4_rejection() -> void:
	var sim = _new()
	var variants: Array[Dictionary] = []
	var bad: Dictionary = sim.snapshot()
	bad.erase("fieldwork")
	variants.append(bad)
	bad = sim.snapshot()
	bad.fieldwork.camps.ash_waystation.water = 7
	variants.append(bad)
	bad = sim.snapshot()
	bad.fieldwork.camps.ash_waystation.catchment_progress = 1
	variants.append(bad)
	bad = sim.snapshot()
	bad.fieldwork.caches.ash_cache.scrap += 1
	variants.append(bad)
	bad = sim.snapshot()
	bad.fieldwork.caches.ash_cache.water = 1.5
	variants.append(bad)
	bad = sim.snapshot()
	bad.fieldwork.surveys.ash_crown = 1
	variants.append(bad)
	bad = sim.snapshot()
	bad.fieldwork.report_filed = true
	variants.append(bad)
	bad = sim.snapshot()
	bad.fieldwork.camps.erase("ash_waystation")
	variants.append(bad)
	for i in range(variants.size()):
		_check(not Store.encode(variants[i]).ok, "Malformed schema4 field state rejects: case %d" % i)
	_place(sim, "ash_cache")
	sim.start_action("recover_cache")
	bad = sim.snapshot()
	bad.exploration.job.site_id = "glass_cache"
	_check(not Store.encode(bad).ok, "Active cache cannot change its physical source")
	bad = sim.snapshot()
	bad.exploration.job.quoted_items.water += 1
	_check(not Store.encode(bad).ok, "Active cache quote cannot exceed its original transfer")
	bad = sim.snapshot()
	bad.exploration.job.quoted_items.scrap = 0.5
	_check(not Store.encode(bad).ok, "Fractional quoted resources reject before numeric normalization")
	bad = sim.snapshot()
	bad.exploration.job.quoted_items.scrap = {"unexpected": [1, {"nested": 2}]}
	_check(not Store.encode(bad).ok, "Nested cache reward payload rejects before recursive normalization")
	sim.cancel_action()
	_place(sim, "ash_waystation")
	sim.state.player.inventory.scrap = 1
	sim.state.player.inventory.reed = 2
	sim.start_action("repair_camp")
	bad = sim.snapshot()
	bad.fieldwork.camps.ash_waystation.repaired = true
	_check(not Store.encode(bad).ok, "Active restoration of an already repaired station rejects")
	bad = sim.snapshot()
	bad.player.inventory.scrap = 0
	_check(not Store.encode(bad).ok, "Active restoration without its completion materials rejects")
	sim.cancel_action()
	_place(sim, "ash_crown")
	sim.start_action("survey_landmark")
	bad = sim.snapshot()
	bad.fieldwork.surveys.ash_crown = true
	_check(not Store.encode(bad).ok, "Active observation at an already observed site rejects")
	var before: Dictionary = sim.snapshot()
	var wire: String = _wire(4, Region.CONTENT_ID, bad)
	_check(not Store.restore_text(sim, wire).ok and sim.snapshot() == before, "Correctly hashed but inconsistent portable import preserves the live task")

func _test_schema3_migration() -> void:
	## Authentic fixtures were generated by the unmodified PR1 merged source at
	## 0a3931b8b5001bc4c1d32511ae1015336ee9287b using its schema3 encoder.
	for kind in ["drink", "cook"]:
		var text: String = FileAccess.get_file_as_string("res://tests/fixtures/schema3_mid_" + kind + ".json")
		var envelope: Dictionary = JSON.parse_string(text)
		var decoded: Dictionary = Store.decode(text)
		_check(decoded.ok and int(decoded.get("migrated_from", 0)) == 3, "Authentic schema3 mid-" + kind + " migrates explicitly")
		if not decoded.ok:
			continue
		var old_fields: Dictionary = decoded.state.duplicate(true)
		old_fields.erase("fieldwork")
		old_fields.exploration.job.erase("site_id")
		old_fields.exploration.job.erase("quoted_items")
		_check(old_fields == Store._normalize(envelope.state), "Migration preserves every existing mid-" + kind + " field exactly")
		_check(decoded.state.fieldwork == Fieldwork.initial_state(), "Migration initializes new sites without retroactive rain or claims")
		var sim = _new()
		Store.restore_text(sim, text)
		var new_save: Dictionary = Store.encode(sim.snapshot())
		_check(new_save.ok and int(JSON.parse_string(new_save.text).version) == 4, "Migrated watch subsequently saves only schema4")
		var copy = _new()
		Store.restore_text(copy, new_save.text)
		_finish(sim)
		_finish(copy)
		_check(sim.snapshot() == copy.snapshot(), "Migrated mid-" + kind + " continuation matches a current-format reload")
		if kind == "drink":
			_check(sim.state.player.inventory.water == 1 and sim.state.player.hydration == 1000, "Migrated drink consumes no second water and grants exactly one completion")
		else:
			_check(sim.state.player.inventory.raw_roots == 0 and sim.state.player.inventory.reed == 0 and sim.state.player.inventory.ration == 3, "Migrated cooking neither respends ingredients nor duplicates its rations")
		var corrupt: Dictionary = envelope.state.duplicate(true)
		corrupt.exploration.x_mm = 400000
		corrupt.exploration.z_mm = 400000
		corrupt.player.cell = [200, 200]
		corrupt.exploration.job = {}
		_check(not Store.decode(_wire(3, LegacyRegion.CONTENT_ID, corrupt)).ok, "Schema3 cannot use expanded bounds to bypass its original geographic contract")
		corrupt = envelope.state.duplicate(true)
		corrupt.exploration.discovered.append("ash_waystation")
		_check(not Store.decode(_wire(3, LegacyRegion.CONTENT_ID, corrupt)).ok, "Schema3 cannot smuggle an unknown future discovery into migration")
		corrupt = envelope.state.duplicate(true)
		corrupt.exploration.x_mm = -8000
		corrupt.exploration.z_mm = -6000
		corrupt.player.cell = [-4, -3]
		corrupt.exploration.job = {}
		_check(not Store.decode(_wire(3, LegacyRegion.CONTENT_ID, corrupt)).ok, "Schema3 original solid exclusions remain enforced before migration")
		var invalid_digest: Dictionary = envelope.duplicate(true)
		invalid_digest.state.player.inventory.water += 1
		_check(not Store.decode(JSON.stringify(invalid_digest)).ok, "Old canonical integrity is checked before adding new fields")
		var before: Dictionary = sim.snapshot()
		_check(not Store.restore_text(sim, JSON.stringify(invalid_digest)).ok and sim.snapshot() == before, "Failed legacy migration preserves the full live expedition")

func _wire(version: int, content_id: String, state: Dictionary) -> String:
	var normalized: Dictionary = Store._normalize(state)
	return JSON.stringify({"version": version, "content_id": content_id, "sha256": JSON.stringify(normalized, "", true).sha256_text(), "state": state}, "", true)
