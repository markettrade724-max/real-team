class_name MnemonicPitchDevourerBinauralResonance
extends AudioStreamPlayer

@export var sample_rate: float = 44100.0
@export var base_frequency: float = 432.0
@export var max_velocity_threshold: float = 500.0

var _generator: AudioStreamGenerator = null
var _playback: AudioStreamGeneratorPlayback = null
var _phase: float = 0.0
var _time_passed: float = 0.0

func _ready() -> void:
	stream = AudioStreamGenerator.new()
	stream.mix_rate = sample_rate
	stream.buffer_length = 0.1
	play()
	_playback = get_stream_playback() as AudioStreamGeneratorPlayback
	_fill_buffer()

func _process(delta: float) -> void:
	_time_passed += delta
	_fill_buffer()

func _fill_buffer() -> void:
	if not _playback:
		return
	
	var frames_available: int = _playback.get_frames_available()
	var target_freq: float = base_frequency + (sin(_time_passed * 2.0) * 50.0)
	
	for i in range(frames_available):
		var phase_increment: float = (TAU * target_freq) / sample_rate
		_phase = fposmod(_phase + phase_increment, TAU)
		var sample: float = sin(_phase) * 0.15
		var frame: Vector2 = Vector2(sample, sample)
		_playback.push_frame(frame)
