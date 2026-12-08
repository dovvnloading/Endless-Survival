extends RefCounted
## Schema 4 field-circuit saves, with strict schema-3 migration. Whole-snapshot validation includes fine
## position, tick remainders, exposure history and already-started action jobs.
## The digest detects accidental corruption; it is deliberately not anti-cheat or encryption.

const World = preload("res://src/content/world_definition.gd")
const Region = preload("res://src/content/expedition_world.gd")
const Expedition = preload("res://src/simulation/expedition.gd")
const LegacyRegion = preload("res://src/content/expedition_world_v1.gd")
const Fieldwork = preload("res://src/simulation/fieldwork.gd")
const Atlas = preload("res://src/content/expedition_atlas.gd")
const VERSION := 4
const LEGACY_VERSION := 3
const LEGACY_JOB_KINDS := ["salvage", "survey", "rest", "forage", "bandage", "drink", "repair_roof", "draw_water", "harvest", "cook", "eat"]
const MAX_BYTES := 262144
const MAX_MINUTE := 10000000
const STAT_KEYS := ["health", "warmth", "hydration", "fatigue", "stress", "bleeding", "nutrition"]
const ITEM_KEYS := ["water", "dressing", "scrap", "ration", "reed", "raw_roots"]

static func encode(state: Dictionary) -> Dictionary:
	var candidate: Dictionary = _validate_state(state)
	if not candidate.ok:
		return candidate
	var payload: String = JSON.stringify(candidate.state, "", true)
	var envelope: Dictionary = {"version": VERSION, "content_id": Region.CONTENT_ID, "sha256": payload.sha256_text(), "state": candidate.state}
	return {"ok": true, "text": JSON.stringify(envelope, "\t", true), "reason": ""}

static func decode(text: String) -> Dictionary:
	if text.to_utf8_buffer().size() > MAX_BYTES:
		return _bad("Save exceeds the permitted size.")
	var parser := JSON.new()
	if parser.parse(text) != OK:
		return _bad("Save is not valid JSON.")
	var envelope: Variant = parser.data
	if not envelope is Dictionary:
		return _bad("Save envelope must be an object.")
	if not _exact_keys(envelope, ["version", "content_id", "sha256", "state"]):
		return _bad("Save envelope fields do not match a supported version.")
	if not _int_in(envelope.version, LEGACY_VERSION, VERSION):
		return _bad("This expedition reads schemas 3 and 4. Historical turn-based watches use different geography and time rules; keep them with the earlier game.")
	var legacy: bool = int(envelope.version) == LEGACY_VERSION
	var expected_content: String = LegacyRegion.CONTENT_ID if legacy else Region.CONTENT_ID
	if envelope.content_id != expected_content:
		return _bad("Save belongs to a different world-content revision.")
	if not envelope.sha256 is String or envelope.sha256.length() != 64:
		return _bad("Save integrity digest is invalid.")
	if not envelope.state is Dictionary:
		return _bad("Save state must be an object.")
	var validated: Dictionary = _validate_state(envelope.state, legacy)
	if not validated.ok:
		return validated
	var canonical: String = JSON.stringify(validated.state, "", true)
	if canonical.sha256_text() != envelope.sha256:
		return _bad("Save integrity check failed. The live watch is unchanged.")
	if legacy:
		var migrated: Dictionary = validated.state.duplicate(true)
		migrated.fieldwork = Fieldwork.initial_state()
		if not migrated.exploration.job.is_empty():
			migrated.exploration.job.site_id = str(Expedition.ACTIONS[migrated.exploration.job.kind].poi)
			migrated.exploration.job.quoted_items = {}
		var checked: Dictionary = _validate_state(migrated)
		if not checked.ok:
			return _bad("This earlier expedition cannot be placed safely in the expanded basin: " + str(checked.reason))
		return {"ok": true, "state": checked.state, "reason": "Schema-3 expedition restored in the expanded basin. Existing position, supplies, history and active work are preserved; new field sites begin unused.", "migrated_from": LEGACY_VERSION}
	return {"ok": true, "state": validated.state, "reason": "", "migrated_from": 0}

