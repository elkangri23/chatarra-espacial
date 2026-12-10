extends Node2D

enum GameState { BASE, EXPEDITION, PAUSED, RESULTS }
enum ContractType { AMBER_HAUL, HIGH_VALUE_HAUL, CLEAN_EXTRACTION }

const SAVE_PATH := "user://chatarra_save.json"
const SFX_COLLECT := preload("res://assets/audio/collect.wav")
const SFX_IMPACT := preload("res://assets/audio/impact.wav")
const SFX_WARNING := preload("res://assets/audio/warning.wav")
const SFX_EXTRACT := preload("res://assets/audio/extract.wav")
const DIRECTION_GLYPHS := ["→", "↘", "↓", "↙", "←", "↖", "↑", "↗"]
const BASE_CAPACITY := 18
const BASE_RUN_TIME := 100.0
const IMPACT_SHAKE_DURATION := 0.22
const IMPACT_INDICATOR_DURATION := 0.65

@onready var player: SalvageProbe = $Player
@onready var player_camera: Camera2D = $Player/Camera2D
@onready var drone: ScrapDrone = $ScrapDrone
@onready var loot_field: LootField = $LootField
@onready var hazard_field: HazardField = $HazardField
@onready var beacons: Array[ExtractionBeacon] = [
	$ExtractionBeacons/BeaconLeft as ExtractionBeacon,
	$ExtractionBeacons/BeaconRight as ExtractionBeacon
]
@onready var title_label: Label = $HUD/Frame/Title
@onready var subtitle_label: Label = $HUD/Frame/Subtitle
@onready var status_label: Label = $HUD/Frame/Status
@onready var controls_label: Label = $HUD/Frame/Controls
@onready var pause_overlay: ColorRect = $HUD/Frame/PauseOverlay
@onready var sfx_player: AudioStreamPlayer = $SfxPlayer

var state := GameState.BASE
var credits := 0
var capacity_level := 0
var engine_level := 0
var battery_level := 0
var armor_level := 0
var best_run_value := 0
var total_expeditions := 0
var successful_extractions := 0
var lost_expeditions := 0
var contract_type := ContractType.AMBER_HAUL
var best_runs: Array[int] = []

var cargo_slots := 0
var cargo_value := 0
var salvaged_by_kind: Array[int] = [0, 0, 0]
var hull := 3
var remaining_time := BASE_RUN_TIME
var elapsed_time := 0.0
var invulnerability_time := 0.0
var damage_indicator_remaining := 0.0
var damage_source_direction := Vector2.UP
var drone_active := false
var drone_warning_sent := false
var low_time_warning_sent := false
var toast := ""
var toast_time := 0.0
var result_message := ""
var particles: Array[Dictionary] = []
var visual_random := RandomNumberGenerator.new()
var camera_shake_remaining := 0.0
var camera_shake_strength := 0.0


func _ready() -> void:
	_configure_pause_modes()
	GameInputBindings.configure_defaults()
	visual_random.randomize()
	_load_progress()
	_apply_upgrades()
	drone.windup_started.connect(_on_drone_windup_started)
	drone.player_hit.connect(_on_drone_player_hit)
	loot_field.pickup_collected.connect(_on_pickup_collected)
	hazard_field.mine_triggered.connect(_on_mine_triggered)
	_refresh_hud()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and state == GameState.EXPEDITION:
		_pause_expedition()


