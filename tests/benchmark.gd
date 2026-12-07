extends SceneTree
## A deterministic 1000-command CPU benchmark, independent of renderer and scene setup.
## Run: godot --headless --path . --script tests/benchmark.gd -- --output=artifacts/simulation-benchmark.json

const Sim = preload("res://src/simulation/simulation.gd")
const COMMAND_COUNT := 1000
const WORKLOAD := [
	{"type": "move", "target": [1, -1]},
	{"type": "survey"},
	{"type": "move", "target": [-4, -1]},
	{"type": "rest"},
	{"type": "wait", "duration": 15},
	{"type": "rest"}
]

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var sim := Sim.new()
	var samples: Array[int] = []
	var accepted: int = 0
	var interruptions: int = 0
	var elapsed_minutes: int = 0
	var start: int = Time.get_ticks_usec()
	for index in range(COMMAND_COUNT):
		if index % WORKLOAD.size() == 0:
			sim.new_game(81733 + index)
		var command: Dictionary = WORKLOAD[index % WORKLOAD.size()]
		var before: int = Time.get_ticks_usec()
		var result: Dictionary = sim.dispatch(command)
		samples.append(Time.get_ticks_usec() - before)
		accepted += int(result.ok)
		interruptions += int(result.interrupted)
		elapsed_minutes += int(result.elapsed)
	var total_usec: int = Time.get_ticks_usec() - start
	samples.sort()
	var report: Dictionary = {
		"benchmark": "sounding-simulation-v1",
		"engine": Engine.get_version_info().string,
		"os": OS.get_name(),
		"processor": OS.get_processor_name(),
		"logical_processors": OS.get_processor_count(),
		"commands": COMMAND_COUNT,
		"accepted": accepted,
		"interruptions": interruptions,
		"world_minutes": elapsed_minutes,
		"total_ms": total_usec / 1000.0,
		"dispatch_p50_ms": samples[COMMAND_COUNT / 2] / 1000.0,
		"dispatch_p95_ms": samples[int(COMMAND_COUNT * 0.95)] / 1000.0,
		"dispatch_max_ms": samples[-1] / 1000.0,
		"includes": "Command validation, A* preview, minute ticks, physiology, ecology, completion and journal",
		"excludes": "Rendering, audio, assets, save I/O, startup, world streaming; resets every six commands",
		"acceptance": "All commands accepted; p95 below 8 ms on the measured machine. GPU performance is a separate gate."
	}
	var output: String = ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--output="):
			output = argument.trim_prefix("--output=")
	if not output.is_empty():
		var directory: String = output.get_base_dir()
		if not directory.is_empty():
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
		var file := FileAccess.open(output, FileAccess.WRITE)
		if file == null:
			printerr("Could not write benchmark report: ", output)
			quit(1)
			return
		file.store_string(JSON.stringify(report, "\t", true) + "\n")
		file.close()
	print(JSON.stringify(report, "\t", true))
	quit(0 if accepted == COMMAND_COUNT and report.dispatch_p95_ms < 8.0 else 1)
