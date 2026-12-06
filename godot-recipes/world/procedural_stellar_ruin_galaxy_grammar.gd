@tool
extends Node3D
class_name StellarRuinGalaxyGrammar

@export var chunk_size: float = 64.0
@export var render_distance: int = 3
@export var player_path: NodePath

var _grammar_rules: Dictionary = {
	"S": ["Vault", "Corridor", "Void"],
	"Vault": ["Debris", "Terminal"],
	"Corridor": ["Bridge", "Ruin"]
}
var _active_chunks: Dictionary = {}
var _thread: Thread
var _mutex: Mutex
var _player: Node3D

func _ready() -> void:
	_mutex = Mutex.new()
	_thread = Thread.new()
	if not player_path.is_empty():
		_player = get_node_or_null(player_path)
	if not _player:
		_player = self

func _process(_delta: float) -> void:
	var p_pos := _player.global_transform.origin
	var current_chunk := Vector2i(floor(p_pos.x / chunk_size), floor(p_pos.z / chunk_size))
	_update_chunks(current_chunk)

func _update_chunks(center: Vector2i) -> void:
	for x in range(-render_distance, render_distance + 1):
		for z in range(-render_distance, render_distance + 1):
			var coord := center + Vector2i(x, z)
			if not _active_chunks.has(coord):
				_active_chunks[coord] = true
				_generate_chunk(coord)

func _generate_chunk(coord: Vector2i) -> void:
	var grammar_symbol := _evaluate_grammar("S", 3)
	var chunk_node := Node3D.new()
	chunk_node.name = "Chunk_%d_%d" % [coord.x, coord.y]
	chunk_node.global_transform.origin = Vector3(coord.x * chunk_size, 0, coord.y * chunk_size)
	add_child(chunk_node)
	_build_geometry(chunk_node, grammar_symbol)

func _evaluate_grammar(symbol: String, depth: int) -> Array:
	var sequence: Array = []
	if depth <= 0 or not _grammar_rules.has(symbol):
		return [symbol]
	var productions: Array = _grammar_rules[symbol]
	var chosen: String = productions[randi() % productions.size()]
	sequence.append_array(_evaluate_grammar(chosen, depth - 1))
	return sequence

func _build_geometry(parent: Node3D, symbols: Array) -> void:
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(chunk_size * 0.8, 2.0, chunk_size * 0.8)
	mesh_instance.mesh = box
	
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.05, 0.02, 0.1)
	mat.emission_enabled = true
	mat.emission = Color(0.8, 0.2, 0.5) if symbols.has("Vault") else Color(0.1, 0.5, 0.9)
	mesh_instance.material_override = mat
	
	parent.add_child(mesh_instance)
	mesh_instance.global_translate(Vector3(0, randf_range(-5.0, 5.0), 0))

func _exit_tree() -> void:
	if _thread.is_started():
		_thread.wait_to_finish()
