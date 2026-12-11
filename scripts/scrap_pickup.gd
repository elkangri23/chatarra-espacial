class_name ScrapPickup
extends Area2D

enum Kind { TURQUOISE, AMBER, CORAL, REPAIR }

signal collected(pickup: ScrapPickup)

const COLORS := [Color("77d8d0"), Color("edbd65"), Color("f08268"), Color("c2f581")]
const VALUES := [5, 12, 28, 0]
const CARGO_SIZES := [1, 2, 3, 0]
const LABELS := ["TURQUESA", "ÁMBAR", "CORAL"]
const SYMBOLS := ["●", "◆", "▲"]

@export var kind := 0

var is_contract_target := false
var is_repair_target := false
var is_diversity_target := false
var is_cargo_guidance_target := false
var is_cargo_blocked_target := false
var _phase := 0.0
var _nearby_player: SalvageProbe


static func hud_legend(salvaged_counts: Array[int]) -> String:
	var legend := "CHATARRA:"
	for index in LABELS.size():
		if index > 0:
			legend += " ·"
		var collected_marker := " ✓" if index < salvaged_counts.size() and salvaged_counts[index] > 0 else ""
		legend += " %s %s %d/%d%s" % [SYMBOLS[index], LABELS[index], VALUES[index], CARGO_SIZES[index], collected_marker]
	return legend + " · ✚ REPARACIÓN +1 CASCO"


static func diversity_checklist(salvaged_counts: Array[int]) -> String:
	var checklist := "MUESTRA:"
	for index in LABELS.size():
		if index > 0:
			checklist += " ·"
		var collected_marker := "✓" if index < salvaged_counts.size() and salvaged_counts[index] > 0 else "—"
		checklist += " %s %s" % [LABELS[index], collected_marker]
	return checklist


static func format_salvage_counts(counts: Array[int]) -> String:
	var report := "PIEZAS:"
	for index in mini(LABELS.size(), counts.size()):
		if index > 0:
			report += " ·"
		report += " %d %s" % [counts[index], LABELS[index]]
	return report


func get_credit_value() -> int:
	return VALUES[clampi(kind, 0, VALUES.size() - 1)]


func get_cargo_size() -> int:
	return CARGO_SIZES[clampi(kind, 0, CARGO_SIZES.size() - 1)]


func set_repair_target(targeted: bool) -> void:
	if is_repair_target == targeted:
		return
	is_repair_target = targeted
	queue_redraw()


func set_diversity_target(targeted: bool) -> void:
	if is_diversity_target == targeted:
		return
	is_diversity_target = targeted
	queue_redraw()


func set_cargo_guidance_target(targeted: bool) -> void:
	if is_cargo_guidance_target == targeted:
		return
	is_cargo_guidance_target = targeted
	queue_redraw()


func set_cargo_blocked_target(targeted: bool) -> void:
	if is_cargo_blocked_target == targeted:
		return
	is_cargo_blocked_target = targeted
	queue_redraw()


func get_salvage_color() -> Color:
	return COLORS[clampi(kind, 0, COLORS.size() - 1)]


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _process(delta: float) -> void:
	_phase += delta
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if body is SalvageProbe:
		_nearby_player = body as SalvageProbe
		collected.emit(self)


func _on_body_exited(body: Node2D) -> void:
	if body == _nearby_player:
		_nearby_player = null


func retry_repair_collection(probe: SalvageProbe) -> void:
	if kind == Kind.REPAIR and is_player_nearby(probe):
		collected.emit(self)


func is_player_nearby(probe: SalvageProbe) -> bool:
	return is_instance_valid(_nearby_player) and _nearby_player == probe