static func save(simulation: RefCounted, path: String = "user://rill-expedition.json") -> Dictionary:
	var encoded: Dictionary = encode(simulation.snapshot())
	if not encoded.ok:
		return encoded
	var temporary: String = path + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return _bad("Cannot write save staging file (error %d)." % FileAccess.get_open_error())
	file.store_string(encoded.text)
	file.flush()
	var write_error: Error = file.get_error()
	file.close()
	if write_error != OK:
		return _bad("Save write did not complete (error %d)." % write_error)
	## Validate the bytes actually written before replacing the previous good save.
	var verified: Dictionary = decode(FileAccess.get_file_as_string(temporary))
	if not verified.ok:
		return verified
	var error: Error = DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary), ProjectSettings.globalize_path(path))
	if error != OK:
		return _bad("Cannot atomically replace save (error %d). Previous save retained." % error)
	return {"ok": true, "reason": "Watch saved.", "path": path}

static func load_into(simulation: RefCounted, path: String = "user://rill-expedition.json") -> Dictionary:
	if not FileAccess.file_exists(path):
		return _bad("There is no saved watch yet.")
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return _bad("Cannot open the saved watch.")
	if file.get_length() > MAX_BYTES:
		file.close()
		return _bad("Save exceeds the permitted size.")
	var text: String = file.get_as_text()
	file.close()
	var restored: Dictionary = restore_text(simulation, text)
	if restored.ok:
		restored.path = path
	return restored

static func restore_text(simulation: RefCounted, text: String) -> Dictionary:
	## Native files and portable browser imports share one validation boundary.
	## A failed decode never alters the currently running watch.
	var decoded: Dictionary = decode(text)
	if not decoded.ok:
		return {"ok": false, "reason": decoded.reason, "migrated_from": 0}
	simulation.state = decoded.state.duplicate(true)
	return {"ok": true, "reason": decoded.reason if int(decoded.migrated_from) > 0 else "Watch restored.", "migrated_from": decoded.migrated_from}

