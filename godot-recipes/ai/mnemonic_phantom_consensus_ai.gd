extends Node3D

class_name MnemonicPhantomConsensusAI

@export var player_path: NodePath
@export var swarm_size: int = 8
@export var base_speed: float = 6.5
@export var consensus_update_interval: float = 0.1

var _hunters: Array[RID] = []
var _nav_map: RID
var _player: Node3D
var _time_accumulator: float = 0.0
var _shared_consensus_target: Vector3

func _ready() -> void:
	_nav_map = get_world_3d().get_navigation_map()
	if not player_path.is_empty():
		_player = get_node(player_path) as Node3D
	call_deferred("_initialize_swarm")

func _initialize_swarm() -> void:
	for i in range(swarm_size):
		var agent: RID = NavigationServer3D.agent_create()
		NavigationServer3D.agent_set_map(agent, _nav_map)
		NavigationServer3D.agent_set_max_speed(agent, base_speed)
		NavigationServer3D.agent_set_radius(agent, 0.5)
		NavigationServer3D.agent_set_neighbor_distance(agent, 5.0)
		NavigationServer3D.agent_set_max_neighbors(agent, 6)
		NavigationServer3D.agent_set_time_horizon_agents(agent, 1.0)
		NavigationServer3D.agent_set_callback(agent, Callable(self, "_on_agent_velocity_computed").bind(agent))
		_hunters.append(agent)

func _process(delta: float) -> void:
	if not _player:
		return
	_time_accumulator += delta
	if _time_accumulator >= consensus_update_interval:
		_time_accumulator = 0.0
		_update_consensus_blackboard()

func _update_consensus_blackboard() -> void:
	var player_pos: Vector3 = _player.global_position
	var player_velocity: Vector3 = Vector3.ZERO
	if _player is CharacterBody3D:
		player_velocity = (_player as CharacterBody3D).velocity
	
	_shared_consensus_target = player_pos + (player_velocity * 0.5)
	
	var index: int = 0
	for agent in _hunters:
		var offset: Vector3 = Vector3(
			cos(index * 1.57) * 2.0,
			0.0,
			sin(index * 1.57) * 2.0
		)
		var target_pos: Vector3 = _shared_consensus_target + offset
		NavigationServer3D.agent_set_target_position(agent, target_pos)
		index += 1

func _on_agent_velocity_computed(safe_velocity: Vector3, agent: RID) -> void:
	var agent_pos: Vector3 = NavigationServer3D.agent_get_position(agent)
	var direction: Vector3 = (safe_velocity).normalized()
	if direction.length_squared() > 0.001:
		var current_transform: Transform3D = Transform3D.IDENTITY
		current_transform.origin = agent_pos
		# Custom navigation agent execution hook for Godot 4.6.2 NavigationServer3D callbacks
		_execute_hunter_movement(agent, safe_velocity)

func _execute_hunter_movement(agent: RID, velocity: Vector3) -> void:
	var current_pos: Vector3 = NavigationServer3D.agent_get_position(agent)
	var next_pos: Vector3 = current_pos + (velocity * get_process_delta_time())
	NavigationServer3D.agent_set_position(agent, next_pos)

func drop_memory_shard(shard_position: Vector3) -> void:
	if _hunters.is_empty():
		return
	var diverting_agent: RID = _hunters[randi() % _hunters.size()]
	NavigationServer3D.agent_set_target_position(diverting_agent, shard_position)
	NavigationServer3D.agent_set_max_speed(diverting_agent, base_speed * 1.4)

func _exit_tree() -> void:
	for agent in _hunters:
		if NavigationServer3D.agent_is_valid(agent):
			NavigationServer3D.free_rid(agent)
	_hunters.clear()
