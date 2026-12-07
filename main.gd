
extends Node2D

@onready var player = $Player
@onready var platform_container = $PlatformContainer
@onready var camera = $Camera2D
@onready var ui = $UI
@onready var background_sprite = $Background
@onready var background_color = $BackgroundColor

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
const OBSTACLE_SPAWN_SCORE = 200
const OBSTACLE_END_SCORE = 2000
const OBSTACLE_CHANCE = 0.15

# --- ПТИЦЫ ---
const BIRD_SCENE = preload("res://bird.tscn")
const BIRD_SPAWN_SCORE = 800
const BIRD_END_SCORE = 2500
const BIRD_CHANCE = 0.12
const BIRD_SPEED_MIN = 150.0
const BIRD_SPEED_MAX = 300.0

# --- ФОН ---
const BG_FULL = preload("res://bg_full.png")

# Максимальная ширина фона: исходная ширина + 200 пикселей
const BG_MAX_WIDTH_INCREASE = 200.0

# Растягивание только по высоте
const BG_VERTICAL_STRETCH = 8.25

# Расстояние подъёма для одного очка
const SCORE_DISTANCE_PER_POINT = 9.5

# --- ГРАНИЦЫ ЛОКАЦИЙ ---
const ZONE_BOUNDARIES = [
	[1200.0, 3587.0],
	[2400.0, 2975.0],
	[3600.0, 1834.0],
	[4800.0, 856.0]
]

const BG_END_SCORE = 4800.0
const BOUNDARY_SCREEN_POS = 0.72

# --- ПРУЖИНЫ ---
const SPRING_CHANCE = 0.02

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

var bg_tex_size = Vector2(420.0, 4076.0)
var bg_anchors = []
var bg_ytop = 0.0
var bg_inited = false


func _ready():
	_update_view_size()

	RenderingServer.set_default_clear_color(Color("#0a0a15"))

	if background_color:
		background_color.visible = false

	load_high_score()

	camera.make_current()
	camera.position.x = view_width / 2.0

	if background_sprite:
		background_sprite.texture = BG_FULL
		background_sprite.centered = true
		background_sprite.region_enabled = false
		background_sprite.visible = true
		background_sprite.modulate = Color(1, 1, 1, 1)
		background_sprite.z_index = -10

		bg_tex_size = background_sprite.texture.get_size()

		_fit_background()
		_build_bg_anchors()

	start_player_y = player.position.y

	var start_screen_y = view_height * 0.88
	camera.position.y = player.position.y + view_height / 2.0 - start_screen_y

	ui.pause_requested.connect(_on_pause_requested)
	ui.resume_requested.connect(_on_resume_requested)
	ui.casual_mode_toggled.connect(_on_casual_mode_toggled)

	spawn_platform(player.position.x, player.position.y + 50, false)
	last_platform_y = player.position.y + 50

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

	update_background(delta)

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

		if background_sprite:
			_fit_background()
			_build_bg_anchors()

		camera.position.x = view_width / 2.0


# --- НАСТРОЙКА РАЗМЕРА ФОНА ---
func _fit_background():
	# Ширина увеличивается максимум на 200 пикселей
	var target_width = minf(
		view_width,
		bg_tex_size.x + BG_MAX_WIDTH_INCREASE
	)

	var scale_x = target_width / bg_tex_size.x

	# По горизонтали используется обычный масштаб,
	# по вертикали изображение растягивается отдельно
	var scale_y = scale_x * BG_VERTICAL_STRETCH

	background_sprite.scale = Vector2(scale_x, scale_y)


# --- ЯКОРЯ ГРАНИЦ ЛОКАЦИЙ ---
func _build_bg_anchors():
	bg_anchors.clear()

	var scale_y = background_sprite.scale.y
	var img_h = bg_tex_size.y * scale_y

	# Начальная позиция: низ изображения у низа экрана
	bg_anchors.append([0.0, view_height - img_h])

	# Границы всех локаций
	for b in ZONE_BOUNDARIES:
		var row_scaled = b[1] * scale_y
		var screen_y = view_height * BOUNDARY_SCREEN_POS - row_scaled

		bg_anchors.append([b[0], screen_y])

	# Финальная позиция фона
	var final_y = view_height - 856.0 * scale_y
	bg_anchors.append([BG_END_SCORE, final_y])

	bg_ytop = bg_anchors[0][1]
	bg_inited = true


# --- ДВИЖЕНИЕ ФОНА ---
func update_background(delta):
	if not background_sprite or not bg_inited:
		return

	var img_h = bg_tex_size.y * background_sprite.scale.y

	var current_score = minf(float(score), BG_END_SCORE)

	var target = bg_anchors[bg_anchors.size() - 1][1]

	for i in range(bg_anchors.size() - 1):
		var a = bg_anchors[i]
		var b = bg_anchors[i + 1]

		if current_score <= b[0]:
			var t = 0.0

			if b[0] > a[0]:
				t = clampf(
					(current_score - a[0]) / (b[0] - a[0]),
					0.0,
					1.0
				)

			t = t * t * (3.0 - 2.0 * t)
			target = lerpf(a[1], b[1], t)
			break

	bg_ytop = lerpf(
		bg_ytop,
		target,
		1.0 - exp(-5.0 * delta)
	)

	background_sprite.position.x = view_width / 2.0

	background_sprite.position.y = (
		camera.position.y
		- view_height / 2.0
		+ bg_ytop
		+ img_h / 2.0
	)


# --- ГЕНЕРАЦИЯ ПЛАТФОРМ ---
func generate_next_platform():
	var gap = randf_range(MIN_PLATFORM_GAP, MAX_PLATFORM_GAP)
	last_platform_y -= gap

	var x_pos = randf_range(60.0, view_width - 60.0)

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
	platform.set_texture_by_score(score)

	platforms_generated += 1

	if not is_spring:
		if score >= OBSTACLE_SPAWN_SCORE and score < OBSTACLE_END_SCORE and randf() < OBSTACLE_CHANCE:
			spawn_obstacle(Vector2(x_pos, last_platform_y), 80.0)

		if score >= BIRD_SPAWN_SCORE and score < BIRD_END_SCORE and randf() < BIRD_CHANCE:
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

	var bird_y = camera.position.y + randf_range(-300.0, 300.0)

	bird.position.y = bird_y
	bird.speed = randf_range(BIRD_SPEED_MIN, BIRD_SPEED_MAX)

	platform_container.add_child(bird)
	bird.bird_hit.connect(_on_bird_hit)


func _on_obstacle_hit():
	if not is_game_over:
		game_over()


func _on_bird_hit():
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
