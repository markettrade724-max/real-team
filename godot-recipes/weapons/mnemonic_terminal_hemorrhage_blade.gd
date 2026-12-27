class_name MnemonicTerminalHemorrhageBlade
extends Node3D

@export var identity_health: float = 100.0
@export var drain_rate: float = 5.0

var particle_emitter: GPUParticles3D
var collider: Area3D

func _ready() -> void:
	_setup_particle_system()
	_setup_collider()

func _process(delta: float) -> void:
	if identity_health > 0.0:
		identity_health = max(0.0, identity_health - (drain_rate * delta))
		_update_particle_emission()

func _setup_particle_system() -> void:
	particle_emitter = GPUParticles3D.new()
	particle_emitter.amount = 500
	particle_emitter.lifetime = 1.5
	var material = ParticleProcessMaterial.new()
	material.direction = Vector3(0, 0, -1)
	material.spread = 15.0
	material.initial_velocity_min = 5.0
	material.initial_velocity_max = 12.0
	particle_emitter.process_material = material
	add_child(particle_emitter)

func _setup_collider() -> void:
	collider = Area3D.new()
	var shape = CollisionShape3D.new()
	var box = BoxShape3D.new()
	box.size = Vector3(0.5, 0.5, 2.0)
	shape.shape = box
	collider.add_child(shape)
	collider.body_entered.connect(_on_silence_hit)
	add_child(collider)

func _update_particle_emission() -> void:
	var process_mat = particle_emitter.process_material as ParticleProcessMaterial
	if process_mat:
		process_mat.initial_velocity_min = identity_health * 0.1

func _on_silence_hit(body: Node3D) -> void:
	if body.is_in_group("silence_hunters"):
		body.queue_free()
		identity_health = max(0.0, identity_health - 10.0)
