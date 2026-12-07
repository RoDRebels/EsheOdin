extends CanvasLayer   # ← ПРАВИЛЬНО для ui.gd


@onready var high_score_label = $CenterContainer/HighScoreLabel
@onready var play_button = $CenterContainer/PlayButton
@onready var exit_button = $CenterContainer/ExitButton

var high_score = 0

func _ready():
	# Загружаем рекорд
	load_high_score()
	high_score_label.text = "Рекорд: %d" % high_score
	
	# Привязываем кнопки
	play_button.pressed.connect(_on_play_pressed)
	exit_button.pressed.connect(_on_exit_pressed)
	
	# Анимация появления
	animate_menu()

func load_high_score():
	var config = ConfigFile.new()
	var err = config.load("user://high_score.cfg")
	if err == OK:
		high_score = config.get_value("Game", "high_score", 0)

func _on_play_pressed():
	get_tree().change_scene_to_file("res://main.tscn")

func _on_exit_pressed():
	get_tree().quit()

func animate_menu():
	var tween = create_tween()
	
	# Начальное состояние — только прозрачность, без движения
	play_button.modulate.a = 0.0
	exit_button.modulate.a = 0.0
	high_score_label.modulate.a = 0.0
	$CenterContainer/TitleLabel.modulate.a = 0.0
	
	# Плавное появление
	tween.tween_interval(0.2)
	tween.tween_property(play_button, "modulate:a", 1.0, 0.4)
	tween.tween_property(exit_button, "modulate:a", 1.0, 0.4)
	tween.tween_property(high_score_label, "modulate:a", 1.0, 0.4)
	tween.tween_property($CenterContainer/TitleLabel, "modulate:a", 1.0, 0.4)
