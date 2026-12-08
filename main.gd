
extends Node2D

@onready var player = $Player
@onready var platform_container = $PlatformContainer
@onready var camera = $Camera2D
@onready var ui = $UI
@onready var background_renderer = $Background

# --- ПЛАТФОРМЫ ---
const PLATFORM_SCENE = preload("res://platform.tscn")
const MIN_PLATFORM_GAP = 50.0
const MAX_PLATFORM_GAP = 90.0
const BREAKABLE_CHANCE = 0.25

# --- ДВИЖУЩИЕСЯ ПЛАТФОРМЫ ---
const MOVING_CHANCE = 0.10
const MOVING_SPEED_MIN = 30.0
const MOVING_SPEED_MAX = 70.0
const MOVING_RANGE_MIN = 60.0
const MOVING_RANGE_MAX = 120.0

# --- ПРЕПЯТСТВИЯ ---
const OBSTACLE_SCENE = preload("res://obstacle.tscn")
const OBSTACLE_SPAWN_SCORE = 4800
const OBSTACLE_CHANCE = 0.15

# --- ПТИЦЫ ---
const BIRD_SCENE = preload("res://bird.tscn")
const BIRD_SPAWN_SCORE = 1200
const BIRD_END_SCORE = 2400
const BIRD_CHANCE = 0.12
const BIRD_SPEED_MIN = 150.0
const BIRD_SPEED_MAX = 300.0

# --- КОСМОС ---
const METEOR_SCENE = preload("res://meteor.tscn")
const COSMOS_START_SCORE = 3600
const COSMOS_END_SCORE = 4800
const METEOR_INTERVAL_MIN = 1.6
const METEOR_INTERVAL_MAX = 2.8
const COSMOS_MIN_HORIZONTAL_GAP = 150.0

# Расстояние подъёма для одного очка
const SCORE_DISTANCE_PER_POINT = 9.5

# --- ПРУЖИНЫ ---
const SPRING_CHANCE = 0.05

# --- ПЕРЕМЕННЫЕ ---
var last_platform_y = 0.0
var score = 0
var high_score = 0
var is_game_over = false
var platforms_generated = 0
var start_player_y = 0.0

var view_width = 720.0
var view_height = 1280.0
var last_view_size = Vector2.ZERO
var last_platform_x = 360.0
var meteor_spawn_timer = 0.0
var city_birds_cleared = false
var cosmic_meteors_cleared = false

func _ready():
	_update_view_size()

	RenderingServer.set_default_clear_color(Color("#0a0a15"))

	load_high_score()

	camera.make_current()
	camera.position.x = view_width / 2.0

	start_player_y = player.position.y

	var start_screen_y = view_height * 0.88
	camera.position.y = player.position.y + view_height / 2.0 - start_screen_y
	_update_procedural_background()

	ui.pause_requested.connect(_on_pause_requested)
	ui.resume_requested.connect(_on_resume_requested)
	ui.casual_mode_toggled.connect(_on_casual_mode_toggled)

	spawn_platform(player.position.x, player.position.y + 50, false)
	last_platform_y = player.position.y + 50
	last_platform_x = player.position.x

	for i in range(15):
		generate_next_platform()

	await get_tree().create_timer(0.1).timeout

	if ui.get_casual_mode():
		player.set_casual_mode(true)
	else:
		player.set_casual_mode(false)


