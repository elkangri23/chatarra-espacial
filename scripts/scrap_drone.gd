class_name ScrapDrone
extends Node2D

signal windup_started(intercepting: bool)
signal player_hit(direction: Vector2)
signal attack_missed(intercepting: bool)

enum Mode { APPROACH, WINDUP, DASH, RECOVER }
enum AttackType { DIRECT, INTERCEPT }

const START_POSITION := Vector2(1125.0, 360.0)
const ENTRY_POINTS := [
	Vector2(64.0, 360.0), Vector2(1216.0, 360.0),
	Vector2(640.0, 64.0), Vector2(640.0, 656.0)
]
const FIELD_MIN_POSITION := Vector2(64.0, 64.0)
const FIELD_MAX_POSITION := Vector2(1216.0, 656.0)
const APPROACH_SPEED := 74.0
const WINDUP_DURATION := 0.72
const DASH_DURATION := 0.48
const DASH_SPEED := 390.0
const DASH_HIT_RADIUS := 30.0
const ATTACK_START_DISTANCE := DASH_SPEED * DASH_DURATION + DASH_HIT_RADIUS - 8.0
const RECOVER_DURATION := 1.15
const INTERCEPT_LEAD_TIME := WINDUP_DURATION + DASH_DURATION * 0.5

var active := false
var _simulation_enabled := false
var _target: SalvageProbe
var _mode := Mode.APPROACH
var _mode_time := 0.0
var _target_position := Vector2.ZERO
var _previous_target_position := Vector2.ZERO
var _attack_direction := Vector2.ZERO
var _hit_this_dash := false
var _phase := 0.0
var _attack_type := AttackType.DIRECT
var _next_attack_type := AttackType.DIRECT


func reset() -> void:
	active = false
	_simulation_enabled = false
	_target = null
	_mode = Mode.APPROACH
	_mode_time = 0.0
	_target_position = Vector2.ZERO
	_previous_target_position = Vector2.ZERO
	_attack_direction = Vector2.ZERO
	_hit_this_dash = false
	_attack_type = AttackType.DIRECT
	_next_attack_type = AttackType.DIRECT
	position = START_POSITION
	rotation = 0.0
	queue_redraw()


func activate(target: SalvageProbe) -> void:
	_target = target
	_previous_target_position = target.global_position
	active = true
	_simulation_enabled = true
	_mode = Mode.APPROACH
	_mode_time = 0.0
	_attack_type = AttackType.DIRECT
	_next_attack_type = AttackType.DIRECT
	position = _farthest_entry_point(target.global_position)
	queue_redraw()


func set_simulation_enabled(enabled: bool) -> void:
	_simulation_enabled = enabled and active


func windup_countdown() -> float:
	if not active or _mode != Mode.WINDUP:
		return -1.0
	return maxf(0.0, _mode_time)


func windup_is_intercepting() -> bool:
	return active and _mode == Mode.WINDUP and _attack_type == AttackType.INTERCEPT


func recovery_countdown() -> float:
	if not active or _mode != Mode.RECOVER:
		return -1.0
	return maxf(0.0, _mode_time)


func _farthest_entry_point(target_position: Vector2) -> Vector2:
	var farthest_point: Vector2 = ENTRY_POINTS[0]
	var farthest_distance := target_position.distance_to(farthest_point)
	for index in range(1, ENTRY_POINTS.size()):
		var entry_point: Vector2 = ENTRY_POINTS[index]
		var distance := target_position.distance_to(entry_point)
		if distance > farthest_distance:
			farthest_point = entry_point
			farthest_distance = distance
	return farthest_point


func _process(delta: float) -> void:
	if not active or not _simulation_enabled or not is_instance_valid(_target):
		return
	_phase += delta
	var target_start_position := _previous_target_position
	var target_end_position := _target.global_position
	match _mode:
		Mode.APPROACH:
			var to_target := _target.global_position - global_position
			if to_target.length() > 0.0:
				rotation = to_target.angle() + PI / 2.0
				position += to_target.normalized() * APPROACH_SPEED * delta
			if to_target.length() <= ATTACK_START_DISTANCE:
				_mode = Mode.WINDUP
				_mode_time = WINDUP_DURATION
				_target_position = _target.global_position
				_attack_type = _next_attack_type
				_next_attack_type = AttackType.INTERCEPT if _attack_type == AttackType.DIRECT else AttackType.DIRECT
				if _attack_type == AttackType.INTERCEPT:
					_target_position += _target.velocity * INTERCEPT_LEAD_TIME
					_target_position = Vector2(
						clampf(_target_position.x, 48.0, 1232.0),
						clampf(_target_position.y, 48.0, 672.0)
					)
				windup_started.emit(_attack_type == AttackType.INTERCEPT)
		Mode.WINDUP:
			_mode_time -= delta
			if _mode_time <= 0.0:
				_attack_direction = (_target_position - global_position).normalized()
				if _attack_direction == Vector2.ZERO:
					_attack_direction = Vector2.LEFT
				rotation = _attack_direction.angle() + PI / 2.0
				_mode = Mode.DASH
				_mode_time = DASH_DURATION
				_hit_this_dash = false
		Mode.DASH:
			var previous_position := global_position
			var dash_delta := minf(delta, _mode_time)
			var dash_position := position + _attack_direction * DASH_SPEED * dash_delta
			position = Vector2(
				clampf(dash_position.x, FIELD_MIN_POSITION.x, FIELD_MAX_POSITION.x),
				clampf(dash_position.y, FIELD_MIN_POSITION.y, FIELD_MAX_POSITION.y)
			)
			_mode_time -= delta
			var hit_progress := _dash_hit_progress(previous_position, global_position, target_start_position, target_end_position)
			if not _hit_this_dash and hit_progress >= 0.0:
				var drone_impact_position := previous_position + (global_position - previous_position) * hit_progress
				var target_impact_position := target_start_position + (target_end_position - target_start_position) * hit_progress
				var impact_direction := target_impact_position - drone_impact_position
				if impact_direction.length_squared() == 0.0:
					impact_direction = _attack_direction
				_hit_this_dash = true
				player_hit.emit(impact_direction)
			if _mode_time <= 0.0:
				if not _hit_this_dash:
					attack_missed.emit(_attack_type == AttackType.INTERCEPT)
				_mode = Mode.RECOVER
				_mode_time = RECOVER_DURATION
		Mode.RECOVER:
			_mode_time -= delta
			if _mode_time <= 0.0:
				_mode = Mode.APPROACH
	_previous_target_position = target_end_position
	queue_redraw()


