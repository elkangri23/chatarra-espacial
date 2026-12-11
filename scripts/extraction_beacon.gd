class_name ExtractionBeacon
extends Area2D

## Extraction point with its own interaction range and visual marker.
signal player_entered_range

@export var interaction_radius := 68.0

const EXTRACTION_PULSE_DURATION := 0.8

var player_in_range := false
var cargo_at_risk := false
var bonus_ready := false
var _phase := 0.0
var _extraction_pulse_remaining := 0.0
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
	_extraction_pulse_remaining = maxf(0.0, _extraction_pulse_remaining - delta)
	var was_in_range := player_in_range
	player_in_range = is_instance_valid(_nearby_player) and global_position.distance_to(_nearby_player.global_position) <= interaction_radius
	if player_in_range and not was_in_range:
		player_entered_range.emit(self)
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


func set_extraction_status(has_cargo: bool, ready_for_bonus: bool) -> void:
	if cargo_at_risk == has_cargo and bonus_ready == ready_for_bonus:
		return
	cargo_at_risk = has_cargo
	bonus_ready = ready_for_bonus
	queue_redraw()


func play_extraction_pulse() -> void:
	_extraction_pulse_remaining = EXTRACTION_PULSE_DURATION
	queue_redraw()


func _draw() -> void:
	var pulse := (sin(_phase * 2.4) + 1.0) * 0.5
	var accent := Color("77d8d0")
	if cargo_at_risk:
		accent = Color("f08268")
	if bonus_ready:
		accent = Color("fff0a5")
	var glow := Color(accent.r, accent.g, accent.b, 0.1 + pulse * 0.05)
	var soft_accent := Color(accent.r, accent.g, accent.b, 0.45)
	var range_alpha := 0.045 + pulse * 0.025
	if player_in_range:
		range_alpha = 0.2
	var range_accent := Color(accent.r, accent.g, accent.b, range_alpha)
	draw_circle(Vector2.ZERO, 35.0, glow)
	draw_arc(Vector2.ZERO, 35.0 + pulse * 1.5, 0.0, TAU, 48, accent, 2.0)
	draw_arc(Vector2.ZERO, 25.0, 0.0, TAU, 48, soft_accent, 1.0)
	for spoke in 4:
		var angle := TAU * float(spoke) / 4.0
		draw_line(Vector2.from_angle(angle) * 29.0, Vector2.from_angle(angle) * 35.0, accent, 2.0)
	if bonus_ready:
		draw_line(Vector2(-6.0, 0.0), Vector2(-1.5, 5.0), accent, 3.0)
		draw_line(Vector2(-1.5, 5.0), Vector2(7.0, -5.0), accent, 3.0)
	elif cargo_at_risk:
		draw_line(Vector2(0.0, -6.0), Vector2(0.0, 2.0), accent, 3.0)
		draw_circle(Vector2(0.0, 6.0), 1.8, accent)
	draw_arc(Vector2.ZERO, interaction_radius, 0.0, TAU, 64, range_accent, 2.0 if player_in_range else 1.0)
	if _extraction_pulse_remaining > 0.0:
		var pulse_progress := 1.0 - _extraction_pulse_remaining / EXTRACTION_PULSE_DURATION
		var pulse_radius := lerpf(36.0, 94.0, pulse_progress)
		var pulse_color := Color(1.0, 0.91, 0.57, 1.0 - pulse_progress)
		draw_arc(Vector2.ZERO, pulse_radius, 0.0, TAU, 64, pulse_color, 3.0)