func _process(delta):
	if is_game_over:
		return

	_check_view_resize()

	# Движение камеры за игроком
	var player_screen_y = player.position.y - camera.position.y + view_height / 2.0
	var follow_screen_y = view_height * 0.72

	if player_screen_y < follow_screen_y:
		var target_camera_y = player.position.y + view_height / 2.0 - follow_screen_y
		if target_camera_y < camera.position.y:
			var smooth = 1.0 - exp(-5.0 * delta)
			camera.position.y = lerpf(camera.position.y, target_camera_y, smooth)

	# Получение очков
	var current_height = int(maxf(
		0.0,
		(start_player_y - player.position.y) / SCORE_DISTANCE_PER_POINT
	))

	if current_height > score:
		score = current_height
		ui.update_score(score)
	player.set_space_boost(score >= COSMOS_START_SCORE)

	if score >= BIRD_END_SCORE and not city_birds_cleared:
		city_birds_cleared = true
		_clear_group("city_birds")
	if score >= COSMOS_END_SCORE and not cosmic_meteors_cleared:
		cosmic_meteors_cleared = true
		_clear_group("cosmic_meteors")
	_update_meteor_spawning(delta)

	_update_procedural_background()

	# Генерация платформ
	var top_visible_y = camera.position.y - 700

	if last_platform_y > top_visible_y:
		generate_next_platform()

	# Проверка падения игрока
	var bottom_limit = camera.position.y + view_height / 2.0 + 60.0

	if player.position.y > bottom_limit:
		game_over()


# --- РАЗМЕР ЭКРАНА ---
func _update_view_size():
	var vs = get_viewport_rect().size

	if vs.x > 1 and vs.y > 1:
		view_width = vs.x
		view_height = vs.y
		last_view_size = vs


func _check_view_resize():
	var vs = get_viewport_rect().size

	if vs != last_view_size and vs.x > 1 and vs.y > 1:
		_update_view_size()

		camera.position.x = view_width / 2.0
		_update_procedural_background()


func _update_procedural_background():
	if background_renderer:
		background_renderer.update_view(score, camera.position, Vector2(view_width, view_height))


# --- ГЕНЕРАЦИЯ ПЛАТФОРМ ---
func generate_next_platform():
	var gap = randf_range(MIN_PLATFORM_GAP, MAX_PLATFORM_GAP)
	last_platform_y -= gap
	var platform_score := int(maxf(
		0.0,
		(start_player_y - last_platform_y) / SCORE_DISTANCE_PER_POINT
	))

	var x_pos = _choose_platform_x(platform_score)
	last_platform_x = x_pos

	var is_spring = randf() < SPRING_CHANCE
	var is_break = false
	var is_moving = false

	if not is_spring:
		is_break = randf() < BREAKABLE_CHANCE

		if not is_break:
			is_moving = randf() < MOVING_CHANCE

	var platform = PLATFORM_SCENE.instantiate()

	platform.position = Vector2(x_pos, last_platform_y)
	platform.is_breakable = is_break
	platform.is_spring = is_spring
	platform.is_moving = is_moving

	if is_moving:
		platform.move_speed = randf_range(MOVING_SPEED_MIN, MOVING_SPEED_MAX)
		platform.move_range = randf_range(MOVING_RANGE_MIN, MOVING_RANGE_MAX)
		platform.move_direction = 1.0 if randf() < 0.5 else -1.0

	platform_container.add_child(platform)
	platform.set_texture_by_score(platform_score)

	platforms_generated += 1

	if not is_spring:
		if platform_score >= OBSTACLE_SPAWN_SCORE and randf() < OBSTACLE_CHANCE:
			spawn_obstacle(Vector2(x_pos, last_platform_y), 80.0)

		if platform_score >= BIRD_SPAWN_SCORE and platform_score < BIRD_END_SCORE and randf() < BIRD_CHANCE:
			spawn_bird()

	cleanup_old_platforms()


# --- ПРЕПЯТСТВИЯ ---
func spawn_obstacle(platform_position: Vector2, platform_width: float):
	var obstacle = OBSTACLE_SCENE.instantiate()
	var on_platform = randf() < 0.5

	if on_platform:
		obstacle.position = Vector2(
			platform_position.x,
			platform_position.y - 20
		)
	else:
		var depth = randf_range(80.0, 180.0)
		var horizontal_offset = randf_range(
			-platform_width / 2,
			platform_width / 2
		)

		obstacle.position = Vector2(
			platform_position.x + horizontal_offset,
			platform_position.y + depth
		)

	platform_container.add_child(obstacle)
	obstacle.obstacle_hit.connect(_on_obstacle_hit)