static func _validate_state(raw: Dictionary, legacy: bool = false) -> Dictionary:
	var root_fields: Array = ["seed", "rng_state", "minute", "turn", "player", "world", "log", "exploration"]
	if not legacy:
		root_fields.append("fieldwork")
	if not _exact_keys(raw, root_fields):
		return _bad("State fields do not match this save version.")
	for key in ["seed", "rng_state"]:
		if not _int_in(raw[key], 1, 2147483646):
			return _bad("Invalid deterministic random state.")
	if not _int_in(raw.minute, 0, MAX_MINUTE) or not _int_in(raw.turn, 0, 1000000000):
		return _bad("Invalid watch time.")
	if not raw.player is Dictionary or not raw.world is Dictionary or not raw.log is Array:
		return _bad("State sections have invalid types.")
	var p: Dictionary = raw.player
	var player_fields: Array = ["cell", "health", "warmth", "hydration", "fatigue", "stress", "bleeding", "inventory", "alive"]
	player_fields.append("nutrition")
	if not _exact_keys(p, player_fields):
		return _bad("Player fields do not match this save version.")
	if not _valid_region_cell(p.cell, legacy):
		return _bad("Invalid player position.")
	for key in STAT_KEYS:
		if not _int_in(p[key], 0, 1000):
			return _bad("Invalid player condition: %s." % key)
	if not p.alive is bool or p.alive != (int(p.health) > 0):
		return _bad("Player life state is inconsistent.")
	var item_fields: Array = ITEM_KEYS
	if not p.inventory is Dictionary or not _exact_keys(p.inventory, item_fields):
		return _bad("Inventory fields do not match this save version.")
	for key in item_fields:
		if not _int_in(p.inventory[key], 0, 100000):
			return _bad("Invalid inventory quantity.")
	var w: Dictionary = raw.world
	var world_fields: Array = ["brine_mm", "cargo_salvaged", "mast_surveyed", "reeds_remaining", "wildlife"]
	world_fields.append_array(["roof_repaired", "cistern_water", "catchment_progress", "roots_remaining"])
	if not _exact_keys(w, world_fields):
		return _bad("World fields do not match this save version.")
	if not _int_in(w.brine_mm, World.LOW_WATER_MM, World.HIGH_WATER_MM) or int(w.brine_mm) != World.water_at(int(raw.minute)):
		return _bad("Tide state does not agree with the saved time.")
	if not w.cargo_salvaged is bool or not w.mast_surveyed is bool or not _int_in(w.reeds_remaining, 0, 4):
		return _bad("Invalid point-of-interest state.")
	if not w.roof_repaired is bool or not _int_in(w.cistern_water, 0, World.CISTERN_CAPACITY) or not _int_in(w.catchment_progress, 0, World.RAIN_MINUTES_PER_WATER - 1):
		return _bad("Invalid roof catchment or cistern state.")
	if (not w.roof_repaired or int(w.cistern_water) == World.CISTERN_CAPACITY) and int(w.catchment_progress) != 0:
		return _bad("Broken or full catchment cannot retain hidden collection progress.")
	if not _int_in(w.roots_remaining, 0, World.ROOT_STOCK_CAPACITY):
		return _bad("Invalid accessible root stock.")
	if not w.wildlife is Array or w.wildlife.size() != 2:
		return _bad("Wildlife population does not match the basin revision.")
	var ids: Array = []
	for animal in w.wildlife:
		if not animal is Dictionary or not _exact_keys(animal, ["id", "cell", "behavior", "reserve"]):
			return _bad("Invalid wildlife record.")
		if not animal.id in ["grazer-01", "grazer-02"] or animal.id in ids:
			return _bad("Invalid or duplicate wildlife identity.")
		ids.append(animal.id)
		if not _valid_cell(animal.cell) or World.is_solid([int(animal.cell[0]), int(animal.cell[1])]) or not _int_in(animal.reserve, 0, 1000):
			return _bad("Invalid wildlife state.")
		if not animal.behavior in ["grazing", "seeking high ground"]:
			return _bad("Invalid wildlife behavior.")
	if raw.log.size() > 32:
		return _bad("Saved journal exceeds its bounded history.")
	var last_minute: int = -1
	for entry in raw.log:
		if not entry is Dictionary or not _exact_keys(entry, ["minute", "text", "kind"]):
			return _bad("Invalid journal entry.")
		if not _int_in(entry.minute, 0, int(raw.minute)) or int(entry.minute) < last_minute:
			return _bad("Journal time is inconsistent.")
		last_minute = int(entry.minute)
		if not entry.text is String or entry.text.length() > 512 or not entry.kind in ["discovery", "action", "danger", "world"]:
			return _bad("Invalid journal content.")
	if not legacy:
		var field_error: String = _validate_fieldwork(raw)
		if not field_error.is_empty():
			return _bad(field_error)
	var exploration_error: String = _validate_exploration(raw, legacy)
	if not exploration_error.is_empty():
		return _bad(exploration_error)
	## Every numeric field has been checked as an integer before normalization.
	return {"ok": true, "state": _normalize(raw), "reason": ""}

static func _normalize(value: Variant) -> Variant:
	if value is Dictionary:
		var result: Dictionary = {}
		for key in value:
			result[key] = _normalize(value[key])
		return result
	if value is Array:
		var result: Array = []
		for item in value:
			result.append(_normalize(item))
		return result
	if value is float:
		return int(value)
	return value

