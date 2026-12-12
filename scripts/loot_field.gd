class_name LootField
extends Node2D

signal pickup_collected(pickup: ScrapPickup)

const PICKUP_SCENE: PackedScene = preload("res://scenes/scrap_pickup.tscn")
const SPAWN_POSITIONS := [
	Vector2(235.0, 165.0), Vector2(280.0, 365.0), Vector2(440.0, 125.0),
	Vector2(565.0, 325.0), Vector2(650.0, 180.0), Vector2(785.0, 430.0),
	Vector2(850.0, 590.0), Vector2(965.0, 340.0), Vector2(1085.0, 205.0),
	Vector2(1080.0, 560.0), Vector2(420.0, 420.0), Vector2(730.0, 545.0),
	Vector2(905.0, 145.0), Vector2(185.0, 550.0), Vector2(590.0, 585.0)
]
const BASE_PICKUP_COUNT := 12
const MIN_MINE_CLEARANCE := 56.0
const REPAIR_KIT_SURFACE_CHANCE := 0.06
const REPAIR_KIT_MID_CHANCE := 0.08
const REPAIR_KIT_DEEP_CHANCE := 0.10

var _active_pickups: Array[ScrapPickup] = []
var _repair_target: ScrapPickup
var _diversity_target: ScrapPickup
var _cargo_guidance_target: ScrapPickup
var _cargo_blocked_target: ScrapPickup


func populate(beacons: Array[ExtractionBeacon], capacity_level: int, mine_positions: Array[Vector2], required_amber_count: int = 0, required_salvage_value: int = 0, prefer_deep_salvage: bool = false, required_coral_count: int = 0) -> void:
	clear_field()
	if beacons.is_empty():
		return

	var random := RandomNumberGenerator.new()
	random.randomize()
	var shuffled_positions: Array = SPAWN_POSITIONS.duplicate()
	shuffled_positions.shuffle()
	var pickup_count := mini(BASE_PICKUP_COUNT + capacity_level, shuffled_positions.size())
	var candidates: Array[Vector2] = []
	for candidate_value in shuffled_positions:
		candidates.append(candidate_value)
	var spawn_positions := _select_spawn_positions(candidates, pickup_count, mine_positions)
	var guaranteed_amber_positions := _select_farthest_positions(spawn_positions, required_amber_count, beacons)
	var guaranteed_coral_positions := _select_farthest_positions(spawn_positions, required_coral_count, beacons)
	for spawn_position in spawn_positions:
		var distance_to_beacon := _nearest_beacon_distance(spawn_position, beacons)
		var pickup := PICKUP_SCENE.instantiate() as ScrapPickup
		if guaranteed_amber_positions.has(spawn_position):
			pickup.kind = ScrapPickup.Kind.AMBER
		elif guaranteed_coral_positions.has(spawn_position):
			pickup.kind = ScrapPickup.Kind.CORAL
		else:
			pickup.kind = _roll_kind(random, distance_to_beacon)
		pickup.is_contract_target = (
			(required_amber_count > 0 and pickup.kind == ScrapPickup.Kind.AMBER)
			or (required_coral_count > 0 and pickup.kind == ScrapPickup.Kind.CORAL)
		)
		pickup.position = spawn_position
		pickup.collected.connect(_on_pickup_collected)
		add_child(pickup)
		_active_pickups.append(pickup)
	if required_salvage_value > 0:
		_ensure_minimum_salvage_value(required_salvage_value, beacons, prefer_deep_salvage)


func _select_farthest_positions(positions: Array[Vector2], count: int, beacons: Array[ExtractionBeacon]) -> Array[Vector2]:
	var selected: Array[Vector2] = []
	var target_count := mini(count, positions.size())
	while selected.size() < target_count:
		var farthest_position := Vector2.ZERO
		var farthest_distance := -1.0
		var farthest_spacing := -1.0
		for candidate in positions:
			if selected.has(candidate):
				continue
			var distance := _nearest_beacon_distance(candidate, beacons)
			var nearest_selected_distance := INF
			for chosen_position in selected:
				nearest_selected_distance = minf(nearest_selected_distance, candidate.distance_to(chosen_position))
			var is_equally_far := absf(distance - farthest_distance) <= 0.001
			var is_farther := distance > farthest_distance + 0.001
			var is_equally_far_but_spread := is_equally_far and nearest_selected_distance > farthest_spacing
			if is_farther or is_equally_far_but_spread:
				farthest_position = candidate
				farthest_distance = distance
				farthest_spacing = nearest_selected_distance
		if farthest_distance < 0.0:
			break
		selected.append(farthest_position)
	return selected


