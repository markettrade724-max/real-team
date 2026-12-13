extends WorldEnvironment

@export var identity_loss_rate: float = 0.05
@export var base_density: float = 0.1

var _current_identity: float = 1.0
var _compute_rid: RID
var _shader_rid: RID
var _buffer_rid: RID

func _ready() -> void:
	_init_volumetric_fog()
	_init_compute_pipeline()

func _init_volumetric_fog() -> void:
	if not volumetric_fog:
		volumetric_fog = VolumetricFog.new()
	volumetric_fog.density = base_density

func _init_compute_pipeline() -> void:
	var rd := RenderingServer.get_rendering_device()
	var shader_file := RDShaderFile.new()
	shader_file.bytecode_specialize = {}
	# Inline GLSL compute for Godot 4.6.2 volumetric fog parameter modulation
	var glsl := """
	#[compute]
	layout(local_size_x = 8, local_size_y = 1, local_size_z = 1) in;
	layout(set = 0, binding = 0, std430) buffer IdentityBuffer {
		float identity;
		float density_modifier;
	} data;
	void main() {
		data.density_modifier = (1.0 - data.identity) * 4.5;
	}
	"""
	var source := RDShaderSource.new()
	source.compute_shader_source = glsl
	_shader_rid = rd.shader_create_from_spirv(shader_file.get_spirv())
	
	var input_bytes := PackedFloat32Array([_current_identity, 0.0]).to_byte_array()
	_buffer_rid = rd.storage_buffer_create(input_bytes.size(), input_bytes)
	var uniform := RDUniform.new()
	uniform.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
	uniform.binding = 0
	uniform.add_id(_buffer_rid)
	var uniforms: Array[RDUniform] = [uniform]
	var set_rid := rd.uniform_set_create(uniforms, _shader_rid, 0)
	_compute_rid = rd.compute_pipeline_create(_shader_rid)

func _process(delta: float) -> void:
	_current_identity = clamp(_current_identity - (identity_loss_rate * delta), 0.0, 1.0)
	_dispatch_compute(delta)

func _dispatch_compute(delta: float) -> void:
	var rd := RenderingServer.get_rendering_device()
	var input_bytes := PackedFloat32Array([_current_identity, 0.0]).to_byte_array()
	rd.buffer_update(_buffer_rid, 0, input_bytes.size(), input_bytes)
	
	var uniform := RDUniform.new()
	uniform.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
	uniform.binding = 0
	uniform.add_id(_buffer_rid)
	var set_rid := rd.uniform_set_create([uniform], _shader_rid, 0)
	
	var compute_list := rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(compute_list, _compute_rid)
	rd.compute_list_bind_uniform_set(compute_list, set_rid, 0)
	rd.compute_list_dispatch(compute_list, 1, 1, 1)
	rd.compute_list_end()
	
	var output_bytes := rd.buffer_get_data(_buffer_rid)
	var output_floats := output_bytes.to_float32_array()
	if output_floats.size() > 1:
		volumetric_fog.density = base_density + output_floats[1]

func _exit_tree() -> void:
	var rd := RenderingServer.get_rendering_device()
	if _shader_rid.is_valid():
		rd.free_rid(_shader_rid)
	if _buffer_rid.is_valid():
		rd.free_rid(_buffer_rid)