func _process(delta: float) -> void:
	var previous_toast_time := toast_time
	if toast_time > 0.0 and state != GameState.PAUSED:
		toast_time = maxf(0.0, toast_time - delta)
	if state == GameState.EXPEDITION:
		remaining_time -= delta
		elapsed_time += delta
		invulnerability_time = maxf(0.0, invulnerability_time - delta)
		damage_indicator_remaining = maxf(0.0, damage_indicator_remaining - delta)
		_update_particles(delta)
		var flashing := invulnerability_time > 0.0 and int(invulnerability_time * 12.0) % 2 == 0
		player.modulate = Color(1.0, 0.42, 0.36, 0.82) if flashing else Color.WHITE
		if remaining_time <= 0.0:
			_finish_expedition(false, "TIEMPO AGOTADO · BOTÍN PERDIDO")
			return
		if remaining_time <= 20.0 and not low_time_warning_sent:
			low_time_warning_sent = true
			_set_toast("TIEMPO CRÍTICO · QUEDAN 20 SEGUNDOS")
			_play_sfx(SFX_WARNING)

		if elapsed_time >= 28.0 and not drone_warning_sent:
			drone_warning_sent = true
			_set_toast("RADAR · SEÑAL HOSTIL DETECTADA")
			_play_sfx(SFX_WARNING)
		if elapsed_time >= 36.0 and not drone_active:
			drone_active = true
			drone.activate(player)
			_set_toast("ALERTA · DRON DE CHATARRA ENTRANTE")
			_play_sfx(SFX_WARNING)
		if state != GameState.EXPEDITION:
			return

	if state == GameState.EXPEDITION:
		_update_camera_shake(delta)
	if toast_time <= 0.0:
		toast = ""
	if state == GameState.EXPEDITION or previous_toast_time != toast_time:
		_refresh_hud()
	if state == GameState.EXPEDITION:
		queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if state == GameState.BASE:
		if event.is_action_pressed("game_start") or event.is_action_pressed("game_confirm"):
			_start_expedition()
		elif event.is_action_pressed("game_buy_capacity"):
			_buy_upgrade("capacity")
		elif event.is_action_pressed("game_buy_engine"):
			_buy_upgrade("engine")
		elif event.is_action_pressed("game_buy_battery"):
			_buy_upgrade("battery")
		elif event.is_action_pressed("game_buy_armor"):
			_buy_upgrade("armor")
	elif state == GameState.EXPEDITION:
		if event.is_action_pressed("game_extract"):
			_try_extract()
		elif event.is_action_pressed("game_pause"):
			_pause_expedition()
	elif state == GameState.PAUSED:
		if event.is_action_pressed("game_confirm") or event.is_action_pressed("game_start") or event.is_action_pressed("game_pause"):
			_resume_expedition()
	elif state == GameState.RESULTS:
		if event.is_action_pressed("game_confirm") or event.is_action_pressed("game_start"):
			_return_to_base()


func _configure_pause_modes() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	$HUD.process_mode = Node.PROCESS_MODE_ALWAYS
	var world_nodes: Array[Node] = [
		$SfxPlayer, $SpaceField, player, $RoomBounds, $DebrisField,
		drone, $ExtractionBeacons, loot_field, hazard_field
	]
	for world_node in world_nodes:
		world_node.process_mode = Node.PROCESS_MODE_PAUSABLE


func _pause_expedition() -> void:
	state = GameState.PAUSED
	player.controls_enabled = false
	player.velocity = Vector2.ZERO
	player.modulate = Color.WHITE
	player_camera.offset = Vector2.ZERO
	camera_shake_remaining = 0.0
	drone.set_simulation_enabled(false)
	get_tree().paused = true
	_refresh_hud()
	queue_redraw()


func _resume_expedition() -> void:
	state = GameState.EXPEDITION
	player.controls_enabled = true
	drone.set_simulation_enabled(drone_active)
	get_tree().paused = false
	_refresh_hud()
	queue_redraw()


func _return_to_base() -> void:
	state = GameState.BASE
	player.global_position = beacons[0].global_position
	player.velocity = Vector2.ZERO
	_refresh_hud()


func _start_expedition() -> void:
	state = GameState.EXPEDITION
	cargo_slots = 0
	cargo_value = 0
	salvaged_by_kind = [0, 0, 0]
	hull = _max_hull()
	elapsed_time = 0.0
	remaining_time = BASE_RUN_TIME + battery_level * 20.0
	invulnerability_time = 0.0
	damage_indicator_remaining = 0.0
	drone_active = false
	drone_warning_sent = false
	low_time_warning_sent = false
	drone.reset()
	player.global_position = beacons[0].global_position
	player.reset_boost()
	hazard_field.reset_for_expedition(beacons)
	player.velocity = Vector2.ZERO
	player.controls_enabled = true
	player.modulate = Color.WHITE
	player_camera.offset = Vector2.ZERO
	camera_shake_remaining = 0.0
	_clear_loot()
	particles.clear()
	var random := RandomNumberGenerator.new()
	random.randomize()
	contract_type = random.randi_range(0, 2)
	loot_field.populate(beacons, capacity_level)
	_refresh_hud()
	queue_redraw()


