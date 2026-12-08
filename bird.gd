extends Area2D

signal bird_hit

@export var speed: float = 200.0
var direction = 1

func _ready():
	add_to_group("city_birds")
	body_entered.connect(_on_body_entered)
	_setup_direction()

func _setup_direction():
	var vw = get_viewport_rect().size.x
	if vw < 1:
		vw = 720.0
	
	if randf() < 0.5:
		direction = 1
		position.x = -100
	else:
		direction = -1
		position.x = vw + 100
	
	if $Sprite and direction == -1:
		$Sprite.flip_h = true

func _physics_process(delta):
	position.x += speed * direction * delta
	
	var vw = get_viewport_rect().size.x
	if vw < 1:
		vw = 720.0
	if position.x < -200 or position.x > vw + 200:
		queue_free()

func _on_body_entered(body):
	if body.name == "Player":
		bird_hit.emit()
