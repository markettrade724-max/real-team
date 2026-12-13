extends AudioStreamPlayer

@export var hunter_path: NodePath
@export var max_distance: float = 50.0
@export var min_pitch: float = 0.4
@export var max_pitch: float = 1.0

var pitch_effect_index: int = -1
var master_bus_idx: int = 0
var hunter: Node3D

func _ready() -> void:
	master_bus_idx = AudioServer.get_bus_index("Master")
	pitch_effect_index = AudioServer.get_bus_effect_count(master_bus_idx) - 1
	if not hunter_path.is_empty():
		hunter = get_node(hunter_path) as Node3D

func _process(delta: float) -> void:
	if not hunter:
		return
	var dist = global_position.distance_to(hunter.global_position)
	var factor = clamp(dist / max_distance, 0.0, 1.0)
	var current_pitch = lerp(min_pitch, max_pitch, factor)
	AudioServer.set_bus_effect_volume_db(master_bus_idx, pitch_effect_index, linear_to_db(factor))
	var pitch_effect = AudioServer.get_bus_effect(master_bus_idx, pitch_effect_index)
	if pitch_effect is AudioEffectPitchShift:
		pitch_effect.pitch_scale = current_pitch
