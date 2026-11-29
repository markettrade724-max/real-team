class_name EchoOfSelfAnnihilation extends Node3D

const MEMORY_FRAGMENT_SHADER_CODE = """
shader_type particles;

uniform float deterioration_factor : hint_range(0.0, 1.0) = 0.0;
uniform vec4 emotional_color : source_color;

void fragment() {
	// Base color, fading out based on deterioration and particle lifetime
	vec4 base_color = emotional_color;
	base_color.a *= (1.0 - deterioration_factor) * (1.0 - COLOR.a); // COLOR.a is particle lifetime alpha

	// Simple distortion based on deterioration
	vec2 uv_distort = UV + (NORMAL.xy * deterioration_factor * 0.1); // NORMAL.xy can be used for some variation
	COLOR = texture(TEXTURE, uv_distort) * base_color;
}
"""

@export var projectile_scene: PackedScene # Optional: if we want a pre-configured particles scene
@export var projectile_speed: float = 50.0
@export var projectile_lifetime: float = 2.0
@export var identity_integrity_node_path: NodePath # Path to a node managing Lyra's identity integrity

var _memory_shader: Shader

func _ready() -> void:
	_memory_shader = Shader.new()
	_memory_shader.code = MEMORY_FRAGMENT_SHADER_CODE

func fire_echo(memory_fragment: MemoryFragment, spawn_transform: Transform3D) -> void:
	# 1. Validate input
	if not memory_fragment:
		push_error("Cannot fire echo: No memory fragment provided.")
		return

	# 2. Create and configure GPUParticles3D projectile
	var particles: GPUParticles3D
	if projectile_scene:
		particles = projectile_scene.instantiate() as GPUParticles3D
	else:
		particles = GPUParticles3D.new()
		_configure_default_particles(particles) # This will set up a ParticleProcessMaterial

	# Ensure particles are configured for one-shot emission
	particles.one_shot = true
	particles.emitting = true
	particles.lifetime = projectile_lifetime
	particles.transform = spawn_transform
	get_tree().root.add_child(particles) # Add to scene root for global effect

	# 3. Apply shader material to the ParticleProcessMaterial's material property
	var process_material = particles.process_material as ParticleProcessMaterial
	if not process_material:
		push_error("GPUParticles3D must have a ParticleProcessMaterial assigned.")
		particles.queue_free()
		return

	var shader_material = ShaderMaterial.new()
	shader_material.shader = _memory_shader
	shader_material.set_shader_parameter("deterioration_factor", memory_fragment.spatial_distortion)
	shader_material.set_shader_parameter("emotional_color", memory_fragment.emotional_burst)
	process_material.material = shader_material # Apply shader to the rendering part of the process material

	# 4. Apply initial velocity based on fragment's kinetic force
	process_material.initial_velocity_min = projectile_speed * memory_fragment.kinetic_force
	process_material.initial_velocity_max = projectile_speed * memory_fragment.kinetic_force * 1.2
	process_material.direction = spawn_transform.basis.z.normalized() * -1.0 # Assuming forward is -Z

	# 5. Remove memory fragment from identity (placeholder)
	_remove_memory_from_identity(memory_fragment)

	# 6. Clean up particles after lifetime
	var timer = get_tree().create_timer(projectile_lifetime + 0.5)
	timer.timeout.connect(particles.queue_free)

func _configure_default_particles(particles: GPUParticles3D) -> void:
	# Basic default configuration if no scene is provided
	var process_material = ParticleProcessMaterial.new()
	process_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process_material.emission_sphere_radius = 0.1
	process_material.direction = Vector3(0, 0, -1) # Default forward
	process_material.spread = 5.0
	process_material.gravity = Vector3(0, 0, 0)
	process_material.lifetime_randomness = 0.2
	particles.process_material = process_material # Assign the ParticleProcessMaterial
	particles.amount = 32
	particles.draw_pass_1 = QuadMesh.new() # Simple quad for particles

func _remove_memory_from_identity(memory_fragment: MemoryFragment) -> void:
	# This function would interact with Lyra's identity management system.
	# For this recipe, we'll just print a message and simulate a debuff.
	print("Memory fragment sacrificed: %s" % memory_fragment.id)
	print("Lyra's identity integrity reduced. Debuff applied!")

	# Example: Notify an identity manager node
	if identity_integrity_node_path:
		var identity_manager = get_node_or_null(identity_integrity_node_path)
		if identity_manager and identity_manager.has_method("on_memory_sacrificed"):
			identity_manager.on_memory_sacrificed(memory_fragment)
		else:
			push_warning("Identity manager not found or missing 'on_memory_sacrificed' method at %s" % identity_integrity_node_path)

# Helper for usage example: Add an 'fire_echo_test' action in Project Settings -> Input Map
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("fire_echo_test"):
		var test_fragment = MemoryFragment.new()
		test_fragment.id = "Childhood Home"
		test_fragment.kinetic_force = 1.5
		test_fragment.spatial_distortion = 0.7
		test_fragment.emotional_burst = Color(0.8, 0.2, 0.1, 1.0) # Reddish, fading
		
		# Assuming this script is on a weapon node, get its global transform
		fire_echo(test_fragment, global_transform)
