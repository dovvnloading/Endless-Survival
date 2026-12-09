extends RefCounted
## Persistent, finite field infrastructure. The expedition owns time and calls
## these pure-data rules; scene residency never creates supplies or repairs.

const Atlas = preload("res://src/content/expedition_atlas.gd")
const World = preload("res://src/content/world_definition.gd")
const ACTIONS := {
	"recover_cache": {"duration": 8, "poi": "", "label": "Recover field supplies"},
	"repair_camp": {"duration": 30, "poi": "", "label": "Restore the waystation"},
	"survey_landmark": {"duration": 10, "poi": "", "label": "Record a field observation"},
	"file_report": {"duration": 12, "poi": "mast", "label": "File the basin survey"},
}
const PORTABLE_ACTIONS := ["drink", "eat", "bandage"]
const SHELTER_ACTIONS := ["rest", "cook", "draw_water"]

static func initial_state() -> Dictionary:
	var result: Dictionary = {"camps": {}, "caches": {}, "surveys": {}, "report_filed": false}
	for id in Atlas.WAYSTATIONS:
		result.camps[id] = {"repaired": false, "water": Atlas.CAMP_INITIAL_WATER, "catchment_progress": 0}
	for id in Atlas.CACHES:
		result.caches[id] = Atlas.CACHES[id].duplicate(true)
	for id in Atlas.SURVEYS:
		result.surveys[id] = false
	return result

static func actions_at(site_id: String) -> Array[String]:
	var result: Array[String] = []
	match site_id:
		"shelter": result.append_array(["rest", "repair_roof", "draw_water", "cook"])
		"mast": result.append_array(["survey", "file_report"])
		"cargo": result.append("salvage")
		"reeds": result.append_array(["forage", "harvest"])
	if site_id in Atlas.WAYSTATIONS:
		result.append_array(["repair_camp", "rest", "draw_water", "cook"])
	if Atlas.CACHES.has(site_id):
		result.append("recover_cache")
	if site_id in Atlas.SURVEYS:
		result.append("survey_landmark")
	return result

static func cache_quote(state: Dictionary, site_id: String) -> Dictionary:
	var result: Dictionary = {}
	if not state.fieldwork.caches.has(site_id):
		return result
	for item in state.fieldwork.caches[site_id]:
		var cap: int = World.CARRIED_WATER_DRAW_CAP if item == "water" else 100000
		var count: int = mini(int(state.fieldwork.caches[site_id][item]), maxi(0, cap - int(state.player.inventory[item])))
		if count > 0:
			result[item] = count
	return result

static func cache_empty(state: Dictionary, site_id: String) -> bool:
	for count in state.fieldwork.caches[site_id].values():
		if int(count) > 0:
			return false
	return true

static func report_ready(state: Dictionary) -> bool:
	for id in Atlas.WAYSTATIONS:
		if not state.fieldwork.camps[id].repaired:
			return false
	for id in Atlas.SURVEY_SITES:
		if not state.fieldwork.surveys[id]:
			return false
	return true

static func requirement_error(kind: String, site_id: String, state: Dictionary) -> String:
	if not kind in PORTABLE_ACTIONS and not kind in actions_at(site_id):
		return "This work is not available at that site."
	if site_id in Atlas.WAYSTATIONS and kind in SHELTER_ACTIONS:
		if not state.fieldwork.camps[site_id].repaired:
			return "Restore this waystation first: 1 fitting and 2 reed bundles secure its roof and cistern."
	if kind == "repair_camp":
		if state.fieldwork.camps[site_id].repaired:
			return "This waystation is already restored."
		for item in Atlas.REPAIR_COST:
			if int(state.player.inventory[item]) < int(Atlas.REPAIR_COST[item]):
				return "Restoration needs 1 fitting and 2 reed bundles. Recover the nearby field cache or supplies in the basin first."
	if kind == "recover_cache":
		if cache_empty(state, site_id):
			return "This field cache has been emptied. Its supplies do not replenish."
		if cache_quote(state, site_id).is_empty():
			return "Your carried water allowance is full. Supplies remain safely in this cache."
	if kind == "survey_landmark" and state.fieldwork.surveys[site_id]:
		return "This observation is already in your field record."
	if kind == "file_report":
		if state.fieldwork.report_filed:
			return "The basin survey has already been filed at Witness Nine."
		if not report_ready(state):
			return "Restore all four waystations and record the four outer observations before filing the basin survey."
	if kind == "draw_water" and site_id in Atlas.WAYSTATIONS:
		if int(state.player.inventory.water) >= World.CARRIED_WATER_DRAW_CAP:
			return "Your six-water carrying allowance is full. Use some before drawing more."
		if int(state.fieldwork.camps[site_id].water) == 0:
			return "This waystation cistern is empty. Its restored roof collects rain while you explore."
	return ""