func _on_pickup_collected(pickup: ScrapPickup) -> void:
	if state != GameState.EXPEDITION or not is_instance_valid(pickup):
		return
	var kind := clampi(pickup.kind, ScrapPickup.Kind.TURQUOISE, ScrapPickup.Kind.CORAL)
	if cargo_slots + pickup.get_cargo_size() > _cargo_capacity():
		_set_toast("BODEGA LLENA · VUELVE A UN EXTRACTOR")
		_refresh_hud()
		return
	loot_field.consume_pickup(pickup)
	cargo_slots += pickup.get_cargo_size()
	cargo_value += pickup.get_credit_value()
	salvaged_by_kind[kind] += 1
	_set_toast("CHATARRA RECUPERADA  +%d CRÉDITOS" % pickup.get_credit_value())
	_spawn_burst(pickup.global_position, pickup.get_salvage_color(), 8)
	_play_sfx(SFX_COLLECT)
	pickup.queue_free()
	_refresh_hud()
	queue_redraw()


func _clear_loot() -> void:
	loot_field.clear_field()


func _on_mine_triggered(mine: MineHazard) -> void:
	if state != GameState.EXPEDITION:
		return
	_damage_player(player.global_position - mine.global_position)


func _damage_player(direction: Vector2) -> void:
	if invulnerability_time > 0.0:
		return
	hull -= 1
	invulnerability_time = 1.3
	damage_source_direction = -direction.normalized() if direction.length_squared() > 0.0 else Vector2.UP
	damage_indicator_remaining = IMPACT_INDICATOR_DURATION
	player.velocity += direction.normalized() * 260.0
	_set_toast("IMPACTO · CASCO %d/%d" % [hull, _max_hull()])
	_start_camera_shake(6.5)
	_spawn_burst(player.global_position, Color("f08268"), 14)
	_play_sfx(SFX_IMPACT)
	if hull <= 0:
		_finish_expedition(false, "SONDA DESTRUIDA · BOTÍN PERDIDO")


func _on_drone_windup_started(intercepting: bool) -> void:
	if state != GameState.EXPEDITION:
		return
	var warning := "DRON TE ANTICIPA · CAMBIA DE RUMBO" if intercepting else "DRON FIJA TU POSICIÓN · ESQUIVA"
	_set_toast(warning)
	_play_sfx(SFX_WARNING)


func _on_drone_player_hit(direction: Vector2) -> void:
	if state == GameState.EXPEDITION:
		_damage_player(direction)


func _start_camera_shake(strength: float) -> void:
	camera_shake_remaining = IMPACT_SHAKE_DURATION
	camera_shake_strength = strength


func _update_camera_shake(delta: float) -> void:
	camera_shake_remaining = maxf(0.0, camera_shake_remaining - delta)
	if camera_shake_remaining <= 0.0:
		player_camera.offset = Vector2.ZERO
		return
	var intensity := camera_shake_strength * camera_shake_remaining / IMPACT_SHAKE_DURATION
	player_camera.offset = Vector2(
		visual_random.randf_range(-intensity, intensity),
		visual_random.randf_range(-intensity, intensity)
	)


func _try_extract() -> void:
	for beacon in beacons:
		if beacon.is_player_in_range(player):
			_finish_expedition(true, "EXTRACCIÓN COMPLETADA")
			return
	_set_toast("ACÉRCATE A UN EXTRACTOR PARA ASEGURAR EL BOTÍN")


