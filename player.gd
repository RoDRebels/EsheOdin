extends CharacterBody2D

const GRAVITY = 800.0
const JUMP_FORCE = -3000.0
const SPACE_JUMP_FORCE_MULTIPLIER = 1.14
const MOVE_SPEED = 500.0
const USE_ACCELEROMETER = false

var texture_right: Texture2D
var texture_left: Texture2D
var last_direction = 0

var casual_mode = false
var temporary_casual_mode = false
var space_boost_enabled = false

func _ready():
	texture_right = preload("res://player.png")
	texture_left = preload("res://player_left.png")
	
	if $Sprite:
		$Sprite.texture = texture_right

func set_casual_mode(enabled: bool):
	casual_mode = enabled


func set_space_boost(enabled: bool) -> void:
	space_boost_enabled = enabled

func _physics_process(delta):
	velocity.y += GRAVITY * delta
	
	var direction = 0.0
	if USE_ACCELEROMETER:
		direction = -Input.get_accelerometer().x
	else:
		direction = Input.get_axis("ui_left", "ui_right")
	
	velocity.x = lerp(velocity.x, direction * MOVE_SPEED, 0.2)
	
	var effective_casual = casual_mode or temporary_casual_mode
	
	if effective_casual:
		if velocity.y < 0:
			set_collision_mask_value(1, false)
		else:
			set_collision_mask_value(1, true)
	else:
		set_collision_mask_value(1, true)
	
	move_and_slide()
	
	for i in get_slide_collision_count():
		var collision = get_slide_collision(i)
		var normal = collision.get_normal()
		if normal.y < -0.5:
			var collider = collision.get_collider()
			
			if collider and collider.has_method("on_player_jump"):
				var jump_force = JUMP_FORCE * (SPACE_JUMP_FORCE_MULTIPLIER if space_boost_enabled else 1.0)
				if collider.is_spring:
					velocity.y = jump_force * 2.5
					temporary_casual_mode = true
					if collider.is_breakable:
						collider.on_player_jump()
				else:
					velocity.y = jump_force
					temporary_casual_mode = false
					if collider.is_breakable:
						collider.on_player_jump()
	
	# Зацикливание по фактической ширине экрана
	var vw = get_viewport_rect().size.x
	if vw < 1:
		vw = 720.0
	if position.x > vw:
		position.x = 0.0
	elif position.x < 0.0:
		position.x = vw
	
	if $Sprite:
		var current_direction = 0
		if velocity.x > 10:
			current_direction = 1
		elif velocity.x < -10:
			current_direction = -1
		
		if current_direction != last_direction:
			if current_direction == 1:
				$Sprite.texture = texture_right
			elif current_direction == -1:
				$Sprite.texture = texture_left
			last_direction = current_direction
