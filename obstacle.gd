extends Node2D

signal obstacle_hit

var player_in_pull_zone = null
const PULL_STRENGTH = 5000.0
const MAX_PULL_DISTANCE = 140.0

func _ready():
	if $HitArea:
		$HitArea.body_entered.connect(_on_hit_area_entered)
	if $PullArea:
		$PullArea.body_entered.connect(_on_pull_area_entered)
		$PullArea.body_exited.connect(_on_pull_area_exited)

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
