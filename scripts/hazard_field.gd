class_name HazardField
extends Node2D

signal mine_triggered(mine: MineHazard)

const MINE_SCENE: PackedScene = preload("res://scenes/mine_hazard.tscn")
const MINE_COUNT := 6
const MIN_BEACON_DISTANCE := 140.0
const MIN_MINE_SPACING := 155.0
const MINE_CANDIDATES := [
	Vector2(455.0, 145.0), Vector2(730.0, 285.0), Vector2(930.0, 535.0),
	Vector2(295.0, 565.0), Vector2(1010.0, 155.0), Vector2(680.0, 570.0),
	Vector2(500.0, 110.0), Vector2(590.0, 260.0), Vector2(770.0, 150.0),
	Vector2(1080.0, 330.0), Vector2(365.0, 420.0), Vector2(475.0, 600.0),
	Vector2(600.0, 440.0), Vector2(745.0, 570.0), Vector2(940.0, 150.0),
	Vector2(1060.0, 580.0), Vector2(245.0, 240.0), Vector2(300.0, 170.0),
	Vector2(1100.0, 500.0), Vector2(825.0, 610.0), Vector2(545.0, 355.0)
]

var _mines: Array[MineHazard] = []
var _scanner_target: MineHazard


func _ready() -> void:
	for index in MINE_COUNT:
		var mine := MINE_SCENE.instantiate() as MineHazard
		mine.triggered.connect(_on_mine_triggered)
		add_child(mine)
		_mines.append(mine)
	var no_beacons: Array[ExtractionBeacon] = []
	reset_for_expedition(no_beacons)


func reset_for_expedition(beacons: Array[ExtractionBeacon]) -> void:
	set_scanner_target(null)
	var candidates: Array = MINE_CANDIDATES.duplicate()
	candidates.shuffle()
	var selected: Array[Vector2] = []
	while selected.size() < _mines.size():
		var best_position := Vector2.ZERO
		var best_spacing := -1.0
		for candidate_value in candidates:
			var candidate: Vector2 = candidate_value
			if selected.has(candidate) or _is_too_close_to_beacon(candidate, beacons):
				continue
			var nearest_selected_distance := INF
			for chosen_position in selected:
				nearest_selected_distance = minf(nearest_selected_distance, candidate.distance_to(chosen_position))
			if not selected.is_empty() and nearest_selected_distance < MIN_MINE_SPACING:
				continue
			if nearest_selected_distance > best_spacing:
				best_position = candidate
				best_spacing = nearest_selected_distance
		if best_spacing < 0.0:
			break
		selected.append(best_position)

	if selected.size() < _mines.size():
		while selected.size() < _mines.size():
			var fallback_candidate := Vector2.ZERO
			var fallback_clearance := -1.0
			for candidate_value in candidates:
				var candidate: Vector2 = candidate_value
				if _is_too_close_to_beacon(candidate, beacons) or selected.has(candidate):
					continue
				var nearest_selected_distance := INF
				for chosen_position in selected:
					nearest_selected_distance = minf(nearest_selected_distance, candidate.distance_to(chosen_position))
				if nearest_selected_distance > fallback_clearance:
					fallback_candidate = candidate
					fallback_clearance = nearest_selected_distance
			if fallback_clearance < 0.0:
				break
			selected.append(fallback_candidate)

	for index in _mines.size():
		_mines[index].reset_at(selected[index])


func nearest_mine_to(position_to_check: Vector2) -> MineHazard:
	var nearest: MineHazard = null
	var nearest_distance := INF
	for mine in _mines:
		if not mine.is_armed():
			continue
		var distance := position_to_check.distance_to(mine.global_position)
		if distance < nearest_distance:
			nearest = mine
			nearest_distance = distance
	return nearest


func set_scanner_target(target: MineHazard, critical: bool = false) -> void:
	if is_instance_valid(_scanner_target) and _scanner_target != target:
		_scanner_target.set_scanner_detected(false)
	_scanner_target = target
	if is_instance_valid(_scanner_target):
		_scanner_target.set_scanner_detected(true, critical)


func mine_positions() -> Array[Vector2]:
	var positions: Array[Vector2] = []
	for mine in _mines:
		positions.append(mine.global_position)
	return positions


func _is_too_close_to_beacon(position_to_check: Vector2, beacons: Array[ExtractionBeacon]) -> bool:
	for beacon in beacons:
		if position_to_check.distance_to(beacon.global_position) < MIN_BEACON_DISTANCE:
			return true
	return false


func _on_mine_triggered(mine: MineHazard) -> void:
	mine_triggered.emit(mine)
