class_name MnemicIdentityMirrorStalker
extends Node3D

# Nested class for MemoryFragment resource
class MemoryFragment extends Resource:
	@export var trait_type: String # e.g., "CombatSkill", "PersonalAttachment", "LocationKnowledge"
	@export var trait_value: Variant # e.g., "SwordMastery", "Mother'sLocket", "OldHomeworldCoords"

# Exported properties
@export var mesh_to_distort: MeshInstance3D # The visual mesh of the stalker itself
@export var illusion_scene: PackedScene # A generic scene to instantiate for illusions

# Internal state
var knowledge_base: Dictionary = {} # Stores trait_type -> trait_value for quick lookup
var known_fragments: Array[MemoryFragment] = [] # Stores actual fragment objects

func _ready() -> void:
	# Ensure GlobalSignals is set up as an Autoload singleton
	if Engine.has_singleton("GlobalSignals"):
		GlobalSignals.memory_collected.connect(_on_memory_collected)
		GlobalSignals.memory_lost.connect(_on_memory_lost)
	else:
		push_error("GlobalSignals Autoload not found. Memory adaptation will not function.")

func _on_memory_collected(fragment: MemoryFragment) -> void:
	if not knowledge_base.has(fragment.trait_type):
		knowledge_base[fragment.trait_type] = fragment.trait_value
		known_fragments.append(fragment)
		_re_evaluate_behavior()
		print("Stalker learned: %s - %s" % [fragment.trait_type, fragment.trait_value])

func _on_memory_lost(fragment: MemoryFragment) -> void:
	var index = known_fragments.find(fragment)
	if index != -1:
		known_fragments.remove_at(index)
		# Simple removal: if the specific fragment's value matches, remove the trait.
		if knowledge_base.has(fragment.trait_type) and knowledge_base[fragment.trait_type] == fragment.trait_value:
			knowledge_base.erase(fragment.trait_type)
		_re_evaluate_behavior()
		print("Stalker forgot: %s - %s" % [fragment.trait_type, fragment.trait_value])

func _re_evaluate_behavior() -> void:
	print("Stalker re-evaluating behavior. Current knowledge: ", knowledge_base)

	# --- AI Adaptation Logic (simplified BehaviorTree/Utility AI) ---
	var current_threat_level: float = float(knowledge_base.size()) / 5.0 # Example: more memories = higher threat

	# Adjust visual distortion based on knowledge
	_apply_distortion_shader(current_threat_level)

	# Example: Adapt attack patterns
	if knowledge_base.has("CombatSkill"):
		var skill = knowledge_base["CombatSkill"]
		if skill == "SwordMastery":
			print("Stalker preparing advanced sword counter-moves!")
		elif skill == "RangedPrecision":
			print("Stalker adjusting for long-range precision attacks!")
	else:
		print("Stalker using basic, unrefined attacks.")

	# Example: Exploit personal attachments
	if knowledge_base.has("PersonalAttachment"):
		var attachment = knowledge_base["PersonalAttachment"]
		print("Stalker attempting to exploit attachment to: ", attachment)
		_spawn_illusion_at_target(attachment) # Pass the value directly for simplicity

	# Example: Prioritize tracking to known locations
	if knowledge_base.has("LocationKnowledge"):
		var location = knowledge_base["LocationKnowledge"]
		print("Stalker prioritizing pursuit towards known location: ", location)

func _apply_distortion_shader(strength: float) -> void:
	if mesh_to_distort and mesh_to_distort.get_surface_override_material(0) is ShaderMaterial:
		var shader_material: ShaderMaterial = mesh_to_distort.get_surface_override_material(0)
		shader_material.set_shader_parameter("distortion_strength", strength)
		shader_material.set_shader_parameter("distortion_speed", 1.0 + strength * 2.0) # Speed up with strength
	else:
		push_warning("Mesh to distort or ShaderMaterial not set up correctly for distortion.")

func _spawn_illusion_at_target(attachment_value: Variant) -> void:
	if illusion_scene:
		var illusion_instance = illusion_scene.instantiate()
		get_parent().add_child(illusion_instance)
		illusion_instance.global_transform.origin = global_transform.origin + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5))
		# Further customization of illusion_instance based on attachment_value could happen here
		print("Spawned illusion related to: ", attachment_value)
	else:
		push_warning("Illusion scene not set. Cannot spawn illusions.")