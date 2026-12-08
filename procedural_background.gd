extends Node2D

const LOCATION_STARTS = [0.0, 1200.0, 2400.0, 3600.0, 4800.0]
const LOCATION_TRANSITION_SCORE = 120.0
const GRADIENT_STEPS = 48

var game_score := 0.0
var view_size := Vector2(720.0, 1280.0)
var animation_time := 0.0


func update_view(current_score: float, camera_position: Vector2, new_view_size: Vector2) -> void:
	game_score = current_score
	view_size = new_view_size
	position = Vector2(
		camera_position.x - view_size.x / 2.0,
		camera_position.y - view_size.y / 2.0
	)
	animation_time = float(Time.get_ticks_msec()) / 1000.0
	queue_redraw()


func _draw() -> void:
	var location_index := 0
	for i in range(LOCATION_STARTS.size()):
		if game_score >= LOCATION_STARTS[i]:
			location_index = i

	_draw_location(location_index, 1.0)

	if location_index < LOCATION_STARTS.size() - 1:
		var boundary: float = LOCATION_STARTS[location_index + 1]
		var transition_start := boundary - LOCATION_TRANSITION_SCORE
		if game_score >= transition_start:
			var progress := clampf(
				(game_score - transition_start) / LOCATION_TRANSITION_SCORE,
				0.0,
				1.0
			)
			progress = progress * progress * (3.0 - 2.0 * progress)
			_draw_location(location_index + 1, progress)


func _draw_location(index: int, alpha: float) -> void:
	if alpha <= 0.0:
		return
	match index:
		0:
			_draw_office(alpha)
		1:
			_draw_city(alpha)
		2:
			_draw_sky(alpha)
		3:
			_draw_space(alpha)
		4:
			_draw_black_hole(alpha)


func _draw_gradient(top: Color, bottom: Color, alpha: float) -> void:
	var band_height := view_size.y / float(GRADIENT_STEPS)
	for i in range(GRADIENT_STEPS):
		var color := top.lerp(bottom, float(i) / float(GRADIENT_STEPS - 1))
		color.a *= alpha
		draw_rect(
			Rect2(0.0, i * band_height, view_size.x, band_height + 1.0),
			color
		)


func _draw_office(alpha: float) -> void:
	# Fill the whole view with the warm interior; no grey exterior around the cutaway.
	_draw_gradient(Color("#f4c985"), Color("#bd6848"), alpha)
	var story_height := view_size.y / 5.0
	for story in range(5):
		_draw_office_story(story, story_height, alpha)


