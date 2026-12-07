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

var broken = false

func _ready():
	texture_normal_1 = preload("res://platform_normal_1.png")
	texture_normal_2 = preload("res://platform_normal_2.png")
	texture_break_1 = preload("res://platform_break_1.png")
	texture_break_2 = preload("res://platform_break_2.png")
	texture_spring_1 = preload("res://spring_normal_1.png")
	texture_spring_2 = preload("res://spring_normal_2.png")
	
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
	
	if is_spring:
		if current_score >= 800:
			sprite.texture = texture_spring_2
		else:
			sprite.texture = texture_spring_1
	elif is_breakable:
		if current_score >= 400:
			sprite.texture = texture_break_2
		else:
			sprite.texture = texture_break_1
	else:
		if current_score >= 800:
			sprite.texture = texture_normal_2
		else:
			sprite.texture = texture_normal_1
	
	sprite.modulate = Color(1, 1, 1, 1)
	_update_size()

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
