extends Node2D

const FIELD_RECT := Rect2(48.0, 48.0, 1184.0, 624.0)
const GRID_STEP := 64.0

var _stars: Array[Vector2] = []
var _star_radii: Array[float] = []
var _star_brightness: Array[float] = []
var _star_phase_offsets: Array[float] = []
var _animation_phase := 0.0


func _ready() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 23017
	for index in 110:
		_stars.append(Vector2(
			random.randf_range(FIELD_RECT.position.x, FIELD_RECT.end.x),
			random.randf_range(FIELD_RECT.position.y, FIELD_RECT.end.y)
		))
		_star_radii.append(random.randf_range(0.7, 1.8))
		_star_brightness.append(random.randf_range(0.18, 0.58))
		_star_phase_offsets.append(random.randf_range(0.0, TAU))
	queue_redraw()


func _process(delta: float) -> void:
	_animation_phase += delta
	queue_redraw()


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
	for index in _stars.size():
		var twinkle := (sin(_animation_phase * 2.0 + _star_phase_offsets[index]) + 1.0) * 0.5
		var alpha := _star_brightness[index] * (0.65 + twinkle * 0.55)
		draw_circle(_stars[index], _star_radii[index], Color(0.61, 0.79, 0.86, alpha))


func _draw_corner_marks() -> void:
	var color := Color("77d8d0")
	for corner in [Vector2(48.0, 48.0), Vector2(1232.0, 48.0), Vector2(48.0, 672.0), Vector2(1232.0, 672.0)]:
		var horizontal := 18.0 if corner.x < 640.0 else -18.0
		var vertical := 18.0 if corner.y < 360.0 else -18.0
		draw_line(corner, corner + Vector2(horizontal, 0.0), color, 3.0)
		draw_line(corner, corner + Vector2(0.0, vertical), color, 3.0)
