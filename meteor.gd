extends Area2D

signal meteor_hit

@export var velocity := Vector2(180.0, 340.0)
var animation_time := 0.0


func _ready() -> void:
	add_to_group("cosmic_meteors")
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	animation_time += delta
	queue_redraw()


func _physics_process(delta: float) -> void:
	position += velocity * delta
	var viewport_size := get_viewport_rect().size
	var camera := get_viewport().get_camera_2d()
	var bottom_limit := viewport_size.y + 100.0
	if camera:
		bottom_limit = camera.global_position.y + viewport_size.y / 2.0 + 100.0
	if position.y > bottom_limit or position.x < -120.0 or position.x > viewport_size.x + 120.0:
		queue_free()


func _draw() -> void:
	var flame_length := 28.0 + sin(animation_time * 22.0) * 5.0
	draw_colored_polygon(PackedVector2Array([
		Vector2(-12, -6), Vector2(-flame_length, -2), Vector2(-flame_length - 7, 0),
		Vector2(-flame_length, 3), Vector2(-12, 7)
	]), Color("#e45c3d"))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-13, -3), Vector2(-flame_length + 5, 0), Vector2(-13, 4)
	]), Color("#ffd06a"))

	var rock := PackedVector2Array([
		Vector2(-17, -8), Vector2(-11, -15), Vector2(-2, -13),
		Vector2(7, -16), Vector2(16, -9), Vector2(17, 1),
		Vector2(10, 11), Vector2(-2, 14), Vector2(-13, 9), Vector2(-18, 1)
	])
	draw_colored_polygon(rock, Color("#74616a"))
	draw_polyline(PackedVector2Array([
		rock[0], rock[1], rock[2], rock[3], rock[4], rock[5],
		rock[6], rock[7], rock[8], rock[9], rock[0]
	]), Color("#332f48"), 3.0, false)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-9, -8), Vector2(-3, -11), Vector2(2, -8), Vector2(-2, -4)
	]), Color("#b88366"))
	draw_circle(Vector2(7, 3), 3.0, Color("#49445b"))
	draw_line(Vector2(-12, 4), Vector2(-7, 8), Color("#d4a47b"), 2.0)


func _on_body_entered(body: Node) -> void:
	if body.name == "Player":
		meteor_hit.emit()
