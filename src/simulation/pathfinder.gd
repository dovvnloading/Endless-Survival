extends RefCounted
## Stable A* on integer cells. Neighbor order and tie-breaking are part of replay semantics.

const World = preload("res://src/content/world_definition.gd")
const MAX_WADING_MM := 420
const MAX_STEP_MM := 650
const NEIGHBORS := [[0,-1],[-1,0],[1,0],[0,1]]

static func passable(cell: Array, water_mm: int) -> bool:
	return World.in_bounds(cell) and not World.is_solid(cell) and water_mm - World.height_mm(cell) <= MAX_WADING_MM

static func find_path(start: Array, goal: Array, water_mm: int) -> Array:
	if not passable(goal, water_mm):
		return []
	if start == goal:
		return [start.duplicate()]
	var start_key: String = World.cell_key(start)
	var open: Array = [{"cell": start.duplicate(), "g": 0, "f": World.distance(start, goal) * 10, "serial": 0}]
	var costs: Dictionary = {start_key: 0}
	var parents: Dictionary = {}
	var cells: Dictionary = {start_key: start.duplicate()}
	var serial: int = 1
	while not open.is_empty():
		var best: int = 0
		for i in range(1, open.size()):
			if int(open[i].f) < int(open[best].f) or (int(open[i].f) == int(open[best].f) and int(open[i].serial) < int(open[best].serial)):
				best = i
		var current: Dictionary = open.pop_at(best)
		var here: Array = current.cell
		var here_key: String = World.cell_key(here)
		if int(current.g) > int(costs[here_key]):
			continue
		if here == goal:
			var path: Array = [here.duplicate()]
			while here_key != start_key:
				here_key = parents[here_key]
				path.push_front(cells[here_key].duplicate())
			return path
		for offset in NEIGHBORS:
			var next: Array = [int(here[0]) + int(offset[0]), int(here[1]) + int(offset[1])]
			if not passable(next, water_mm):
				continue
			var rise: int = World.height_mm(next) - World.height_mm(here)
			if absi(rise) > MAX_STEP_MM:
				continue
			var next_key: String = World.cell_key(next)
			var cost: int = int(current.g) + 10 + maxi(0, int(rise / 100))
			if costs.has(next_key) and cost >= int(costs[next_key]):
				continue
			costs[next_key] = cost
			parents[next_key] = here_key
			cells[next_key] = next
			open.append({"cell": next, "g": cost, "f": cost + World.distance(next, goal) * 10, "serial": serial})
			serial += 1
	return []
