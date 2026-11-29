# mnemic_chronal_flux.gd
# This script manages the Mnemic Chronal Flux effect,
# adjusting time scale for affected nodes based on memory stability and hunter proximity.

extends Node

class_name MnemicChronalFlux

# Signals for UI or other systems to react to time scale changes
signal time_scale_changed(new_scale: float)

@export_range(0.0, 1.0, 0.01) var memory_stability: float = 1.0:
	set(value):
		memory_stability = clampf(value, 0.0, 1.0)
		_update_target_time_scale()

@export_range(0.0, 1.0, 0.01) var hunter_proximity_factor: float = 0.0: # 0.0 (far) to 1.0 (very close)
	set(value):
		hunter_proximity_factor = clampf(value, 0.0, 1.0)
		_update_target_time_scale()

@export var base_time_scale: float = 1.0 # Normal time scale
@export var min_time_scale: float = 0.1 # Slowest time scale (memory fragment clarity)
@export var max_time_scale: float = 2.0 # Fastest time scale (memory crumbling, hunters close)
@export var time_scale_lerp_speed: float = 5.0 # How fast current_time_scale adjusts to target

var current_time_scale: float = 1.0
var _target_time_scale: float = 1.0

var _affected_nodes: Array[Node] = [] # Nodes that will have their delta scaled

func _ready() -> void:
	# Add this node to a group so ChronalAffectedNode instances can find it.
	# This is crucial for the system to work.
	add_to_group("mnemic_flux_manager")
	# Ensure this node processes before others to set the delta correctly
	set_process_priority(-10)
	set_physics_process_priority(-10)
	_update_target_time_scale()
	current_time_scale = _target_time_scale

func _process(delta: float) -> void:
	current_time_scale = lerpf(current_time_scale, _target_time_scale, delta * time_scale_lerp_speed)
	time_scale_changed.emit(current_time_scale)
	_apply_time_scale_to_nodes()

func _update_target_time_scale() -> void:
	# Calculate target time scale based on memory stability and hunter proximity
	# High stability (1.0) -> closer to min_time_scale (slow)
	# Low stability (0.0) -> closer to max_time_scale (fast)
	# High proximity (1.0) -> pushes towards max_time_scale (fast)

	var stability_influence: float = lerpf(max_time_scale, min_time_scale, memory_stability)
	var proximity_influence: float = lerpf(0.0, max_time_scale - base_time_scale, hunter_proximity_factor)

	_target_time_scale = clampf(stability_influence + proximity_influence, min_time_scale, max_time_scale)

func register_affected_node(node: Node) -> void:
	if not _affected_nodes.has(node):
		_affected_nodes.append(node)

func unregister_affected_node(node: Node) -> void:
	if _affected_nodes.has(node):
		_affected_nodes.erase(node)

func _apply_time_scale_to_nodes() -> void:
	var scaled_delta: float = Engine.get_physics_interpolation_fraction() * current_time_scale # Use physics interpolation for smoother delta
	for node in _affected_nodes:
		# Pass the scaled delta to ChronalAffectedNode instances
		if node.has_method("apply_chronal_delta"):
			node.apply_chronal_delta(scaled_delta)

		# Apply audio speed adjustment
		if node is AudioStreamPlayer:
			node.set_stream_playback_speed(current_time_scale)

		# Apply shader uniform for visual distortion
		if node is CanvasItem or node is Node3D:
			var material: Material = null
			if node is MeshInstance3D:
				material = (node as MeshInstance3D).get_active_material(0)
			elif node is Sprite3D:
				material = (node as Sprite3D).material
			elif node is CanvasItem: # Covers Sprite2D, Control, etc.
				material = (node as CanvasItem).material

			if material:
				if material is ShaderMaterial:
					(material as ShaderMaterial).set_shader_parameter("time_scale", current_time_scale)
				elif material is StandardMaterial3D and material.next_pass is ShaderMaterial:
					(material.next_pass as ShaderMaterial).set_shader_parameter("time_scale", current_time_scale)
				elif material is ORMMaterial3D and material.next_pass is ShaderMaterial:
					(material.next_pass as ShaderMaterial).set_shader_parameter("time_scale", current_time_scale)
