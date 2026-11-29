@tool
extends Node3D

@export_category("Memory Association")
@export var memory_tag: String = "default_memory"
@export var initial_state_coherent: bool = true:
	set(value):
		initial_state_coherent = value
		if not Engine.is_editor_hint() and is_node_ready():
			_apply_state(initial_state_coherent)

@export_category("Physics Configuration")
@export var coherent_collision_layer: int = 1
@export var coherent_collision_mask: int = 1
@export var desynthesized_collision_layer: int = 0
@export var desynthesized_collision_mask: int = 0
@export var desynthesized_body_mode: PhysicsServer3D.BodyMode = PhysicsServer3D.BODY_MODE_STATIC

@export_category("Visual Configuration")
@export var desynthesis_duration: float = 0.5
@export var desynthesis_shader_param: String = "desynthesis_factor"
@export var animation_collapse_name: String = "collapse"
@export var animation_reconstruct_name: String = "reconstruct"

var _mesh_instance: MeshInstance3D
var _static_body: StaticBody3D
var _animation_player: AnimationPlayer
var _current_tween: Tween

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_find_components()
	_apply_state(initial_state_coherent)

func _find_components() -> void:
	_mesh_instance = get_node_or_null("MeshInstance3D")
	_static_body = get_node_or_null("StaticBody3D")
	_animation_player = get_node_or_null("AnimationPlayer")

	if not _mesh_instance: push_warning("MnemonicStructuralDesynthesis: No MeshInstance3D child.")
	if not _static_body: push_warning("MnemonicStructuralDesynthesis: No StaticBody3D child.")
	if not _animation_player: push_warning("MnemonicStructuralDesynthesis: No AnimationPlayer child.")

func desynthesize() -> void:
	_apply_state(false)

func resynthesize() -> void:
	_apply_state(true)

func _apply_state(coherent: bool) -> void:
	if _current_tween and _current_tween.is_running():
		_current_tween.kill()

	_update_physics(coherent)
	_update_visuals(coherent)
	_play_animation(coherent)

func _update_physics(coherent: bool) -> void:
	if not _static_body or not is_instance_valid(_static_body): return
	var body_rid = _static_body.get_rid()
	if coherent:
		PhysicsServer3D.body_set_collision_layer(body_rid, coherent_collision_layer)
		PhysicsServer3D.body_set_collision_mask(body_rid, coherent_collision_mask)
		PhysicsServer3D.body_set_mode(body_rid, PhysicsServer3D.BODY_MODE_STATIC)
	else:
		PhysicsServer3D.body_set_collision_layer(body_rid, desynthesized_collision_layer)
		PhysicsServer3D.body_set_collision_mask(body_rid, desynthesized_collision_mask)
		PhysicsServer3D.body_set_mode(body_rid, desynthesized_body_mode)

func _update_visuals(coherent: bool) -> void:
	if not _mesh_instance or not is_instance_valid(_mesh_instance): return
	var material = _mesh_instance.get_active_material(0) as ShaderMaterial
	if not material or not material.has_shader_parameter(desynthesis_shader_param): return

	var target_factor = 0.0 if coherent else 1.0
	_current_tween = create_tween()
	_current_tween.tween_property(material, desynthesis_shader_param, target_factor, desynthesis_duration)
	_current_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _play_animation(coherent: bool) -> void:
	if not _animation_player or not is_instance_valid(_animation_player): return
	if coherent and _animation_player.has_animation(animation_reconstruct_name):
		_animation_player.play(animation_reconstruct_name)
	elif not coherent and _animation_player.has_animation(animation_collapse_name):
		_animation_player.play(animation_collapse_name)
