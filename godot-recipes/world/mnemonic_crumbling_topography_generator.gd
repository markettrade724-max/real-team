extends Node3D

class_name MnemonicCrumblingTopographyGenerator

@export var noise_seed: int = 1337
@export var chunk_size: int = 16
@export var purge_distance: float = 24.0
@export var identity_entropy: float = 0.5

var noise: FastNoiseLite
var active_chunks: Dictionary = {}
var thread: Thread
var mutex: Mutex
var target_player: Node3D

func _ready() -> void:
	mutex = Mutex.new()
	thread = Thread.new()
	_init_noise()
	target_player = get_tree().get_first_node_in_group("player")

func _init_noise() -> void:
	noise = FastNoiseLite.new()
	noise.seed = noise_seed
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = 0.05

func _process(delta: float) -> void:
	if not target_player:
		target_player = get_tree().get_first_node_in_group("player")
		return
	identity_entropy = clamp(identity_entropy + delta * 0.01, 0.0, 1.0)
	_manage_chunks()

func _manage_chunks() -> void:
	var p_pos = target_player.global_position
	var center_chunk = Vector2i(floor(p_pos.x / chunk_size), floor(p_pos.z / chunk_size))
	
	for x in range(-2, 3):
		for z in range(-2, 3):
			var chunk_coord = center_chunk + Vector2i(x, z)
			if not active_chunks.has(chunk_coord):
				active_chunks[chunk_coord] = true
				_generate_chunk(chunk_coord)
				
	var keys_to_remove = []
	for coord in active_chunks.keys():
		var world_x = coord.x * chunk_size
		var world_z = coord.y * chunk_size
		var chunk_center = Vector3(world_x + chunk_size * 0.5, 0, world_z + chunk_size * 0.5)
		if chunk_center.distance_to(p_pos) > purge_distance + (identity_entropy * 10.0):
			keys_to_remove.append(coord)
			_purge_chunk(coord)
				
	for coord in keys_to_remove:
		active_chunks.erase(coord)

func _generate_chunk(coord: Vector2i) -> void:
	var mesh_instance = MeshInstance3D.new()
	var plane_mesh = PlaneMesh.new()
	plane_mesh.size = Vector2(chunk_size, chunk_size)
	plane_mesh.subdivide_width = chunk_size / 2
	plane_mesh.subdivide_depth = chunk_size / 2
	mesh_instance.mesh = plane_mesh
	
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.1, 0.1 - (identity_entropy * 0.05), 0.2 + identity_entropy)
	mat.wireframe = true
	mesh_instance.material_override = mat
	
	mesh_instance.global_position = Vector3(coord.x * chunk_size, -identity_entropy * 5.0, coord.y * chunk_size)
	mesh_instance.name = "Chunk_%d_%d" % [coord.x, coord.y]
	add_child(mesh_instance)

func _purge_chunk(coord: Vector2i) -> void:
	var node_name = "Chunk_%d_%d" % [coord.x, coord.y]
	var node = get_node_or_null(node_name)
	if node:
		node.queue_free()