func _finish_expedition(success: bool, message: String) -> void:
	state = GameState.RESULTS
	player.controls_enabled = false
	player.modulate = Color.WHITE
	player_camera.offset = Vector2.ZERO
	camera_shake_remaining = 0.0
	damage_indicator_remaining = 0.0
	drone.reset()
	_clear_loot()
	total_expeditions += 1
	var salvage_report := "PIEZAS: %d TURQUESA · %d ÁMBAR · %d CORAL" % [salvaged_by_kind[0], salvaged_by_kind[1], salvaged_by_kind[2]]
	var run_report := "CASCO %d/%d · CARGA %d/%d · DURACIÓN %s · RESTANTE %s" % [hull, _max_hull(), cargo_slots, _cargo_capacity(), _format_time(elapsed_time), _format_time(remaining_time)]
	if success:
		_play_sfx(SFX_EXTRACT)
		var contract_bonus := _contract_reward() if _contract_is_complete() else 0
		var contract_report := _contract_result_report(true, contract_bonus)
		var secured_value := cargo_value + contract_bonus
		credits += secured_value
		best_run_value = maxi(best_run_value, secured_value)
		var run_rank := _record_best_run(secured_value)
		successful_extractions += 1
		var rank_report := ""
		if run_rank == 1:
			rank_report = " · NUEVO TOP 1"
		elif run_rank > 1:
			rank_report = " · TOP %d" % run_rank
		result_message = "%s · +%d CR.%s\n%s\n%s\n%s" % [message, secured_value, rank_report, salvage_report, contract_report, run_report]
		if not _save_progress():
			result_message += "\nNo se pudo guardar el progreso."
	else:
		lost_expeditions += 1
		var contract_report := _contract_result_report(false, 0)
		result_message = "%s · PERDISTE %d CR.\n%s\n%s\n%s" % [message, cargo_value, salvage_report, contract_report, run_report]
		if not _save_progress():
			result_message += "\nNo se pudo guardar el progreso."
	_refresh_hud()
	queue_redraw()


func _buy_upgrade(upgrade: String) -> void:
	var level := 0
	var cost := 0
	match upgrade:
		"capacity":
			level = capacity_level
			cost = 25 + capacity_level * 20
		"engine":
			level = engine_level
			cost = 35 + engine_level * 25
		"battery":
			level = battery_level
			cost = 30 + battery_level * 20
		"armor":
			level = armor_level
			cost = 40 + armor_level * 30
	if level >= 2:
		_set_toast("MEJORA AL MÁXIMO")
	elif credits < cost:
		_set_toast("FALTAN CRÉDITOS · NECESITAS %d" % cost)
	else:
		credits -= cost
		_adjust_upgrade_level(upgrade, 1)
		_apply_upgrades()
		if _save_progress():
			_set_toast("MEJORA INSTALADA")
			_play_sfx(SFX_COLLECT)
		else:
			credits += cost
			_adjust_upgrade_level(upgrade, -1)
			_apply_upgrades()
			_set_toast("MEJORA CANCELADA · ERROR AL GUARDAR")
	_refresh_hud()


func _adjust_upgrade_level(upgrade: String, amount: int) -> void:
	match upgrade:
		"capacity": capacity_level += amount
		"engine": engine_level += amount
		"battery": battery_level += amount
		"armor": armor_level += amount


func _cargo_capacity() -> int:
	return BASE_CAPACITY + capacity_level * 6


func _max_hull() -> int:
	return 3 + armor_level


func _contract_is_complete() -> bool:
	match contract_type:
		ContractType.AMBER_HAUL:
			return salvaged_by_kind[1] >= 2
		ContractType.HIGH_VALUE_HAUL:
			return cargo_value >= 60
		ContractType.CLEAN_EXTRACTION:
			return hull == _max_hull() and cargo_value >= 30
	return false


func _record_best_run(value: int) -> int:
	if value <= 0:
		return 0
	var insert_at := 0
	while insert_at < best_runs.size() and best_runs[insert_at] >= value:
		insert_at += 1
	best_runs.insert(insert_at, value)
	if best_runs.size() > 3:
		best_runs.resize(3)
	return insert_at + 1 if insert_at < 3 else 0


