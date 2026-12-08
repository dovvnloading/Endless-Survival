extends SceneTree
## Frame-delivery invariants of the actual application clock, independently of
## the pure core's replay tests. Slow/stalled delivery has an explicit pause rule.
const Clock = preload("res://src/application/fixed_step_clock.gd")
const Expedition = preload("res://src/simulation/expedition.gd")
var checks := 0
var failures: Array[String] = []

func _initialize() -> void:
	var reference: Dictionary = {}
	for rate in [30, 60, 144]:
		var clock = Clock.new()
		var sim = Expedition.new()
		sim.new_game(81733)
		var count := 0
		for frame in range(rate * 6):
			var delivery: Dictionary = clock.consume(1.0 / float(rate))
			for tick in range(int(delivery.steps)):
				sim.step(Vector2(-0.6, 0.2))
				count += 1
		_check(count == 120, "%d Hz supplies exactly120 fixed ticks" % rate)
		if reference.is_empty():
			reference = sim.snapshot()
		else:
			_check(sim.snapshot() == reference, "%d Hz matches complete30Hz state" % rate)
	var clock = Clock.new()
	_check(clock.consume(0.02).steps == 0, "substep frame is retained")
	_check(clock.consume(0.03).steps == 1, "fractional frames combine to one step")
	_check(clock.consume(0.5).steps == 10, "maximum frame catchup is bounded")
	_check(clock.consume(0.5001).stalled, "long stall requests pause")
	_check(clock.consume(0.01).steps == 0, "stalled time never becomes resume debt")
	_check(clock.consume(NAN).stalled and clock.consume(-0.1).stalled, "invalid delta rejects and resets")
	clock.consume(0.04)
	clock.reset()
	_check(clock.consume(0.01).steps == 0, "pause clears partial delivery time")
	print("EXPEDITION CLOCK: %d checks, %d failures" % [checks, failures.size()])
	for failure in failures:
		print("FAIL: " + failure)
	quit(0 if failures.is_empty() else 1)

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)
