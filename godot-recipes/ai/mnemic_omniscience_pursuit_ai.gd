class_name MnemicOmnisciencePursuitAI
extends Node3D

export var prediction_weight: float = 1.5
export var collapse_threshold: float = 4.0
export var base_speed: float = 6.5

@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D
@onready var hunter_mesh: MeshInstance3D = $HunterMesh

var target_node: Node3D = null
var current_shard_count: int = 0
var active_prediction_vector: Vector3 = Vector3.ZERO

func _ready() -> void:
	add_to_group("silence_hunters")
	nav_agent.path_changed.connect(_on_path_changed)
	nav_agent.velocity_computed.connect(_on_velocity_computed)

func _physics_process(delta: float) -> void:
	if not target_node:
		find_lyra_target()
		return
	update_predictive_navigation(delta)

func find_lyra_target() -> void:
	var players = get_tree().get_nodes_in_group("lyra_player")
	session_target_found(players)

func session_target_found(players: Array) -> void:
	if players.size() > 0:
		target_node = players[0] as Node3D

func update_predictive_navigation(delta: float) -> void:
	var identity_offset = target_node.global_transform.basis.z * (current_shard_count * prediction_weight)
	var predicted_destination = target_node.global_transform.origin - identity_offset
	active_prediction_vector = predicted_destination
	
	nav_agent.set_target_position(predicted_destination)
	if nav_agent.is_navigation_finished():
		return
	
	var next_path_pos = nav_agent.get_next_path_position()
	var current_pos = global_transform.origin
	var new_velocity = (next_path_pos - current_pos).normalized() * (base_speed + (current_shard_count * 0.2))
	
	if nav_agent.avoidance_enabled:
		nav_agent.set_velocity(new_velocity)
	else:
		_on_velocity_computed(new_velocity)

func _on_velocity_computed(safe_velocity: Vector3) -> void:
	global_transform.origin += safe_velocity * get_process_delta_time()
	if safe_velocity.length_squared() > 0.01:
		var look_target = global_transform.origin + safe_velocity
		look_at(look_target, Vector3.UP)

func _on_path_changed() -> void:
	var distance_to_collapse = global_transform.origin.distance_to(active_prediction_vector)
	if distance_to_collapse < collapse_threshold:
		trigger_structural_collapse()

func trigger_structural_collapse() -> void:
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(global_transform.origin, active_prediction_vector)
	var result = space_state.intersect_ray(query)
	if not result.is_empty():
		var collider = result.collider
		if collider.has_method("collapse_node"):
			collider.call("collapse_node")

func update_shard_inventory(shard_count: int) -> void:
	current_shard_count = shard_count
