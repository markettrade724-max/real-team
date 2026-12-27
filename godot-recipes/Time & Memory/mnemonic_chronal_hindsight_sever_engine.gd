class_name ChronalHindsightSeverEngine
extends Node3D

export var buffer_seconds: float = 2.0
export var sample_rate: float = 30.0
export var memory_shard_cost: int = 1

signal memory_shard_sacrificed(remaining_shards: int)
signal shadow_forked(shadow_node: Node3D)

var _history_buffer: Array = []
var _max_samples: int = 60
var _current_shards: int = 5
var _time_accumulator: float = 0.0

func _ready() -> void:
	_max_samples = int(buffer_seconds * sample_rate)
	_history_buffer.clear()

func _process(delta: float) -> void:
	_time_accumulator += delta
	if _time_accumulator >= (1.0 / sample_rate):
		_time_accumulator = 0.0
		_record_state()

func _record_state() -> void:
	if _history_buffer.size() >= _max_samples:
		_history_buffer.pop_front()
	_history_buffer.append({
		"transform": global_transform,
		"time": Time.get_ticks_msec()
	})

func trigger_hindsight_sever(shadow_scene: PackedScene) -> bool:
	if _current_shards < memory_shard_cost or _history_buffer.is_empty():
		return false
	
	_current_shards -= memory_shard_cost
	emit_signal("memory_shard_sacrificed", _current_shards)
	
	var past_state: Dictionary = _history_buffer.pop_front()
	var shadow: Node3D = shadow_scene.instantiate() as Node3D
	if shadow:
		get_tree().current_scene.add_child(shadow)
		shadow.global_transform = past_state["transform"]
		emit_signal("shadow_forked", shadow)
	
	_warp_to_safety()
	return true

func _warp_to_safety() -> void:
	if not _history_buffer.is_empty():
		var safe_state: Dictionary = _history_buffer.back()
		global_transform = safe_state["transform"]
		_history_buffer.clear()
