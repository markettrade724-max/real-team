extends Control

# --- Constants ---
const LEXICON_SHADER_CODE = """
shader_type canvas_item;

uniform float corruption_intensity : hint_range(0.0, 1.0) = 0.0;
uniform float glitch_speed : hint_range(0.0, 10.0) = 1.0;
uniform float dissolve_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 corruption_color : source_color = vec4(1.0, 0.0, 0.0, 1.0);
uniform float time_offset = 0.0;

float rand(vec2 co) {
	return fract(sin(dot(co.xy, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	float t = TIME * glitch_speed + time_offset;

	if (corruption_intensity > 0.0) {
		float offset_x = sin(t * 5.0 + uv.y * 10.0) * 0.01 * corruption_intensity;
		float offset_y = cos(t * 7.0 + uv.x * 15.0) * 0.01 * corruption_intensity;
		uv.x += offset_x * (rand(vec2(t, 0.0)) - 0.5) * 2.0;
		uv.y += offset_y * (rand(vec2(0.0, t)) - 0.5) * 2.0;
	}

	vec4 color = texture(TEXTURE, uv);

	if (dissolve_amount > 0.0) {
		float noise = rand(uv * 100.0 + t * 0.1);
		if (noise < dissolve_amount) {
			color.a = 0.0;
		} else {
			color.a *= (1.0 - dissolve_amount);
		}
	}

	color.rgb = mix(color.rgb, corruption_color.rgb, corruption_intensity * 0.5);
	COLOR = color;
}
"""

# --- Signals ---
signal keyword_state_changed(keyword_name: String, new_state: Dictionary)

# --- Enums ---
enum KeywordState {
	NORMAL,
	CORRUPTED,
	DISSOLVED,
	SILENCE_WHISPER
}

# --- Properties ---
var _lexicon_data: Dictionary = {} # { "keyword_name": { "label": Label, "state": KeywordState, "original_text": String, "whisper_text": String } }
var _shader: Shader
var _shader_material_base: ShaderMaterial
var _grid_container: GridContainer
var _animation_player: AnimationPlayer

# --- Parameters (exposed in editor) ---
@export var initial_keywords: PackedStringArray = ["Mother", "Home", "Purpose", "Threat", "Lyra", "Memory"]
@export var corruption_color: Color = Color.RED
@export var default_glitch_speed: float = 2.0
@export var default_whisper_prefix: String = "S_>"
@export var animation_duration: float = 0.5

# --- Godot Lifecycle Methods ---
func _ready() -> void:
	_setup_ui_elements()
	_initialize_lexicon(initial_keywords)

# --- Setup Methods ---
func _setup_ui_elements() -> void:
	_grid_container = GridContainer.new()
	_grid_container.columns = 2
	_grid_container.h_separation = 20
	_grid_container.v_separation = 10
	add_child(_grid_container)
	_grid_container.set_anchors_and_offsets_preset(Control.PRESET_CENTER)

	_animation_player = AnimationPlayer.new()
	add_child(_animation_player)

	_shader = Shader.new()
	_shader.code = LEXICON_SHADER_CODE
	_shader_material_base = ShaderMaterial.new()
	_shader_material_base.shader = _shader
	_shader_material_base.set_shader_parameter("corruption_color", corruption_color)
	_shader_material_base.set_shader_parameter("glitch_speed", default_glitch_speed)

func _initialize_lexicon(keywords: PackedStringArray) -> void:
	for i in range(keywords.size()):
		var keyword_name = keywords[i]
		var label = Label.new()
		label.text = keyword_name
		label.add_theme_font_size_override("font_size", 24)
		label.set_material(_shader_material_base.duplicate()) # Each label gets a unique material instance
		_grid_container.add_child(label)

		_lexicon_data[keyword_name] = {
			"label": label,
			"state": KeywordState.NORMAL,
			"original_text": keyword_name,
			"whisper_text": default_whisper_prefix + keyword_name.to_lower().replace(" ", "_"),
			"time_offset": randf() * 100.0 # Unique time offset for shader
		}
		_update_label_visuals(label, _lexicon_data[keyword_name])

# --- Public API for Lexicon Management ---
func corrupt_keyword(keyword_name: String, new_state: KeywordState = KeywordState.CORRUPTED) -> void:
	if not _lexicon_data.has(keyword_name):
		return

	var data = _lexicon_data[keyword_name]
	data.state = new_state
	_update_label_visuals(data.label, data)
	keyword_state_changed.emit(keyword_name, data)

func restore_keyword(keyword_name: String) -> void:
	if not _lexicon_data.has(keyword_name):
		return

	var data = _lexicon_data[keyword_name]
	data.state = KeywordState.NORMAL
	_update_label_visuals(data.label, data)
	keyword_state_changed.emit(keyword_name, data)

func get_keyword_state(keyword_name: String) -> KeywordState:
	if _lexicon_data.has(keyword_name):
		return _lexicon_data[keyword_name].state
	return KeywordState.NORMAL # Default for unknown keywords

# --- Internal Visual Update Logic ---
func _update_label_visuals(label: Label, data: Dictionary) -> void:
	var material: ShaderMaterial = label.get_material()
	if not material:
		return

	material.set_shader_parameter("time_offset", data.time_offset)

	match data.state:
		KeywordState.NORMAL:
			label.text = data.original_text
			_animate_material_property(label, "material:corruption_intensity", 0.0, animation_duration)
			_animate_material_property(label, "material:dissolve_amount", 0.0, animation_duration)
		KeywordState.CORRUPTED:
			label.text = data.original_text # Text stays, but visually corrupted
			_animate_material_property(label, "material:corruption_intensity", 1.0, animation_duration)
			_animate_material_property(label, "material:dissolve_amount", 0.0, animation_duration)
		KeywordState.DISSOLVED:
			label.text = data.original_text # Text stays, but visually dissolved
			_animate_material_property(label, "material:corruption_intensity", 0.5, animation_duration)
			_animate_material_property(label, "material:dissolve_amount", 1.0, animation_duration)
		KeywordState.SILENCE_WHISPER:
			label.text = data.whisper_text
			_animate_material_property(label, "material:corruption_intensity", 0.8, animation_duration)
			_animate_material_property(label, "material:dissolve_amount", 0.0, animation_duration)

func _animate_material_property(target_node: Node, property_path: String, target_value: float, duration: float) -> void:
	var anim_name = "lexicon_anim_" + property_path.replace(":", "_") + "_" + str(target_node.get_instance_id())

	if _animation_player.has_animation(anim_name):
		_animation_player.remove_animation(anim_name)

	var animation = Animation.new()
	animation.length = duration
	animation.set_loop_mode(Animation.LOOP_NONE)

	var track_idx = animation.add_track(Animation.TYPE_VALUE)
	animation.track_set_path(track_idx, target_node.get_path() + ":" + property_path)
	animation.track_set_interpolation_type(track_idx, Animation.INTERPOLATION_LINEAR)

	var current_value = target_node.get_indexed(property_path)
	animation.track_insert_key(track_idx, 0.0, current_value)
	animation.track_insert_key(track_idx, duration, target_value)

	_animation_player.add_animation(anim_name, animation)
	_animation_player.play(anim_name)
