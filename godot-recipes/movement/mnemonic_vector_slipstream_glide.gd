extends Node3D

@export var base_drag: float = 0.05
@export var decay_drag_multiplier: float = 3.5
@export var max_velocity: float = 45.0
@export var centrifugal_shear: float = 1.2

var target_body: RigidBody3D
var identity_decay: float = 0.0

func _ready() -> void:
	to_find_target(get_parent())
	if target_body:
		PhysicsServer3D.body_set_direct_state_callback(target_body.get_rid(), Callable(self, "_on_custom_velocity_integration"))

func to_find_target(node: Node) -> void:
	for child in node.get_children():
		if child is RigidBody3D:
			target_body = child
			return
		to_find_target(child)

func _on_custom_velocity_integration(state: PhysicsDirectBodyState3D) -> void:
	var current_velocity: Vector3 = state.get_linear_velocity()
	var current_speed: float = current_velocity.length()
	
	var dynamic_drag: float = base_drag + (identity_decay * decay_drag_multiplier)
	current_velocity -= current_velocity * dynamic_drag
	
	if current_speed > max_velocity:
		current_velocity = current_velocity.normalized() * max_velocity
	
	var centrifugal_force: Vector3 = -current_velocity.cross(state.get_total_angular_velocity()) * centrifugal_shear
	current_velocity += centrifugal_force * get_process_delta_time()
	
	state.set_linear_velocity(current_velocity)

func set_identity_decay(decay_value: float) -> void:
	identity_decay = clamp(decay_value, 0.0, 1.0)
