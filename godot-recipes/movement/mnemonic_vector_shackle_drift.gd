extends CharacterBody3D

@export var base_speed: float = 12.0
@export var max_shackle_drag: float = 0.8
@export var slingshot_boost: float = 24.0
@export var fragmentation_rate: float = 0.05

var identity_fragmentation: float = 0.0
var tethered_shard: RID = RID()
var shard_position: Vector3 = Vector3.ZERO

func _ready() -> void:
	custom_integrator = true

func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	var vel := state.linear_velocity
	var delta := state.step
	
	identity_fragmentation = clamp(identity_fragmentation + fragmentation_rate * delta, 0.0, 1.0)
	
	var effective_drag := base_speed * (1.0 - (identity_fragmentation * max_shackle_drag))
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	if tethered_shard.is_valid():
		var pull_vector := (shard_position - global_position)
		var distance := pull_vector.length()
		if distance > 5.0:
			vel += pull_vector.normalized() * (distance * 2.0 * delta)
			effective_drag *= 0.6
			
	if dir:
		vel.x = move_toward(vel.x, dir.x * effective_drag, 20.0 * delta)
		vel.z = move_toward(vel.z, dir.z * effective_drag, 20.0 * delta)
	else:
		vel.x = move_toward(vel.x, 0, 15.0 * delta)
		vel.z = move_toward(vel.z, 0, 15.0 * delta)
		
	state.linear_velocity = vel

func hurl_shard(target_vector: Vector3) -> void:
	if tethered_shard.is_valid():
		velocity += target_vector.normalized() * slingshot_boost
		identity_fragmentation = max(0.0, identity_fragmentation - 0.25)
		tethered_shard = RID()

func register_shard(shard_rid: RID, pos: Vector3) -> void:
	tethered_shard = shard_rid
	shard_position = pos
