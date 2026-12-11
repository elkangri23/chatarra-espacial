class_name MineHazard
extends Area2D

signal triggered(mine: MineHazard)

const DETONATION_FLASH_DURATION := 0.28

var _phase := 0.0
var _armed := true
var _scanner_detected := false
var _scanner_critical := false
var _detonation_flash_remaining := 0.0


func reset_at(new_position: Vector2) -> void:
	position = new_position
	_armed = true
	_detonation_flash_remaining = 0.0
	set_scanner_detected(false)


func set_scanner_detected(detected: bool, critical: bool = false) -> void:
	if _scanner_detected == detected and _scanner_critical == critical:
		return
	_scanner_detected = detected
	_scanner_critical = critical and detected
	queue_redraw()


func is_armed() -> bool:
	return _armed


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _process(delta: float) -> void:
	_phase += delta
	_detonation_flash_remaining = maxf(0.0, _detonation_flash_remaining - delta)
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if _armed and body is SalvageProbe:
		_armed = false
		_detonation_flash_remaining = DETONATION_FLASH_DURATION
		triggered.emit(self)


func _on_body_exited(body: Node2D) -> void:
	if body is SalvageProbe:
		_armed = true


func _draw() -> void:
	var pulse := (sin(_phase * 3.2) + 1.0) * 0.5
	if _detonation_flash_remaining > 0.0:
		var detonation_progress := 1.0 - _detonation_flash_remaining / DETONATION_FLASH_DURATION
		var detonation_color := Color(1.0, 0.86, 0.62, 1.0 - detonation_progress)
		var detonation_radius := lerpf(17.0, 54.0, detonation_progress)
		var detonation_fill := Color(detonation_color.r, detonation_color.g, detonation_color.b, detonation_color.a * 0.12)
		draw_circle(Vector2.ZERO, detonation_radius, detonation_fill)
		draw_arc(Vector2.ZERO, detonation_radius, 0.0, TAU, 40, detonation_color, 3.0)
		for shard_index in 6:
			var shard_direction := Vector2.from_angle(TAU * float(shard_index) / 6.0 + _phase * 0.8)
			draw_line(shard_direction * (detonation_radius - 5.0), shard_direction * (detonation_radius + 4.0), detonation_color, 2.0)
	var mine_color := Color("f08268") if _armed else Color("74848b")
	var mine_glow_alpha := 0.12 + pulse * 0.08 if _armed else 0.035
	var mine_radius := 16.0 + pulse * 2.0 if _armed else 16.0
	draw_circle(Vector2.ZERO, 17.0, Color(mine_color.r, mine_color.g, mine_color.b, mine_glow_alpha))
	draw_arc(Vector2.ZERO, mine_radius, 0.0, TAU, 24, mine_color, 1.5)
	if _armed:
		draw_line(Vector2(-6.0, -6.0), Vector2(6.0, 6.0), mine_color, 2.0)
		draw_line(Vector2(6.0, -6.0), Vector2(-6.0, 6.0), mine_color, 2.0)
	else:
		draw_arc(Vector2.ZERO, 5.0, 0.0, TAU, 16, mine_color, 1.5)
	if _scanner_detected:
		var scan_radius := 25.0 + pulse * 3.0
		var scan_base_color := Color("f08268") if _scanner_critical else Color("77d8d0")
		var scan_color := Color(scan_base_color.r, scan_base_color.g, scan_base_color.b, 0.65 + pulse * 0.25)
		draw_arc(Vector2.ZERO, scan_radius, 0.0, TAU, 32, scan_color, 2.0)
		var scan_tick_count := 8 if _scanner_critical else 4
		for tick_index in scan_tick_count:
			var tick_direction := Vector2.from_angle(TAU * float(tick_index) / float(scan_tick_count))
			draw_line(tick_direction * (scan_radius - 2.0), tick_direction * (scan_radius + 3.0), scan_color, 2.0)
