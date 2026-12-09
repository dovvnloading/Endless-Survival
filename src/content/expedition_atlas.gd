extends RefCounted
## Authored travel and field-work data for the expanded Rill Basin.
## One persistent simulation region; districts are geography, not load screens.
const CONTENT_ID := "rill-basin-expedition-v2"
const BOUND := 768.0
const WAYSTATIONS := ["ash_waystation", "glass_waystation", "reed_waystation", "basalt_waystation"]
const SURVEY_SITES := ["ash_crown", "glass_spire", "reed_observatory", "basalt_archive"]
const SURVEYS := ["ridge", "relay", "marsh", "quarry", "ash_crown", "glass_spire", "reed_observatory", "basalt_archive"]
const CAMP_INITIAL_WATER := 3
const CAMP_CAPACITY := 6
const REPAIR_COST := {"scrap": 1, "reed": 2}
const CACHES := {
	"relay": {"water": 1, "ration": 1, "dressing": 1},
	"marsh": {"water": 1, "ration": 1, "reed": 2},
	"quarry": {"scrap": 2, "reed": 2, "ration": 1},
	"ash_cache": {"water": 3, "ration": 3, "reed": 4, "scrap": 2, "dressing": 1},
	"glass_cache": {"water": 4, "ration": 2, "reed": 4, "scrap": 2, "dressing": 1},
	"reed_cache": {"water": 3, "ration": 3, "reed": 4, "scrap": 2, "dressing": 1},
	"basalt_cache": {"water": 4, "ration": 3, "reed": 4, "scrap": 2, "dressing": 1},
}
const DISTRICTS := {
	"basin": {"id": "basin", "waystation": "shelter", "survey": "mast", "name": "Rill Basin", "center": [0.0, 0.0], "color": "8d9d83", "description": "Witness Nine and the old working crossings. The pressure channel binds the whole country together."},
	"ash": {"id": "ash", "waystation": "ash_waystation", "survey": "ash_crown", "name": "Ash Uplands", "center": [-450.0, -440.0], "color": "a0ac91", "description": "Long grey ridges, wind-cut ash trees and a crown of exposed basalt. The western survey line keeps to high ground."},
	"glass": {"id": "glass", "waystation": "glass_waystation", "survey": "glass_spire", "name": "Glasswash", "center": [440.0, -450.0], "color": "91b4b9", "description": "Pale mineral fans rise beneath a narrow survey spire. Raised shelves connect the northern catchments."},
	"reed": {"id": "reed", "waystation": "reed_waystation", "survey": "reed_observatory", "name": "Reed Sea", "center": [460.0, 450.0], "color": "b3af7d", "description": "Dark water cuts through dense reed islands. Marked embankments lead to the old tidal observatory."},
	"basalt": {"id": "basalt", "waystation": "basalt_waystation", "survey": "basalt_archive", "name": "Basalt Reach", "center": [-450.0, 450.0], "color": "af947e", "description": "Stepped worked strata, haul roads and a stone archive retain the basin's measured history."},
}
const SITES := {
	"shelter": {"name": "Witness Nine", "position": [-8.0, -2.0], "description": "A public refuge. Repair its catchment and use its stores to prepare an expedition.", "action": "rest", "category": "station", "role": "station", "district": "basin"},
	"mast": {"name": "Sounding mast", "position": [2.0, -2.0], "description": "Pressure marks and weather tables record a country measured in hours. Completed district observations belong in this register.", "action": "survey", "category": "station", "role": "station", "district": "basin"},
	"cargo": {"name": "Stranded cargo", "position": [8.0, 8.0], "description": "A recent survey tally hangs above the brine line. Fittings remain inside.", "action": "salvage", "category": "station", "role": "station", "district": "basin"},
	"reeds": {"name": "Salt reed bed", "position": [4.0, 12.0], "description": "Pale stems grow along the mineral shore. Roots and binding fibres can be gathered here.", "action": "forage", "category": "station", "role": "station", "district": "basin"},
	"ridge": {"name": "Cairn Ridge", "position": [-98.0, -84.0], "description": "Three stone witnesses overlook the old crossing. Their high-water marks disagree; compare them before following the western ascent.", "action": "survey_landmark", "category": "landmark", "role": "landmark", "district": "basin"},
	"relay": {"name": "North Relay", "position": [88.0, -110.0], "description": "A maintained signal mast and a sealed service reserve stand above the northern shelf. Its tally points toward Glasswash.", "action": "survey_landmark", "category": "landmark", "role": "landmark", "district": "basin"},
	"marsh": {"name": "White Saltmarsh", "position": [88.0, 116.0], "description": "Mineral reeds shelter a finite survey cache. Raised ground leads southeast into the Reed Sea.", "action": "survey_landmark", "category": "landmark", "role": "landmark", "district": "basin"},
	"quarry": {"name": "Old Quarry", "position": [-142.0, 96.0], "description": "Worked basalt and an inventoried repair reserve mark the old haul road. Recovered fittings can restore a distant waystation.", "action": "survey_landmark", "category": "landmark", "role": "landmark", "district": "basin"},
	"ash_waystation": {"name": "Ashbound Refuge", "position": [-340.0, -300.0], "description": "Wind has stripped the public shelter's roof lashings. Restore the cover to rest, cook and draw from its protected cistern.", "action": "repair_camp", "category": "camp", "role": "camp", "district": "ash"},
	"ash_cache": {"name": "Charcoal Portage", "position": [-480.0, -370.0], "description": "A raised working cache carries water, food, bindings and roof fittings for the western survey line. Its numbered seal is intact.", "action": "recover_cache", "category": "supply", "role": "supply", "district": "ash"},
	"ash_crown": {"name": "The Ash Crown", "position": [-610.0, -540.0], "description": "A ring of weathered basalt needles carries the oldest western pressure marks. Record the surviving benchmark.", "action": "survey_landmark", "category": "survey", "role": "survey", "district": "ash"},
	"glass_waystation": {"name": "Glasswash House", "position": [340.0, -320.0], "description": "The northern shelter still holds clean water, but a torn roof cannot keep a traveler warm. Fittings and reed lashings will close it.", "action": "repair_camp", "category": "camp", "role": "camp", "district": "glass"},
	"glass_cache": {"name": "Mineral Sluice", "position": [470.0, -420.0], "description": "Survey provisions wait on the dry service shelf beside a worked mineral cut. The reserve is finite.", "action": "recover_cache", "category": "supply", "role": "supply", "district": "glass"},
	"glass_spire": {"name": "Glasswash Spire", "position": [580.0, -590.0], "description": "A narrow triangulation tower stands above pale sediment fans. Its paired sighting records the northern basin.", "action": "survey_landmark", "category": "survey", "role": "survey", "district": "glass"},
	"reed_waystation": {"name": "Reedwatch Shelter", "position": [380.0, 330.0], "description": "A high embankment carries a damaged rain shelter. Repair the roof before taking a long watch over the wetlands.", "action": "repair_camp", "category": "camp", "role": "camp", "district": "reed"},
	"reed_cache": {"name": "Ferryman's Reserve", "position": [500.0, 420.0], "description": "Raised slatted chests hold the eastern line's provisions. The embankment continues to the tidal observatory.", "action": "recover_cache", "category": "supply", "role": "supply", "district": "reed"},
	"reed_observatory": {"name": "Tidal Observatory", "position": [620.0, 570.0], "description": "A pair of suspended pressure bells frames the eastern gauge. Record its high-water witness before returning along the islands.", "action": "survey_landmark", "category": "survey", "role": "survey", "district": "reed"},
	"basalt_waystation": {"name": "Haul Road Refuge", "position": [-380.0, 320.0], "description": "Quarry workers kept this refuge above the rise. The cistern is sound; the missing roof panels need a repair.", "action": "repair_camp", "category": "camp", "role": "camp", "district": "basalt"},
	"basalt_cache": {"name": "Mason's Store", "position": [-510.0, 420.0], "description": "An inventoried chest remains beneath the haul-road derrick. Food and repair materials were left for public passage.", "action": "recover_cache", "category": "supply", "role": "supply", "district": "basalt"},
	"basalt_archive": {"name": "Basalt Archive", "position": [-610.0, 570.0], "description": "Worked stone tablets preserve the southern leases. Compare their dated flood marks with the living basin.", "action": "survey_landmark", "category": "survey", "role": "survey", "district": "basalt"},
}
## First four retain their stable destination order. The common home anchor is
## now the dry refuge porch; the low opening position is not a crest return route.
const ROUTES := [
	[[-8.0, -2.0], [-12.0, 3.0], [-12.0, 20.0], [-35.0, 26.0], [-60.0, -28.0], [-101.0, -78.0], [-98.0, -84.0]],
	[[-8.0, -2.0], [-12.0, 3.0], [-13.0, -10.0], [-2.0, -18.0], [0.0, -54.0], [38.0, -54.0], [88.0, -110.0]],
	[[-8.0, -2.0], [-12.0, 3.0], [-10.0, 10.0], [-10.0, 40.0], [0.0, 62.0], [48.0, 62.0], [88.0, 116.0]],
	[[-8.0, -2.0], [-12.0, 3.0], [-12.0, 20.0], [-68.0, 52.0], [-126.0, 82.0], [-142.0, 88.0], [-142.0, 96.0]],
	[[-98.0, -84.0], [-101.0, -78.0], [-112.0, -70.0], [-155.0, -110.0], [-180.0, -145.0], [-240.0, -180.0], [-300.0, -250.0], [-328.0, -291.0], [-340.0, -291.0], [-340.0, -300.0]],
	[[-340.0, -300.0], [-340.0, -291.0], [-352.0, -291.0], [-352.0, -312.0], [-410.0, -335.0], [-474.0, -366.0], [-480.0, -366.0], [-480.0, -370.0]],
	[[-480.0, -370.0], [-480.0, -366.0], [-486.0, -366.0], [-486.0, -376.0], [-540.0, -450.0], [-595.0, -529.0], [-610.0, -529.0], [-610.0, -540.0]],
	[[-610.0, -540.0], [-610.0, -529.0], [-595.0, -529.0], [-595.0, -555.0], [-515.0, -610.0], [-400.0, -575.0], [-285.0, -470.0], [-328.0, -312.0], [-328.0, -291.0], [-340.0, -291.0], [-340.0, -300.0]],
	[[88.0, -110.0], [160.0, -165.0], [235.0, -220.0], [290.0, -275.0], [328.0, -311.0], [340.0, -311.0], [340.0, -320.0]],
	[[340.0, -320.0], [340.0, -311.0], [352.0, -311.0], [352.0, -332.0], [400.0, -365.0], [464.0, -416.0], [470.0, -416.0], [470.0, -420.0]],
	[[470.0, -420.0], [470.0, -416.0], [476.0, -416.0], [476.0, -426.0], [520.0, -510.0], [565.0, -579.0], [578.0, -579.0], [578.0, -590.0], [580.0, -590.0]],
	[[580.0, -590.0], [578.0, -590.0], [578.0, -579.0], [565.0, -579.0], [565.0, -605.0], [430.0, -625.0], [300.0, -525.0], [255.0, -420.0], [328.0, -332.0], [328.0, -311.0], [340.0, -311.0], [340.0, -320.0]],
	[[88.0, 116.0], [170.0, 175.0], [250.0, 235.0], [320.0, 285.0], [368.0, 318.0], [368.0, 339.0], [380.0, 339.0], [380.0, 330.0]],
	[[380.0, 330.0], [380.0, 339.0], [392.0, 339.0], [440.0, 360.0], [494.0, 414.0], [494.0, 424.0], [500.0, 424.0], [500.0, 420.0]],
	[[500.0, 420.0], [500.0, 424.0], [506.0, 424.0], [565.0, 480.0], [605.0, 555.0], [605.0, 581.0], [620.0, 581.0], [620.0, 570.0]],
	[[620.0, 570.0], [620.0, 581.0], [605.0, 581.0], [460.0, 640.0], [320.0, 550.0], [280.0, 420.0], [368.0, 339.0], [380.0, 339.0], [380.0, 330.0]],
	[[-142.0, 96.0], [-142.0, 88.0], [-130.0, 78.0], [-180.0, 60.0], [-220.0, 170.0], [-290.0, 240.0], [-368.0, 308.0], [-368.0, 329.0], [-380.0, 329.0], [-380.0, 320.0]],
	[[-380.0, 320.0], [-380.0, 329.0], [-392.0, 329.0], [-450.0, 360.0], [-504.0, 414.0], [-504.0, 424.0], [-510.0, 424.0], [-510.0, 420.0]],
	[[-510.0, 420.0], [-510.0, 424.0], [-516.0, 424.0], [-560.0, 490.0], [-595.0, 555.0], [-595.0, 581.0], [-610.0, 581.0], [-610.0, 570.0]],
	[[-610.0, 570.0], [-610.0, 581.0], [-595.0, 581.0], [-445.0, 625.0], [-315.0, 535.0], [-280.0, 420.0], [-368.0, 329.0], [-380.0, 329.0], [-380.0, 320.0]],
	[[-340.0, -300.0], [-340.0, -291.0], [-328.0, -291.0], [-328.0, -312.0], [-260.0, -400.0], [-120.0, -430.0], [40.0, -430.0], [210.0, -420.0], [328.0, -332.0], [328.0, -311.0], [340.0, -311.0], [340.0, -320.0]],
	[[340.0, -320.0], [340.0, -311.0], [352.0, -311.0], [470.0, -180.0], [520.0, 0.0], [470.0, 170.0], [392.0, 318.0], [392.0, 339.0], [380.0, 339.0], [380.0, 330.0]],
	[[380.0, 330.0], [380.0, 339.0], [368.0, 339.0], [230.0, 430.0], [70.0, 460.0], [-90.0, 460.0], [-240.0, 430.0], [-368.0, 329.0], [-380.0, 329.0], [-380.0, 320.0]],
	[[-380.0, 320.0], [-380.0, 329.0], [-392.0, 329.0], [-392.0, 308.0], [-460.0, 110.0], [-470.0, -60.0], [-460.0, -210.0], [-352.0, -291.0], [-340.0, -291.0], [-340.0, -300.0]],
]
const ROUTE_INFO := [
	{"name": "Cairn ascent", "from": "shelter", "to": "ridge"},
	{"name": "Northern shelf", "from": "shelter", "to": "relay"},
	{"name": "Southern shelf", "from": "shelter", "to": "marsh"},
	{"name": "Quarry approach", "from": "shelter", "to": "quarry"},
	{"name": "Ashbound road", "from": "ridge", "to": "ash_waystation"},
	{"name": "Charcoal portage", "from": "ash_waystation", "to": "ash_cache"},
	{"name": "Crown ascent", "from": "ash_cache", "to": "ash_crown"},
	{"name": "Western skyline", "from": "ash_crown", "to": "ash_waystation"},
	{"name": "Glasswash road", "from": "relay", "to": "glass_waystation"},
	{"name": "Sluice path", "from": "glass_waystation", "to": "glass_cache"},
	{"name": "Spire ascent", "from": "glass_cache", "to": "glass_spire"},
	{"name": "Northern traverse", "from": "glass_spire", "to": "glass_waystation"},
	{"name": "Reedwatch road", "from": "marsh", "to": "reed_waystation"},
	{"name": "Ferryman's bank", "from": "reed_waystation", "to": "reed_cache"},
	{"name": "Observatory causeway", "from": "reed_cache", "to": "reed_observatory"},
	{"name": "Island circuit", "from": "reed_observatory", "to": "reed_waystation"},
	{"name": "Old haul road", "from": "quarry", "to": "basalt_waystation"},
	{"name": "Mason's approach", "from": "basalt_waystation", "to": "basalt_cache"},
	{"name": "Archive road", "from": "basalt_cache", "to": "basalt_archive"},
	{"name": "Southern terraces", "from": "basalt_archive", "to": "basalt_waystation"},
	{"name": "North cross-basin road", "from": "ash_waystation", "to": "glass_waystation"},
	{"name": "Eastern high road", "from": "glass_waystation", "to": "reed_waystation"},
	{"name": "South cross-basin road", "from": "reed_waystation", "to": "basalt_waystation"},
	{"name": "Western ridge road", "from": "basalt_waystation", "to": "ash_waystation"},
]

static func district_at(x: float, z: float) -> String:
	if maxf(absf(x), absf(z)) <= 270.0:
		return "basin"
	if z < 0.0:
		return "ash" if x < 0.0 else "glass"
	return "basalt" if x < 0.0 else "reed"

static func route_length(index: int) -> float:
	var total := 0.0
	var route: Array = ROUTES[index]
	for i in range(route.size() - 1):
		total += Vector2(route[i][0], route[i][1]).distance_to(Vector2(route[i + 1][0], route[i + 1][1]))
	return total
