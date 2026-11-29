extends Node

# Emitted when the dissociation effect is applied or updated.
signal dissociation_effect_applied(bus_name: String, strength: float)

@export var affected_bus_names: Array[String] = ["DangerCues", "Dialogue", "Environmental"]
@export var effect_strength_curve: Curve
@export_range(0.0, 1.0, 0.01) var max_distortion_drive: float = 0.8
@export_range(0.0, 10.0, 0.01) var max_chorus_rate: float = 1.5
@export_range(0.0, 1.0, 0.01) var max_chorus_depth: float = 0.8

const DISTORTION_EFFECT_NAME: String = "DissociationDistortion"
const CHORUS_EFFECT_NAME: String = "DissociationChorus"

var _bus_indices: Dictionary = {}

func _ready() -> void:
	_initialize_bus_indices()

# Initializes a dictionary mapping bus names to their AudioServer indices.
func _initialize_bus_indices() -> void:
	for bus_name in affected_bus_names:
		var bus_idx: int = AudioServer.get_bus_idx(bus_name)
		if bus_idx != -1:
			_bus_indices[bus_name] = bus_idx
		else:
			push_warning("Audio bus '%s' not found. Please ensure it exists in Project Settings -> Audio -> Buses." % bus_name)

# Applies or updates the semantic dissociation effects based on Lyra's memory loss.
# memory_loss_normalized: A float from 0.0 (no loss) to 1.0 (full loss).
func apply_dissociation_effect(memory_loss_normalized: float) -> void:
	var current_strength: float = 0.0
	if effect_strength_curve:
		current_strength = effect_strength_curve.sample(memory_loss_normalized)
	else:
		current_strength = memory_loss_normalized # Fallback if no curve is set.

	for bus_name in _bus_indices:
		var bus_idx: int = _bus_indices[bus_name]
		_update_bus_effects(bus_idx, current_strength)
		dissociation_effect_applied.emit(bus_name, current_strength)

# Updates the audio effects on a specific bus based on the given strength.
func _update_bus_effects(bus_index: int, strength: float) -> void:
	if strength <= 0.01: # Threshold to effectively disable effects
		_remove_dissociation_effects(bus_index)
		return

	_apply_distortion_effect(bus_index, strength)
	_apply_chorus_effect(bus_index, strength)

# Applies or updates the distortion effect on the specified bus.
func _apply_distortion_effect(bus_index: int, strength: float) -> void:
	var effect: AudioEffectDistortion = _get_or_add_effect(bus_index, DISTORTION_EFFECT_NAME, AudioEffectDistortion.new()) as AudioEffectDistortion
	if effect:
		effect.set_mode(AudioEffectDistortion.MODE_CLIP)
		effect.set_pre_gain(0.0) # Keep original volume
		effect.set_post_gain(0.0)
		effect.set_drive(lerp(0.0, max_distortion_drive, strength))

# Applies or updates the chorus effect on the specified bus.
func _apply_chorus_effect(bus_index: int, strength: float) -> void:
	var effect: AudioEffectChorus = _get_or_add_effect(bus_index, CHORUS_EFFECT_NAME, AudioEffectChorus.new()) as AudioEffectChorus
	if effect:
		effect.set_rate_hz(lerp(0.5, max_chorus_rate, strength)) # Min rate to avoid static
		effect.set_depth_ms(lerp(0.0, max_chorus_depth * 100.0, strength)) # Depth in ms
		effect.set_wet(lerp(0.0, 1.0, strength)) # Mix wet signal

# Gets an existing effect by name or adds a new one to the bus.
func _get_or_add_effect(bus_index: int, effect_name: String, new_effect: AudioEffect) -> AudioEffect:
	for i in range(AudioServer.bus_get_effect_count(bus_index)):
		var effect: AudioEffect = AudioServer.bus_get_effect(bus_index, i)
		if effect.resource_name == effect_name:
			return effect

	new_effect.resource_name = effect_name
	AudioServer.bus_add_effect(bus_index, new_effect)
	return new_effect

# Removes all dissociation-related effects from a bus.
func _remove_dissociation_effects(bus_index: int) -> void:
	var effects_to_remove: Array[int] = []
	for i in range(AudioServer.bus_get_effect_count(bus_index)):
		var effect: AudioEffect = AudioServer.bus_get_effect(bus_index, i)
		if effect.resource_name == DISTORTION_EFFECT_NAME or effect.resource_name == CHORUS_EFFECT_NAME:
			effects_to_remove.append(i)
	
	# Remove in reverse order to avoid index issues when removing multiple effects.
	for i in effects_to_remove.size() - 1 down_to 0:
		AudioServer.bus_remove_effect(bus_index, effects_to_remove[i])

# Cleans up all dissociation effects when the node is removed from the scene tree.
func _exit_tree() -> void:
	for bus_name in _bus_indices:
		_remove_dissociation_effects(_bus_indices[bus_name])
