class_name ChronalHindsightSever
extends CharacterBody3D

@export var max_buffer_frames: int = 180
@export var ghost_scene: PackedScene

var position_buffer: Array[Transform3D] = []
var velocity_buffer: Array[Vector3] = []
var is_severing: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE

func _physics_process(delta: float) -> void:
	_record_timeline()
	if Input.is_action_just_pressed("sever_timeline") and not is_severing:
		_execute_chronal_sever()

func _record_timeline() -> void:
	if position_buffer.size() >= max_buffer_frames:
		position_buffer.pop_front()
		velocity_buffer.pop_front()
	position_buffer.append(global_transform)
	velocity_buffer.append(velocity)

func _execute_chronal_sever() -> void:
	if position_buffer.is_empty():
		return
	is_severing = true
	var past_transform: Transform3D = position_buffer[0]
	var past_velocity: Vector3 = velocity_buffer[0]
	_spawn_ghost_decoy(past_transform, past_velocity)
	Engine.time_scale = 0.1
	var timer := get_tree().create_timer(0.15, true, false, true)
	await timer.timeout
	Engine.time_scale = 1.0
	position_buffer.clear()
	velocity_buffer.clear()
	is_severing = false

func _spawn_ghost_decoy(t: Transform3D, v: Vector3) -> void:
	if not ghost_scene:
		return
	var ghost = ghost_scene.instantiate() as Node3D
	get_tree().current_scene.add_child(ghost)
	ghost.global_transform = t
	if ghost.has_method("activate_decoy"):
		ghost.activate_decoy(v)