func _draw_office_story(story: int, story_height: float, alpha: float) -> void:
	var y := story * story_height
	var wall_colors := [Color("#e7aa68"), Color("#e8b879"), Color("#d99862"), Color("#e8ad76"), Color("#d88b5d")]
	var floor_colors := [Color("#b96d4d"), Color("#c77d52"), Color("#ab654d"), Color("#c2764b"), Color("#a95f47")]
	var wall_color: Color = wall_colors[story]
	var floor_color: Color = floor_colors[story]
	var floor_line := y + story_height * 0.78
	var room := PackedVector2Array([
		Vector2(12, y), Vector2(view_size.x - 12, y + 10),
		Vector2(view_size.x - 12, floor_line), Vector2(12, floor_line - 8)
	])
	draw_colored_polygon(room, _with_alpha(wall_color, alpha))

	# Back-wall windows, beams, and warm office lighting.
	for window_index in range(4):
		var window_x := 34.0 + window_index * (view_size.x - 90.0) / 4.0
		_draw_faded_rect(Rect2(window_x, y + 24, 126, 54), Color("#65b9b5"), alpha)
		_draw_faded_rect(Rect2(window_x + 5, y + 29, 116, 44), Color("#92d3c4"), alpha)
		_draw_faded_rect(Rect2(window_x + 60, y + 27, 6, 48), Color("#f4d28e"), alpha)
		_draw_faded_rect(Rect2(window_x, y + 78, 126, 7), Color("#9c5945"), alpha)
	_draw_faded_rect(Rect2(28, y + 12, view_size.x - 56, 8), Color("#f7d58d"), alpha)
	for light_index in range(3):
		var light_x := 110.0 + light_index * 220.0
		_draw_faded_rect(Rect2(light_x, y + 96, 74, 6), Color("#fff0b1"), alpha)
		_draw_faded_rect(Rect2(light_x + 8, y + 102, 58, 3), Color("#efad5d"), alpha * 0.8)

	# Warm tiled floor receding toward the back wall.
	var floor_top := PackedVector2Array([
		Vector2(12, floor_line - 4), Vector2(view_size.x - 12, floor_line + 4),
		Vector2(view_size.x - 48, floor_line + 42), Vector2(48, floor_line + 42)
	])
	draw_colored_polygon(floor_top, _with_alpha(floor_color, alpha))
	for tile in range(1, 7):
		var tile_x := float(tile) * view_size.x / 7.0
		draw_line(Vector2(tile_x, floor_line + 2), Vector2(tile_x + (tile - 3) * 5, floor_line + 41), _with_alpha(Color("#e8a36a"), alpha * 0.75), 2.0)
	draw_line(Vector2(24, floor_line + 19), Vector2(view_size.x - 24, floor_line + 21), _with_alpha(Color("#8e4d43"), alpha * 0.7), 2.0)

	# Cubicles make each level read as a cross-section through an occupied office.
	for pod in range(2):
		var desk_x := view_size.x * (0.36 + pod * 0.31)
		var desk_y := floor_line - 28
		_draw_office_desk(desk_x, desk_y, alpha)
		_draw_office_worker(desk_x + 46, floor_line - 4, story, pod, alpha)
		var partition_x := desk_x - 91
		var partition := PackedVector2Array([
			Vector2(partition_x, floor_line - 6), Vector2(partition_x + 15, floor_line - 29),
			Vector2(partition_x + 75, floor_line - 28), Vector2(partition_x + 61, floor_line - 4)
		])
		draw_colored_polygon(partition, _with_alpha(Color("#e8c17a"), alpha))
		draw_polyline(PackedVector2Array([
			partition[0], partition[1], partition[2], partition[3], partition[0]
		]), _with_alpha(Color("#985745"), alpha), 3.0, false)
		_draw_office_monitor(desk_x - 18, desk_y - 29, alpha)

	_draw_water_cooler(55, floor_line - 1, alpha)
	_draw_coffee_machine(view_size.x - 64, floor_line - 2, alpha)

	# Thick colorful floor slab and side columns frame the exposed interior.
	_draw_faded_rect(Rect2(10, floor_line + 42, view_size.x - 20, 13), Color("#754644"), alpha)
	_draw_faded_rect(Rect2(10, y, 13, floor_line + 55 - y), Color("#9b5948"), alpha)
	_draw_faded_rect(Rect2(view_size.x - 23, y + 8, 13, floor_line + 47 - y), Color("#9b5948"), alpha)
	_draw_faded_rect(Rect2(23, y + 7, view_size.x - 46, 5), Color("#f5cb83"), alpha)


func _draw_office_desk(center_x: float, top_y: float, alpha: float) -> void:
	var top := PackedVector2Array([
		Vector2(center_x - 77, top_y), Vector2(center_x + 62, top_y),
		Vector2(center_x + 77, top_y + 10), Vector2(center_x - 62, top_y + 10)
	])
	draw_colored_polygon(top, _with_alpha(Color("#a8513f"), alpha))
	draw_polyline(PackedVector2Array([top[0], top[1], top[2], top[3], top[0]]), _with_alpha(Color("#633d39"), alpha), 3.0, false)
	_draw_faded_rect(Rect2(center_x - 58, top_y + 10, 7, 22), Color("#75463b"), alpha)
	_draw_faded_rect(Rect2(center_x + 45, top_y + 10, 7, 22), Color("#75463b"), alpha)
	_draw_faded_rect(Rect2(center_x - 7, top_y - 4, 17, 7), Color("#f1d18d"), alpha)


