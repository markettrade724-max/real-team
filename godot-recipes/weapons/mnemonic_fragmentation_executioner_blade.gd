class_name MnemonicExecutionerBlade
extends RigidBody3D

@export var durability: float = 100.0
@export var kinetic_multiplier: float = 2.5

signal identity_shard_sacrificed(shard_id: int, weight: float)

var active_shards: Array[Dictionary] = []

func _ready() -> void:
	contact_monitor = true
	max_contacts_reported = 4
	axis_lock_angular_x = false
	axis_lock_angular_y = false
	axis_lock_angular_z = false

func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	var contact_count = state.get_contact_count()
	if contact_count > 0 and not active_shards.is_empty():
		_consume_shard_for_shield(state)

func _consume_shard_for_shield(state: PhysicsDirectBodyState3D) -> void:
	var sacrificed = active_shards.pop_back()
	var force_boost = sacrificed.get("weight", 1.0) * kinetic_multiplier
	state.apply_central_impulse(state.get_linear_velocity() * force_boost)
	emit_signal("identity_shard_sacrificed", sacrificed.get("id", 0), sacrificed.get("weight", 1.0))

func add_identity_shard(id: int, weight: float) -> void:
	active_shards.append({"id": id, "weight": weight})

func get_shard_count() -> int:
	return active_shards.size()
