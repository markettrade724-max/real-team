extends CharacterBody3D

class_name MnemonicChronalBacktrackParry

@export var buffer_duration: float = 1.5
@export var sample_hz: float = 60.0
@export var memory_shard_cost: int = 1

var max_samples: int = 90
var state_buffer: Array = []
var current_shards: int = 3
var is_parrying: bool = false

const ECHO_SCENE = preload("res://echo_projection.tscn")

func _ready() -> void:
	max_samples = int(buffer_duration * sample_hz)
	state_buffer.clear()

func _physics_process(delta: float) -> void:
	_record_state()
	_handle_input()
	_apply_gravity(delta)
	move_and_slide()

func _record_state() -> void:
	var current_state = {
		"transform": global_transform,
		"velocity": velocity,
		"shards": current_shards
	}
	state_buffer.push_front(current_state)
	if state_buffer.size() > max_samples:
		state_buffer.pop_back()

func _handle_input() -> void:
	if Input.is_action_just_pressed("parry") and not is_parrying:
		_execute_chronal_parry()

func _execute_chronal_parry() -> void:
	if state_buffer.size() < max_samples or current_shards < memory_shard_cost:
		return
	
	is_parrying = true
	current_shards -= memory_shard_cost
	
	var past_state = state_buffer.back()
	_spawn_echo(past_state)
	
	global_transform = past_state["transform"]
	velocity = past_state["velocity"] * -0.5
	
	var timer = get_tree().create_timer(0.2)
	script_timer_timeout(timer)

func _spawn_echo(state: Dictionary) -> void:
	if ECHO_SCENE:
		var echo = ECHO_SCENE.instantiate() as Node3D
		get_tree().current_scene.add_child(echo)
		echo.global_transform = state["transform"]

func script_timer_timeout(timer: SceneTreeTimer) -> void:
	await timer.timeout
	is_parrying = false

func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 9.8 * delta
