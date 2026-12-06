class_name MnemonicVectorShearingSurge
extends RigidBody3D

export var identity_health: float = 100.0
export var shear_cost: float = 25.0
export var dash_impulse: float = 35.0
export var echo_duration: float = 1.2

var _is_shearing: bool = false
var _last_velocity: Vector3 = Vector3.ZERO

func _ready() -> void:
	contact_monitor = true
	max_contacts_reported = 4
	axis_lock_angular_x = true
	axis_lock_angular_z = true

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("dash") and identity_health > shear_cost:
		_trigger_vector_shear()

func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	_last_velocity = state.linear_velocity
	if _is_shearing:
		var current_transform := state.transform
		_spawn_kinematic_echo(current_transform, _last_velocity)
		state.linear_velocity = _last_velocity.normalized() * dash_impulse
		_is_shearing = false

func _trigger_vector_shear() -> void:
	identity_health -= shear_cost
	_is_shearing = true

func _spawn_kinematic_echo(tr: Transform3D, vel: Vector3) -> void:
	var echo := RigidBody3D.new()
	echo.transform = tr
	echo.freeze = true
	get_tree().current_scene.add_child(echo)
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	echo.add_child(mesh)
	var tween := create_tween()
	tween.tween_property(mesh, "scale", Vector3.ZERO, echo_duration)
	tween.tween_callback(echo.queue_free)