func _best_runs_text() -> String:
	if best_runs.is_empty():
		return "TOP BOTINES · —"
	var values := ""
	for index in best_runs.size():
		if index > 0:
			values += " · "
		values += str(best_runs[index])
	return "TOP BOTINES · %s CR." % values


func _contract_reward() -> int:
	match contract_type:
		ContractType.AMBER_HAUL:
			return 20
		ContractType.HIGH_VALUE_HAUL:
			return 18
		ContractType.CLEAN_EXTRACTION:
			return 18
	return 0


func _contract_result_report(success: bool, reward: int) -> String:
	var objective := ""
	match contract_type:
		ContractType.AMBER_HAUL:
			objective = "ÁMBAR %d/2" % mini(salvaged_by_kind[ScrapPickup.Kind.AMBER], 2)
		ContractType.HIGH_VALUE_HAUL:
			objective = "CARGA %d/60 CR." % mini(cargo_value, 60)
		ContractType.CLEAN_EXTRACTION:
			objective = "CASCO %d/%d · CARGA %d/30 CR." % [hull, _max_hull(), mini(cargo_value, 30)]
	if objective.is_empty():
		return "CONTRATO SIN DATOS"
	if not success:
		return "CONTRATO %s · NO ASEGURADO" % objective
	if reward > 0:
		return "CONTRATO %s · CUMPLIDO +%d CR." % [objective, reward]
	return "CONTRATO %s · INCOMPLETO" % objective


func _contract_progress_text() -> String:
	match contract_type:
		ContractType.AMBER_HAUL:
			return "OBJETIVO: ÁMBAR %d/2 · PREMIO 20 CR." % mini(salvaged_by_kind[1], 2)
		ContractType.HIGH_VALUE_HAUL:
			return "OBJETIVO: CARGA %d/60 CR. · PREMIO 18 CR." % mini(cargo_value, 60)
		ContractType.CLEAN_EXTRACTION:
			return "OBJETIVO: CASCO %d/%d + CARGA %d/30 CR. · PREMIO 18 CR." % [hull, _max_hull(), mini(cargo_value, 30)]
	return ""


func _apply_upgrades() -> void:
	player.max_speed = 270.0 + engine_level * 45.0
	player.acceleration = 720.0 + engine_level * 110.0


func _set_toast(message: String) -> void:
	toast = message
	toast_time = 2.4


func _spawn_burst(origin: Vector2, color: Color, count: int) -> void:
	for index in count:
		var angle := visual_random.randf_range(0.0, TAU)
		var speed := visual_random.randf_range(35.0, 115.0)
		var lifetime := visual_random.randf_range(0.18, 0.42)
		particles.append({
			"position": origin,
			"velocity": Vector2.from_angle(angle) * speed,
			"color": color,
			"life": lifetime,
			"max_life": lifetime
		})
	queue_redraw()


func _update_particles(delta: float) -> void:
	for index in range(particles.size() - 1, -1, -1):
		var particle: Dictionary = particles[index]
		var particle_position: Vector2 = particle["position"]
		var particle_velocity: Vector2 = particle["velocity"]
		particle["position"] = particle_position + particle_velocity * delta
		particle["velocity"] = particle_velocity.move_toward(Vector2.ZERO, 210.0 * delta)
		particle["life"] = float(particle["life"]) - delta
		if float(particle["life"]) <= 0.0:
			particles.remove_at(index)


func _play_sfx(stream: AudioStream) -> void:
	sfx_player.stream = stream
	sfx_player.play()


