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


func _ready() -> void:
	for index in MINE_COUNT:
		var mine := MINE_SCENE.instantiate() as MineHazard
		mine.triggered.connect(_on_mine_triggered)
		add_child(mine)
		_mines.append(mine)
	var no_beacons: Array[ExtractionBeacon] = []
	reset_for_expedition(no_beacons)


func reset_for_expedition(beacons: Array[ExtractionBeacon]) -> void:
	var candidates: Array = MINE_CANDIDATES.duplicate()
	candidates.shuffle()
	var selected: Array[Vector2] = []
	for candidate_value in candidates:
		var candidate: Vector2 = candidate_value
		if _is_too_close_to_beacon(candidate, beacons):
			continue
		var has_nearby_mine := false
		for chosen_position in selected:
			if candidate.distance_to(chosen_position) < MIN_MINE_SPACING:
				has_nearby_mine = true
				break
		if has_nearby_mine:
			continue
		selected.append(candidate)
		if selected.size() == _mines.size():
			break

	if selected.size() < _mines.size():
		for candidate_value in candidates:
			var fallback_candidate: Vector2 = candidate_value
			if _is_too_close_to_beacon(fallback_candidate, beacons) or selected.has(fallback_candidate):
				continue
			selected.append(fallback_candidate)
			if selected.size() == _mines.size():
				break

	for index in _mines.size():
		_mines[index].reset_at(selected[index])


func nearest_mine_to(position_to_check: Vector2) -> MineHazard:
	var nearest: MineHazard = null
	var nearest_distance := INF
	for mine in _mines:
		var distance := position_to_check.distance_to(mine.global_position)
		if distance < nearest_distance:
			nearest = mine
			nearest_distance = distance
	return nearest


func _is_too_close_to_beacon(position_to_check: Vector2, beacons: Array[ExtractionBeacon]) -> bool:
	for beacon in beacons:
		if position_to_check.distance_to(beacon.global_position) < MIN_BEACON_DISTANCE:
			return true
	return false


func _on_mine_triggered(mine: MineHazard) -> void:
	mine_triggered.emit(mine)
