class_name MnemonicHeartbeatEllipsisHUD
extends Control

@export var memory_sentence: String = "I remember the weight of the stars against my hands."
@export var corruption_level: float = 0.0
@export var pulse_speed: float = 4.0

var _time_accumulator: float = 0.0
var _font: Font

func _ready() -> void:
	_font = ThemeDB.fallback_font
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	_time_accumulator += delta * (pulse_speed + corruption_level * 6.0)
	queue_redraw()

func _draw() -> void:
	var corrupted_text := _generate_corrupted_text(memory_sentence, corruption_level)
	var font_size := 24
	var text_size := _font.get_string_size(corrupted_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var draw_pos := Vector2(64, size.y - 96)
	
	var shake_offset := Vector2(
		cos(_time_accumulator * 13.0) * corruption_level * 8.0,
		sin(_time_accumulator * 17.0) * corruption_level * 8.0
	)
	
	var alpha := clamp(1.0 - (corruption_level * 0.5), 0.2, 1.0)
	var text_color := Color(0.9, 0.95, 1.0, alpha)
	if corruption_level > 0.7:
		text_color = Color(1.0, 0.3, 0.2, alpha)
	
	draw_string(_font, draw_pos + shake_offset, corrupted_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, text_color)
	
	var urgency_bar_width := size.x - 128.0
	var bar_pos := draw_pos + Vector2(0, 16)
	draw_line(bar_pos, bar_pos + Vector2(urgency_bar_width, 0), Color(0.2, 0.2, 0.3, 0.8), 2.0)
	
	var current_fill := urgency_bar_width * clamp(corruption_level, 0.0, 1.0)
	draw_line(bar_pos, bar_pos + Vector2(current_fill, 0), Color(1.0, 0.2, 0.4, 0.9), 4.0)

func _generate_corrupted_text(source: String, factor: float) -> String:
	if factor <= 0.0:
		return source
	
	var chars := source.split("")
	var collapse_count := int(float(chars.size()) * clamp(factor, 0.0, 1.0))
	var result := ""
	
	var seed_val := int(_time_accumulator * 2.0) % max(1, chars.size())
	for i in range(chars.size()):
		if i >= chars.size() - collapse_count:
			if (i + seed_val) % 3 == 0:
				result += "."
			elif (i + seed_val) % 3 == 1:
				result += "…"
			else:
				result += " "
		else:
			result += chars[i]
			
	return result
