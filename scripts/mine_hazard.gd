class_name MineHazard
extends Area2D

signal triggered(mine: MineHazard)

var _phase := 0.0
var _armed := true
var _scanner_detected := false


func reset_at(new_position: Vector2) -> void:
	position = new_position
	_armed = true
	set_scanner_detected(false)


func set_scanner_detected(detected: bool) -> void:
	if _scanner_detected == detected:
		return
	_scanner_detected = detected
	queue_redraw()


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _process(delta: float) -> void:
	_phase += delta
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if _armed and body is SalvageProbe:
		_armed = false
		triggered.emit(self)


func _on_body_exited(body: Node2D) -> void:
	if body is SalvageProbe:
		_armed = true


func _draw() -> void:
	var pulse := (sin(_phase * 3.2) + 1.0) * 0.5
	draw_circle(Vector2.ZERO, 17.0, Color(0.84, 0.25, 0.2, 0.12 + pulse * 0.08))
	draw_arc(Vector2.ZERO, 16.0 + pulse * 2.0, 0.0, TAU, 24, Color("f08268"), 1.5)
	draw_line(Vector2(-6.0, -6.0), Vector2(6.0, 6.0), Color("f08268"), 2.0)
	draw_line(Vector2(6.0, -6.0), Vector2(-6.0, 6.0), Color("f08268"), 2.0)
	if _scanner_detected:
		var scan_radius := 25.0 + pulse * 3.0
		var scan_color := Color(0.47, 0.85, 0.82, 0.65 + pulse * 0.25)
		draw_arc(Vector2.ZERO, scan_radius, 0.0, TAU, 32, scan_color, 2.0)
		for tick_index in 4:
			var tick_direction := Vector2.from_angle(float(tick_index) * PI * 0.5)
			draw_line(tick_direction * (scan_radius - 2.0), tick_direction * (scan_radius + 3.0), scan_color, 2.0)