func _draw() -> void:
	var safe_kind := clampi(kind, Kind.TURQUOISE, Kind.REPAIR)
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
		Kind.REPAIR:
			draw_circle(Vector2.ZERO, radius, color)
			draw_line(Vector2(-radius * 0.55, 0.0), Vector2(radius * 0.55, 0.0), Color(0.08, 0.18, 0.08), 2.4)
			draw_line(Vector2(0.0, -radius * 0.55), Vector2(0.0, radius * 0.55), Color(0.08, 0.18, 0.08), 2.4)
	draw_arc(Vector2.ZERO, radius + 5.0, 0.0, TAU, 24, color, 1.5)
	if safe_kind == Kind.AMBER or safe_kind == Kind.CORAL:
		var sparkle_count := safe_kind + 1
		for sparkle_index in sparkle_count:
			var sparkle_angle := _phase * (1.4 + float(safe_kind) * 0.25) + TAU * float(sparkle_index) / float(sparkle_count)
			var sparkle_direction := Vector2.from_angle(sparkle_angle)
			var sparkle_position := sparkle_direction * (radius + 4.0)
			var sparkle_alpha := 0.45 + (sin(_phase * 5.0 + float(sparkle_index)) + 1.0) * 0.2
			var sparkle_color := Color(1.0, 0.94, 0.72, sparkle_alpha)
			draw_line(sparkle_position - sparkle_direction * 1.2, sparkle_position + sparkle_direction * 1.2, sparkle_color, 1.5)
	elif safe_kind == Kind.REPAIR:
		var repair_sparkle_direction := Vector2.from_angle(-_phase * 1.8)
		var repair_sparkle_position := repair_sparkle_direction * (radius + 5.0)
		var repair_sparkle_alpha := 0.5 + (sin(_phase * 4.0) + 1.0) * 0.2
		draw_circle(repair_sparkle_position, 1.8, Color(0.94, 1.0, 0.72, repair_sparkle_alpha))
	if is_contract_target or is_cargo_guidance_target:
		var target_pulse := (sin(_phase * 5.0) + 1.0) * 0.5
		var target_radius := radius + 9.0 + target_pulse * 2.0
		var target_color := Color(1.0, 0.94, 0.72, 0.55 + target_pulse * 0.35)
		draw_arc(Vector2.ZERO, target_radius, 0.0, TAU, 32, target_color, 2.0)
		for tick_index in 4:
			var tick_direction := Vector2.from_angle(PI * 0.25 + float(tick_index) * PI * 0.5)
			draw_line(tick_direction * (target_radius - 2.0), tick_direction * (target_radius + 3.0), target_color, 2.0)
	if is_repair_target:
		var repair_target_pulse := (sin(_phase * 5.0) + 1.0) * 0.5
		var repair_target_radius := radius + 11.0 + repair_target_pulse * 2.0
		var repair_target_color := Color(0.76, 0.96, 0.48, 0.55 + repair_target_pulse * 0.35)
		draw_arc(Vector2.ZERO, repair_target_radius, 0.0, TAU, 32, repair_target_color, 2.0)
		for tick_index in 4:
			var tick_direction := Vector2.from_angle(float(tick_index) * PI * 0.5)
			draw_line(tick_direction * (repair_target_radius - 2.0), tick_direction * (repair_target_radius + 3.0), repair_target_color, 2.0)
	if is_diversity_target:
		var diversity_pulse := (sin(_phase * 4.0) + 1.0) * 0.5
		var diversity_radius := radius + 14.0 + diversity_pulse * 2.5
		var diversity_color := Color(0.47, 0.9, 0.83, 0.55 + diversity_pulse * 0.35)
		draw_arc(Vector2.ZERO, diversity_radius, 0.0, TAU, 32, diversity_color, 2.0)
		for tick_index in 4:
			var tick_direction := Vector2.from_angle(PI * 0.25 + float(tick_index) * PI * 0.5)
			draw_line(tick_direction * (diversity_radius - 2.0), tick_direction * (diversity_radius + 3.0), diversity_color, 2.0)
	if is_cargo_blocked_target:
		var blocked_pulse := (sin(_phase * 5.0) + 1.0) * 0.5
		var blocked_radius := radius + 12.0 + blocked_pulse * 2.0
		var blocked_color := Color(0.94, 0.4, 0.34, 0.55 + blocked_pulse * 0.35)
		draw_arc(Vector2.ZERO, blocked_radius, 0.0, TAU, 32, blocked_color, 2.0)
		for tick_index in 4:
			var tick_direction := Vector2.from_angle(PI * 0.25 + float(tick_index) * PI * 0.5)
			draw_line(tick_direction * (blocked_radius - 2.0), tick_direction * (blocked_radius + 3.0), blocked_color, 2.0)
