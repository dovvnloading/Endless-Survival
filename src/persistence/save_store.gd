extends RefCounted
## Plain-data saves. Decode validates an entire candidate before live state can change.
## The digest detects accidental corruption; it is deliberately not anti-cheat or encryption.

const World = preload("res://src/content/world_definition.gd")
const Provisioning = preload("res://src/simulation/provisioning.gd")
const VERSION := 2
const LEGACY_VERSION := 1
const MAX_BYTES := 262144
const MAX_MINUTE := 10000000
const LEGACY_STAT_KEYS := ["health", "warmth", "hydration", "fatigue", "stress", "bleeding"]
const STAT_KEYS := ["health", "warmth", "hydration", "fatigue", "stress", "bleeding", "nutrition"]
const LEGACY_ITEM_KEYS := ["water", "dressing", "scrap", "ration", "reed"]
const ITEM_KEYS := ["water", "dressing", "scrap", "ration", "reed", "raw_roots"]

static func encode(state: Dictionary) -> Dictionary:
	var candidate: Dictionary = _validate_state(state)
	if not candidate.ok:
		return candidate
	var payload: String = JSON.stringify(candidate.state, "", true)
	var envelope: Dictionary = {"version": VERSION, "content_id": World.CONTENT_ID, "sha256": payload.sha256_text(), "state": candidate.state}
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
		return _bad("Unsupported save version. This build reads version 2 and migrates valid version 1 watches.")
	if envelope.content_id != World.CONTENT_ID:
		return _bad("Save belongs to a different world-content revision.")
	if not envelope.sha256 is String or envelope.sha256.length() != 64:
		return _bad("Save integrity digest is invalid.")
	if not envelope.state is Dictionary:
		return _bad("Save state must be an object.")
	var source_version: int = int(envelope.version)
	var validated: Dictionary = _validate_state(envelope.state, source_version)
	if not validated.ok:
		return validated
	var canonical: String = JSON.stringify(validated.state, "", true)
	if canonical.sha256_text() != envelope.sha256:
		return _bad("Save integrity check failed. The live watch is unchanged.")
	if source_version == LEGACY_VERSION:
		## Only a valid historical schema-1/content-v2 state reaches this point. Verify
		## its original canonical digest before adding defaults; preserve every old field.
		var migrated: Dictionary = validated.state.duplicate(true)
		Provisioning.install_defaults(migrated)
		var checked_migration: Dictionary = _validate_state(migrated)
		if not checked_migration.ok:
			return checked_migration
		return {"ok": true, "state": checked_migration.state, "reason": "Watch upgraded from save schema 1 to 2.", "migrated_from": LEGACY_VERSION}
	return {"ok": true, "state": validated.state, "reason": "", "migrated_from": 0}

static func save(simulation: RefCounted, path: String = "user://sounding-watch.json") -> Dictionary:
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

static func load_into(simulation: RefCounted, path: String = "user://sounding-watch.json") -> Dictionary:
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

static func _validate_state(raw: Dictionary, version: int = VERSION) -> Dictionary:
	if not _exact_keys(raw, ["seed", "rng_state", "minute", "turn", "player", "world", "log"]):
		return _bad("State fields do not match this save version.")
	for key in ["seed", "rng_state"]:
		if not _int_in(raw[key], 1, 2147483646):
			return _bad("Invalid deterministic random state.")
	if not _int_in(raw.minute, 0, MAX_MINUTE) or not _int_in(raw.turn, 0, int(raw.minute)):
		return _bad("Invalid watch time.")
	if not raw.player is Dictionary or not raw.world is Dictionary or not raw.log is Array:
		return _bad("State sections have invalid types.")
	var p: Dictionary = raw.player
	var player_fields: Array = ["cell", "health", "warmth", "hydration", "fatigue", "stress", "bleeding", "inventory", "alive"]
	if version == VERSION:
		player_fields.append("nutrition")
	if not _exact_keys(p, player_fields):
		return _bad("Player fields do not match this save version.")
	if not _valid_cell(p.cell) or World.is_solid([int(p.cell[0]), int(p.cell[1])]):
		return _bad("Invalid player position.")
	for key in (STAT_KEYS if version == VERSION else LEGACY_STAT_KEYS):
		if not _int_in(p[key], 0, 1000):
			return _bad("Invalid player condition: %s." % key)
	if not p.alive is bool or p.alive != (int(p.health) > 0):
		return _bad("Player life state is inconsistent.")
	var item_fields: Array = ITEM_KEYS if version == VERSION else LEGACY_ITEM_KEYS
	if not p.inventory is Dictionary or not _exact_keys(p.inventory, item_fields):
		return _bad("Inventory fields do not match this save version.")
	for key in item_fields:
		if not _int_in(p.inventory[key], 0, 100000):
			return _bad("Invalid inventory quantity.")
	var w: Dictionary = raw.world
	var world_fields: Array = ["brine_mm", "cargo_salvaged", "mast_surveyed", "reeds_remaining", "wildlife"]
	if version == VERSION:
		world_fields.append_array(["roof_repaired", "cistern_water", "catchment_progress", "roots_remaining"])
	if not _exact_keys(w, world_fields):
		return _bad("World fields do not match this save version.")
	if not _int_in(w.brine_mm, World.LOW_WATER_MM, World.HIGH_WATER_MM) or int(w.brine_mm) != World.water_at(int(raw.minute)):
		return _bad("Tide state does not agree with the saved time.")
	if not w.cargo_salvaged is bool or not w.mast_surveyed is bool or not _int_in(w.reeds_remaining, 0, 4):
		return _bad("Invalid point-of-interest state.")
	if version == VERSION:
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
	## JSON numbers parse as floats. Normalize every authoritative numeric value to integer.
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
