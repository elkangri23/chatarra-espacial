class_name SalvageProbe
extends CharacterBody2D

signal boost_started
signal boost_ready

## Movimiento cenital con aceleración, frenado e impulso de evasión.
@export var max_speed := 270.0
@export var acceleration := 720.0
@export var drag := 540.0
@export var controls_enabled := false
@export var boost_speed := 520.0
@export var boost_duration := 0.18
@export var boost_cooldown := 2.4

@onready var hull: Polygon2D = $Hull
@onready var engine_glow: Polygon2D = $EngineGlow
@onready var boost_sfx: AudioStreamPlayer = $BoostSfx

var _thrusting := false
var _boost_remaining := 0.0
var boost_cooldown_remaining := 0.0
var _boost_was_pressed := false
var _boost_direction := Vector2.ZERO
var sound_enabled := true


func reset_boost() -> void:
	_boost_remaining = 0.0
	boost_cooldown_remaining = 0.0
	_boost_was_pressed = false
	_boost_direction = Vector2.ZERO
	_thrusting = false
	engine_glow.visible = false
	engine_glow.scale = Vector2.ONE
	boost_sfx.stop()


func cancel_active_boost() -> void:
	_boost_remaining = 0.0
	_boost_direction = Vector2.ZERO
	engine_glow.visible = false
	engine_glow.scale = Vector2.ONE
	boost_sfx.stop()


func set_sound_enabled(enabled: bool) -> void:
	sound_enabled = enabled
	if not sound_enabled:
		boost_sfx.stop()


func set_sound_volume(volume_db: float) -> void:
	boost_sfx.volume_db = volume_db


func _physics_process(delta: float) -> void:
	if not controls_enabled:
		velocity = Vector2.ZERO
		_boost_remaining = 0.0
		engine_glow.visible = false
		return

	var direction := _read_move_input()
	var boost_cooldown_was_active := boost_cooldown_remaining > 0.0
	boost_cooldown_remaining = maxf(0.0, boost_cooldown_remaining - delta)
	var boost_pressed := _read_boost_input()
	if boost_pressed and not _boost_was_pressed and boost_cooldown_remaining <= 0.0:
		var boost_direction := direction.normalized() if direction.length_squared() > 0.0 else velocity.normalized()
		if boost_direction.length_squared() == 0.0:
			boost_direction = Vector2.from_angle(rotation - PI / 2.0)
		_boost_direction = boost_direction
		_boost_remaining = boost_duration
		boost_cooldown_remaining = boost_cooldown
		if sound_enabled:
			boost_sfx.play()
		boost_started.emit()
	if boost_cooldown_was_active and boost_cooldown_remaining <= 0.0:
		boost_ready.emit()
	_boost_was_pressed = boost_pressed
	_thrusting = direction.length_squared() > 0.0

	if _boost_remaining > 0.0:
		_boost_remaining = maxf(0.0, _boost_remaining - delta)
		velocity = _boost_direction * boost_speed
	elif _thrusting:
		velocity = velocity.move_toward(direction * max_speed, acceleration * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, drag * delta)

	move_and_slide()

	if velocity.length_squared() > 16.0:
		rotation = velocity.angle() + PI / 2.0

	var boost_ready_now := boost_cooldown_remaining <= 0.0 and _boost_remaining <= 0.0
	engine_glow.visible = _thrusting or _boost_remaining > 0.0 or boost_ready_now or boost_cooldown_remaining > 0.0
	var cooldown_progress := 1.0 - clampf(boost_cooldown_remaining / maxf(boost_cooldown, 0.001), 0.0, 1.0)
	engine_glow.scale = Vector2(1.0, 1.8 if _boost_remaining > 0.0 else 1.0)
	if _boost_remaining > 0.0:
		engine_glow.color = Color("fff0a5")
	elif boost_ready_now:
		engine_glow.color = Color(0.47, 0.85, 0.82, 0.3 if not _thrusting else 0.9)
	else:
		var glow_alpha := lerpf(0.08, 0.35, cooldown_progress) if not _thrusting else lerpf(0.45, 0.9, cooldown_progress)
		engine_glow.color = Color(0.96, 0.64, 0.37, glow_alpha)


func _read_move_input() -> Vector2:
	return Input.get_vector("game_move_left", "game_move_right", "game_move_up", "game_move_down", 0.18)


func _read_boost_input() -> bool:
	return Input.is_action_pressed("game_boost")
