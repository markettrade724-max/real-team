class_name TemporalShardHindsightLock
extends CharacterBody2D

export(float) var speed: float = 300.0
export(int) var buffer_capacity: int = 300
export(float) var rewind_penalty: float = 0.15

var position_buffer: Array = []
var is_rewinding: bool = false
var identity_fragments: int = 0

onready var animation_player: AnimationPlayer = $AnimationPlayer
onready var ghost_node: Sprite2D = $GhostNode

func _physics_process(delta: float) -> void:
	if is_rewinding:
		_execute_rewind()
		return
	
	var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	velocity = direction * speed
	move_and_slide()
	
	_record_state()

func _record_state() -> void:
	if position_buffer.size() >= buffer_capacity:
		position_buffer.pop_front()
	position_buffer.append({"pos": global_position, "vel": velocity})

func trigger_hindsight_lock() -> void:
	if position_buffer.is_empty():
		return
	is_rewinding = true
	ghost_node.visible = true

func _execute_rewind() -> void:
	if position_buffer.is_empty():
		is_rewinding = false
		ghost_node.visible = false
		identity_fragments = max(0, identity_fragments - 1)
		return
	
	var past_state: Dictionary = position_buffer.pop_back()
	global_position = past_state["pos"]
	ghost_node.global_position = global_position

func collect_fragment() -> void:
	identity_fragments += 1
	buffer_capacity += 50