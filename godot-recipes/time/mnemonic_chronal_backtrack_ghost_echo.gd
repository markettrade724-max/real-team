class_name ChronalBacktrackGhostEcho
extends CharacterBody3D

export var max_health: float = 100.0
export var move_speed: float = 7.0
export var identity_shards: float = 100.0
export var backtrack_cost: float = 35.0
export var buffer_size: int = 300

var history_buffer: Array = []
var is_backtracking: bool = false
var ghost_scene: PackedScene = null

onready var camera: Camera3D = $Camera3D

struct FrameData:
	var position: Vector3
	var rotation: Quaternion
	var velocity: Vector3
	var identity_state: float

func _ready() -> void:
	history_buffer.resize(buffer_size)
	history_buffer.fill(FrameData.new())

func _physics_process(delta: float) -> void:
	_record_frame()
	if Input.is_action_just_pressed("backtrack") and identity_shards >= backtrack_cost:
		_execute_backtrack()
	else:
		_handle_movement(delta)

func _record_frame() -> void:
	history_buffer.pop_back()
	var current_frame = FrameData.new()
	current_frame.position = global_position
	current_frame.rotation = global_rotation
	current_frame.velocity = velocity
	current_frame.identity_state = identity_shards
	history_buffer.push_front(current_frame)

func _handle_movement(delta: float) -> void:
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction:
		velocity.x = direction.x * move_speed
		velocity.z = direction.z * move_speed
	else:
		velocity.x = move_toward(velocity.x, 0, move_speed)
		velocity.z = move_toward(velocity.z, 0, move_speed)
	move_and_slide()

func _execute_backtrack() -> void:
	identity_shards -= backtrack_cost
	is_backtracking = true
	var target_frame = history_buffer[buffer_size - 1]
	global_position = target_frame.position
	global_rotation = target_frame.rotation
	velocity = target_frame.velocity
	_spawn_ghost(target_frame)
	get_tree().create_timer(0.15).timeout.connect(func(): is_backtracking = false)

func _spawn_ghost(frame: FrameData) -> void:
	var ghost = RigidBody3D.new()
	ghost.global_position = frame.position
	ghost.global_rotation = frame.rotation
	get_tree().current_scene.add_child(ghost)
	var timer = get_tree().create_timer(3.0)
	timer.timeout.connect(ghost.queue_free)