func _draw_office_monitor(x: float, y: float, alpha: float) -> void:
	_draw_faded_rect(Rect2(x - 3, y - 3, 42, 30), Color("#523f43"), alpha)
	_draw_faded_rect(Rect2(x, y, 36, 22), Color("#49b9a2"), alpha)
	_draw_faded_rect(Rect2(x + 4, y + 4, 25, 3), Color("#b6e08c"), alpha)
	_draw_faded_rect(Rect2(x + 4, y + 10, 19, 3), Color("#79d4bb"), alpha)
	_draw_faded_rect(Rect2(x + 16, y + 27, 5, 6), Color("#523f43"), alpha)


func _draw_office_worker(x: float, floor_y: float, story: int, pod: int, alpha: float) -> void:
	var shirt_colors := [Color("#4a7484"), Color("#765b8b"), Color("#478075"), Color("#b35d4c"), Color("#53698e")]
	var shirt: Color = shirt_colors[(story + pod) % shirt_colors.size()]
	# Chair, seated body, head, and arms are deliberately blocky for a pixel-art feel.
	_draw_faded_rect(Rect2(x - 12, floor_y - 38, 25, 27), Color("#554553"), alpha)
	_draw_faded_rect(Rect2(x - 17, floor_y - 17, 34, 5), Color("#453b46"), alpha)
	_draw_faded_rect(Rect2(x - 2, floor_y - 13, 5, 10), Color("#453b46"), alpha)
	_draw_faded_rect(Rect2(x - 13, floor_y - 52, 23, 24), shirt, alpha)
	draw_circle(Vector2(x - 3, floor_y - 59), 8, _with_alpha(Color("#e5a56d"), alpha))
	_draw_faded_rect(Rect2(x - 11, floor_y - 67, 18, 5), Color("#553e3e"), alpha)
	draw_line(Vector2(x - 8, floor_y - 43), Vector2(x - 28, floor_y - 35), _with_alpha(shirt, alpha), 6.0)
	draw_line(Vector2(x - 28, floor_y - 35), Vector2(x - 37, floor_y - 44), _with_alpha(Color("#e5a56d"), alpha), 4.0)
	_draw_faded_rect(Rect2(x - 12, floor_y - 26, 10, 15), Color("#344658"), alpha)
	_draw_faded_rect(Rect2(x + 1, floor_y - 26, 10, 15), Color("#344658"), alpha)


func _draw_water_cooler(x: float, floor_y: float, alpha: float) -> void:
	_draw_faded_rect(Rect2(x - 13, floor_y - 48, 26, 45), Color("#f5d992"), alpha)
	_draw_faded_rect(Rect2(x - 15, floor_y - 50, 30, 5), Color("#805048"), alpha)
	_draw_faded_rect(Rect2(x - 10, floor_y - 69, 20, 19), Color("#54b8d0"), alpha)
	_draw_faded_rect(Rect2(x - 7, floor_y - 74, 14, 6), Color("#79d7dc"), alpha)
	_draw_faded_rect(Rect2(x - 4, floor_y - 43, 8, 8), Color("#58b9cf"), alpha)


func _draw_coffee_machine(x: float, floor_y: float, alpha: float) -> void:
	_draw_faded_rect(Rect2(x - 17, floor_y - 47, 34, 44), Color("#684c48"), alpha)
	_draw_faded_rect(Rect2(x - 13, floor_y - 43, 26, 17), Color("#e6b968"), alpha)
	_draw_faded_rect(Rect2(x - 9, floor_y - 38, 18, 8), Color("#8c4c43"), alpha)
	_draw_faded_rect(Rect2(x - 8, floor_y - 23, 16, 5), Color("#f1d590"), alpha)
	_draw_faded_rect(Rect2(x - 9, floor_y - 18, 18, 3), Color("#f4e3b2"), alpha)


func _draw_city(alpha: float) -> void:
	_draw_gradient(Color("#f18a72"), Color("#342b58"), alpha)
	draw_circle(Vector2(view_size.x * 0.76, view_size.y * 0.25), view_size.x * 0.095, _with_alpha(Color("#ffd18c"), alpha))
	var rng := RandomNumberGenerator.new()
	rng.seed = 246810
	var x := -12.0
	while x < view_size.x:
		var width := rng.randf_range(42.0, 100.0)
		var height := rng.randf_range(view_size.y * 0.24, view_size.y * 0.52)
		var top := view_size.y - height
		_draw_faded_rect(Rect2(x, top, width, height), Color("#252944"), alpha)
		for window_y in range(int(top + 24), int(view_size.y - 18), 30):
			for window_x in range(int(x + 12), int(x + width - 8), 22):
				if rng.randf() > 0.32:
					_draw_faded_rect(Rect2(window_x, window_y, 8, 12), Color("#ffd891"), alpha * 0.82)
		x += width + rng.randf_range(4.0, 12.0)


