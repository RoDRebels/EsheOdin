extends CanvasLayer

signal pause_requested
signal resume_requested
signal main_menu_requested
signal casual_mode_toggled(enabled: bool)

const SETTINGS_FILE = "user://settings.cfg"

@onready var score_label = $ScoreLabel
@onready var game_over_panel = $GameOverPanel
@onready var game_over_label = $GameOverPanel/VBoxContainer/GameOverLabel
@onready var final_score_label = $GameOverPanel/VBoxContainer/FinalScoreLabel
@onready var restart_button = $GameOverPanel/VBoxContainer/RestartButton
@onready var menu_button = $MenuButton

@onready var pause_overlay = $PauseOverlay
@onready var resume_button = $PauseOverlay/PauseMenu/ResumeButton
@onready var main_menu_button = $PauseOverlay/PauseMenu/MainMenuButton
@onready var casual_mode_button = $PauseOverlay/PauseMenu/CasualModeButton

var is_paused = false
var casual_mode = false

func _ready():
	restart_button.pressed.connect(_on_restart_pressed)
	menu_button.pressed.connect(_on_menu_pressed)
	
	resume_button.pressed.connect(_on_resume_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)
	casual_mode_button.pressed.connect(_on_casual_mode_pressed)
	
	game_over_panel.hide()
	pause_overlay.hide()
	
	if game_over_label:
		game_over_label.scale = Vector2(0.1, 0.1)
		game_over_label.modulate.a = 0.0
	
	_set_process_mode_always(pause_overlay)
	_set_process_mode_always(resume_button)
	_set_process_mode_always(main_menu_button)
	_set_process_mode_always(casual_mode_button)
	
	load_settings()

func _set_process_mode_always(node: Node):
	if node:
		node.process_mode = Node.PROCESS_MODE_ALWAYS

func _update_casual_button_text():
	if casual_mode:
		casual_mode_button.text = "ОБЫЧНЫЙ РЕЖИМ"
	else:
		casual_mode_button.text = "КАЗУАЛЬНЫЙ РЕЖИМ"

func update_score(new_score: int):
	score_label.text = "Счёт: " + str(new_score)

func show_game_over(current_score: int, best_score: int):
	final_score_label.text = "Счёт: %d\nРекорд: %d" % [current_score, best_score]
	game_over_panel.show()
	if menu_button:
		menu_button.hide()
	animate_game_over_label()

func get_casual_mode() -> bool:
	return casual_mode

func animate_game_over_label():
	if game_over_label:
		game_over_label.scale = Vector2(0.1, 0.1)
		game_over_label.modulate.a = 0.0
		
		var tween = create_tween()
		tween.tween_property(game_over_label, "scale", Vector2(1.2, 1.2), 0.3)
		tween.tween_property(game_over_label, "modulate:a", 1.0, 0.2)
		tween.tween_property(game_over_label, "scale", Vector2(1.0, 1.0), 0.2)

func show_pause_menu():
	is_paused = true
	pause_overlay.show()
	get_tree().paused = true
	pause_requested.emit()

func _on_resume_pressed():
	is_paused = false
	pause_overlay.hide()
	get_tree().paused = false
	resume_requested.emit()

func _on_main_menu_pressed():
	get_tree().paused = false
	main_menu_requested.emit()
	get_tree().change_scene_to_file("res://menu.tscn")

func _on_casual_mode_pressed():
	casual_mode = !casual_mode
	casual_mode_toggled.emit(casual_mode)
	
	_update_casual_button_text()
	save_settings()
	
	casual_mode_button.modulate = Color(1.2, 1.2, 0.8)
	await get_tree().create_timer(0.2).timeout
	casual_mode_button.modulate = Color(1.0, 1.0, 1.0)
	
func load_settings():
	var config = ConfigFile.new()
	var err = config.load(SETTINGS_FILE)
	if err == OK:
		casual_mode = config.get_value("Game", "casual_mode", false)
	else:
		casual_mode = false
	
	_update_casual_button_text()
	casual_mode_toggled.emit(casual_mode)

func save_settings():
	var config = ConfigFile.new()
	config.load(SETTINGS_FILE)
	config.set_value("Game", "casual_mode", casual_mode)
	config.save(SETTINGS_FILE)

func _on_restart_pressed():
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_menu_pressed():
	if not is_paused:
		show_pause_menu()