func _dash_hit_progress(drone_start: Vector2, drone_end: Vector2, target_start: Vector2, target_end: Vector2) -> float:
	var relative_start := drone_start - target_start
	var relative_motion := (drone_end - drone_start) - (target_end - target_start)
	var relative_motion_length_squared := relative_motion.length_squared()
	var closest_progress := 0.0
	if relative_motion_length_squared > 0.0:
		closest_progress = clampf(-relative_start.dot(relative_motion) / relative_motion_length_squared, 0.0, 1.0)
	var closest_relative_position := relative_start + relative_motion * closest_progress
	return closest_progress if closest_relative_position.length_squared() <= DASH_HIT_RADIUS * DASH_HIT_RADIUS else -1.0


func _draw() -> void:
	if not active:
		return
	if _mode == Mode.WINDUP:
		var target_marker := to_local(_target_position)
		var cue_color := Color("fff0a5") if _attack_type == AttackType.DIRECT else Color("f08268")
		var windup_progress := 1.0 - clampf(_mode_time / WINDUP_DURATION, 0.0, 1.0)
		var marker_pulse := (sin(_phase * 14.0) + 1.0) * 0.5
		draw_line(Vector2.ZERO, target_marker, Color(cue_color.r, cue_color.g, cue_color.b, 0.45 + windup_progress * 0.3), 2.0)
		draw_circle(target_marker, DASH_HIT_RADIUS, Color(cue_color.r, cue_color.g, cue_color.b, 0.08 + marker_pulse * 0.04))
		draw_arc(target_marker, DASH_HIT_RADIUS, 0.0, TAU, 48, Color(cue_color.r, cue_color.g, cue_color.b, 0.65 + marker_pulse * 0.3), 2.0)
		var countdown_radius := lerpf(DASH_HIT_RADIUS + 18.0, DASH_HIT_RADIUS + 5.0, windup_progress)
		draw_arc(target_marker, countdown_radius, 0.0, TAU, 48, Color(cue_color.r, cue_color.g, cue_color.b, 0.4 + windup_progress * 0.5), 1.5)
		var tick_offset := PI * 0.25 if _attack_type == AttackType.INTERCEPT else 0.0
		for tick_index in 4:
			var tick_direction := Vector2.from_angle(tick_offset + float(tick_index) * PI * 0.5)
			draw_line(target_marker + tick_direction * (DASH_HIT_RADIUS - 6.0), target_marker + tick_direction * (DASH_HIT_RADIUS + 4.0), cue_color, 2.0)
		draw_arc(Vector2.ZERO, 27.0 + sin(_phase * 18.0) * 4.0, 0.0, TAU, 28, Color("f08268"), 2.5)
	elif _mode == Mode.DASH:
		draw_line(Vector2.ZERO, Vector2.DOWN * 48.0, Color(0.96, 0.52, 0.25, 0.8), 4.0)
	var points := PackedVector2Array([
		Vector2(0.0, -14.0),
		Vector2(13.0, 10.0),
		Vector2(0.0, 5.0),
		Vector2(-13.0, 10.0)
	])
	var drone_color := Color("f08268")
	if _mode == Mode.WINDUP:
		drone_color = Color("fff0a5")
	elif _mode == Mode.RECOVER:
		drone_color = Color("77d8d0")
	draw_colored_polygon(points, drone_color)
	var drone_halo_color := Color(0.94, 0.42, 0.3, 0.65)
	if _mode == Mode.WINDUP:
		drone_halo_color = Color(1.0, 0.94, 0.65, 0.75)
	elif _mode == Mode.RECOVER:
		drone_halo_color = Color(0.47, 0.85, 0.82, 0.75)
	var halo_radius := 20.0 + sin(_phase * 5.0) * 3.0
	draw_arc(Vector2.ZERO, halo_radius, 0.0, TAU, 28, drone_halo_color, 1.5)
	if _mode == Mode.RECOVER:
		var recovery_pulse := (sin(_phase * 7.0) + 1.0) * 0.5
		var recovery_color := Color(0.47, 0.85, 0.82, 0.3 + recovery_pulse * 0.4)
		draw_arc(Vector2.ZERO, 31.0 + recovery_pulse * 4.0, 0.0, TAU, 32, recovery_color, 1.5)
