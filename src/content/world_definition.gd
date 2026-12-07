extends RefCounted
## Authored physical field shared by simulation and presentation. One unit = one metre.
## Grid samples are quantized to integer millimetres before entering simulation rules.

const CONTENT_ID := "sounding-basin-v2"
const CELL_SIZE := 2.0
const MIN_X := -16
const MAX_X := 16
const MIN_Z := -14
const MAX_Z := 14
const START_CELL := [-2, 3]
const START_CLOCK_MINUTES := 970
const TIDE_PERIOD := 240
const LOW_WATER_MM := -150
const HIGH_WATER_MM := 1350
## Authored first-week weather/resource tuning; geographic content remains revision2.
const DAY_MINUTES := 1440
const CISTERN_CAPACITY := 6
const CARRIED_WATER_DRAW_CAP := 6
const RAIN_MINUTES_PER_WATER := 90
const ROOT_STOCK_CAPACITY := 2
const REST_DURATIONS := [30, 120, 360]
const RAIN_WINDOWS := [[360, 720], [1080, 1320]]
const POIS := {
	"shelter": {"name": "Gauge house", "cell": [-4, -1], "render_position": [-8.0, -6.0], "action": "rest", "description": "Warm masonry, a dry bench and a lamp someone still tends."},
	"mast": {"name": "Sounding mast", "cell": [1, -1], "render_position": [2.0, -2.0], "action": "survey", "description": "Read pressure marks. Ten minutes with the pressure gauge and weather tables calibrates local tide and rain forecasts."},
	"cargo": {"name": "Stranded cargo", "cell": [4, 4], "render_position": [8.0, 8.0], "action": "salvage", "description": "A survey crate caught below the high-water line. Recovery takes twenty minutes."},
	"reeds": {"name": "Salt reed bed", "cell": [2, 6], "render_position": [4.0, 12.0], "action": "forage", "description": "Fibrous stems bind a dressing; cutting takes fifteen minutes and disturbs the grazing beds."}
}
## Solid building footprint and two deliberately impassable outcrops.
## The shelter interaction cell is the porch, outside the closed building footprint.
const BLOCKED_CELLS := [[-5,-4],[-4,-4],[-3,-4],[-5,-3],[-4,-3],[-3,-3],[-5,-2],[-4,-2],[-3,-2],[-11,-7],[-10,-7],[-10,-6],[-11,-6],[8,-8],[8,-7],[9,-7],[9,-8]]

static func height_m(x: float, z: float) -> float:
	var channel_x: float = 10.0 + 2.6 * sin(z * 0.105)
	var river: float = exp(-pow((x - channel_x) / 4.9, 2.0))
	var upland: float = maxf(0.0, -x - 4.0) * 0.075
	var rear: float = maxf(0.0, -z - 5.0) * 0.115
	var field: float = 0.92 + upland + rear - river * 1.35
	field += 0.13 * sin(x * 0.24 + z * 0.09) + 0.08 * cos(z * 0.32 - x * 0.08)
	## Gentle terraces retain a strata rhythm without cube steps or invisible voxel walls.
	field += sin(field * 11.0) * 0.025
	## Two exposed northwest shelves. Continuous ramps and scarps share navigation's
	## height samples; this is real elevation, not decorative rocks hiding flat ground.
	var ledge_x: float = -13.7 + 0.7 * sin(z * 0.19) + 0.25 * sin(z * 0.63)
	var edge: float = ledge_x - x
	var gate: float = 1.0 - smoothstep(6.0, 18.0, z)
	var first: float = 2.85 + 0.10 * sin(z * 0.25)
	var upper: float = 4.38 + 0.12 * sin(z * 0.21)
	field = lerpf(field, maxf(field, first), smoothstep(0.0, 1.3, edge) * gate)
	field = lerpf(field, maxf(field, upper), smoothstep(3.8, 5.4, edge) * gate)
	## Gauge-house pad and ramp blend continuously into the terrain.
	var pad_distance: float = Vector2(x + 8.0, z + 6.0).length()
	var pad_weight: float = 1.0 - smoothstep(2.7, 6.2, pad_distance)
	field = lerpf(field, 1.95, pad_weight)
	return field

static func height_mm(cell: Array) -> int:
	return int(round(height_m(float(cell[0]) * CELL_SIZE, float(cell[1]) * CELL_SIZE) * 1000.0))

static func in_bounds(cell: Array) -> bool:
	return cell.size() == 2 and int(cell[0]) >= MIN_X and int(cell[0]) <= MAX_X and int(cell[1]) >= MIN_Z and int(cell[1]) <= MAX_Z

static func is_solid(cell: Array) -> bool:
	return cell in BLOCKED_CELLS

static func cell_key(cell: Array) -> String:
	return "%d,%d" % [int(cell[0]), int(cell[1])]

static func distance(a: Array, b: Array) -> int:
	return absi(int(a[0]) - int(b[0])) + absi(int(a[1]) - int(b[1]))

static func water_at(minute: int) -> int:
	var phase: int = posmod(minute, TIDE_PERIOD)
	var ramp: int = phase if phase <= TIDE_PERIOD / 2 else TIDE_PERIOD - phase
	return LOW_WATER_MM + int((HIGH_WATER_MM - LOW_WATER_MM) * ramp / (TIDE_PERIOD / 2))

static func tide_phase(minute: int) -> String:
	return "RISING" if posmod(minute, TIDE_PERIOD) < TIDE_PERIOD / 2 else "FALLING"

static func minutes_to_crest(minute: int) -> int:
	return posmod(TIDE_PERIOD / 2 - minute, TIDE_PERIOD)

static func clock_text(minute: int) -> String:
	var clock: int = posmod(START_CLOCK_MINUTES + minute, 1440)
	return "%02d:%02d" % [int(clock / 60), clock % 60]

static func at_poi(cell: Array, poi: String) -> bool:
	return POIS.has(poi) and distance(cell, POIS[poi].cell) <= 1

static func is_raining(minute: int) -> bool:
	var day_minute: int = posmod(minute, DAY_MINUTES)
	for window in RAIN_WINDOWS:
		if day_minute >= int(window[0]) and day_minute < int(window[1]):
			return true
	return false

static func minutes_to_rain(minute: int) -> int:
	if is_raining(minute):
		return 0
	var day_minute: int = posmod(minute, DAY_MINUTES)
	for window in RAIN_WINDOWS:
		if day_minute < int(window[0]):
			return int(window[0]) - day_minute
	return DAY_MINUTES - day_minute + int(RAIN_WINDOWS[0][0])

static func minutes_to_rain_change(minute: int) -> int:
	var day_minute: int = posmod(minute, DAY_MINUTES)
	for window in RAIN_WINDOWS:
		if day_minute < int(window[0]):
			return int(window[0]) - day_minute
		if day_minute < int(window[1]):
			return int(window[1]) - day_minute
	return DAY_MINUTES - day_minute + int(RAIN_WINDOWS[0][0])