func _draw_sky(alpha: float) -> void:
	_draw_gradient(Color("#49bce8"), Color("#d2f2eb"), alpha)
	var cloud_shift := fmod(animation_time * 9.0, view_size.x + 260.0)
	for i in range(5):
		var cloud_x := fposmod(float(i) * 183.0 - cloud_shift, view_size.x + 220.0) - 110.0
		var cloud_y := view_size.y * (0.18 + float((i * 17) % 46) / 100.0)
		var cloud_color := _with_alpha(Color("#f4ffff"), alpha * 0.72)
		draw_circle(Vector2(cloud_x, cloud_y), 34, cloud_color)
		draw_circle(Vector2(cloud_x + 34, cloud_y - 10), 43, cloud_color)
		draw_circle(Vector2(cloud_x + 74, cloud_y), 30, cloud_color)
	var mountain_back := PackedVector2Array([
		Vector2(0, view_size.y * 0.78), Vector2(view_size.x * 0.22, view_size.y * 0.48),
		Vector2(view_size.x * 0.40, view_size.y * 0.77), Vector2(view_size.x * 0.68, view_size.y * 0.43),
		Vector2(view_size.x, view_size.y * 0.76), Vector2(view_size.x, view_size.y), Vector2(0, view_size.y)
	])
	draw_colored_polygon(mountain_back, _with_alpha(Color("#7198a0"), alpha * 0.72))
	var mountain_front := PackedVector2Array([
		Vector2(0, view_size.y * 0.88), Vector2(view_size.x * 0.30, view_size.y * 0.68),
		Vector2(view_size.x * 0.55, view_size.y * 0.87), Vector2(view_size.x * 0.82, view_size.y * 0.65),
		Vector2(view_size.x, view_size.y * 0.84), Vector2(view_size.x, view_size.y), Vector2(0, view_size.y)
	])
	draw_colored_polygon(mountain_front, _with_alpha(Color("#466e78"), alpha))


