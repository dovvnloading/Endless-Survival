extends SceneTree
## Native frames exposed repeated diagonal rows. Test the actual filtered prop
## records, including cache regeneration and the frozen schema-3 compatibility
## boundary, rather than only checking the implementation's hash outputs.
const World = preload("res://src/content/expedition_world.gd")
const Previous = preload("res://src/content/expedition_world_v1.gd")
var checks := 0
var failures: Array[String] = []
var outer_records := 0
var distribution_chunks := 0
var minimum_phase_bins := 16

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var original_count := 0
	var frozen_band: Array = []
	for z in range(-4, 4):
		for x in range(-4, 4):
			var chunk := Vector2i(x, z)
			var historical: Array = Previous.scenery_in_chunk(chunk)
			var current: Array = World.scenery_in_chunk(chunk)
			if historical.size() > frozen_band.size(): frozen_band = historical
			var unchanged := true
			for record in current:
				unchanged = unchanged and historical.has(record)
				original_count += 1
			_check(unchanged, "%s preserves every remaining original scenery record exactly" % chunk)
			var exact_hash := true
			for salt in range(1, 96):
				exact_hash = exact_hash and World._hash(x, z, salt) == Previous._hash(x, z, salt)
			_check(exact_hash, "%s retains the frozen hash bit-for-bit" % chunk)
	_check(frozen_band.size() >= 12 and _phase_bins(frozen_band) <= 2, "The position-band detector recognizes the frozen diagonal-row fixture")
	var saved: Dictionary = {}
	var no_legacy_overlap := true
	for z in range(-12, 12):
		for x in range(-12, 12):
			if x >= -4 and x <= 3 and z >= -4 and z <= 3: continue
			var chunk := Vector2i(x, z)
			var records: Array = World.scenery_in_chunk(chunk)
			saved[chunk] = records.duplicate(true)
			outer_records += records.size()
			for record in records:
				## Every previously valid capsule was contained by this square.
				## No newly positioned outer prop may occupy any of that area.
				var nearest := Vector2(clampf(record.x, -256.0, 256.0), clampf(record.z, -256.0, 256.0))
				no_legacy_overlap = no_legacy_overlap and Vector2(record.x, record.z).distance_to(nearest) >= float(record.radius)
			if records.size() >= 12:
				var bins: int = _phase_bins(records)
				minimum_phase_bins = mini(minimum_phase_bins, bins)
				distribution_chunks += 1
				_check(bins >= 6, "%s spreads %d actual prop positions across at least six modular-difference bins (got %d)" % [chunk, records.size(), bins])
	_check(no_legacy_overlap, "New outer prop footprints cannot obstruct any original-region saved capsule")
	_check(distribution_chunks > 300, "Position-band coverage includes populated chunks across the expanded region")
	var first: Vector2i = saved.keys()[0]
	_check(not World._scenery_cache.has(first), "The first measured outer chunk has actually left the bounded cache")
	for chunk in saved:
		_check(World.scenery_in_chunk(chunk) == saved[chunk], "%s regenerates identical positions, sizes, headings and collision radii after eviction" % chunk)
	_check(int(World.cache_metrics().scenery_entries) <= World.MAX_SCENERY_CACHE, "Whole-world regeneration retains the fixed scenery cache limit")
	var output := "res://reports/local/expedition-scenery.json"
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--output="):
			output = argument.trim_prefix("--output=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output.get_base_dir()))
	var file := FileAccess.open(output, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"status": "passed" if failures.is_empty() else "failed", "checks": checks, "failures": failures,
			"original_chunks": 64, "preserved_original_records": original_count, "outer_chunks": saved.size(), "outer_records": outer_records,
			"distribution_chunks": distribution_chunks, "minimum_occupied_phase_bins_of_16": minimum_phase_bins,
			"scope": "Deterministic actual-record distribution and legacy placement compatibility; not a visual ecology or randomness certification."}, "\t", true))
		file.close()
	else:
		_check(false, "The scenery placement report writes")
	print("EXPEDITION SCENERY: %d checks, %d failures" % [checks, failures.size()])
	for failure in failures:
		push_error(failure)
	quit(0 if failures.is_empty() else 1)

func _phase_bins(records: Array) -> int:
	var occupied: Dictionary = {}
	for record in records:
		## A fixed modular difference is the photographed family of parallel
		## lines, independent of which chunk contains the prop or its model.
		var phase: float = fposmod((float(record.x) - float(record.z)) / 64.0, 1.0)
		occupied[mini(15, floori(phase * 16.0))] = true
	return occupied.size()

func _check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures.append(label)
