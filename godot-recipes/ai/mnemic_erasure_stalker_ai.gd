class_name MnemicErasureStalkerAI
extends NavigationAgent3D

export var player_path: NodePath
export var detection_radius: float = 15.0
export var erasure_cooldown: float = 3.0

var player: Node3D = null
var time_since_erasure: float = 0.0

signal memory_erased(action_name: String)

func _ready() -> void:
	call_deferred("_initialize_stalker")

func _initialize_stalker() -> void:
	if not player_path.is_empty():
		player = get_node(player_path) as Node3D

func _process(delta: float) -> void:
	if not player:
		return
	
	var current_pos: Vector3 = get_parent().global_transform.origin
	var target_pos: Vector3 = player.global_transform.origin
	
	set_target_position(target_pos)
	
	if not is_navigation_finished():
		var next_pos: Vector3 = get_next_path_position()
		_move_toward_target(next_pos, delta)
	
	_check_sensory_occlusion(current_pos, target_pos, delta)

func _move_toward_target(next_pos: Vector3, delta: float) -> void:
	var parent: Node3D = get_parent() as Node3D
	if not parent:
		return
	
	var direction: Vector3 = (next_pos - parent.global_transform.origin).normalized()
	parent.global_translate(direction * 4.5 * delta)
	parent.look_at(Vector3(next_pos.x, parent.global_transform.origin.y, next_pos.z), Vector3.UP)

func _check_sensory_occlusion(current_pos: Vector3, target_pos: Vector3, delta: float) -> void:
	time_since_erasure += delta
	if time_since_erasure < erasure_cooldown:
		return
	
	var distance: float = current_pos.distance_to(target_pos)
	if distance <= detection_radius:
		time_since_erasure = 0.0
		_execute_memory_erasure()

func _execute_memory_erasure() -> void:
	if player and player.has_method("prune_identity_buffer"):
		var pruned_action: String = player.call("prune_identity_buffer")
		emit_signal("memory_erased", pruned_action)
