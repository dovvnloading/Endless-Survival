extends RefCounted
## Converts active frame time into bounded fixed simulation steps. No OS clock,
## scene state or gameplay state lives here. A stalled frame requests a pause;
## it never creates an unattended survival backlog.

const STEP_SECONDS := 0.05
const MAX_FRAME_SECONDS := 0.5
const MAX_STEPS := 10
var remainder := 0.0

func consume(delta: float) -> Dictionary:
	if not is_finite(delta) or delta < 0.0 or delta > MAX_FRAME_SECONDS:
		reset()
		return {"steps": 0, "stalled": true, "alpha": 0.0}
	remainder += delta
	var steps: int = mini(MAX_STEPS, int(floor((remainder + 0.000000001) / STEP_SECONDS)))
	remainder = maxf(0.0, remainder - float(steps) * STEP_SECONDS)
	return {"steps": steps, "stalled": false, "alpha": clampf(remainder / STEP_SECONDS, 0.0, 1.0)}

func reset() -> void:
	remainder = 0.0
