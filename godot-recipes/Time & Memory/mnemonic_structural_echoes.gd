@tool
extends StaticBody3D

@export_range(0.0, 1.0, 0.01) var initial_coherence: float = 1.0:
	set(value):
		initial_coherence = clampf(value, 0.0, 1.0)
		if not Engine.is_editor_hint():
			_current_coherence = initial_coherence
			_update_visual_state()

@export var decay_rate: float = 0.05 # Coherence units per second
@export var transition_duration: float = 0.5 # Seconds
@export_flags("Layer 1", "Layer 2", "Layer 3", "Layer 4", "Layer 5", "Layer 6", "Layer 7", "Layer 8", "Layer 9", "Layer 10", "Layer 11", "Layer 12", "Layer 13", "Layer 14", "Layer 15", "Layer 16", "Layer 17", "Layer 18", "Layer 19", "Layer 20") var solid_collision_layer: int = 1
@export_flags("Layer 1", "Layer 2", "Layer 3", "Layer 4", "Layer 5", "Layer 6", "Layer 7", "Layer 8", "Layer 9", "Layer 10", "Layer 11", "Layer 12", "Layer 13", "Layer 14", "Layer 15", "Layer 16", "Layer 17", "Layer 18", "Layer 19", "Layer 20") var ethereal_collision_layer: int = 2

var _current_coherence: float
var _is_visible_to_player: bool = false
var _is_solid: bool = true

@onready var _mesh_instance: MeshInstance3D = %MeshInstance3D
@onready var _collision_shape: CollisionShape3D = %CollisionShape3D
@onready var _visibility_notifier: VisibilityNotifier3D = %VisibilityNotifier3D
@onready var _tween: Tween = %Tween

func _ready() -> void:
	if Engine.is_editor_hint():
		return

	_current_coherence = initial_coherence
	_update_collision_state()
	_update_visual_state()

	_visibility_notifier.screen_entered.connect(_on_screen_entered)
	_visibility_notifier.screen_exited.connect(_on_screen_exited)

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	if _is_visible_to_player and _current_coherence > 0.0:
		_current_coherence -= decay_rate * delta
		_current_coherence = maxf(0.0, _current_coherence)
		_update_visual_state()
		_update_collision_state()

func _update_collision_state() -> void:
	var target_is_solid: bool = _current_coherence > 0.5 # Threshold for solidity
	if target_is_solid != _is_solid:
		_is_solid = target_is_solid
		if _is_solid:
			# Enable collision for solid state
			set_collision_layer(solid_collision_layer)
			set_collision_mask(solid_collision_layer) # Example: Collides with things on its own layer
		else:
			# Disable collision for ethereal state (or move to a non-colliding layer)
			set_collision_layer(ethereal_collision_layer) # Move to ethereal layer
			set_collision_mask(0) # Collides with nothing

func _update_visual_state() -> void:
	if not _mesh_instance or not _mesh_instance.mesh:
		return

	var material: ShaderMaterial = _mesh_instance.get_active_material(0) as ShaderMaterial
	if not material:
		return

	if _tween and _tween.is_running():
		_tween.kill()

	_tween = create_tween()
	_tween.set_parallel(true)

	# Animate shader parameters
	_tween.tween_property(material, "shader_parameter/coherence", _current_coherence, transition_duration)
	_tween.tween_property(material, "shader_parameter/glitch_intensity", 1.0 - _current_coherence, transition_duration)
	_tween.play()

func _on_screen_entered() -> void:
	_is_visible_to_player = true

func _on_screen_exited() -> void:
	_is_visible_to_player = false
