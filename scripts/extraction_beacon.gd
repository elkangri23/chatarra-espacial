class_name ExtractionBeacon
extends Area2D

## Extraction point with its own interaction range and visual marker.
@export var interaction_radius := 68.0

var player_in_range := false
var contract_ready := false
var _phase := 0.0
var _nearby_player: SalvageProbe


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	var shape := $InteractionRange.shape as CircleShape2D
	if shape != null:
		shape.radius = interaction_radius


func _process(delta: float) -> void:
	_phase += delta
	player_in_range = is_instance_valid(_nearby_player) and global_position.distance_to(_nearby_player.global_position) <= interaction_radius
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if body is SalvageProbe:
		_nearby_player = body as SalvageProbe


func _on_body_exited(body: Node2D) -> void:
	if body == _nearby_player:
		_nearby_player = null
		player_in_range = false


func is_player_in_range(probe: SalvageProbe) -> bool:
	return global_position.distance_to(probe.global_position) <= interaction_radius


func set_contract_ready(ready: bool) -> void:
	if contract_ready == ready:
		return
	contract_ready = ready
	queue_redraw()


func _draw() -> void:
	var pulse := (sin(_phase * 2.4) + 1.0) * 0.5
	var accent := Color("edbd65") if contract_ready else Color("77d8d0")
	var glow := Color(accent.r, accent.g, accent.b, 0.1 + pulse * 0.05)
	var soft_accent := Color(accent.r, accent.g, accent.b, 0.45)
	var range_accent := Color(accent.r, accent.g, accent.b, 0.2)
	draw_circle(Vector2.ZERO, 35.0, glow)
	draw_arc(Vector2.ZERO, 35.0 + pulse * 1.5, 0.0, TAU, 48, accent, 2.0)
	draw_arc(Vector2.ZERO, 25.0, 0.0, TAU, 48, soft_accent, 1.0)
	for spoke in 4:
		var angle := TAU * float(spoke) / 4.0
		draw_line(Vector2.from_angle(angle) * 29.0, Vector2.from_angle(angle) * 35.0, accent, 2.0)
	if player_in_range:
		draw_arc(Vector2.ZERO, interaction_radius, 0.0, TAU, 64, range_accent, 1.0)