func _draw_space(alpha: float) -> void:
	_draw_gradient(Color("#080d27"), Color("#11143d"), alpha)
	# Layered nebula clouds add depth while leaving the center readable for gameplay.
	var nebula_colors := [Color("#4d2c9b"), Color("#2855a2"), Color("#8b3f9f")]
	for i in range(3):
		var nebula_center := Vector2(
			view_size.x * (0.18 + i * 0.33),
			view_size.y * (0.20 + (i % 2) * 0.64)
		)
		for layer in range(4):
			var radius := view_size.x * (0.12 + layer * 0.055)
			var nebula := _with_alpha(nebula_colors[i], alpha * (0.045 - layer * 0.007))
			draw_circle(nebula_center, radius, nebula)

	var rng := RandomNumberGenerator.new()
	rng.seed = 97531
	for i in range(145):
		var star := Vector2(rng.randf_range(0, view_size.x), rng.randf_range(0, view_size.y))
		var twinkle := 0.45 + 0.45 * (0.5 + 0.5 * sin(animation_time * 2.0 + i * 1.71))
		var star_color := _with_alpha(Color("#f3edff"), alpha * twinkle)
		var star_radius := rng.randf_range(1.0, 2.4)
		draw_circle(star, star_radius, star_color)
		if i % 17 == 0:
			draw_line(star - Vector2(6, 0), star + Vector2(6, 0), star_color, 2.0)
			draw_line(star - Vector2(0, 6), star + Vector2(0, 6), star_color, 2.0)

	# A huge cratered moon hangs over the right edge of the scene.
	var moon_center := Vector2(view_size.x * 0.91, view_size.y * 0.13)
	var moon_radius := view_size.x * 0.36
	draw_circle(moon_center + Vector2(-5, 8), moon_radius + 7, _with_alpha(Color("#5b5d87"), alpha))
	draw_circle(moon_center, moon_radius, _with_alpha(Color("#c8c8dd"), alpha))
	draw_circle(moon_center - Vector2(moon_radius * 0.20, moon_radius * 0.22), moon_radius * 0.83, _with_alpha(Color("#e1dceb"), alpha * 0.8))
	for crater in range(18):
		var crater_angle := float(crater) * 2.399
		var crater_distance := moon_radius * (0.15 + float((crater * 7) % 70) / 100.0)
		var crater_pos := moon_center + Vector2(cos(crater_angle), sin(crater_angle)) * crater_distance
		var crater_radius := 4.0 + float((crater * 11) % 14)
		draw_circle(crater_pos + Vector2(2, 3), crater_radius, _with_alpha(Color("#8f91ac"), alpha * 0.56))
		draw_arc(crater_pos, crater_radius, PI, TAU, 18, _with_alpha(Color("#f0eafa"), alpha * 0.70), 2.0, false)

	# Blue planet with chunky land shapes and a bright atmospheric rim.
	var planet_center := Vector2(view_size.x * 0.20, view_size.y * 0.72)
	var planet_radius := view_size.x * 0.19
	draw_circle(planet_center, planet_radius + 7, _with_alpha(Color("#64caff"), alpha * 0.55))
	draw_circle(planet_center, planet_radius, _with_alpha(Color("#2869bd"), alpha))
	var continents := [
		PackedVector2Array([Vector2(-0.74, -0.22), Vector2(-0.42, -0.62), Vector2(-0.10, -0.48), Vector2(-0.18, -0.12), Vector2(-0.49, 0.02)]),
		PackedVector2Array([Vector2(0.12, -0.20), Vector2(0.56, -0.45), Vector2(0.72, -0.11), Vector2(0.43, 0.17), Vector2(0.18, 0.08)]),
		PackedVector2Array([Vector2(-0.12, 0.26), Vector2(0.15, 0.10), Vector2(0.38, 0.38), Vector2(0.12, 0.70), Vector2(-0.08, 0.56)])
	]
	for land in continents:
		var land_points := PackedVector2Array()
		for point in land:
			land_points.append(planet_center + point * planet_radius)
		draw_colored_polygon(land_points, _with_alpha(Color("#66b97a"), alpha))
	draw_arc(planet_center, planet_radius + 3, -2.8, 1.5, 64, _with_alpha(Color("#b4edff"), alpha), 4.0, true)

	# Floating rocky islands echo the platforms without colliding with the player.
	_draw_space_asteroid(Vector2(view_size.x * 0.48, view_size.y * 0.25), 0.72, alpha, true)
	var work_asteroid := Vector2(view_size.x * 0.76, view_size.y * 0.58)
	_draw_space_asteroid(work_asteroid, 1.15, alpha, false)
	_draw_space_worker_desk(work_asteroid, 1.0, alpha)
	_draw_space_asteroid(Vector2(view_size.x * 0.47, view_size.y * 0.88), 0.46, alpha, true)
	_draw_space_asteroid(Vector2(view_size.x * 0.08, view_size.y * 0.38), 0.35, alpha, false)

	# Small rocket and satellite silhouettes complete the illustrated space scene.
	_draw_space_rocket(Vector2(view_size.x * 0.43, view_size.y * 0.43), alpha)
	_draw_space_satellite(Vector2(view_size.x * 0.12, view_size.y * 0.52), alpha)


