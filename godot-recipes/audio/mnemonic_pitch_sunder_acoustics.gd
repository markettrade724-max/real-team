extends AudioStreamPlayer

class_id MnemonicPitchSunderAcoustics

@export var identity_percentage: float = 100.0
@export var hunter_proximity: float = 0.0
@export var base_pitch_shift: float = 0.0

var _pitch_effect: AudioEffectPitchShift
var _reverb_effect: AudioEffectReverb
var _generator: AudioStreamGenerator
var _generator_playback: AudioStreamGeneratorPlayback
var _phase: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_INHERIT
	_setup_audio_bus()
	_setup_generator()

func _setup_audio_bus() -> void:
	var bus_idx := AudioServer.get_bus_index("Master")
	_pitch_effect = AudioEffectPitchShift.new()
	_reverb_effect = AudioEffectReverb.new()
	AudioServer.add_bus_effect(bus_idx, _pitch_effect)
	AudioServer.add_bus_effect(bus_idx, _reverb_effect)
	_reverb_effect.room_size = 0.8
	_reverb_effect.damping = 0.5

func _setup_generator() -> void:
	_generator = AudioStreamGenerator.new()
	_generator.mix_rate = 44100
	_generator.buffer_length = 0.1
	stream = _generator
	play()
	_generator_playback = get_stream_playback() as AudioStreamGeneratorPlayback

func _process(delta: float) -> void:
	_update_acoustic_parameters(delta)
	_push_procedural_dissonance()

func _update_acoustic_parameters(delta: float) -> void:
	var identity_loss := 1.0 - (clampf(identity_percentage, 0.0, 100.0) / 100.0)
	var target_pitch := base_pitch_shift - (identity_loss * 1.5) - (hunter_proximity * 0.8)
	_pitch_effect.pitch_scale = clampf(lerp(_pitch_effect.pitch_scale, target_pitch, delta * 5.0), 0.2, 2.0)
	_reverb_effect.wet = clampf(identity_loss * hunter_proximity, 0.0, 1.0)

func _push_procedural_dissonance() -> void:
	if not _generator_playback:
		return
	var frames_available := _generator_playback.get_frames_available()
	var identity_factor := clampf(identity_percentage / 100.0, 0.05, 1.0)
	var freq := 220.0 + (1.0 - identity_factor) * 440.0 + (hunter_proximity * 200.0)
	
	for i in range(frames_available):
		var sample := sin(_phase * TAU) * 0.05 * (1.0 - identity_factor)
		_generator_playback.push_frame(Vector2(sample, sample))
		_phase += freq / 44100.0
	if _phase >= 1.0:
		_phase -= 1.0

func set_identity_and_threat(identity: float, threat: float) -> void:
	identity_percentage = identity
	grant_hunter_proximity(threat)

func grant_hunter_proximity(threat: float) -> void:
	hunter_proximity = clampf(threat, 0.0, 1.0)
