extends Node3D

class_name MnemonicExecutionerBlade

@export var max_durability: int = 5
@export var shard_scene: PackedScene

var current_durability: int = 5
var is_swinging: bool = false

@onready var mesh_instance: MeshInstance3D = $BladeMesh
@onready var shader_material: ShaderMaterial = mesh_instance.get_surface_override_material(0)

func _ready() -> void:
	current_durability = max_durability
	_update_blade_visuals()

func strike_hunter(hunter: Node3D) -> void:
	if current_durability <= 0: return
		is_swinging = true
		current_durability -= 1
		_shed_memory_shard()
		_update_blade_visuals()
	if hunter.has_method("take_damage"):
		hunter.take_damage((max_durability - current_durability) * 25)
	is_swinging = false

func _shed_memory_shard() -> void:
	if not shard_scene: return
	var shard: RigidBody3D = shard_scene.instantiate() as RigidBody3D
	get_tree().root.add_child(shard)
	shard.global_position = mesh_instance.global_position
	shard.apply_central_impulse(Vector3(randf_range(-5, 5), randf_range(2, 8), randf_range(-5, 5)))

func _update_blade_visuals() -> void:
	var degradation_ratio: float = float(current_durability) / float(max_durability)
	if shader_material:
		shader_material.set_shader_parameter("decay_progress", 1.0 - degradation_ratio)
	mesh_instance.scale.y = lerpf(0.3, 1.0, degradation_ratio)