func _draw_space_asteroid(center: Vector2, scale: float, alpha: float, has_grass: bool) -> void:
	var top := PackedVector2Array([
		center + Vector2(-58, -10) * scale, center + Vector2(-31, -27) * scale,
		center + Vector2(5, -31) * scale, center + Vector2(48, -17) * scale,
		center + Vector2(61, -2) * scale, center + Vector2(42, 18) * scale,
		center + Vector2(-40, 17) * scale
	])
	var rock := PackedVector2Array([
		center + Vector2(-58, -7) * scale, center + Vector2(-39, 20) * scale,
		center + Vector2(-22, 45) * scale, center + Vector2(5, 52) * scale,
		center + Vector2(26, 36) * scale, center + Vector2(48, 18) * scale,
		center + Vector2(61, -2) * scale, center + Vector2(30, 8) * scale,
		center + Vector2(1, 0) * scale
	])
	draw_colored_polygon(rock, _with_alpha(Color("#554f70"), alpha))
	draw_polyline(PackedVector2Array([rock[0], rock[1], rock[2], rock[3], rock[4], rock[5], rock[6]]), _with_alpha(Color("#9690ad"), alpha * 0.8), 3.0, false)
	draw_colored_polygon(top, _with_alpha(Color("#7d7790"), alpha))
	if has_grass:
		var grass := PackedVector2Array([
			center + Vector2(-53, -11) * scale, center + Vector2(-30, -29) * scale,
			center + Vector2(5, -33) * scale, center + Vector2(45, -19) * scale,
			center + Vector2(57, -5) * scale, center + Vector2(38, -1) * scale,
			center + Vector2(0, -9) * scale, center + Vector2(-35, -1) * scale
		])
		draw_colored_polygon(grass, _with_alpha(Color("#76a76a"), alpha))
	for mark in range(4):
		var mark_pos := center + Vector2((mark - 1.5) * 18.0, (mark % 2) * 11.0 + 13.0) * scale
		draw_circle(mark_pos, 3.0 * scale, _with_alpha(Color("#363650"), alpha * 0.7))


func _draw_space_worker_desk(center: Vector2, scale: float, alpha: float) -> void:
	var floor_y := center.y - 18.0 * scale
	# A tiny office worker keeps typing on an asteroid, with a laptop and coffee.
	_draw_faded_rect(Rect2(center.x + 7 * scale, floor_y - 32 * scale, 48 * scale, 7 * scale), Color("#795347"), alpha)
	_draw_faded_rect(Rect2(center.x + 14 * scale, floor_y - 25 * scale, 5 * scale, 22 * scale), Color("#594451"), alpha)
	_draw_faded_rect(Rect2(center.x + 26 * scale, floor_y - 54 * scale, 31 * scale, 23 * scale), Color("#30334d"), alpha)
	_draw_faded_rect(Rect2(center.x + 29 * scale, floor_y - 51 * scale, 25 * scale, 16 * scale), Color("#54c3c0"), alpha)
	_draw_faded_rect(Rect2(center.x + 28 * scale, floor_y - 32 * scale, 28 * scale, 4 * scale), Color("#d0a977"), alpha)
	_draw_faded_rect(Rect2(center.x - 20 * scale, floor_y - 47 * scale, 17 * scale, 24 * scale), Color("#4e526c"), alpha)
	_draw_faded_rect(Rect2(center.x - 13 * scale, floor_y - 50 * scale, 18 * scale, 19 * scale), Color("#a95352"), alpha)
	draw_circle(Vector2(center.x - 4 * scale, floor_y - 57 * scale), 8 * scale, _with_alpha(Color("#e8aa78"), alpha))
	_draw_faded_rect(Rect2(center.x - 11 * scale, floor_y - 64 * scale, 17 * scale, 5 * scale), Color("#34334b"), alpha)
	draw_line(Vector2(center.x - 7 * scale, floor_y - 41 * scale), Vector2(center.x + 11 * scale, floor_y - 34 * scale), _with_alpha(Color("#e8aa78"), alpha), 4.0 * scale)
	_draw_faded_rect(Rect2(center.x - 34 * scale, floor_y - 39 * scale, 10 * scale, 4 * scale), Color("#f1d793"), alpha)
	_draw_faded_rect(Rect2(center.x - 33 * scale, floor_y - 43 * scale, 7 * scale, 4 * scale), Color("#f1d793"), alpha)


