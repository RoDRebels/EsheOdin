extends Node2D

signal obstacle_hit

var player_in_pull_zone = null
const PULL_STRENGTH = 5000.0
const MAX_PULL_DISTANCE = 140.0
var visual_time := 0.0

func _ready():
	if $HitArea:
		$HitArea.body_entered.connect(_on_hit_area_entered)
	if $PullArea:
		$PullArea.body_entered.connect(_on_pull_area_entered)
		$PullArea.body_exited.connect(_on_pull_area_exited)


func _process(delta):
	visual_time += delta
	queue_redraw()


func _draw():
	var pulse := 0.9 + 0.1 * sin(visual_time * 3.0)
	draw_circle(Vector2.ZERO, 22.0 * pulse, Color(0.40, 0.18, 0.80, 0.20))
	_draw_disk_arc(Vector2(24, 10), 0.0, PI, Color("#7547dd"), 5.0)
	_draw_disk_arc(Vector2(19, 8), 0.15, PI - 0.2, Color("#ff9b67"), 3.0)
	draw_circle(Vector2.ZERO, 15.0, Color("#3a246b"))
	draw_circle(Vector2.ZERO, 11.0, Color("#070711"))
	draw_arc(Vector2.ZERO, 12.0, -2.6, 0.35, 32, Color("#d99cff"), 2.0, true)
	_draw_disk_arc(Vector2(24, 10), PI, TAU, Color("#a95bff"), 5.0)
	draw_circle(Vector2(-17, -13), 1.5, Color("#f5d6ff"))
	draw_circle(Vector2(19, 9), 1.0, Color("#ffe0a6"))


func _draw_disk_arc(radii: Vector2, start_angle: float, end_angle: float, color: Color, width: float) -> void:
	var points := PackedVector2Array()
	for i in range(25):
		var angle := lerpf(start_angle, end_angle, float(i) / 24.0)
		points.append(Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_polyline(points, color, width, true)

func _on_hit_area_entered(body):
	if body.name == "Player":
		obstacle_hit.emit()

func _on_pull_area_entered(body):
	if body.name == "Player":
		player_in_pull_zone = body

func _on_pull_area_exited(body):
	if body == player_in_pull_zone:
		player_in_pull_zone = null

func _physics_process(delta):
	if player_in_pull_zone:
		var direction = (global_position - player_in_pull_zone.global_position).normalized()
		var distance = global_position.distance_to(player_in_pull_zone.global_position)
		var pull_factor = 1.0 - (distance / MAX_PULL_DISTANCE)
		
		if pull_factor > 0:
			player_in_pull_zone.velocity += direction * PULL_STRENGTH * pull_factor * delta
