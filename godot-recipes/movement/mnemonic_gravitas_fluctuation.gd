extends CharacterBody3D

# --- Exported Properties for Configuration ---
@export_range(0.0, 100.0, 1.0) var identity_cohesion: float = 100.0: # Current identity cohesion (0-100)
	set(value):
		identity_cohesion = clamp(value, 0.0, 100.0)
		_update_gravitas_properties()

@export var min_gravity_scale: float = 0.1 # Gravity scale when identity cohesion is 0
@export var max_gravity_scale: float = 1.0 # Gravity scale when identity cohesion is 100
@export var min_linear_damp: float = 0.1 # Linear damp when identity cohesion is 0 (less resistance)
@export var max_linear_damp: float = 0.5 # Linear damp when identity cohesion is 100 (more resistance)
@export var min_knockback_multiplier: float = 0.5 # External force multiplier when cohesion is 100 (less knockback)
@export var max_knockback_multiplier: float = 3.0 # External force multiplier when cohesion is 0 (more knockback)

var _accumulated_external_force: Vector3 = Vector3.ZERO # Stores forces to be applied in physics_process

func _ready() -> void:
	# Initialize physical properties based on the starting identity cohesion
	_update_gravitas_properties()

func _physics_process(delta: float) -> void:
	# Apply any accumulated external forces to the velocity
	if _accumulated_external_force != Vector3.ZERO:
		velocity += _accumulated_external_force * delta
		_accumulated_external_force = Vector3.ZERO # Reset after application

	# CharacterBody3D's built-in movement handling (gravity, velocity, collision)
	move_and_slide()

func _update_gravitas_properties() -> void:
	# Normalize cohesion to a 0-1 range for interpolation
	var cohesion_normalized = identity_cohesion / 100.0

	# Interpolate gravity_scale: lower cohesion -> lower gravity (floatier)
	gravity_scale = lerp(min_gravity_scale, max_gravity_scale, cohesion_normalized)

	# Interpolate linear_damp: lower cohesion -> lower damp (less air resistance/friction)
	linear_damp = lerp(min_linear_damp, max_linear_damp, cohesion_normalized)

func apply_external_force(force: Vector3) -> void:
	# Calculate the effective multiplier for the external force based on cohesion
	var cohesion_normalized = identity_cohesion / 100.0
	# Lerp between max_knockback_multiplier (low cohesion) and min_knockback_multiplier (high cohesion)
	var effective_multiplier = lerp(max_knockback_multiplier, min_knockback_multiplier, cohesion_normalized)
	
	# Accumulate the scaled force
	_accumulated_external_force += force * effective_multiplier

func _on_memory_shard_recovered(amount: float) -> void:
	# Increase identity cohesion, making Lyra more grounded
	identity_cohesion += amount
	# The setter for identity_cohesion automatically calls _update_gravitas_properties()

func _on_memory_lost(amount: float) -> void:
	# Decrease identity cohesion, making Lyra floatier and more susceptible to forces
	identity_cohesion -= amount
	# The setter for identity_cohesion automatically calls _update_gravitas_properties()
