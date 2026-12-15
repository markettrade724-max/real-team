extends Node3D

# IMPORTANT: Ensure the following input actions are defined in Project Settings -> Input Map:
# - "ui_cancel": Used for pausing/unpausing.
# - "ui_accept": Used for restarting the game from Game Over/Victory screens.

@export var pause_menu_layer: CanvasLayer
@export var hud_layer: CanvasLayer
@export var game_over_layer: CanvasLayer
@export var victory_layer: CanvasLayer
@export var player_scene: PackedScene
@export var player_spawn_point_path: NodePath
@export var next_level_scene_path: String

# Exported NodePaths for UI Labels for better flexibility and editor integration
@export var hud_score_label_path: NodePath
@export var hud_health_label_path: NodePath
@export var game_over_label_path: NodePath
@export var victory_label_path: NodePath

enum GameState {
	GAMEPLAY,
	PAUSED,
	GAME_OVER,
	VICTORY
}

var current_state: GameState = GameState.GAMEPLAY
var _player_instance: CharacterBody3D
var score: int = 0

# References to UI Labels
var _score_label: Label
var _health_label: Label
var _game_over_label: Label
var _victory_label: Label

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	var required_actions_main = ["ui_cancel", "ui_accept"]
	for action in required_actions_main:
		if not InputMap.has_action(action):
			push_error("Input action '%s' is not defined in Project Settings -> Input Map. Pause/Restart functionality will not work." % action)

	_score_label = get_node_or_null(hud_score_label_path)
	if not _score_label:
		_score_label = _create_fallback_label(hud_layer, "Score: 0", Vector2(20, 20))
		push_warning("HUD ScoreLabel not found at path: %s. Created dynamic fallback label." % hud_score_label_path)
	
	_health_label = get_node_or_null(hud_health_label_path)
	if not _health_label:
		_health_label = _create_fallback_label(hud_layer, "HP: 100/100", Vector2(20, 60))
		push_warning("HUD HealthLabel not found at path: %s. Created dynamic fallback label." % hud_health_label_path)
	
	_game_over_label = get_node_or_null(game_over_label_path)
	if not _game_over_label:
		_game_over_label = _create_fallback_label(game_over_layer, "GAME OVER\nFinal Score: 0", Vector2(0, 0), true)
		push_warning("Game Over Label not found at path: %s. Created dynamic fallback label." % game_over_label_path)
	
	_victory_label = get_node_or_null(victory_label_path)
	if not _victory_label:
		_victory_label = _create_fallback_label(victory_layer, "VICTORY!\nFinal Score: 0", Vector2(0, 0), true)
		push_warning("Victory Label not found at path: %s. Created dynamic fallback label." % victory_label_path)
	
	if not get_tree().child_entered_tree.is_connected(_on_child_entered_tree):
		get_tree().child_entered_tree.connect(_on_child_entered_tree)

	for node in get_tree().get_nodes_in_group("enemy"):
		_connect_enemy_signals(node)

	_set_game_state(GameState.GAMEPLAY)

func _create_fallback_label(target_layer: CanvasLayer, default_text: String, pos: Vector2, center: bool = false) -> Label:
	var parent = target_layer
	if not parent:
		parent = CanvasLayer.new()
		parent.name = "AutoCanvasLayer"
		add_child(parent)
	
	var lbl = Label.new()
	lbl.text = default_text
	lbl.add_theme_color_override("font_color", Color.WHITE)
	lbl.add_theme_color_override("font_shadow_color", Color.BLACK)
	lbl.add_theme_constant_override("shadow_offset_x", 2)
	lbl.add_theme_constant_override("shadow_offset_y", 2)
	
	if center:
		lbl.anchor_left = 0.5
		lbl.anchor_top = 0.5
		lbl.anchor_right = 0.5
		lbl.anchor_bottom = 0.5
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	else:
		lbl.position = pos
	
	parent.add_child(lbl)
	return lbl

func _input(event: InputEvent):
	match current_state:
		GameState.GAMEPLAY:
			if event.is_action_pressed("ui_cancel"):
				_set_game_state(GameState.PAUSED)
				get_viewport().set_input_as_handled()
		GameState.PAUSED:
			if event.is_action_pressed("ui_cancel"):
				_set_game_state(GameState.GAMEPLAY)
				get_viewport().set_input_as_handled()
		GameState.GAME_OVER, GameState.VICTORY:
			if (event is InputEventMouseButton and event.is_pressed()) or \
			   (event is InputEventScreenTouch and event.is_pressed()) or \
			   event.is_action_pressed("ui_accept"):
				if current_state == GameState.VICTORY and next_level_scene_path:
					get_tree().change_scene_to_file(next_level_scene_path)
				else:
					get_tree().reload_current_scene()
				get_viewport().set_input_as_handled()

