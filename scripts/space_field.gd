extends Node2D

const FIELD_RECT := Rect2(48.0, 48.0, 1184.0, 624.0)
const GRID_STEP := 64.0


func _draw() -> void:
	_draw_grid()
	_draw_stars()
	draw_rect(FIELD_RECT, Color("35546b"), false, 2.0)
	draw_rect(Rect2(58.0, 58.0, 1164.0, 604.0), Color("162b3c"), false, 1.0)
	_draw_corner_marks()


func _draw_grid() -> void:
	var grid_color := Color(0.15, 0.24, 0.31, 0.22)
	var x := FIELD_RECT.position.x + GRID_STEP
	while x < FIELD_RECT.end.x:
		draw_line(Vector2(x, FIELD_RECT.position.y), Vector2(x, FIELD_RECT.end.y), grid_color, 1.0)
		x += GRID_STEP

	var y := FIELD_RECT.position.y + GRID_STEP
	while y < FIELD_RECT.end.y:
		draw_line(Vector2(FIELD_RECT.position.x, y), Vector2(FIELD_RECT.end.x, y), grid_color, 1.0)
		y += GRID_STEP


func _draw_stars() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 23017
	for index in 110:
		var point := Vector2(
			random.randf_range(FIELD_RECT.position.x, FIELD_RECT.end.x),
			random.randf_range(FIELD_RECT.position.y, FIELD_RECT.end.y)
		)
		var radius := random.randf_range(0.7, 1.8)
		var alpha := random.randf_range(0.18, 0.58)
		draw_circle(point, radius, Color(0.61, 0.79, 0.86, alpha))


func _draw_corner_marks() -> void:
	var color := Color("77d8d0")
	for corner in [Vector2(48.0, 48.0), Vector2(1232.0, 48.0), Vector2(48.0, 672.0), Vector2(1232.0, 672.0)]:
		var horizontal := 18.0 if corner.x < 640.0 else -18.0
		var vertical := 18.0 if corner.y < 360.0 else -18.0
		draw_line(corner, corner + Vector2(horizontal, 0.0), color, 3.0)
		draw_line(corner, corner + Vector2(0.0, vertical), color, 3.0)
