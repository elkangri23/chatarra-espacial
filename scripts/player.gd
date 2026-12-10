extends CharacterBody2D

## Lightweight top-down movement for the first prototype milestone.
@export var max_speed := 270.0
@export var acceleration := 720.0
@export var drag := 540.0
@export var controls_enabled := false

@onready var hull: Polygon2D = $Hull
@onready var engine_glow: Polygon2D = $EngineGlow

var _thrusting := false


func _physics_process(delta: float) -> void:
	if not controls_enabled:
		velocity = Vector2.ZERO
		engine_glow.visible = false
		return

	var direction := _read_move_input()
	_thrusting = direction.length_squared() > 0.0

	if _thrusting:
		velocity = velocity.move_toward(direction * max_speed, acceleration * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, drag * delta)

	move_and_slide()

	if velocity.length_squared() > 16.0:
		rotation = velocity.angle() + PI / 2.0

	engine_glow.visible = _thrusting


func _read_move_input() -> Vector2:
	var x := 0.0
	var y := 0.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		x += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		x -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		y += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		y -= 1.0
	var keyboard_direction := Vector2(x, y).normalized()
	var connected_joypads := Input.get_connected_joypads()
	if connected_joypads.is_empty():
		return keyboard_direction
	var device_id: int = connected_joypads[0]
	var stick_direction := Vector2(
		Input.get_joy_axis(device_id, JOY_AXIS_LEFT_X),
		Input.get_joy_axis(device_id, JOY_AXIS_LEFT_Y)
	)
	if stick_direction.length() > 0.18:
		return stick_direction.limit_length(1.0)
	return keyboard_direction