static func preview_details(kind: String, site_id: String, state: Dictionary) -> Dictionary:
	var result: Dictionary = {"site_id": site_id, "quoted_items": {}}
	match kind:
		"repair_camp":
			result.cost_text = "On completion: 1 fitting + 2 reed bundles"
			result.outcome_text = "Secure shelter, cooking and cistern access · Rain collection while away"
		"recover_cache":
			result.quoted_items = cache_quote(state, site_id)
			result.cost_text = "Finite field stock · Recover once; excess water stays here"
			result.outcome_text = "On completion: " + items_text(result.quoted_items)
		"survey_landmark":
			result.cost_text = "Record the instruments and physical evidence"
			result.outcome_text = "One persistent observation · No repeated reward"
		"file_report":
			result.cost_text = "Four restored waystations + four outer observations"
			result.outcome_text = "File the dated basin record · Complete the field circuit"
		"draw_water":
			if site_id in Atlas.WAYSTATIONS:
				result.transfer_count = mini(3, mini(int(state.fieldwork.camps[site_id].water), World.CARRIED_WATER_DRAW_CAP - int(state.player.inventory.water)))
				result.cost_text = "On completion: %d waystation water" % int(result.transfer_count)
				result.outcome_text = "Carry %d water · Stored here: %d/%d" % [int(state.player.inventory.water) + int(result.transfer_count), int(state.fieldwork.camps[site_id].water), Atlas.CAMP_CAPACITY]
	return result

static func complete(kind: String, site_id: String, state: Dictionary, plan: Dictionary) -> String:
	match kind:
		"repair_camp":
			for item in Atlas.REPAIR_COST:
				state.player.inventory[item] -= int(Atlas.REPAIR_COST[item])
			state.fieldwork.camps[site_id].repaired = true
			return "%s is restored. Its roof, hearth and finite cistern can support the next leg." % Atlas.SITES[site_id].name
		"recover_cache":
			for item in plan.quoted_items:
				var count: int = int(plan.quoted_items[item])
				state.fieldwork.caches[site_id][item] -= count
				state.player.inventory[item] += count
			return "Recovered %s at %s. Uncollected supplies remain here." % [items_text(plan.quoted_items), Atlas.SITES[site_id].name]
		"survey_landmark":
			state.fieldwork.surveys[site_id] = true
			state.player.stress = maxi(0, int(state.player.stress) - 20)
			return "Recorded %s. %s" % [Atlas.SITES[site_id].name, Atlas.SITES[site_id].description]
		"file_report":
			state.fieldwork.report_filed = true
			state.player.stress = maxi(0, int(state.player.stress) - 80)
			return "The basin survey is filed at Witness Nine: four functioning refuges and four dated observations. Your circuit now has a public record."
		"draw_water":
			if site_id in Atlas.WAYSTATIONS:
				var count: int = int(plan.transfer_count)
				state.fieldwork.camps[site_id].water -= count
				state.player.inventory.water += count
				return "Drew %d clean water from %s." % [count, Atlas.SITES[site_id].name]
	return ""

static func advance_minute(state: Dictionary, raining: bool) -> Array[String]:
	var events: Array[String] = []
	for id in Atlas.WAYSTATIONS:
		var camp: Dictionary = state.fieldwork.camps[id]
		if not camp.repaired:
			continue
		if int(camp.water) >= Atlas.CAMP_CAPACITY:
			camp.catchment_progress = 0
		elif raining:
			camp.catchment_progress += 1
			if int(camp.catchment_progress) >= World.RAIN_MINUTES_PER_WATER:
				camp.catchment_progress = 0
				camp.water += 1
				events.append("%s collected one clean water (%d/%d)." % [Atlas.SITES[id].name, int(camp.water), Atlas.CAMP_CAPACITY])
	return events

static func items_text(items: Dictionary) -> String:
	var parts: PackedStringArray = []
	var labels: Dictionary = {"water": "water", "ration": "rations", "reed": "reed bundles", "scrap": "fittings", "dressing": "dressings", "raw_roots": "raw roots"}
	for item in items:
		if int(items[item]) > 0:
			parts.append("%d %s" % [int(items[item]), labels.get(item, item)])
	return ", ".join(parts) if not parts.is_empty() else "none"
