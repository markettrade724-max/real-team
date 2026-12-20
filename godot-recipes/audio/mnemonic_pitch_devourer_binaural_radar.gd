extends Node3D

@export var hunter_path: NodePath
@export var max_detection_distance: float = 25.0
@export var memory_integrity: float = 1.0

var hunter_node: Node3D
var audio_player: AudioStreamPlayer3D
var spectrum_analyzer: AudioEffectSpectrumAnalyzerInstance
var master_bus_idx: int
var lowpass_effect_idx: int

const BUS_NAME := "MnemonicSilence"

func _ready() -> void:
	_setup_audio_bus()
	audio_player = AudioStreamPlayer3D.new()
	audio_player.bus = BUS_NAME
	add_child(audio_player)
	
	if not hunter_path.is_empty():
		hunter_node = get_node(hunter_path) as Node3D

func _setup_audio_bus() -> void:
	master_bus_idx = AudioServer.get_bus_index(BUS_NAME)
	if master_bus_idx == -1:
		AudioServer.add_bus()
		master_bus_idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(master_bus_idx, BUS_NAME)
		
		var lpf = AudioEffectLowPassFilter.new()
		lpf.cutoff_hz = 20000.0
		AudioServer.add_bus_effect(master_bus_idx, lpf)
		lowpass_effect_idx = AudioServer.get_bus_effect_count(master_bus_idx) - 1
		
		var analyzer = AudioEffectSpectrumAnalyzer.new()
		AudioServer.add_bus_effect(master_bus_idx, analyzer)
		
sfunc _process(delta: float) -> void:
	if not hunter_node:
		return
		
	var distance = global_position.distance_to(hunter_node.global_position)
	var proximity_factor = clamp(1.0 - (distance / max_detection_distance), 0.0, 1.0)
	
	_update_acoustic_degradation(proximity_factor, delta)

func _update_acoustic_degradation(proximity: float, _delta: float) -> void:
	var target_cutoff = lerp(20000.0, 400.0, proximity * (2.0 - memory_integrity))
	AudioServer.set_bus_effect_cutoff_hz(master_bus_idx, lowpass_effect_idx, target_cutoff)
	
	var volume_db = lerp(0.0, -24.0, proximity)
	AudioServer.set_bus_volume_db(master_bus_idx, volume_db)
