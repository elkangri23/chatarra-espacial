class_name ScrapPickup
extends Area2D

enum Kind { TURQUOISE, AMBER, CORAL }

signal collected(pickup: ScrapPickup)

const COLORS := [Color("77d8d0"), Color("edbd65"), Color("f08268")]
const VALUES := [5, 12, 28]
const CARGO_SIZES := [1, 2, 3]

@export var kind := 0

var _phase := 0.0


func get_credit_value() -> int:
	return VALUES[clampi(kind, 0, VALUES.size() - 1)]


func get_cargo_size() -> int:
	return CARGO_SIZES[clampi(kind, 0, CARGO_SIZES.size() - 1)]


func get_salvage_color() -> Color:
	return COLORS[clampi(kind, 0, COLORS.size() - 1)]


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_phase += delta
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if body is SalvageProbe:
		collected.emit(self)


func _draw() -> void:
	var safe_kind := clampi(kind, 0, 2)
	var color: Color = COLORS[safe_kind]
	var pulse := 1.0 + (sin(_phase * 4.0) + 1.0) * 0.1
	var radius := (5.0 + float(safe_kind) * 1.4) * pulse
	draw_circle(Vector2.ZERO, radius + 5.0, Color(color.r, color.g, color.b, 0.18))
	match safe_kind:
		0:
			draw_circle(Vector2.ZERO, radius, color)
			draw_circle(Vector2.ZERO, radius * 0.32, Color(0.04, 0.12, 0.15, 0.85))
		1:
			var diamond := PackedVector2Array([
				Vector2(0.0, -radius * 1.3),
				Vector2(radius * 1.1, 0.0),
				Vector2(0.0, radius * 1.3),
				Vector2(-radius * 1.1, 0.0)
			])
			draw_colored_polygon(diamond, color)
			draw_circle(Vector2.ZERO, radius * 0.24, Color(0.16, 0.1, 0.035, 0.85))
		2:
			var triangle := PackedVector2Array([
				Vector2(0.0, -radius * 1.25),
				Vector2(radius * 1.15, radius),
				Vector2(-radius * 1.15, radius)
			])
			draw_colored_polygon(triangle, color)
			draw_circle(Vector2(0.0, radius * 0.18), radius * 0.2, Color(0.15, 0.045, 0.035, 0.85))
	draw_arc(Vector2.ZERO, radius + 5.0, 0.0, TAU, 24, color, 1.5)
