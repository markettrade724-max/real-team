class_name MnemicShadowStalker
extends CharacterBody3D

export var player_path: NodePath
export var history_delay: float = 1.5
export var prediction_weight: float = 0.7
export var max_speed: float = 6.0

@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D

var player: Node3D
var position_history: Array = []
var time_accumulator: float = 0.0

func _ready() -> void:
	add_to_group("silence_hunters")
	if not player_path.is_empty():
		player = get_node(player_path) as Node3D
	nav_agent.path_desired_distance = 0.5
	nav_agent.target_desired_distance = 0.5

func _physics_process(delta: float) -> void:
	if not player:
		return
	_record_player_movement(delta)
	_update_hunting_path()
	_execute_movement(delta)

func _record_player_movement(delta: float) -> void:
	time_accumulator += delta
	if time_accumulator >= 0.1:
		time_accumulator = 0.0
		position_history.append(player.global_position)
		if position_history.size() > int(history_delay * 10.0):
			position_history.pop_front()

func _update_hunting_path() -> void:
	if position_history.is_empty():
		return
	var base_target: Vector3 = position_history[0]
	var velocity_vector: Vector3 = player.global_position - base_target
	var predicted_target: Vector3 = player.global_position + (velocity_vector * prediction_weight)
	nav_agent.set_target_position(predicted_target)

func _execute_movement(delta: float) -> void:
	if nav_agent.is_navigation_finished():
		return
	var next_pos: Vector3 = nav_agent.get_next_path_position()
	var direction: Vector3 = (next_pos - global_position).normalized()
	velocity = velocity.move_toward(direction * max_speed, max_speed * delta * 4.0)
	move_and_slide()
