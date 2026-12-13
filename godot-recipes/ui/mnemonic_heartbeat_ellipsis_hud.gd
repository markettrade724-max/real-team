class_name MnemonicHeartbeatEllipsisHUD
extends Control

export var player_proximity: float = 0.0
export var identity_string: String = "LYRA VANCE"
var decay_factor: float = 0.0

func _process(delta: float) -> void:
	decay_factor = clamp(player_proximity, 0.0, 1.0)
	queue_redraw()

func _draw() -> void:
	var font = ThemeDB.fallback_font
	var font_size = 24
	var display_text = _apply_semantic_decay(identity_string, decay_factor)
	
	draw_string(font, Vector2(50, 50), display_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)
	
	var pts = PackedVector2Array()
	var width = 300.0
	var steps = 30
	for i in range(steps + 1):
		var x = 50.0 + (width / steps) * i
		var y = 70.0 + sin(i * 0.5 + Time.get_ticks_msec() * 0.01) * (decay_factor * 15.0)
		pts.push_back(Vector2(x, y))
	
	draw_polyline(pts, Color(0.8, 0.2, 0.2, 1.0 - decay_factor), 2.0)

func _apply_semantic_decay(text: String, factor: float) -> String:
	if factor <= 0.1:
		return text
	var length = text.length()
	var keep_count = int(max(1.0, length * (1.0 - factor)))
	var result = text.substr(0, keep_count)
	for i in range(length - keep_count):
		result += "."
	return result