func _connect_enemy_signals(enemy_node: Node):
	if enemy_node.is_in_group("enemy"):
		if enemy_node.has_signal("died"):
			if not enemy_node.died.is_connected(_on_enemy_died):
				enemy_node.died.connect(_on_enemy_died)
		else:
			push_warning("Enemy '%s' does not emit 'died' signal. Score/win condition will not work for it." % enemy_node.name)

func _on_child_entered_tree(node: Node):
	_connect_enemy_signals(node)

func _set_game_state(new_state: GameState):
	current_state = new_state
	
	if pause_menu_layer: pause_menu_layer.hide()
	if hud_layer: hud_layer.hide()
	if game_over_layer: game_over_layer.hide()
	if victory_layer: victory_layer.hide()
	
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	match current_state:
		GameState.GAMEPLAY:
			if hud_layer: hud_layer.show()
			# Ensure fallback labels inside auto-created layers show up if layers were hidden
			if _score_label and _score_label.get_parent() is CanvasLayer:
				(_score_label.get_parent() as CanvasLayer).show()
			if _health_label and _health_label.get_parent() is CanvasLayer:
				(_health_label.get_parent() as CanvasLayer).show()
			
			_spawn_player_if_needed()
			_update_score_display()
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			
		GameState.PAUSED:
			get_tree().paused = true
			if pause_menu_layer: pause_menu_layer.show()
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
			
		GameState.GAME_OVER:
			get_tree().paused = true
			if game_over_layer: game_over_layer.show()
			if _game_over_label and _game_over_label.get_parent() is CanvasLayer:
				(_game_over_label.get_parent() as CanvasLayer).show()
			_update_game_over_display()
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
			
		GameState.VICTORY:
			get_tree().paused = true
			if victory_layer: victory_layer.show()
			if _victory_label and _victory_label.get_parent() is CanvasLayer:
				(_victory_label.get_parent() as CanvasLayer).show()
			_update_victory_display()
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _spawn_player_if_needed():
	if not is_instance_valid(_player_instance) and player_scene:
		_player_instance = player_scene.instantiate()
		
		if _player_instance.has_signal("player_died"):
			_player_instance.player_died.connect(_on_player_died)
		else:
			push_warning("Player scene does not emit 'player_died' signal. Game over condition will not trigger.")
			
		if _player_instance.has_signal("player_health_changed"):
			_player_instance.player_health_changed.connect(_on_player_health_changed)
		else:
			push_warning("Player scene does not emit 'player_health_changed' signal. Health display will not update.")
		
		add_child(_player_instance)
		
		if player_spawn_point_path:
			var spawn_point = get_node_or_null(player_spawn_point_path)
			if spawn_point and spawn_point is Marker3D:
				_player_instance.global_position = spawn_point.global_position
			else:
				_player_instance.global_position = Vector3(0, 1, 0)
		else:
			_player_instance.global_position = Vector3(0, 1, 0)
			
				elif not player_scene:
		push_error("Player scene not assigned in main_scene.gd! Cannot start gameplay.")

func _on_player_died():
	print("Game Over! Player died.")
	_set_game_state(GameState.GAME_OVER)

func _on_player_health_changed(new_health: float, max_health: float):
	if _health_label:
		_health_label.text = "HP: %d/%d" % [int(new_health), int(max_health)]

func _update_score_display():
	if _score_label:
		_score_label.text = "Score: %d" % score

func _on_enemy_died(points: int = 10):
	score += points
	_update_score_display()
	_check_win_condition()
	print("Enemy died! Score: %d" % score)

func _check_win_condition():
	var remaining_enemies = get_tree().get_nodes_in_group("enemy").size()
	print("Remaining enemies: %d" % remaining_enemies)
	if remaining_enemies == 0:
		_set_game_state(GameState.VICTORY)

func _update_game_over_display():
	if _game_over_label:
		_game_over_label.text = "GAME OVER\nFinal Score: %d\n(Press Jump/Accept to Restart)" % score

func _update_victory_display():
	if _victory_label:
		_victory_label.text = "VICTORY!\nFinal Score: %d\n(Press Jump/Accept to Continue)" % score
