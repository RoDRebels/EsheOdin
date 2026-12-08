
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

# Базовая ширина фона: исходная ширина + 200 пикселей.
const BG_MAX_WIDTH_INCREASE = 200.0

# Расстояние подъёма для одного очка
const SCORE_DISTANCE_PER_POINT = 9.5

# Порядок снизу вверх: офис -> город -> небо -> космос -> чёрная дыра.
# Строки указаны сверху bg_full.png: название, начало счёта, конец, верх, низ.
const LOCATIONS = [
	["Офис", 0.0, 1200.0, 3220.0, 4076.0],
	["Город", 1200.0, 2400.0, 2780.0, 3220.0],
	["Небо", 2400.0, 3600.0, 1900.0, 2780.0],
	["Космос", 3600.0, 4800.0, 850.0, 1900.0],
	["Чёрная дыра", 4800.0, 6000.0, 0.0, 850.0]
]

const LOCATION_TRANSITION_SCORE = 120.0
const LOCATION_ZOOM_FACTOR = 1.25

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
var bg_inited = false
var next_background_sprite: Sprite2D
var bg_width_scale = 1.0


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

		next_background_sprite = Sprite2D.new()
		next_background_sprite.name = "NextLocationBackground"
		next_background_sprite.texture_filter = background_sprite.texture_filter
		next_background_sprite.z_index = background_sprite.z_index
		next_background_sprite.visible = false
		add_child(next_background_sprite)

	start_player_y = player.position.y

	var start_screen_y = view_height * 0.88
	camera.position.y = player.position.y + view_height / 2.0 - start_screen_y
	update_background(0.0)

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
		update_background(0.0)


# --- НАСТРОЙКА РАЗМЕРА ФОНА ---
func _fit_background():
	# Сохраняем пропорции; короткие локации будут масштабированы по высоте.
	var target_width = minf(
		view_width,
		bg_tex_size.x + BG_MAX_WIDTH_INCREASE
	)

	bg_width_scale = target_width / bg_tex_size.x


# --- ЯКОРЯ ГРАНИЦ ЛОКАЦИЙ ---
func _build_bg_anchors():
	bg_anchors.clear()

	for location in LOCATIONS:
		var location_height = location[4] - location[3]
		var fit_height_scale = view_height * LOCATION_ZOOM_FACTOR / location_height
		var scale = maxf(bg_width_scale, fit_height_scale)
		var visible_source_height = view_height / scale

		# В каждой зоне остаётся запас для плавного вертикального движения.
		bg_anchors.append([scale, visible_source_height])

	bg_inited = true


# --- ДВИЖЕНИЕ ФОНА ---
func update_background(delta):
	if not background_sprite or not next_background_sprite or not bg_inited:
		return

	var current_score = float(score)
	var location_index = 0
	for i in range(LOCATIONS.size()):
		if current_score >= LOCATIONS[i][1]:
			location_index = i
	var location = LOCATIONS[location_index]
	var location_start_score = location[1]
	var location_end_score = location[2]
	var transition_start_score = location_end_score - LOCATION_TRANSITION_SCORE
	var is_transitioning = (
		location_index < LOCATIONS.size() - 1
		and current_score >= transition_start_score
	)
	var transition_progress = 0.0
	if is_transitioning:
		transition_progress = clampf(
			(current_score - transition_start_score) / LOCATION_TRANSITION_SCORE,
			0.0,
			1.0
		)
		transition_progress = transition_progress * transition_progress * (3.0 - 2.0 * transition_progress)

	var pan_end_score = transition_start_score if location_index < LOCATIONS.size() - 1 else location_end_score
	var pan_progress = clampf(
		(current_score - location_start_score) / maxf(1.0, pan_end_score - location_start_score),
		0.0,
		1.0
	)
	pan_progress = pan_progress * pan_progress * (3.0 - 2.0 * pan_progress)

	var current_layout = bg_anchors[location_index]
	var current_top = location[3]
	var current_bottom = location[4]
	var current_crop_height = current_layout[1]
	var current_crop_y = lerpf(
		current_bottom - current_crop_height,
		current_top,
		pan_progress
	)
	var current_screen_top = view_height * transition_progress if is_transitioning else 0.0
	_set_location_sprite(
		background_sprite,
		location_index,
		current_crop_y,
		current_screen_top
	)

	if is_transitioning:
		var next_index = location_index + 1
		var next_location = LOCATIONS[next_index]
		var next_layout = bg_anchors[next_index]
		var next_crop_y = next_location[4] - next_layout[1]
		var incoming_top = -view_height * (1.0 - transition_progress)
		_set_location_sprite(
			next_background_sprite,
			next_index,
			next_crop_y,
			incoming_top
		)
	else:
		next_background_sprite.visible = false


func _set_location_sprite(sprite: Sprite2D, location_index: int, crop_y: float, screen_top: float):
	var location = LOCATIONS[location_index]
	var layout = bg_anchors[location_index]
	var region_height = layout[1]
	var max_crop_y = location[4] - region_height

	sprite.texture = BG_FULL
	sprite.centered = true
	sprite.region_enabled = true
	sprite.region_filter_clip_enabled = true
	sprite.region_rect = Rect2(
		0.0,
		clampf(crop_y, location[3], max_crop_y),
		bg_tex_size.x,
		region_height
	)
	sprite.scale = Vector2.ONE * layout[0]
	sprite.position = Vector2(
		view_width / 2.0,
		camera.position.y + screen_top
	)
	sprite.visible = true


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