func _refresh_hud() -> void:
	title_label.text = "CHATARRA ESPACIAL"
	status_label.add_theme_color_override("font_color", Color("77d8d0"))
	pause_overlay.visible = state == GameState.PAUSED
	match state:
		GameState.BASE:
			subtitle_label.text = "BASE DE OPERACIONES  /  SONDA %02d" % (1 + engine_level)
			status_label.text = "●  CRÉDITOS  %d\nMEJOR BOTÍN  %d\nSALIDAS %d · EXTRACCIONES %d\n%s" % [credits, best_run_value, total_expeditions, successful_extractions, _best_runs_text()]
			controls_label.text = "[ENTER / A] INICIAR EXPEDICIÓN\n[1 / X] BODEGA +6 · NIV %d/2 · %s   [2 / Y] MOTOR +45 · NIV %d/2 · %s\n[3 / B] BATERÍA +20 s · NIV %d/2 · %s   [4 / LB] BLINDAJE +1 · NIV %d/2 · %s\n%s" % [capacity_level, _upgrade_price(capacity_level, 25, 20), engine_level, _upgrade_price(engine_level, 35, 25), battery_level, _upgrade_price(battery_level, 30, 20), armor_level, _upgrade_price(armor_level, 40, 30), toast if toast_time > 0.0 else ""]
		GameState.EXPEDITION:
			subtitle_label.text = _beacon_guidance()
			var time_display := _format_time(remaining_time)
			if remaining_time <= 20.0:
				time_display = "⚠  " + time_display
			var hull_display := "CASCO  %d/%d" % [hull, _max_hull()]
			if hull == 1:
				hull_display += "  ·  CRÍTICO"
			status_label.text = "⏱  %s\nCARGA  %d/%d  ·  %s" % [time_display, cargo_slots, _cargo_capacity(), hull_display]
			if remaining_time <= 20.0 or hull <= 1:
				status_label.add_theme_color_override("font_color", Color("f08268"))
			var nearest_mine := hazard_field.nearest_mine_to(player.global_position)
			if nearest_mine != null:
				var mine_distance := player.global_position.distance_to(nearest_mine.global_position)
				if mine_distance <= 150.0:
					status_label.text += "\n⚠ MINA %d u. %s" % [roundi(mine_distance), _direction_glyph(nearest_mine.global_position)]
					status_label.add_theme_color_override("font_color", Color("f08268"))
			var boost_status := "LISTO" if player.boost_cooldown_remaining <= 0.0 else "%0.1f s" % player.boost_cooldown_remaining
			controls_label.text = "WASD / FLECHAS / STICK: MOVER    E / A: EXTRAER    ESC / START: PAUSA\nESPACIO / RB: IMPULSO %s\nCHATARRA: ● TURQUESA 5/1 · ◆ ÁMBAR 12/2 · ▲ CORAL 28/3\n%s\nA BORDO: %d cr.     ·     %s" % [boost_status, _contract_progress_text(), cargo_value, toast if toast_time > 0.0 else "MINAS Y DRON DAÑAN EL CASCO"]
		GameState.PAUSED:
			subtitle_label.text = "EXPEDICIÓN EN PAUSA"
			status_label.text = "⏸  %s\nCARGA  %d/%d  ·  CASCO  %d/%d" % [_format_time(remaining_time), cargo_slots, _cargo_capacity(), hull, _max_hull()]
			controls_label.text = "[ESC / ENTER / START / A] REANUDAR EXPEDICIÓN"
		GameState.RESULTS:
			title_label.text = "RESULTADO DE EXPEDICIÓN"
			subtitle_label.text = "SALIDAS %d · EXTRAÍDAS %d · PERDIDAS %d" % [total_expeditions, successful_extractions, lost_expeditions]
			status_label.text = "●  SALDO  %d CR.\nMEJOR BOTÍN  %d CR.\nEXTRACCIONES %d" % [credits, best_run_value, successful_extractions]
			controls_label.text = "%s\n[ENTER / A] VOLVER A LA BASE" % result_message


func _upgrade_price(level: int, first_cost: int, cost_step: int) -> String:
	if level >= 2:
		return "MAX"
	return "%d cr." % (first_cost + level * cost_step)


