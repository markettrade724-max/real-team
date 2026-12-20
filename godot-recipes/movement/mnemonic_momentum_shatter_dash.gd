class_name MnemonicMomentumShatterDash
extends RigidBody3D

@export var base_dash_force: float = 25.0
@export var memory_shard_cost: int = 1
@export var max_memory_shards: int = 10

var current_shards: int = 10
var is_dashing: bool = false

func _ready() -> void:
	contact_monitor = true
	max_contacts_reported = 4

func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if Input.is_action_just_pressed("shatter_dash") and current_shards >= memory_shard_cost:
		execute_shatter_dash(state)

func execute_shatter_dash(state: PhysicsDirectBodyState3D) -> void:
	current_shards -= memory_shard_cost
	is_dashing = true
	
	var cam_transform := get_viewport().get_camera_3d().global_transform
	var dash_direction := -cam_transform.basis.z.normalized()
	
	var velocity_multiplier: float = 1.0 + (float(max_memory_shards - current_shards) * 0.15)
	var final_impulse: Vector3 = dash_direction * base_dash_force * velocity_multiplier
	
	state.linear_velocity += final_impulse
	apply_shader_degradation()
	
	get_tree().create_timer(0.2).timeout.connect(func() -> void: is_dashing = false)

func apply_shader_degradation() -> void:
	var mesh_instance := $MeshInstance3D as MeshInstance3D
	if mesh_instance and mesh_instance.material_override:
		var material := mesh_instance.material_override as ShaderMaterial
		if material:
			var degradation_factor := float(current_shards) / float(max_memory_shards)
			material.set_shader_parameter("fragment_integrity", degradation_factor)