func _select_spawn_positions(candidates: Array[Vector2], count: int, mine_positions: Array[Vector2]) -> Array[Vector2]:
	var selected: Array[Vector2] = []
	var safe_candidates: Array[Vector2] = []
	for candidate in candidates:
		if _nearest_mine_distance(candidate, mine_positions) >= MIN_MINE_CLEARANCE:
			safe_candidates.append(candidate)
	while not safe_candidates.is_empty() and selected.size() < count:
		var best_candidate_index := 0
		var best_spacing := -1.0
		for candidate_index in safe_candidates.size():
			var candidate_spacing := INF
			for chosen_position in selected:
				candidate_spacing = minf(candidate_spacing, safe_candidates[candidate_index].distance_to(chosen_position))
			if candidate_spacing > best_spacing:
				best_candidate_index = candidate_index
				best_spacing = candidate_spacing
		selected.append(safe_candidates[best_candidate_index])
		safe_candidates.remove_at(best_candidate_index)
	if selected.size() == count:
		return selected

	while selected.size() < count:
		var best_position := Vector2.ZERO
		var best_mine_clearance := -1.0
		var best_pickup_spacing := -1.0
		for candidate in candidates:
			if selected.has(candidate):
				continue
			var mine_clearance := _nearest_mine_distance(candidate, mine_positions)
			var pickup_spacing := INF
			for chosen_position in selected:
				pickup_spacing = minf(pickup_spacing, candidate.distance_to(chosen_position))
			var is_safer := mine_clearance > best_mine_clearance + 0.001
			var is_equally_safe := mine_clearance == best_mine_clearance or absf(mine_clearance - best_mine_clearance) <= 0.001
			var is_equally_safe_but_spread := is_equally_safe and pickup_spacing > best_pickup_spacing
			if is_safer or is_equally_safe_but_spread:
				best_position = candidate
				best_mine_clearance = mine_clearance
				best_pickup_spacing = pickup_spacing
		if best_mine_clearance < 0.0:
			break
		selected.append(best_position)
	return selected


func _nearest_mine_distance(position_to_check: Vector2, mine_positions: Array[Vector2]) -> float:
	var nearest_distance := INF
	for mine_position in mine_positions:
		nearest_distance = minf(nearest_distance, position_to_check.distance_to(mine_position))
	return nearest_distance


func _nearest_beacon_distance(position_to_check: Vector2, beacons: Array[ExtractionBeacon]) -> float:
	var nearest_distance := INF
	for beacon in beacons:
		nearest_distance = minf(nearest_distance, position_to_check.distance_to(beacon.global_position))
	return nearest_distance


func _ensure_minimum_salvage_value(target_value: int, beacons: Array[ExtractionBeacon], prefer_deep: bool) -> void:
	var current_value := 0
	for pickup in _active_pickups:
		current_value += pickup.get_credit_value()
	while current_value < target_value:
		var candidate_index := -1
		var candidate_distance := -1.0 if prefer_deep else INF
		for index in _active_pickups.size():
			var pickup := _active_pickups[index]
			if pickup.kind == ScrapPickup.Kind.CORAL or pickup.kind == ScrapPickup.Kind.REPAIR:
				continue
			var distance := _nearest_beacon_distance(pickup.global_position, beacons)
			var is_better_candidate := distance > candidate_distance if prefer_deep else distance < candidate_distance
			if is_better_candidate:
				candidate_index = index
				candidate_distance = distance
		if candidate_index < 0:
			for index in _active_pickups.size():
				var repair_pickup := _active_pickups[index]
				if repair_pickup.kind != ScrapPickup.Kind.REPAIR:
					continue
				var repair_distance := _nearest_beacon_distance(repair_pickup.global_position, beacons)
				var is_better_repair := repair_distance > candidate_distance if prefer_deep else repair_distance < candidate_distance
				if is_better_repair:
					candidate_index = index
					candidate_distance = repair_distance
		if candidate_index < 0:
			break
		var upgraded_pickup := _active_pickups[candidate_index]
		var previous_value := upgraded_pickup.get_credit_value()
		upgraded_pickup.kind = ScrapPickup.Kind.CORAL
		current_value += upgraded_pickup.get_credit_value() - previous_value


func clear_field() -> void:
	set_repair_target(null)
	set_diversity_target(null)
	set_cargo_guidance_target(null)
	set_cargo_blocked_target(null)
	for pickup in _active_pickups:
		if is_instance_valid(pickup):
			pickup.queue_free()
	_active_pickups.clear()


func consume_pickup(pickup: ScrapPickup) -> void:
	if _repair_target == pickup:
		set_repair_target(null)
	if _diversity_target == pickup:
		set_diversity_target(null)
	if _cargo_guidance_target == pickup:
		set_cargo_guidance_target(null)
	if _cargo_blocked_target == pickup:
		set_cargo_blocked_target(null)
	_active_pickups.erase(pickup)


func set_repair_target(target: ScrapPickup) -> void:
	if is_instance_valid(_repair_target) and _repair_target != target:
		_repair_target.set_repair_target(false)
	_repair_target = target
	if is_instance_valid(_repair_target):
		_repair_target.set_repair_target(true)


func set_diversity_target(target: ScrapPickup) -> void:
	if is_instance_valid(_diversity_target) and _diversity_target != target:
		_diversity_target.set_diversity_target(false)
	_diversity_target = target
	if is_instance_valid(_diversity_target):
		_diversity_target.set_diversity_target(true)


