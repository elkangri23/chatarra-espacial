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

var _active_pickups: Array[ScrapPickup] = []


func populate(beacons: Array[ExtractionBeacon], capacity_level: int) -> void:
	clear_field()
	if beacons.is_empty():
		return

	var random := RandomNumberGenerator.new()
	random.randomize()
	var shuffled_positions: Array = SPAWN_POSITIONS.duplicate()
	shuffled_positions.shuffle()
	var pickup_count := mini(BASE_PICKUP_COUNT + capacity_level, shuffled_positions.size())
	for index in pickup_count:
		var spawn_position: Vector2 = shuffled_positions[index]
		var distance_to_beacon := INF
		for beacon in beacons:
			distance_to_beacon = minf(distance_to_beacon, spawn_position.distance_to(beacon.global_position))
		var pickup := PICKUP_SCENE.instantiate() as ScrapPickup
		pickup.kind = _roll_kind(random, distance_to_beacon)
		pickup.position = spawn_position
		pickup.collected.connect(_on_pickup_collected)
		add_child(pickup)
		_active_pickups.append(pickup)


func clear_field() -> void:
	for pickup in _active_pickups:
		if is_instance_valid(pickup):
			pickup.queue_free()
	_active_pickups.clear()


func consume_pickup(pickup: ScrapPickup) -> void:
	_active_pickups.erase(pickup)


func _roll_kind(random: RandomNumberGenerator, distance_to_beacon: float) -> int:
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