# --- ПТИЦЫ ---
func spawn_bird():
	var bird = BIRD_SCENE.instantiate()

	var city_top_y = start_player_y - BIRD_END_SCORE * SCORE_DISTANCE_PER_POINT
	var city_bottom_y = start_player_y - BIRD_SPAWN_SCORE * SCORE_DISTANCE_PER_POINT
	var bird_y = clampf(
		camera.position.y + randf_range(-300.0, 300.0),
		city_top_y,
		city_bottom_y
	)

	bird.position.y = bird_y
	bird.speed = randf_range(BIRD_SPEED_MIN, BIRD_SPEED_MAX)

	platform_container.add_child(bird)
	bird.bird_hit.connect(_on_bird_hit)


func _update_meteor_spawning(delta: float) -> void:
	if score < COSMOS_START_SCORE or score >= COSMOS_END_SCORE:
		meteor_spawn_timer = 0.0
		return

	meteor_spawn_timer -= delta
	if meteor_spawn_timer <= 0.0:
		spawn_meteor()
		meteor_spawn_timer = randf_range(METEOR_INTERVAL_MIN, METEOR_INTERVAL_MAX)


func spawn_meteor() -> void:
	var meteor = METEOR_SCENE.instantiate()
	var direction := 1.0 if randf() < 0.5 else -1.0
	var spawn_x: float
	if direction > 0.0:
		spawn_x = randf_range(20.0, view_width * 0.35)
	else:
		spawn_x = randf_range(view_width * 0.65, view_width - 20.0)

	meteor.position = Vector2(spawn_x, camera.position.y - view_height / 2.0 - 70.0)
	var fall_speed := randf_range(300.0, 430.0)
	meteor.velocity = Vector2(direction * fall_speed * 0.55, fall_speed)
	meteor.rotation = meteor.velocity.angle()
	platform_container.add_child(meteor)
	meteor.meteor_hit.connect(_on_meteor_hit)


func _choose_platform_x(platform_score: int) -> float:
	if platform_score < COSMOS_START_SCORE or view_width <= 120.0:
		return randf_range(60.0, view_width - 60.0)

	var minimum_gap := minf(COSMOS_MIN_HORIZONTAL_GAP, view_width * 0.25)
	for attempt in range(16):
		var candidate := randf_range(60.0, view_width - 60.0)
		var distance := absf(candidate - last_platform_x)
		var wrapped_distance := minf(distance, view_width - distance)
		if wrapped_distance >= minimum_gap:
			return candidate
	return randf_range(60.0, view_width - 60.0)


func _clear_group(group_name: String) -> void:
	for node in get_tree().get_nodes_in_group(group_name):
		node.queue_free()


func _on_obstacle_hit():
	if not is_game_over:
		game_over()


func _on_bird_hit():
	if not is_game_over:
		game_over()


func _on_meteor_hit():
	if not is_game_over:
		game_over()


# --- УДАЛЕНИЕ СТАРЫХ ОБЪЕКТОВ ---
func cleanup_old_platforms():
	var bottom_limit = camera.position.y + 800

	for child in platform_container.get_children():
		if child.position.y > bottom_limit:
			child.queue_free()


func spawn_platform(x, y, breakable):
	var platform = PLATFORM_SCENE.instantiate()

	platform.position = Vector2(x, y)
	platform.is_breakable = breakable

	platform_container.add_child(platform)
	platform.set_texture_by_score(score)


# --- КОНЕЦ ИГРЫ ---
func game_over():
	is_game_over = true

	if score > high_score:
		high_score = score
		save_high_score()

	ui.show_game_over(score, high_score)


func save_high_score():
	var config = ConfigFile.new()

	config.set_value("Game", "high_score", high_score)
	config.save("user://high_score.cfg")


func load_high_score():
	var config = ConfigFile.new()
	var err = config.load("user://high_score.cfg")

	if err == OK:
		high_score = config.get_value("Game", "high_score", 0)


# --- СИГНАЛЫ И ИГРОВОЙ РЕЖИМ ---
func _on_pause_requested():
	pass


func _on_resume_requested():
	pass


func _on_casual_mode_toggled(enabled: bool):
	player.set_casual_mode(enabled)


func restart_game():
	get_tree().reload_current_scene()