func set_cargo_guidance_target(target: ScrapPickup) -> void:
	if is_instance_valid(_cargo_guidance_target) and _cargo_guidance_target != target:
		_cargo_guidance_target.set_cargo_guidance_target(false)
	_cargo_guidance_target = target
	if is_instance_valid(_cargo_guidance_target):
		_cargo_guidance_target.set_cargo_guidance_target(true)


func set_cargo_blocked_target(target: ScrapPickup) -> void:
	if is_instance_valid(_cargo_blocked_target) and _cargo_blocked_target != target:
		_cargo_blocked_target.set_cargo_blocked_target(false)
	_cargo_blocked_target = target
	if is_instance_valid(_cargo_blocked_target):
		_cargo_blocked_target.set_cargo_blocked_target(true)


func clear_contract_targets() -> void:
	for pickup in _active_pickups:
		if not is_instance_valid(pickup) or not pickup.is_contract_target:
			continue
		pickup.is_contract_target = false
		pickup.queue_redraw()


func retry_nearby_repair_collection(probe: SalvageProbe) -> void:
	for pickup in _active_pickups:
		if not is_instance_valid(pickup) or pickup.is_queued_for_deletion():
			continue
		if pickup.kind != ScrapPickup.Kind.REPAIR:
			continue
		if not pickup.is_player_nearby(probe):
			continue
		pickup.retry_repair_collection(probe)
		return


func active_pickup_count(kind: int = -1) -> int:
	var count := 0
	for pickup in _active_pickups:
		if not is_instance_valid(pickup) or pickup.is_queued_for_deletion():
			continue
		if kind >= 0 and pickup.kind != kind:
			continue
		count += 1
	return count


func active_salvage_count() -> int:
	var count := 0
	for pickup in _active_pickups:
		if not is_instance_valid(pickup) or pickup.is_queued_for_deletion():
			continue
		if pickup.kind < ScrapPickup.Kind.REPAIR:
			count += 1
	return count


func nearest_pickup(kind: int, from_position: Vector2) -> ScrapPickup:
	var nearest: ScrapPickup = null
	var nearest_distance := INF
	for pickup in _active_pickups:
		if not is_instance_valid(pickup) or pickup.is_queued_for_deletion() or pickup.kind != kind:
			continue
		var distance := from_position.distance_squared_to(pickup.global_position)
		if distance < nearest_distance:
			nearest = pickup
			nearest_distance = distance
	return nearest


func nearest_salvage(from_position: Vector2) -> ScrapPickup:
	var nearest: ScrapPickup = null
	var nearest_distance := INF
	for pickup in _active_pickups:
		if not is_instance_valid(pickup) or pickup.is_queued_for_deletion() or pickup.kind >= ScrapPickup.Kind.REPAIR:
			continue
		var distance := from_position.distance_squared_to(pickup.global_position)
		if distance < nearest_distance:
			nearest = pickup
			nearest_distance = distance
	return nearest


func nearest_fitting_salvage(from_position: Vector2, free_cargo_slots: int, required_kind: int = -1) -> ScrapPickup:
	if free_cargo_slots <= 0:
		return null
	var nearest: ScrapPickup
	var nearest_distance := INF
	for pickup in _active_pickups:
		if not is_instance_valid(pickup) or pickup.is_queued_for_deletion():
			continue
		if pickup.kind >= ScrapPickup.Kind.REPAIR or pickup.get_cargo_size() > free_cargo_slots:
			continue
		if required_kind >= 0 and pickup.kind != required_kind:
			continue
		var distance := from_position.distance_squared_to(pickup.global_position)
		if distance < nearest_distance:
			nearest = pickup
			nearest_distance = distance
	return nearest


func active_salvage_value() -> int:
	var value := 0
	for pickup in _active_pickups:
		if not is_instance_valid(pickup) or pickup.is_queued_for_deletion():
			continue
		value += pickup.get_credit_value()
	return value


func _roll_kind(random: RandomNumberGenerator, distance_to_beacon: float) -> int:
	var repair_chance := REPAIR_KIT_SURFACE_CHANCE
	if distance_to_beacon >= 320.0:
		repair_chance = REPAIR_KIT_DEEP_CHANCE
	elif distance_to_beacon >= 180.0:
		repair_chance = REPAIR_KIT_MID_CHANCE
	if random.randf() < repair_chance:
		return ScrapPickup.Kind.REPAIR
	var roll := random.randf()
	var rare_chance := 0.06
	var uncommon_chance := 0.28
	if distance_to_beacon >= 320.0:
		rare_chance = 0.35
		uncommon_chance = 0.45
	elif distance_to_beacon >= 180.0:
		rare_chance = 0.16
		uncommon_chance = 0.38
	if roll < rare_chance:
		return ScrapPickup.Kind.CORAL
	if roll < rare_chance + uncommon_chance:
		return ScrapPickup.Kind.AMBER
	return ScrapPickup.Kind.TURQUOISE


func _on_pickup_collected(pickup: ScrapPickup) -> void:
	pickup_collected.emit(pickup)