static func _validate_fieldwork(raw: Dictionary) -> String:
	if not raw.fieldwork is Dictionary or not _exact_keys(raw.fieldwork, ["camps", "caches", "surveys", "report_filed"]):
		return "Fieldwork fields do not match schema 4."
	var field: Dictionary = raw.fieldwork
	if not field.camps is Dictionary or not _exact_keys(field.camps, Atlas.WAYSTATIONS):
		return "Waystation identities do not match this basin revision."
	for id in Atlas.WAYSTATIONS:
		var camp: Variant = field.camps[id]
		if not camp is Dictionary or not _exact_keys(camp, ["repaired", "water", "catchment_progress"]):
			return "Invalid waystation record."
		if not camp.repaired is bool or not _int_in(camp.water, 0, Atlas.CAMP_CAPACITY) or not _int_in(camp.catchment_progress, 0, World.RAIN_MINUTES_PER_WATER - 1):
			return "Invalid waystation repair or water state."
		if not camp.repaired and int(camp.water) != Atlas.CAMP_INITIAL_WATER:
			return "An unrestored waystation cannot draw or replenish its sealed cistern."
		if (not camp.repaired or int(camp.water) == Atlas.CAMP_CAPACITY) and int(camp.catchment_progress) != 0:
			return "An unrestored or full waystation cannot retain hidden rain collection progress."
	if not field.caches is Dictionary or not _exact_keys(field.caches, Atlas.CACHES.keys()):
		return "Field-cache identities do not match this basin revision."
	for id in Atlas.CACHES:
		var contents: Variant = field.caches[id]
		if not contents is Dictionary or not _exact_keys(contents, Atlas.CACHES[id].keys()):
			return "Field-cache item fields do not match their source."
		for item in Atlas.CACHES[id]:
			if not _int_in(contents[item], 0, int(Atlas.CACHES[id][item])):
				return "A finite field cache cannot contain more than its original supplies."
	if not field.surveys is Dictionary or not _exact_keys(field.surveys, Atlas.SURVEYS):
		return "Observation identities do not match this basin revision."
	for id in Atlas.SURVEYS:
		if not field.surveys[id] is bool:
			return "Observation state must be boolean."
	if not field.report_filed is bool:
		return "Filed-report state must be boolean."
	if field.report_filed and not Fieldwork.report_ready(raw):
		return "A filed basin report requires all four restored waystations and outer observations."
	return ""