func _beacon_guidance() -> String:
	var target := beacons[0].global_position
	var distance := player.global_position.distance_to(target)
	for beacon in beacons:
		var candidate_distance := player.global_position.distance_to(beacon.global_position)
		if candidate_distance < distance:
			target = beacon.global_position
			distance = candidate_distance
	if distance <= beacons[0].interaction_radius:
		return "BALIZA ALCANZADA · PULSA E PARA EXTRAER" if cargo_value > 0 else "BALIZA AQUÍ · AÚN NO LLEVAS CARGA"
	var direction := _direction_glyph(target)
	if cargo_value > 0:
		return "ASEGURA %d CR. · BALIZA %d u. %s" % [cargo_value, roundi(distance), direction]
	var zone_label := "SUPERFICIAL · PIEZAS COMUNES"
	if distance >= 320.0:
		zone_label = "PROFUNDA · MÁS CHATARRA RARA"
	elif distance >= 180.0:
		zone_label = "INTERMEDIA · BOTÍN MIXTO"
	return "%s · BALIZA %d u. %s" % [zone_label, roundi(distance), direction]


func _direction_glyph(target: Vector2) -> String:
	var direction := target - player.global_position
	var octant := roundi(direction.angle() / (PI / 4.0))
	if octant < 0:
		octant += DIRECTION_GLYPHS.size()
	return DIRECTION_GLYPHS[octant]


func _format_time(seconds: float) -> String:
	var total_seconds := maxi(0, ceili(seconds))
	return "%02d:%02d" % [floori(total_seconds / 60.0), total_seconds % 60]


func _load_progress() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var data: Variant = JSON.parse_string(file.get_as_text())
	if not data is Dictionary:
		return
	credits = maxi(0, int(data.get("credits", 0)))
	capacity_level = clampi(int(data.get("capacity_level", 0)), 0, 2)
	engine_level = clampi(int(data.get("engine_level", 0)), 0, 2)
	battery_level = clampi(int(data.get("battery_level", 0)), 0, 2)
	armor_level = clampi(int(data.get("armor_level", 0)), 0, 2)
	best_run_value = maxi(0, int(data.get("best_run_value", 0)))
	total_expeditions = maxi(0, int(data.get("total_expeditions", 0)))
	successful_extractions = maxi(0, int(data.get("successful_extractions", 0)))
	lost_expeditions = maxi(0, int(data.get("lost_expeditions", 0)))
	var saved_best_runs: Variant = data.get("best_runs", [])
	if saved_best_runs is Array:
		for value in saved_best_runs:
			if value is int or value is float:
				_record_best_run(maxi(0, int(value)))
	if best_run_value > 0 and (best_runs.is_empty() or best_runs[0] < best_run_value):
		_record_best_run(best_run_value)


func _save_progress() -> bool:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return false
	var serialized := JSON.stringify({
		"credits": credits,
		"capacity_level": capacity_level,
		"engine_level": engine_level,
		"battery_level": battery_level,
		"armor_level": armor_level,
		"best_run_value": best_run_value,
		"total_expeditions": total_expeditions,
		"successful_extractions": successful_extractions,
		"lost_expeditions": lost_expeditions,
		"best_runs": best_runs
	})
	if not file.store_string(serialized):
		return false
	file.flush()
	return file.get_error() == OK


func _draw() -> void:
	if state != GameState.EXPEDITION and state != GameState.PAUSED:
		return
	for particle in particles:
		var life_ratio := float(particle["life"]) / float(particle["max_life"])
		var color: Color = particle["color"]
		color.a *= life_ratio
		draw_circle(particle["position"], 2.6 * life_ratio, color)
	if damage_indicator_remaining > 0.0 and state == GameState.EXPEDITION:
		var indicator_center := player.global_position + damage_source_direction * 38.0
		var perpendicular := Vector2(-damage_source_direction.y, damage_source_direction.x)
		var points := PackedVector2Array([
			indicator_center + damage_source_direction * 10.0,
			indicator_center - damage_source_direction * 7.0 + perpendicular * 6.0,
			indicator_center - damage_source_direction * 7.0 - perpendicular * 6.0
		])
		var fade := damage_indicator_remaining / IMPACT_INDICATOR_DURATION
		draw_colored_polygon(points, Color(0.94, 0.25, 0.2, fade))
