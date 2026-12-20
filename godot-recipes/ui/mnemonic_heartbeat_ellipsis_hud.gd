class_name MnemonicHeartbeatEllipsisHUD
extends Control

@export var identity_integrity: float = 1.0 : set = _set_identity_integrity
@export var pulse_speed: float = 2.0
@export var audio_bus_name: String = "Master"

var _time_passed: float = 0.0
var _audio_bus_idx: int = 0
var _chromatic_intensity: float = 0.0

func _ready() -> void:
	set_process(true)
	_audio_bus_idx = AudioServer.get_bus_index(audio_bus_name)

func _process(delta: float) -> void:
	_time_passed += delta * pulse_speed
	var audio_peak: float = AudioServer.get_bus_peak_volume_left_db(_audio_bus_idx, 0)
	var normalized_peak: float = db_to_linear(audio_peak)
	
	_chromatic_intensity = lerp(_chromatic_intensity, (1.0 - identity_integrity) + (normalized_peak * 0.5), delta * 5.0)
	queue_redraw()

func _set_identity_integrity(value: float) -> void:
	identity_integrity = clampf(value, 0.0, 1.0)
	queue_redraw()

func _draw() -> void:
	var center: Vector2 = size * 0.5
	var base_radius: float = minf(size.x, size.y) * 0.4
	var pulse: float = sin(_time_passed * 6.28318) * 15.0 * identity_integrity
	var rings: int = int(lerp(2.0, 8.0, identity_integrity))
	
	for i in range(rings):
		var radius: float = (base_radius + (i * 30.0) + pulse) * identity_integrity
		if radius <= 0.0:
			continue
		
		var alpha: float = (float(rings - i) / float(rings)) * identity_integrity
		var color: Color = Color(1.0 - alpha, alpha, 0.8, alpha * 0.7)
		
		_draw_fractured_ellipse(center, Vector2(radius, radius * 0.75), color, 4 + i)
		
	if _chromatic_intensity > 0.1:
		_draw_chromatic_aberration(center, base_radius, _chromatic_intensity)

func _draw_fractured_ellipse(center: Vector2, radius: Vector2, color: Color, segments: int) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	var angle_step: float = TAU / float(segments)
	
	for i in range(segments + 1):
		var angle: float = i * angle_step
		var jitter: float = randf_range(0.95, 1.05) if identity_integrity < 0.5 else 1.0
		var pt: Vector2 = center + Vector2(cos(angle) * radius.x * jitter, sin(angle) * radius.y * jitter)
		points.append(pt)
	
	for i in range(points.size() - 1):
		if i % 2 == 0:
			draw_line(points[i], points[i + 1], color, 2.0, true)

func _draw_chromatic_aberration(center: Vector2, radius: float, intensity: float) -> void:
	var offset: Vector2 = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * intensity * 10.0
	var glitch_color: Color = Color(1.0, 0.0, 0.2, 0.3 * intensity)
	draw_arc(center + offset, radius * 1.2, 0.0, TAU, 16, glitch_color, 1.5, true)