static func _validate_exploration(raw: Dictionary, legacy: bool = false) -> String:
	var geography = LegacyRegion if legacy else Region
	if not raw.exploration is Dictionary:
		return "Exploration state must be an object."
	var e: Dictionary = raw.exploration
	var expected: Array = ["x_mm", "z_mm", "tick", "heading_mdeg", "stamina", "sprint_recovery", "wetness", "ground_wetness", "job", "discovered", "max_depth_mm", "moving_ticks", "sheltered_ticks", "rest_ticks", "rain_units"]
	if not _exact_keys(e, expected):
		return "Exploration fields do not match the saved schema."
	var bound_mm: int = int(geography.BOUND * 1000.0)
	if not _int_in(e.x_mm, -bound_mm, bound_mm) or not _int_in(e.z_mm, -bound_mm, bound_mm):
		return "Invalid continuous player coordinates."
	if not geography.can_stand(int(e.x_mm), int(e.z_mm)):
		return "Player position intersects solid ground geometry or the region boundary."
	var projected: Array = [int(round(float(e.x_mm) / 2000.0)), int(round(float(e.z_mm) / 2000.0))]
	if int(raw.player.cell[0]) != projected[0] or int(raw.player.cell[1]) != projected[1]:
		return "Player cell and continuous position disagree."
	if not _int_in(e.tick, 0, Expedition.TICKS_PER_MINUTE - 1) or not _int_in(e.heading_mdeg, 0, 359999):
		return "Invalid within-minute tick or heading."
	for key in ["stamina", "wetness", "ground_wetness"]:
		if not _int_in(e[key], 0, 1000):
			return "Invalid exploration condition: %s." % key
	if not e.sprint_recovery is bool:
		return "Sprint recovery flag must be boolean."
	if e.sprint_recovery and int(e.stamina) >= 250:
		return "Sprint recovery disagrees with available stamina."
	for key in ["moving_ticks", "sheltered_ticks", "rest_ticks"]:
		if not _int_in(e[key], 0, int(e.tick)):
			return "Invalid partial-minute activity record."
	if int(e.moving_ticks) + int(e.rest_ticks) > int(e.tick):
		return "Movement and rest overlap in the same partial-minute record."
	if not _int_in(e.rain_units, 0, int(e.tick) * 1000) or not _int_in(e.max_depth_mm, 0, 100000):
		return "Invalid partial-minute weather or exposure record."
	if int(e.tick) == 0 and int(e.max_depth_mm) != 0:
		return "Completed minute retains an inconsistent exposure accumulator."
	if not e.discovered is Array or e.discovered.size() > geography.SITES.size():
		return "Invalid discovered-site record."
	var seen: Array = []
	for id in e.discovered:
		if not id is String or not geography.SITES.has(id) or id in seen:
			return "Unknown or duplicate discovered site."
		seen.append(id)
	if not "shelter" in seen:
		return "The starting refuge is missing from the expedition record."
	if not e.job is Dictionary:
		return "Active task must be an object."
	if e.job.is_empty():
		return ""
	if not raw.player.alive:
		return "An ended expedition cannot retain active work."
	var job: Dictionary = e.job
	var job_fields: Array = ["kind", "duration_ticks", "elapsed_ticks", "started_tick", "transfer_count"]
	if not legacy:
		job_fields.append_array(["site_id", "quoted_items"])
	if not _exact_keys(job, job_fields):
		return "Active task fields do not match the saved schema."
	var permitted: Array = LEGACY_JOB_KINDS if legacy else Expedition.JOB_KINDS
	if not job.kind is String or not job.kind in permitted:
		return "Unknown active task."
	var action: Dictionary = Expedition.action_definition(job.kind)
	var site_id: String = str(action.poi) if legacy else str(job.site_id)
	if not legacy:
		if not job.site_id is String or not job.quoted_items is Dictionary:
			return "Invalid active worksite or quoted cache supplies."
		if job.kind in Fieldwork.PORTABLE_ACTIONS:
			if not site_id.is_empty():
				return "A portable action cannot name a fixed worksite."
		elif not geography.SITES.has(site_id) or not job.kind in Fieldwork.actions_at(site_id):
			return "The active action is not offered by its saved worksite."
		if job.kind == "recover_cache":
			if job.quoted_items.is_empty():
				return "Active cache recovery contains no quoted supplies."
			for item in job.quoted_items:
				if not Atlas.CACHES[site_id].has(item) or not _int_in(job.quoted_items[item], 1, int(Atlas.CACHES[site_id][item])):
					return "Invalid active cache item quantity."
			## Inventory and cache quantities have already passed their scalar
			## validation. Never normalize the still-unvalidated entire snapshot.
			var quote: Dictionary = Fieldwork.cache_quote(raw, site_id)
			if _normalize(job.quoted_items) != quote:
				return "Active cache recovery disagrees with its finite source and carrying allowance."
		elif not job.quoted_items.is_empty():
			return "A non-cache action contains item rewards."
		if site_id in Atlas.WAYSTATIONS and job.kind in Fieldwork.SHELTER_ACTIONS and not raw.fieldwork.camps[site_id].repaired:
			return "Active shelter work requires a restored waystation."
		if job.kind == "repair_camp":
			if raw.fieldwork.camps[site_id].repaired:
				return "Active restoration refers to an already restored waystation."
			for item in Atlas.REPAIR_COST:
				if int(raw.player.inventory[item]) < int(Atlas.REPAIR_COST[item]):
					return "Active restoration lacks its completion supplies."
		if job.kind == "survey_landmark" and raw.fieldwork.surveys[site_id]:
			return "Active observation refers to an already recorded landmark."
		if job.kind == "file_report" and (raw.fieldwork.report_filed or not Fieldwork.report_ready(raw)):
			return "Active report filing lacks its completed circuit obligations."
	var duration: int = int(action.duration) * Expedition.TICKS_PER_MINUTE
	if not _int_in(job.duration_ticks, 1, 360 * Expedition.TICKS_PER_MINUTE):
		return "Invalid active task duration."
	if job.kind == "rest":
		if not int(job.duration_ticks) in [30 * Expedition.TICKS_PER_MINUTE, 120 * Expedition.TICKS_PER_MINUTE, 360 * Expedition.TICKS_PER_MINUTE]:
			return "Invalid sheltered rest duration."
	elif int(job.duration_ticks) != duration:
		return "Task duration disagrees with its rule."
	var absolute_tick: int = int(raw.minute) * Expedition.TICKS_PER_MINUTE + int(e.tick)
	if not _int_in(job.elapsed_ticks, 0, int(job.duration_ticks) - 1) or not _int_in(job.started_tick, 0, absolute_tick):
		return "Invalid active task progress."
	if int(job.started_tick) + int(job.elapsed_ticks) != absolute_tick or int(raw.turn) < 1:
		return "Active task progress disagrees with saved time."
	if not _int_in(job.transfer_count, 0, 3):
		return "Invalid quoted water transfer."
	if job.kind == "draw_water":
		var stored_water: int = int(raw.fieldwork.camps[site_id].water) if not legacy and site_id in Atlas.WAYSTATIONS else int(raw.world.cistern_water)
		if int(job.transfer_count) < 1 or int(job.transfer_count) > stored_water or int(raw.player.inventory.water) + int(job.transfer_count) > World.CARRIED_WATER_DRAW_CAP:
			return "Quoted water transfer exceeds the finite source or carrying allowance."
	elif int(job.transfer_count) != 0:
		return "A non-transfer task contains a water reward."
	var point := Vector3(float(e.x_mm) / 1000.0, geography.height_mm_at(int(e.x_mm), int(e.z_mm)) / 1000.0, float(e.z_mm) / 1000.0)
	var work_radius: float = 3.0 if not legacy and site_id in Atlas.WAYSTATIONS and job.kind in Fieldwork.SHELTER_ACTIONS else 3.2
	if not site_id.is_empty() and not geography.at_site(point, site_id, work_radius):
		return "Active task is away from its worksite."
	if int(raw.world.brine_mm) - geography.height_mm_at(int(e.x_mm), int(e.z_mm)) > 180:
		return "Active task occupies an interrupted flooded worksite."
	if job.kind == "salvage" and raw.world.cargo_salvaged:
		return "Active salvage refers to an already depleted crate."
	if job.kind == "forage" and int(raw.world.reeds_remaining) == 0:
		return "Active forage has no remaining reed patch."
	if job.kind == "harvest" and int(raw.world.roots_remaining) == 0:
		return "Active harvest has no remaining root patch."
	if job.kind == "repair_roof" and (raw.world.roof_repaired or int(raw.player.inventory.scrap) < 3 or int(raw.player.inventory.reed) < 2):
		return "Active repair has inconsistent completion supplies."
	if job.kind == "bandage" and int(raw.player.bleeding) == 0:
		return "Active wound treatment has no bleeding to treat."
	return ""

static func _valid_region_cell(value: Variant, legacy: bool = false) -> bool:
	var bound: int = int(ceil((LegacyRegion.BOUND if legacy else Region.BOUND) / World.CELL_SIZE))
	return value is Array and value.size() == 2 and _int_in(value[0], -bound, bound) and _int_in(value[1], -bound, bound)

static func _exact_keys(value: Dictionary, expected: Array) -> bool:
	if value.size() != expected.size():
		return false
	for key in expected:
		if not value.has(key):
			return false
	return true

static func _int_in(value: Variant, low: int, high: int) -> bool:
	if not value is int and not value is float:
		return false
	if value is float and (not is_finite(value) or floor(value) != value):
		return false
	return value >= low and value <= high

static func _valid_cell(value: Variant) -> bool:
	return value is Array and value.size() == 2 and _int_in(value[0], World.MIN_X, World.MAX_X) and _int_in(value[1], World.MIN_Z, World.MAX_Z)

static func _bad(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason}