func _draw_space_rocket(center: Vector2, alpha: float) -> void:
	var flame_shift := sin(animation_time * 18.0) * 3.0
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(-5, 27 + flame_shift), center + Vector2(0, 44 + flame_shift),
		center + Vector2(5, 27 + flame_shift)
	]), _with_alpha(Color("#ff8b55"), alpha))
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(-3, 26 + flame_shift), center + Vector2(0, 37 + flame_shift),
		center + Vector2(3, 26 + flame_shift)
	]), _with_alpha(Color("#ffe18a"), alpha))
	var body := PackedVector2Array([
		center + Vector2(0, -34), center + Vector2(13, -9),
		center + Vector2(9, 24), center + Vector2(-9, 24),
		center + Vector2(-13, -9)
	])
	draw_colored_polygon(body, _with_alpha(Color("#e9e3dc"), alpha))
	draw_polyline(PackedVector2Array([body[0], body[1], body[2], body[3], body[4], body[0]]), _with_alpha(Color("#3d3d5d"), alpha), 3.0, false)
	draw_circle(center + Vector2(0, -7), 6, _with_alpha(Color("#64c9e8"), alpha))
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(-10, 12), center + Vector2(-25, 26), center + Vector2(-8, 22)
	]), _with_alpha(Color("#dc775c"), alpha))
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(10, 12), center + Vector2(25, 26), center + Vector2(8, 22)
	]), _with_alpha(Color("#dc775c"), alpha))


func _draw_space_satellite(center: Vector2, alpha: float) -> void:
	_draw_faded_rect(Rect2(center.x - 7, center.y - 7, 14, 14), Color("#d4c99e"), alpha)
	_draw_faded_rect(Rect2(center.x - 43, center.y - 12, 28, 24), Color("#3977bd"), alpha)
	_draw_faded_rect(Rect2(center.x + 15, center.y - 12, 28, 24), Color("#3977bd"), alpha)
	for panel in [-38.0, -28.0, 23.0, 33.0]:
		draw_line(Vector2(center.x + panel, center.y - 10), Vector2(center.x + panel, center.y + 10), _with_alpha(Color("#85c4e6"), alpha), 2.0)
	draw_line(Vector2(center.x - 15, center.y), Vector2(center.x + 15, center.y), _with_alpha(Color("#d4c99e"), alpha), 3.0)


func _draw_black_hole(alpha: float) -> void:
	_draw_gradient(Color("#090a19"), Color("#180c2b"), alpha)
	var center := Vector2(view_size.x * 0.52, view_size.y * 0.47)
	var hole_radius := view_size.x * 0.19
	_draw_ellipse_arc(center, Vector2(hole_radius * 1.48, hole_radius * 0.53), -0.10, TAU + 0.1, Color("#ff7b55"), alpha, 16.0)
	_draw_ellipse_arc(center, Vector2(hole_radius * 1.70, hole_radius * 0.64), 0.05, PI - 0.06, Color("#ffc16b"), alpha * 0.9, 8.0)
	_draw_ellipse_arc(center, Vector2(hole_radius * 1.82, hole_radius * 0.68), PI + 0.08, TAU - 0.05, Color("#ca5cff"), alpha * 0.8, 11.0)
	draw_circle(center + Vector2(0, 7), hole_radius * 1.06, _with_alpha(Color("#49205e"), alpha))
	draw_circle(center, hole_radius, _with_alpha(Color("#02030a"), alpha))
	draw_circle(center + Vector2(-hole_radius * 0.28, -hole_radius * 0.34), hole_radius * 0.10, _with_alpha(Color("#33204b"), alpha * 0.8))
	var rng := RandomNumberGenerator.new()
	rng.seed = 44221
	for i in range(65):
		var star := Vector2(rng.randf_range(0, view_size.x), rng.randf_range(0, view_size.y))
		if star.distance_to(center) > hole_radius * 1.9:
			draw_circle(star, rng.randf_range(0.8, 2.0), _with_alpha(Color("#d9c6ff"), alpha * 0.65))


func _draw_ellipse_arc(center: Vector2, radii: Vector2, start_angle: float, end_angle: float, color: Color, alpha: float, width: float) -> void:
	var points := PackedVector2Array()
	var segment_count := 100
	for i in range(segment_count + 1):
		var angle := lerpf(start_angle, end_angle, float(i) / float(segment_count))
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_polyline(points, _with_alpha(color, alpha), width, true)


func _draw_faded_rect(rect: Rect2, color: Color, alpha: float) -> void:
	color.a *= alpha
	draw_rect(rect, color)


func _with_alpha(color: Color, alpha: float) -> Color:
	color.a *= alpha
	return color
