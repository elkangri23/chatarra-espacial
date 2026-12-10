class_name MineHazard
extends Area2D

signal triggered(mine: MineHazard)

var _phase := 0.0
var _armed := true


func reset_at(new_position: Vector2) -> void:
	position = new_position
	_armed = true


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
