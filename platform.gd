extends StaticBody2D

@export var is_breakable: bool = false
@export var is_spring: bool = false
@export var is_moving: bool = false  # НОВОЕ: движущаяся платформа

var platform_width: float = 80.0
var move_speed: float = 50.0  # Скорость движения (пикселей в секунду)
var move_range: float = 80.0  # Диапазон движения (пикселей)
var move_direction: float = 1.0  # 1 = вправо, -1 = влево
var initial_x: float = 0.0  # Начальная позиция X

var texture_normal_1: Texture2D
var texture_normal_2: Texture2D
var texture_break_1: Texture2D
var texture_break_2: Texture2D
var texture_spring_1: Texture2D
var texture_spring_2: Texture2D
var texture_sky: Texture2D
var texture_space: Texture2D
var texture_black_hole: Texture2D
var texture_break_sky: Texture2D
var texture_break_space: Texture2D
var texture_break_black_hole: Texture2D
var draw_spring_coil := false

var broken = false

func _ready():
	texture_normal_1 = preload("res://platform_normal_1.png")
	texture_normal_2 = preload("res://platform_normal_2.png")
	texture_break_1 = preload("res://platform_break_1.png")
	texture_break_2 = preload("res://platform_break_2.png")
	texture_spring_1 = preload("res://spring_normal_1.png")
	texture_spring_2 = preload("res://spring_normal_2.png")
	texture_sky = preload("res://platform_sky.png")
	texture_space = preload("res://platform_space.png")
	texture_black_hole = preload("res://platform_black_hole.png")
	texture_break_sky = preload("res://platform_break_sky.png")
	texture_break_space = preload("res://platform_break_space.png")
	texture_break_black_hole = preload("res://platform_break_black_hole.png")
	
	$Visual.modulate = Color(1, 1, 1, 1)
	initial_x = position.x  # Запоминаем начальную позицию
	_update_size()

func _process(delta):
	# Движение платформы
	if is_moving and not broken:
		position.x += move_speed * move_direction * delta
		
		# Проверяем, не вышли ли за пределы диапазона
		if abs(position.x - initial_x) > move_range:
			move_direction *= -1  # Меняем направление

func set_width(new_width: float):
	platform_width = new_width
	_update_size()

func set_texture_by_score(current_score: int):
	var visual = $Visual
	var sprite: Sprite2D = visual
	draw_spring_coil = false
	
	if is_spring:
		if current_score >= 4800:
			sprite.texture = texture_black_hole
			draw_spring_coil = true
		elif current_score >= 3600:
			sprite.texture = texture_space
			draw_spring_coil = true
		elif current_score >= 2400:
			sprite.texture = texture_sky
			draw_spring_coil = true
		elif current_score >= 1200:
			sprite.texture = texture_spring_2
		else:
			sprite.texture = texture_spring_1
	elif is_breakable:
		if current_score >= 4800:
			sprite.texture = texture_break_black_hole
		elif current_score >= 3600:
			sprite.texture = texture_break_space
		elif current_score >= 2400:
			sprite.texture = texture_break_sky
		elif current_score >= 1200:
			sprite.texture = texture_break_2
		else:
			sprite.texture = texture_break_1
	else:
		if current_score >= 4800:
			sprite.texture = texture_black_hole
		elif current_score >= 3600:
			sprite.texture = texture_space
		elif current_score >= 2400:
			sprite.texture = texture_sky
		elif current_score >= 1200:
			sprite.texture = texture_normal_2
		else:
			sprite.texture = texture_normal_1
	
	sprite.modulate = Color(1, 1, 1, 1)
	queue_redraw()
	_update_size()


func _draw():
	if not draw_spring_coil:
		return
	var coil_scale := platform_width / 80.0
	for spring_x in [-20.0, 20.0]:
		var points := PackedVector2Array([
			Vector2(spring_x, 8) * coil_scale,
			Vector2(spring_x - 8, 13) * coil_scale,
			Vector2(spring_x + 8, 18) * coil_scale,
			Vector2(spring_x - 8, 23) * coil_scale,
			Vector2(spring_x + 8, 28) * coil_scale,
			Vector2(spring_x, 33) * coil_scale
		])
		draw_polyline(points, Color("#302942"), 7.0 * coil_scale, false)
		draw_polyline(points, Color("#c7c9e5"), 3.0 * coil_scale, false)
		draw_rect(Rect2((spring_x - 10) * coil_scale, 33 * coil_scale, 20 * coil_scale, 4 * coil_scale), Color("#827c9e"))

func _update_size():
	var visual = $Visual
	var collision = $CollisionShape2D
	
	if visual is Sprite2D and visual.texture:
		var tex_width = visual.texture.get_width()
		var tex_height = visual.texture.get_height()
		
		var scale_x = platform_width / tex_width
		visual.scale = Vector2(scale_x, scale_x)
		
		var actual_height = tex_height * scale_x
		
		var shape = collision.shape
		if shape is RectangleShape2D:
			shape.size = Vector2(platform_width, actual_height)
	else:
		var shape = collision.shape
		if shape is RectangleShape2D:
			shape.size = Vector2(platform_width, 15.0)

func on_player_jump():
	if is_breakable and not broken:
		broken = true
		$CollisionShape2D.set_deferred("disabled", true)
		$Visual.hide()
		await get_tree().create_timer(0.2).timeout
		queue_free()
