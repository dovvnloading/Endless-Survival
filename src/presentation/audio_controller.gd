extends Node
## Original procedural acoustic sketch. Audio is presentation, never an authoritative clock.
var ambience: AudioStreamPlayer
var feedback: AudioStreamPlayer
var muted := false

func _exit_tree() -> void:
	if ambience:
		ambience.stop()
		ambience.stream = null
	if feedback:
		feedback.stop()
		feedback.stream = null

func _ready() -> void:
	if AudioServer.get_driver_name() == "Dummy":
		return
	ambience = AudioStreamPlayer.new()
	ambience.bus = "Ambience"
	ambience.stream = _wind()
	add_child(ambience)
	ambience.play()
	feedback = AudioStreamPlayer.new()
	feedback.bus = "Feedback"
	add_child(feedback)

func toggle_mute() -> bool:
	muted = not muted
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"),muted)
	return muted

func action_resolved(danger: bool) -> void:
	if not feedback:
		return
	var rate := 22050
	var count := int(rate*0.75)
	var bytes := PackedByteArray()
	bytes.resize(count*2)
	for i in range(count):
		var t: float = float(i)/rate
		var base: float = 118.0 if danger else 294.0
		var sample: float = (sin(t*TAU*base)*0.35+sin(t*TAU*base*2.71)*0.14)*exp(-t*9.0)*minf(t*120,1)
		bytes.encode_s16(i*2,int(clampf(sample,-1,1)*15000))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = bytes
	feedback.stream = stream
	feedback.play()

func _wind() -> AudioStreamWAV:
	var rate := 22050
	var count: int = rate*6
	var bytes := PackedByteArray()
	bytes.resize(count*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 19009
	var filtered := 0.0
	for i in range(count):
		var t: float = float(i)/rate
		filtered = lerpf(filtered,rng.randf_range(-1,1),0.075)
		var envelope: float = sin(PI*float(i)/count)
		var sample: float = filtered*(0.26+sin(t*TAU/6.0)*0.08)*envelope
		sample += sin(t*TAU*63.0)*0.009*envelope
		bytes.encode_s16(i*2,int(sample*17000))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = count
	stream.data = bytes
	return stream
