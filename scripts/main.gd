extends Node2D

enum GameState { BASE, EXPEDITION, PAUSED, RESULTS }
enum ContractType { AMBER_HAUL, HIGH_VALUE_HAUL, CLEAN_EXTRACTION, FAST_EXTRACTION, CORAL_HAUL }

const SAVE_PATH := "user://chatarra_save.json"
const SAVE_TEMP_PATH := "user://chatarra_save.tmp"
const SAVE_BACKUP_PATH := "user://chatarra_save.bak"
const CONTRACT_AMBER_TARGET := 2
const CONTRACT_CORAL_TARGET := 1
const CONTRACTS_PER_CYCLE := 5
const CONTRACT_OFFERS_VISIBLE := 3
const CONTRACT_HAUL_TARGET := 60
const CONTRACT_CLEAN_TARGET := 30
const CONTRACT_FAST_CARGO_TARGET := 30
const CONTRACT_FAST_TIME_TARGET := 55.0
const CONTRACT_FAST_WARNING_LEAD := 10.0
const CONTRACT_AMBER_REWARD := 20
const CONTRACT_CORAL_REWARD := 24
const CONTRACT_STANDARD_REWARD := 18
const CONTRACT_FAST_REWARD := 28
const CONTRACT_CYCLE_REWARD := 35
const SALVAGE_DIVERSITY_REWARD := 12
const ABANDON_CONFIRMATION_TEXT := "PULSA B / RETROCESO DE NUEVO PARA ABANDONAR"
const MIN_WINDOW_SIZE := Vector2i(1024, 576)
const BASE_SOUND_VOLUME_DB := -8.0
const CONTRACT_SHORT_LABELS := ["ÁMB", "CARGA", "LIMPIO", "RÁPIDO", "CORAL"]
const SFX_COLLECT := preload("res://assets/audio/collect.wav")
const SFX_IMPACT := preload("res://assets/audio/impact.wav")
const SFX_WARNING := preload("res://assets/audio/warning.wav")
const SFX_EXTRACT := preload("res://assets/audio/extract.wav")
const DIRECTION_GLYPHS := ["→", "↘", "↓", "↙", "←", "↖", "↑", "↗"]
const BASE_CAPACITY := 18
const BASE_RUN_TIME := 100.0
const MINE_WARNING_DISTANCE := 250.0
const MINE_CRITICAL_DISTANCE := 150.0
const DRONE_RADAR_WARNING_TIME := 28.0
const DRONE_ENTRY_TIME := 36.0
const IMPACT_SHAKE_DURATION := 0.22
const IMPACT_INDICATOR_DURATION := 0.65
const BOOST_EVASION_DURATION := 0.28
const TOAST_PRIORITY_INFO := 0
const TOAST_PRIORITY_BRIEFING := 1
const TOAST_PRIORITY_CONTRACT := 2
const TOAST_PRIORITY_ALERT := 3
const TOAST_PRIORITY_CRITICAL := 4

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
@onready var status_panel: ColorRect = $HUD/Frame/StatusPanel
@onready var status_label: Label = $HUD/Frame/Status
@onready var controls_panel: ColorRect = $HUD/Frame/ControlsPanel
@onready var controls_label: Label = $HUD/Frame/Controls
@onready var pause_overlay: ColorRect = $HUD/Frame/PauseOverlay
@onready var pause_label: Label = $HUD/Frame/PauseOverlay/PauseLabel
@onready var sfx_player: AudioStreamPlayer = $SfxPlayer

var state := GameState.BASE
var credits := 0
var capacity_level := 0
var engine_level := 0
var battery_level := 0
var armor_level := 0
var scanner_level := 0
var capacitor_level := 0
var best_run_value := 0
var total_expeditions := 0
var successful_extractions := 0
var lost_expeditions := 0
var abandoned_expeditions := 0
var total_lost_cargo_value := 0
var total_impacts_taken := 0
var total_mine_impacts_taken := 0
var total_drone_impacts_taken := 0
var total_unclassified_impacts_taken := 0
var total_successful_evasions := 0
var contract_bonuses_collected := 0
var completed_contract_cycles := 0
var current_extraction_streak := 0
var best_extraction_streak := 0
var contract_type := ContractType.AMBER_HAUL
var last_contract_type := -1
var contract_deck: Array[int] = []
var selected_contract_offer_index := 0
var secured_contracts_this_cycle: Array[int] = []
var best_runs: Array[int] = []
var fastest_extraction_time := 0.0
var best_salvage_rate_per_minute := 0

var cargo_slots := 0
var cargo_value := 0
var cargo_warning_sent := false
var salvaged_by_kind: Array[int] = [0, 0, 0]
var collected_salvage_by_kind: Array[int] = [0, 0, 0]
var repair_kits_used := 0
var total_repair_kits_used := 0
var hull := 3
var damage_taken_this_run := 0
var mine_impacts_this_run := 0
var drone_impacts_this_run := 0
var successful_evasions_this_run := 0
var remaining_time := BASE_RUN_TIME
var elapsed_time := 0.0
var invulnerability_time := 0.0
var boost_evasion_remaining := 0.0
var damage_indicator_remaining := 0.0
var damage_source_direction := Vector2.UP
var mine_warning_levels: Dictionary = {}
var drone_active := false
var drone_warning_sent := false
var low_time_warning_sent := false
var final_time_warning_sent := false
var contract_completion_notified := false
var salvage_diversity_notified := false
var fast_contract_warning_sent := false
var fast_contract_failure_notified := false
var camera_shake_enabled := true
var sound_effects_enabled := true
var sound_volume_percent := 100
var fullscreen_enabled := false
var toast := ""
var toast_time := 0.0
var toast_priority := TOAST_PRIORITY_INFO
var abandon_confirmation_pending := false
var abandon_confirmation_remaining := 0.0
var sfx_priority := TOAST_PRIORITY_INFO
var result_message := ""
var particles: Array[Dictionary] = []
var visual_random := RandomNumberGenerator.new()
var camera_shake_remaining := 0.0
var camera_shake_strength := 0.0


func _ready() -> void:
	get_window().min_size = MIN_WINDOW_SIZE
	_configure_pause_modes()
	GameInputBindings.configure_defaults()
	visual_random.randomize()
	_load_progress()
	var starts_new_contract_cycle := contract_deck.is_empty()
	var contract_deck_random := RandomNumberGenerator.new()
	contract_deck_random.randomize()
	_ensure_contract_deck(contract_deck_random)
	if starts_new_contract_cycle:
		secured_contracts_this_cycle.clear()
		selected_contract_offer_index = 0
	selected_contract_offer_index = clampi(selected_contract_offer_index, 0, _contract_offer_count() - 1)
	_apply_upgrades()
	player.set_sound_enabled(sound_effects_enabled)
	_apply_sound_volume()
	drone.windup_started.connect(_on_drone_windup_started)
	drone.player_hit.connect(_on_drone_player_hit)
	drone.attack_missed.connect(_on_drone_attack_missed)
	player.boost_started.connect(_on_player_boost_started)
	player.boost_ready.connect(_on_player_boost_ready)
	loot_field.pickup_collected.connect(_on_pickup_collected)
	hazard_field.mine_triggered.connect(_on_mine_triggered)
	for beacon in beacons:
		beacon.player_entered_range.connect(_on_beacon_entered_range)
	_refresh_hud()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and state == GameState.EXPEDITION:
		_pause_expedition()


func _process(delta: float) -> void:
	var previous_toast_time := toast_time
	var abandon_countdown_changed := false
	if abandon_confirmation_pending:
		var previous_abandon_countdown := ceili(abandon_confirmation_remaining)
		abandon_confirmation_remaining = maxf(0.0, abandon_confirmation_remaining - delta)
		if abandon_confirmation_remaining <= 0.0:
			_cancel_abandon_confirmation()
		else:
			abandon_countdown_changed = ceili(abandon_confirmation_remaining) != previous_abandon_countdown
	if toast_time > 0.0 and state != GameState.PAUSED:
		toast_time = maxf(0.0, toast_time - delta)
	if state == GameState.EXPEDITION:
		remaining_time -= delta
		elapsed_time += delta
		invulnerability_time = maxf(0.0, invulnerability_time - delta)
		boost_evasion_remaining = maxf(0.0, boost_evasion_remaining - delta)
		damage_indicator_remaining = maxf(0.0, damage_indicator_remaining - delta)
		_update_particles(delta)
		var flashing := invulnerability_time > 0.0 and int(invulnerability_time * 12.0) % 2 == 0
		if boost_evasion_remaining > 0.0:
			player.modulate = Color(0.47, 0.9, 0.83, 0.82)
		elif flashing:
			player.modulate = Color(1.0, 0.42, 0.36, 0.82)
		elif hull == 1:
			var critical_pulse := (sin(elapsed_time * 5.0) + 1.0) * 0.5
			player.modulate = Color(1.0, lerpf(0.62, 0.78, critical_pulse), lerpf(0.55, 0.7, critical_pulse))
		else:
			player.modulate = Color.WHITE
		if remaining_time <= 0.0:
			_finish_expedition(false, "TIEMPO AGOTADO")
			return
		var contract_complete_now := _contract_is_complete()
		var salvage_diversity_complete_now := _salvage_diversity_bonus() > 0
		if contract_complete_now and not contract_completion_notified:
			contract_completion_notified = true
			var completion_message := "CONTRATO CUMPLIDO · +%d CR. AL EXTRAER" % _contract_reward()
			if salvage_diversity_complete_now and not salvage_diversity_notified:
				salvage_diversity_notified = true
				completion_message += " · MUESTRA +%d CR." % SALVAGE_DIVERSITY_REWARD
			_set_toast(completion_message, TOAST_PRIORITY_CONTRACT)
			_play_sfx(SFX_COLLECT, 1.45, TOAST_PRIORITY_CONTRACT)
		elif not contract_complete_now and contract_completion_notified:
			contract_completion_notified = false
			if contract_type == ContractType.CLEAN_EXTRACTION:
				_set_toast("CONTRATO LIMPIO EN RIESGO · CASCO DAÑADO", TOAST_PRIORITY_CONTRACT)
		if salvage_diversity_complete_now and not salvage_diversity_notified:
			salvage_diversity_notified = true
			_set_toast("MUESTRA COMPLETA · EXTRAER PARA COBRAR +%d CR." % SALVAGE_DIVERSITY_REWARD, TOAST_PRIORITY_CONTRACT)
			_play_sfx(SFX_COLLECT, 1.35, TOAST_PRIORITY_CONTRACT)
		if contract_type == ContractType.FAST_EXTRACTION and elapsed_time > CONTRACT_FAST_TIME_TARGET and not fast_contract_failure_notified:
			fast_contract_failure_notified = true
			_set_toast("CONTRATO RÁPIDO FALLIDO · PLAZO SUPERADO", TOAST_PRIORITY_ALERT)
			_play_sfx(SFX_WARNING, 1.0, TOAST_PRIORITY_ALERT)
		if contract_type == ContractType.FAST_EXTRACTION and not fast_contract_warning_sent and elapsed_time >= CONTRACT_FAST_TIME_TARGET - CONTRACT_FAST_WARNING_LEAD and elapsed_time <= CONTRACT_FAST_TIME_TARGET:
			fast_contract_warning_sent = true
			_set_toast("CONTRATO RÁPIDO · QUEDAN 10 S PARA EXTRAER", TOAST_PRIORITY_ALERT)
			_play_sfx(SFX_WARNING, 1.0, TOAST_PRIORITY_ALERT)
		if remaining_time <= 20.0 and not low_time_warning_sent:
			low_time_warning_sent = true
			_set_toast("TIEMPO CRÍTICO · QUEDAN 20 SEGUNDOS", TOAST_PRIORITY_CRITICAL)
			_play_sfx(SFX_WARNING, 1.0, TOAST_PRIORITY_CRITICAL)
		if remaining_time <= 5.0 and not final_time_warning_sent:
			final_time_warning_sent = true
			_set_toast("ÚLTIMOS 5 SEGUNDOS · EXTRAE YA", TOAST_PRIORITY_CRITICAL)
			_play_sfx(SFX_WARNING, 1.35, TOAST_PRIORITY_CRITICAL)

		if elapsed_time >= DRONE_RADAR_WARNING_TIME and not drone_warning_sent:
			drone_warning_sent = true
			_set_toast("RADAR · SEÑAL HOSTIL DETECTADA", TOAST_PRIORITY_ALERT)
			_play_sfx(SFX_WARNING, 1.0, TOAST_PRIORITY_ALERT)
		if elapsed_time >= DRONE_ENTRY_TIME and not drone_active:
			drone_active = true
			drone.activate(player)
			_set_toast("ALERTA · DRON DE CHATARRA ENTRANTE", TOAST_PRIORITY_ALERT)
			_play_sfx(SFX_WARNING, 1.0, TOAST_PRIORITY_ALERT)
		if state != GameState.EXPEDITION:
			return

	if state == GameState.EXPEDITION:
		_update_camera_shake(delta)
	if toast_time <= 0.0:
		toast = ""
		toast_priority = TOAST_PRIORITY_INFO
	if state == GameState.EXPEDITION or previous_toast_time != toast_time or abandon_countdown_changed:
		_refresh_hud()
	if state == GameState.EXPEDITION:
		queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.echo:
		return
	if (
		state == GameState.PAUSED
		and abandon_confirmation_pending
		and event.is_pressed()
		and not event.is_action_pressed("game_abandon")
	):
		_cancel_abandon_confirmation()
	if event.is_action_pressed("game_toggle_fullscreen"):
		_toggle_fullscreen()
		return
	if state == GameState.BASE:
		if event.is_action_pressed("game_start") or event.is_action_pressed("game_confirm"):
			_start_expedition()
		elif event.is_action_pressed("game_toggle_shake"):
			_toggle_camera_shake()
		elif event.is_action_pressed("game_toggle_sound"):
			_toggle_sound_effects()
		elif event.is_action_pressed("game_volume_down"):
			_adjust_sound_volume(-10)
		elif event.is_action_pressed("game_volume_up"):
			_adjust_sound_volume(10)
		elif event.is_action_pressed("game_buy_capacity"):
			_buy_upgrade("capacity")
		elif event.is_action_pressed("game_buy_engine"):
			_buy_upgrade("engine")
		elif event.is_action_pressed("game_buy_battery"):
			_buy_upgrade("battery")
		elif event.is_action_pressed("game_buy_armor"):
			_buy_upgrade("armor")
		elif event.is_action_pressed("game_buy_scanner"):
			_buy_upgrade("scanner")
		elif event.is_action_pressed("game_buy_capacitor"):
			_buy_upgrade("capacitor")
		elif event.is_action_pressed("game_contract_previous"):
			_cycle_contract_offer(-1)
		elif event.is_action_pressed("game_contract_next"):
			_cycle_contract_offer(1)
	elif state == GameState.EXPEDITION:
		if event.is_action_pressed("game_toggle_shake"):
			_toggle_camera_shake()
		elif event.is_action_pressed("game_toggle_sound"):
			_toggle_sound_effects()
		elif event.is_action_pressed("game_volume_down"):
			_adjust_sound_volume(-10)
		elif event.is_action_pressed("game_volume_up"):
			_adjust_sound_volume(10)
		elif event.is_action_pressed("game_extract"):
			_try_extract()
		elif event.is_action_pressed("game_pause"):
			_pause_expedition()
	elif state == GameState.PAUSED:
		if event.is_action_pressed("game_toggle_shake"):
			_toggle_camera_shake()
		elif event.is_action_pressed("game_toggle_sound"):
			_toggle_sound_effects()
		elif event.is_action_pressed("game_volume_down") or event.is_action_pressed("game_pause_volume_down"):
			_adjust_sound_volume(-10)
		elif event.is_action_pressed("game_volume_up") or event.is_action_pressed("game_pause_volume_up"):
			_adjust_sound_volume(10)
		elif event.is_action_pressed("game_abandon"):
			_request_abandon_expedition()
		elif event.is_action_pressed("game_confirm") or event.is_action_pressed("game_start") or event.is_action_pressed("game_pause"):
			_resume_expedition()
	elif state == GameState.RESULTS:
		if event.is_action_pressed("game_toggle_shake"):
			_toggle_camera_shake()
		elif event.is_action_pressed("game_toggle_sound"):
			_toggle_sound_effects()
		elif event.is_action_pressed("game_volume_down") or event.is_action_pressed("game_pause_volume_down"):
			_adjust_sound_volume(-10)
		elif event.is_action_pressed("game_volume_up") or event.is_action_pressed("game_pause_volume_up"):
			_adjust_sound_volume(10)
		elif event.is_action_pressed("game_confirm") or event.is_action_pressed("game_start") or event.is_action_pressed("game_pause"):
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
	player.cancel_active_boost()
	boost_evasion_remaining = 0.0
	player.modulate = Color.WHITE
	player_camera.offset = Vector2.ZERO
	camera_shake_remaining = 0.0
	drone.set_simulation_enabled(false)
	get_tree().paused = true
	_refresh_hud()
	queue_redraw()


func _resume_expedition() -> void:
	_cancel_abandon_confirmation()
	state = GameState.EXPEDITION
	player.controls_enabled = true
	drone.set_simulation_enabled(drone_active)
	get_tree().paused = false
	_refresh_hud()
	queue_redraw()


func _request_abandon_expedition() -> void:
	if not abandon_confirmation_pending:
		abandon_confirmation_pending = true
		abandon_confirmation_remaining = 2.5
		_set_toast(ABANDON_CONFIRMATION_TEXT, TOAST_PRIORITY_CRITICAL, true)
		_refresh_hud()
		return
	abandon_confirmation_pending = false
	abandon_confirmation_remaining = 0.0
	get_tree().paused = false
	_finish_expedition(false, "EXPEDICIÓN ABANDONADA")


func _cancel_abandon_confirmation() -> void:
	abandon_confirmation_pending = false
	abandon_confirmation_remaining = 0.0
	if toast == ABANDON_CONFIRMATION_TEXT:
		toast = ""
		toast_time = 0.0
		toast_priority = TOAST_PRIORITY_INFO


func _return_to_base() -> void:
	abandon_confirmation_pending = false
	abandon_confirmation_remaining = 0.0
	state = GameState.BASE
	player.global_position = beacons[0].global_position
	player.velocity = Vector2.ZERO
	var starts_new_contract_cycle := contract_deck.is_empty()
	var incomplete_cycle_contracts := secured_contracts_this_cycle.size() if starts_new_contract_cycle else 0
	var contract_deck_random := RandomNumberGenerator.new()
	contract_deck_random.randomize()
	_ensure_contract_deck(contract_deck_random)
	if starts_new_contract_cycle:
		selected_contract_offer_index = 0
		secured_contracts_this_cycle.clear()
	if starts_new_contract_cycle:
		if not _save_progress():
			_set_toast("NO SE PUDO GUARDAR LA NUEVA ROTACIÓN", TOAST_PRIORITY_CRITICAL)
		elif incomplete_cycle_contracts > 0:
			_set_toast("CICLO CERRADO · %d/5 CONTRATOS ASEGURADOS" % incomplete_cycle_contracts)
	_refresh_hud()


func _start_expedition() -> void:
	abandon_confirmation_pending = false
	abandon_confirmation_remaining = 0.0
	var random := RandomNumberGenerator.new()
	random.randomize()
	var departure_beacon_index := random.randi_range(0, beacons.size() - 1)
	state = GameState.EXPEDITION
	cargo_slots = 0
	cargo_value = 0
	cargo_warning_sent = false
	salvaged_by_kind = [0, 0, 0]
	repair_kits_used = 0
	hull = _max_hull()
	damage_taken_this_run = 0
	mine_impacts_this_run = 0
	drone_impacts_this_run = 0
	successful_evasions_this_run = 0
	elapsed_time = 0.0
	remaining_time = BASE_RUN_TIME + battery_level * 20.0
	invulnerability_time = 0.0
	boost_evasion_remaining = 0.0
	damage_indicator_remaining = 0.0
	drone_active = false
	drone_warning_sent = false
	low_time_warning_sent = false
	final_time_warning_sent = false
	contract_completion_notified = false
	salvage_diversity_notified = false
	fast_contract_warning_sent = false
	fast_contract_failure_notified = false
	mine_warning_levels.clear()
	drone.reset()
	player.global_position = beacons[departure_beacon_index].global_position
	player.reset_boost()
	hazard_field.reset_for_expedition(beacons)
	player.velocity = Vector2.ZERO
	player.controls_enabled = true
	player.modulate = Color.WHITE
	player_camera.offset = Vector2.ZERO
	camera_shake_remaining = 0.0
	_clear_loot()
	particles.clear()
	_ensure_contract_deck(random)
	selected_contract_offer_index = clampi(selected_contract_offer_index, 0, _contract_offer_count() - 1)
	contract_type = contract_deck[selected_contract_offer_index]
	contract_deck.remove_at(selected_contract_offer_index)
	selected_contract_offer_index = 0
	last_contract_type = contract_type
	var required_amber_count := CONTRACT_AMBER_TARGET if contract_type == ContractType.AMBER_HAUL else 0
	var required_coral_count := CONTRACT_CORAL_TARGET if contract_type == ContractType.CORAL_HAUL else 0
	var required_salvage_value := 0
	if contract_type == ContractType.HIGH_VALUE_HAUL:
		required_salvage_value = CONTRACT_HAUL_TARGET
	elif contract_type == ContractType.CLEAN_EXTRACTION:
		required_salvage_value = CONTRACT_CLEAN_TARGET
	elif contract_type == ContractType.FAST_EXTRACTION:
		required_salvage_value = CONTRACT_FAST_CARGO_TARGET
	var prefer_deep_salvage := contract_type == ContractType.HIGH_VALUE_HAUL or contract_type == ContractType.CORAL_HAUL
	loot_field.populate(beacons, capacity_level, hazard_field.mine_positions(), required_amber_count, required_salvage_value, prefer_deep_salvage, required_coral_count)
	var departure_side := "IZQUIERDA" if departure_beacon_index == 0 else "DERECHA"
	_refresh_hud()
	_set_toast("SALIDA · BALIZA %s · %s" % [departure_side, _contract_start_message()], TOAST_PRIORITY_BRIEFING, true)
	_refresh_hud()
	queue_redraw()


func _on_pickup_collected(pickup: ScrapPickup) -> void:
	if state != GameState.EXPEDITION or not is_instance_valid(pickup):
		return
	if pickup.kind == ScrapPickup.Kind.REPAIR:
		if hull >= _max_hull():
			_set_toast("CASCO ÍNTEGRO · DEJA EL KIT PARA DESPUÉS")
			_refresh_hud()
			return
		loot_field.consume_pickup(pickup)
		hull = mini(hull + 1, _max_hull())
		repair_kits_used += 1
		total_repair_kits_used += 1
		var repair_kits_exhausted := hull < _max_hull() and loot_field.active_pickup_count(ScrapPickup.Kind.REPAIR) == 0
		var repair_message := "REPARACIÓN · CASCO +1"
		if repair_kits_exhausted:
			repair_message += " · SIN KITS RESTANTES"
		_set_toast(repair_message, TOAST_PRIORITY_ALERT)
		_spawn_burst(pickup.global_position, pickup.get_salvage_color(), 12)
		if repair_kits_exhausted:
			_play_sfx(SFX_WARNING, 0.9, TOAST_PRIORITY_ALERT)
		else:
			_play_sfx(SFX_COLLECT, 0.82)
		pickup.queue_free()
		_refresh_hud()
		queue_redraw()
		return
	var kind := clampi(pickup.kind, ScrapPickup.Kind.TURQUOISE, ScrapPickup.Kind.CORAL)
	var free_cargo_slots := _cargo_capacity() - cargo_slots
	var pickup_cargo_size := pickup.get_cargo_size()
	if pickup_cargo_size > free_cargo_slots:
		if free_cargo_slots <= 0:
			_set_toast("BODEGA LLENA · VUELVE A UNA BALIZA")
		else:
			_set_toast("PIEZA NO CABE · LIBRES %d · REQUIERE %d" % [free_cargo_slots, pickup_cargo_size])
		_refresh_hud()
		return
	loot_field.consume_pickup(pickup)
	cargo_slots += pickup.get_cargo_size()
	cargo_value += pickup.get_credit_value()
	salvaged_by_kind[kind] += 1
	collected_salvage_by_kind[kind] += 1
	if _contract_is_complete():
		loot_field.clear_contract_targets()
	var cargo_capacity_warning := false
	if cargo_slots >= _cargo_capacity():
		_set_toast("BODEGA LLENA · VUELVE A UNA BALIZA", TOAST_PRIORITY_ALERT)
		cargo_capacity_warning = true
	elif not cargo_warning_sent and cargo_slots * 4 >= _cargo_capacity() * 3:
		cargo_warning_sent = true
		_set_toast("BODEGA AL 75% · VALORA VOLVER A EXTRAER", TOAST_PRIORITY_CONTRACT)
		cargo_capacity_warning = true
	else:
		_set_toast("CHATARRA RECUPERADA  +%d CRÉDITOS" % pickup.get_credit_value())
	_spawn_burst(pickup.global_position, pickup.get_salvage_color(), 8)
	if cargo_capacity_warning:
		var cargo_warning_priority := TOAST_PRIORITY_ALERT if cargo_slots >= _cargo_capacity() else TOAST_PRIORITY_CONTRACT
		_play_sfx(SFX_WARNING, 1.15 if cargo_slots >= _cargo_capacity() else 1.0, cargo_warning_priority)
	else:
		_play_sfx(SFX_COLLECT, 1.0 + float(kind) * 0.12)
	pickup.queue_free()
	_refresh_hud()
	queue_redraw()


func _clear_loot() -> void:
	loot_field.clear_field()


func _on_mine_triggered(mine: MineHazard) -> void:
	if state != GameState.EXPEDITION:
		return
	_damage_player(player.global_position - mine.global_position, "MINA")


func _damage_player(direction: Vector2, source: String) -> void:
	if boost_evasion_remaining > 0.0:
		if invulnerability_time <= 0.0:
			successful_evasions_this_run += 1
			total_successful_evasions += 1
			_spawn_burst(player.global_position, Color("77d8d0"), 8)
			_play_sfx(SFX_COLLECT, 1.55, TOAST_PRIORITY_CONTRACT)
		return
	if invulnerability_time > 0.0:
		return
	total_impacts_taken += 1
	damage_taken_this_run += 1
	if source == "MINA":
		mine_impacts_this_run += 1
		total_mine_impacts_taken += 1
	elif source == "DRON":
		drone_impacts_this_run += 1
		total_drone_impacts_taken += 1
	else:
		total_unclassified_impacts_taken += 1
	hull -= 1
	invulnerability_time = 1.3
	damage_source_direction = -direction.normalized() if direction.length_squared() > 0.0 else Vector2.UP
	damage_indicator_remaining = IMPACT_INDICATOR_DURATION
	player.velocity += direction.normalized() * 260.0
	var impact_message := "IMPACTO DE %s · CASCO %d/%d" % [source, hull, _max_hull()]
	var impact_priority := TOAST_PRIORITY_ALERT
	if contract_type == ContractType.CLEAN_EXTRACTION and damage_taken_this_run == 1:
		impact_message += " · CONTRATO LIMPIO FALLIDO"
		impact_priority = TOAST_PRIORITY_CRITICAL
	if hull == 1:
		impact_message = "CASCO CRÍTICO · %s · UN GOLPE MÁS DESTRUYE LA SONDA" % source
		if contract_type == ContractType.CLEAN_EXTRACTION and damage_taken_this_run > 0:
			impact_message += " · LIMPIO FALLIDO"
		impact_priority = TOAST_PRIORITY_CRITICAL
	_set_toast(impact_message, impact_priority)
	_start_camera_shake(6.5)
	_spawn_burst(player.global_position, Color("f08268"), 14)
	_play_sfx(SFX_IMPACT, 1.0, impact_priority)
	if hull <= 0:
		_finish_expedition(false, "SONDA DESTRUIDA POR %s" % source)
		return
	loot_field.retry_nearby_repair_collection(player)


func _on_drone_windup_started(intercepting: bool) -> void:
	if state != GameState.EXPEDITION:
		return
	var warning := "DRON TE ANTICIPA · CAMBIA DE RUMBO" if intercepting else "DRON FIJA TU POSICIÓN · ESQUIVA"
	var warning_priority := TOAST_PRIORITY_CRITICAL if intercepting else TOAST_PRIORITY_ALERT
	_set_toast(warning, warning_priority)
	_play_sfx(SFX_WARNING, 1.2 if intercepting else 0.85, warning_priority)


func _on_drone_player_hit(direction: Vector2) -> void:
	if state == GameState.EXPEDITION:
		_damage_player(direction, "DRON")


func _on_drone_attack_missed(intercepting: bool) -> void:
	if state != GameState.EXPEDITION:
		return
	successful_evasions_this_run += 1
	total_successful_evasions += 1
	var evade_message := "ANTICIPACIÓN ESQUIVADA" if intercepting else "EMBESTIDA ESQUIVADA"
	var evade_priority := TOAST_PRIORITY_CRITICAL if intercepting else TOAST_PRIORITY_ALERT
	_set_toast(evade_message, evade_priority)
	_spawn_burst(player.global_position, Color("77d8d0"), 8)
	_play_sfx(SFX_COLLECT, 1.55, TOAST_PRIORITY_CONTRACT)
	_refresh_hud()
	queue_redraw()


func _on_player_boost_started() -> void:
	if state != GameState.EXPEDITION:
		return
	boost_evasion_remaining = BOOST_EVASION_DURATION


func _on_player_boost_ready() -> void:
	if state != GameState.EXPEDITION or not sound_effects_enabled:
		return
	_play_sfx(SFX_COLLECT, 1.65, TOAST_PRIORITY_BRIEFING)


func _on_beacon_entered_range(beacon: ExtractionBeacon) -> void:
	if state != GameState.EXPEDITION or cargo_value <= 0:
		return
	beacon.play_extraction_pulse()
	_set_toast("BALIZA · E / A PARA ASEGURAR %d CR." % _projected_extraction_value(), TOAST_PRIORITY_CONTRACT)
	_play_sfx(SFX_COLLECT, 1.12, TOAST_PRIORITY_CONTRACT)


func _start_camera_shake(strength: float) -> void:
	if not camera_shake_enabled:
		return
	camera_shake_remaining = IMPACT_SHAKE_DURATION
	camera_shake_strength = strength


func _update_camera_shake(delta: float) -> void:
	if not camera_shake_enabled:
		camera_shake_remaining = 0.0
		player_camera.offset = Vector2.ZERO
		return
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
	if cargo_value <= 0:
		_set_toast("SIN CARGA · RECOGE CHATARRA ANTES DE EXTRAER")
		return
	var nearest_beacon := _nearest_beacon_to_player()
	if nearest_beacon.is_player_in_range(player):
		_finish_expedition(true, "EXTRACCIÓN COMPLETADA")
		return
	var approach_distance := _distance_to_beacon_range(nearest_beacon)
	_set_toast("ALCANCE BALIZA %d u. %s · ACÉRCATE PARA EXTRAER" % [approach_distance, _direction_glyph(nearest_beacon.global_position)])


func _finish_expedition(success: bool, message: String) -> void:
	state = GameState.RESULTS
	hazard_field.set_scanner_target(null)
	toast = ""
	toast_time = 0.0
	toast_priority = TOAST_PRIORITY_INFO
	player.controls_enabled = false
	player.velocity = Vector2.ZERO
	player.cancel_active_boost()
	player.modulate = Color.WHITE
	player_camera.offset = Vector2.ZERO
	camera_shake_remaining = 0.0
	damage_indicator_remaining = 0.0
	drone.reset()
	_clear_loot()
	total_expeditions += 1
	var salvage_report := ScrapPickup.format_salvage_counts(salvaged_by_kind)
	if repair_kits_used > 0:
		salvage_report += " · KITS DE REPARACIÓN %d" % repair_kits_used
	var cargo_capacity_percent := roundi(float(cargo_slots) / float(_cargo_capacity()) * 100.0)
	var salvage_rate_per_minute := _salvage_rate_per_minute()
	var run_report := "CASCO %d/%d · IMPACTOS %d (MINA %d / DRON %d) · ESQUIVAS %d · BODEGA %d/%d (%d%%) · RITMO %d CR/MIN · DURACIÓN %s · RESTANTE %s" % [hull, _max_hull(), damage_taken_this_run, mine_impacts_this_run, drone_impacts_this_run, successful_evasions_this_run, cargo_slots, _cargo_capacity(), cargo_capacity_percent, salvage_rate_per_minute, _format_time(elapsed_time), _format_time(remaining_time)]
	var diversity_bonus := _salvage_diversity_bonus()
	if success:
		_nearest_beacon_to_player().play_extraction_pulse()
		_play_sfx(SFX_EXTRACT, 1.0, TOAST_PRIORITY_CRITICAL)
		var contract_bonus := _contract_reward() if _contract_is_complete() else 0
		var contract_report := _contract_result_report(true, contract_bonus)
		if contract_bonus > 0:
			contract_bonuses_collected += 1
			if not secured_contracts_this_cycle.has(contract_type):
				secured_contracts_this_cycle.append(contract_type)
		var cycle_bonus := 0
		if secured_contracts_this_cycle.size() == CONTRACTS_PER_CYCLE:
			cycle_bonus = CONTRACT_CYCLE_REWARD
			completed_contract_cycles += 1
			secured_contracts_this_cycle.clear()
		successful_extractions += 1
		current_extraction_streak += 1
		var new_streak_record := current_extraction_streak > best_extraction_streak
		best_extraction_streak = maxi(best_extraction_streak, current_extraction_streak)
		var streak_bonus := _streak_reward_for(current_extraction_streak)
		var secured_value := cargo_value + contract_bonus + streak_bonus + cycle_bonus + diversity_bonus
		credits += secured_value
		best_run_value = maxi(best_run_value, secured_value)
		var new_salvage_rate_record := salvage_rate_per_minute > best_salvage_rate_per_minute
		best_salvage_rate_per_minute = maxi(best_salvage_rate_per_minute, salvage_rate_per_minute)
		var run_rank := _record_best_run(secured_value)
		var set_fastest_record := cargo_value >= 30 and (
			fastest_extraction_time <= 0.0 or elapsed_time < fastest_extraction_time
		)
		if set_fastest_record:
			fastest_extraction_time = elapsed_time
		var rank_report := ""
		if run_rank == 1:
			rank_report = " · NUEVO TOP 1"
		elif run_rank > 1:
			rank_report = " · TOP %d" % run_rank
		if set_fastest_record:
			rank_report += " · RÉCORD RÁPIDO"
		if new_salvage_rate_record:
			rank_report += " · RÉCORD DE RITMO"
		if cycle_bonus > 0:
			rank_report += " · CICLO COMPLETADO"
		rank_report += " · RACHA %d%s" % [current_extraction_streak, " · RÉCORD" if new_streak_record else ""]
		result_message = "%s · +%d CR. (CARGA %d + CONTRATO %d + RACHA %d + CICLO %d + VARIEDAD %d)%s\n%s\n%s\n%s" % [message, secured_value, cargo_value, contract_bonus, streak_bonus, cycle_bonus, diversity_bonus, rank_report, salvage_report, contract_report, run_report]
		if not _save_progress():
			result_message += "\nNo se pudo guardar el progreso."
	else:
		var streak_broken := current_extraction_streak > 0
		var streak_bonus_lost := _streak_reward_for(current_extraction_streak + 1) if streak_broken and cargo_value > 0 else 0
		var contract_bonus_lost := _contract_reward() if _contract_is_complete() else 0
		var cycle_bonus_lost := CONTRACT_CYCLE_REWARD if contract_deck.is_empty() and secured_contracts_this_cycle.size() == CONTRACTS_PER_CYCLE - 1 else 0
		current_extraction_streak = 0
		lost_expeditions += 1
		if message == "EXPEDICIÓN ABANDONADA":
			abandoned_expeditions += 1
		total_lost_cargo_value += cargo_value
		var contract_report := _contract_result_report(false, 0)
		var streak_report := ""
		if streak_broken:
			streak_report = "\nRACHA ROTA · RÉCORD %d" % best_extraction_streak
			if streak_bonus_lost > 0:
				streak_report += " · +%d CR. NO COBRADOS" % streak_bonus_lost
		var cycle_report := "\nCICLO INCOMPLETO · %d/%d · +%d CR. PERDIDOS" % [secured_contracts_this_cycle.size(), CONTRACTS_PER_CYCLE, cycle_bonus_lost] if cycle_bonus_lost > 0 else ""
		var diversity_lost_report := "\nMUESTRA COMPLETA PERDIDA · +%d CR." % diversity_bonus if diversity_bonus > 0 else ""
		var missed_bonus_total := contract_bonus_lost + cycle_bonus_lost + streak_bonus_lost + diversity_bonus
		var missed_bonus_report := "\nBONUS NO COBRADOS · %d CR." % missed_bonus_total if missed_bonus_total > 0 else ""
		var loss_summary := "PERDISTE %d CR. · ACUMULADO %d CR." % [cargo_value, total_lost_cargo_value] if cargo_value > 0 else "SIN CARGA PERDIDA · ACUMULADO %d CR." % total_lost_cargo_value
		var abandonment_report := "\nNO SE PIERDEN CRÉDITOS NI MEJORAS" if message == "EXPEDICIÓN ABANDONADA" else ""
		result_message = "%s · %s%s%s%s%s%s\n%s\n%s\n%s" % [message, loss_summary, abandonment_report, streak_report, cycle_report, diversity_lost_report, missed_bonus_report, salvage_report, contract_report, run_report]
		if not _save_progress():
			result_message += "\nNo se pudo guardar el progreso."
	_refresh_hud()
	queue_redraw()


func _buy_upgrade(upgrade: String) -> void:
	var level := 0
	match upgrade:
		"capacity":
			level = capacity_level
		"engine":
			level = engine_level
		"battery":
			level = battery_level
		"armor":
			level = armor_level
		"scanner":
			level = scanner_level
		"capacitor":
			level = capacitor_level
	var cost := _upgrade_cost(upgrade, level)
	if cost <= 0:
		return
	if level >= 2:
		_set_toast("MEJORA AL MÁXIMO")
	elif credits < cost:
		_set_toast("TE FALTAN %d CR. · PRECIO %d CR." % [cost - credits, cost])
	else:
		credits -= cost
		_adjust_upgrade_level(upgrade, 1)
		_apply_upgrades()
		if _save_progress():
			_set_toast(_upgrade_confirmation(upgrade))
			_play_sfx(SFX_COLLECT)
		else:
			credits += cost
			_adjust_upgrade_level(upgrade, -1)
			_apply_upgrades()
			_set_toast("MEJORA CANCELADA · ERROR AL GUARDAR", TOAST_PRIORITY_CRITICAL)
	_refresh_hud()


func _adjust_upgrade_level(upgrade: String, amount: int) -> void:
	match upgrade:
		"capacity": capacity_level += amount
		"engine": engine_level += amount
		"battery": battery_level += amount
		"armor": armor_level += amount
		"scanner": scanner_level += amount
		"capacitor": capacitor_level += amount


func _mine_warning_distance() -> float:
	return MINE_WARNING_DISTANCE + scanner_level * 40.0


func _cargo_capacity() -> int:
	return BASE_CAPACITY + capacity_level * 6


func _cargo_status_text() -> String:
	var status := "CARGA %d/%d" % [cargo_slots, _cargo_capacity()]
	var cargo_fill := float(cargo_slots) / float(_cargo_capacity())
	if cargo_fill >= 1.0:
		status += " · LLENA"
	elif cargo_fill >= 0.75:
		status += " · CASI LLENA"
	return status


func _max_hull() -> int:
	return 3 + armor_level


func _contract_is_complete() -> bool:
	match contract_type:
		ContractType.AMBER_HAUL:
			return salvaged_by_kind[ScrapPickup.Kind.AMBER] >= CONTRACT_AMBER_TARGET
		ContractType.CORAL_HAUL:
			return salvaged_by_kind[ScrapPickup.Kind.CORAL] >= CONTRACT_CORAL_TARGET
		ContractType.HIGH_VALUE_HAUL:
			return cargo_value >= CONTRACT_HAUL_TARGET
		ContractType.CLEAN_EXTRACTION:
			return damage_taken_this_run == 0 and hull == _max_hull() and cargo_value >= CONTRACT_CLEAN_TARGET
		ContractType.FAST_EXTRACTION:
			return elapsed_time <= CONTRACT_FAST_TIME_TARGET and cargo_value >= CONTRACT_FAST_CARGO_TARGET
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


func _extraction_streak_status() -> String:
	if current_extraction_streak <= 0:
		return "SIN RACHA"
	var next_reward_streak := 3
	var next_reward := 10
	while next_reward_streak <= current_extraction_streak:
		next_reward_streak += 2
		next_reward += 10
	var extractions_until_reward := next_reward_streak - current_extraction_streak
	if extractions_until_reward == 1:
		return "RACHA %d · EXTRAER: +%d CR." % [current_extraction_streak, next_reward]
	return "RACHA %d · A %d EXTRACCIONES DEL +%d CR." % [current_extraction_streak, extractions_until_reward, next_reward]


func _streak_reward_for(streak: int) -> int:
	if streak < 3 or streak % 2 == 0:
		return 0
	return int((streak - 1) / 2) * 10


func _contract_reward() -> int:
	return _contract_reward_for(contract_type)


func _contract_reward_for(type: int) -> int:
	match type:
		ContractType.AMBER_HAUL:
			return CONTRACT_AMBER_REWARD
		ContractType.CORAL_HAUL:
			return CONTRACT_CORAL_REWARD
		ContractType.HIGH_VALUE_HAUL:
			return CONTRACT_STANDARD_REWARD
		ContractType.CLEAN_EXTRACTION:
			return CONTRACT_STANDARD_REWARD
		ContractType.FAST_EXTRACTION:
			return CONTRACT_FAST_REWARD
	return 0


func _contract_preview(type: int) -> String:
	var objective := ""
	match type:
		ContractType.AMBER_HAUL:
			objective = "ÁMBAR ×%d · MÁS LEJOS" % CONTRACT_AMBER_TARGET
		ContractType.CORAL_HAUL:
			objective = "CORAL ×%d · PROFUNDA" % CONTRACT_CORAL_TARGET
		ContractType.HIGH_VALUE_HAUL:
			objective = "CARGA ≥%d CR. · PROFUNDA" % CONTRACT_HAUL_TARGET
		ContractType.CLEAN_EXTRACTION:
			objective = "0 IMPACTOS · CASCO ÍNTEGRO +%d CR. · BALIZAS" % CONTRACT_CLEAN_TARGET
		ContractType.FAST_EXTRACTION:
			objective = "≤%s +%d CR. · BALIZAS" % [_format_time(CONTRACT_FAST_TIME_TARGET), CONTRACT_FAST_CARGO_TARGET]
	if objective.is_empty():
		return "—"
	return "%s · +%d CR." % [objective, _contract_reward_for(type)]


func _contract_preview_color(type: int) -> Color:
	match type:
		ContractType.AMBER_HAUL:
			return Color("edbd65")
		ContractType.CORAL_HAUL:
			return Color("f08268")
		ContractType.HIGH_VALUE_HAUL:
			return Color("f2bb5d")
		ContractType.CLEAN_EXTRACTION:
			return Color("77d8d0")
		ContractType.FAST_EXTRACTION:
			return Color("b7a3ff")
	return Color("b0c2ca")


func _ensure_contract_deck(random: RandomNumberGenerator) -> void:
	if not contract_deck.is_empty():
		return
	contract_deck = [
		ContractType.AMBER_HAUL,
		ContractType.HIGH_VALUE_HAUL,
		ContractType.CLEAN_EXTRACTION,
		ContractType.FAST_EXTRACTION,
		ContractType.CORAL_HAUL
	]
	contract_deck.shuffle()
	if contract_deck.size() > 1 and contract_deck[0] == last_contract_type:
		var first_contract := contract_deck[0]
		contract_deck[0] = contract_deck[1]
		contract_deck[1] = first_contract


func _contract_offer_count() -> int:
	return mini(CONTRACT_OFFERS_VISIBLE, contract_deck.size())


func _secured_contract_count() -> int:
	return secured_contracts_this_cycle.size()


func _contract_cycle_checklist_text() -> String:
	var checklist := "ROTACIÓN:"
	for contract_index in range(CONTRACTS_PER_CYCLE):
		var marker := "—"
		if secured_contracts_this_cycle.has(contract_index):
			marker = "✓"
		elif (state == GameState.EXPEDITION or state == GameState.PAUSED) and contract_index == contract_type:
			if _contract_is_complete():
				marker = "★"
			elif (contract_type == ContractType.CLEAN_EXTRACTION and damage_taken_this_run > 0) or (contract_type == ContractType.FAST_EXTRACTION and elapsed_time > CONTRACT_FAST_TIME_TARGET):
				marker = "×"
			else:
				marker = "▶"
		checklist += " %s%s" % [marker, CONTRACT_SHORT_LABELS[contract_index]]
	return checklist


func _salvage_diversity_count() -> int:
	var distinct_types := 0
	for index in range(ScrapPickup.Kind.REPAIR):
		if salvaged_by_kind[index] > 0:
			distinct_types += 1
	return distinct_types


func _salvage_diversity_bonus() -> int:
	return SALVAGE_DIVERSITY_REWARD if _salvage_diversity_count() == ScrapPickup.Kind.REPAIR else 0


func _repair_kit_guidance() -> String:
	if hull >= _max_hull():
		return ""
	var nearest_kit := loot_field.nearest_pickup(ScrapPickup.Kind.REPAIR, player.global_position)
	if nearest_kit == null:
		return " · SIN KIT"
	var distance := roundi(player.global_position.distance_to(nearest_kit.global_position))
	return " · KIT %s %d u." % [_direction_glyph(nearest_kit.global_position), distance]


func _field_composition_text() -> String:
	return "CAMPO · T %d · Á %d · C %d · K %d" % [
		loot_field.active_pickup_count(ScrapPickup.Kind.TURQUOISE),
		loot_field.active_pickup_count(ScrapPickup.Kind.AMBER),
		loot_field.active_pickup_count(ScrapPickup.Kind.CORAL),
		loot_field.active_pickup_count(ScrapPickup.Kind.REPAIR)
	]


func _salvage_rate_per_minute() -> int:
	return roundi(float(cargo_value) * 60.0 / maxf(elapsed_time, 1.0))


func _salvage_rate_record_status(rate: int) -> String:
	if cargo_value <= 0:
		return ""
	if rate > best_salvage_rate_per_minute:
		return " · RÉCORD EN CURSO"
	if rate == best_salvage_rate_per_minute:
		return " · IGUALA RÉCORD"
	return ""


func _nearest_salvage_diversity_target() -> ScrapPickup:
	if _salvage_diversity_bonus() > 0:
		return null
	var free_cargo_slots := _cargo_capacity() - cargo_slots
	var nearest_target: ScrapPickup
	var nearest_distance_squared := INF
	for kind in range(ScrapPickup.Kind.REPAIR):
		if salvaged_by_kind[kind] > 0:
			continue
		var candidate := loot_field.nearest_fitting_salvage(player.global_position, free_cargo_slots, kind)
		if candidate == null:
			continue
		var distance_squared := player.global_position.distance_squared_to(candidate.global_position)
		if distance_squared < nearest_distance_squared:
			nearest_target = candidate
			nearest_distance_squared = distance_squared
	return nearest_target


func _salvage_diversity_guidance() -> String:
	if _salvage_diversity_bonus() > 0:
		return "MUESTRA COMPLETA · +%d CR." % SALVAGE_DIVERSITY_REWARD
	var free_cargo_slots := _cargo_capacity() - cargo_slots
	var nearest_target := _nearest_salvage_diversity_target()
	if nearest_target == null:
		if free_cargo_slots <= 0:
			return "MUESTRA · SIN ESPACIO EN BODEGA"
		for kind in range(ScrapPickup.Kind.REPAIR):
			if salvaged_by_kind[kind] > 0:
				continue
			var unavailable_target := loot_field.nearest_pickup(kind, player.global_position)
			if unavailable_target != null and unavailable_target.get_cargo_size() > free_cargo_slots:
				return "MUESTRA %d/3 · BODEGA INSUFICIENTE" % _salvage_diversity_count()
		return "MUESTRA %d/3 · SIN PIEZA EN CAMPO" % _salvage_diversity_count()
	var distance := roundi(player.global_position.distance_to(nearest_target.global_position))
	return "MUESTRA %d/3 · %s %s · %d u." % [_salvage_diversity_count(), ScrapPickup.LABELS[nearest_target.kind], _direction_glyph(nearest_target.global_position), distance]


func _projected_extraction_bonus_breakdown() -> Array[int]:
	var contract_bonus := _contract_reward() if _contract_is_complete() else 0
	var cycle_bonus := 0
	if (
		contract_bonus > 0
		and not secured_contracts_this_cycle.has(contract_type)
		and secured_contracts_this_cycle.size() == CONTRACTS_PER_CYCLE - 1
	):
		cycle_bonus = CONTRACT_CYCLE_REWARD
	var streak_bonus := _streak_reward_for(current_extraction_streak + 1) if cargo_value > 0 else 0
	var diversity_bonus := _salvage_diversity_bonus()
	var breakdown: Array[int] = [contract_bonus, streak_bonus, cycle_bonus, diversity_bonus]
	return breakdown


func _projected_extraction_value() -> int:
	var total := cargo_value
	for bonus in _projected_extraction_bonus_breakdown():
		total += bonus
	return total


func _projected_extraction_bonus_text() -> String:
	var bonus_values := _projected_extraction_bonus_breakdown()
	var bonus_labels := ["CONTRATO", "RACHA", "CICLO", "MUESTRA"]
	var summary := ""
	for index in bonus_values.size():
		if bonus_values[index] <= 0:
			continue
		if not summary.is_empty():
			summary += " · "
		summary += "%s +%d" % [bonus_labels[index], bonus_values[index]]
	if summary.is_empty():
		return ""
	return "BONUS · " + summary


func _cycle_contract_offer(direction: int) -> void:
	var offer_count := _contract_offer_count()
	if offer_count <= 1:
		return
	var previous_index := selected_contract_offer_index
	selected_contract_offer_index = posmod(selected_contract_offer_index + direction, offer_count)
	if not _save_progress():
		selected_contract_offer_index = previous_index
		_set_toast("NO SE PUDO GUARDAR LA OFERTA", TOAST_PRIORITY_CRITICAL)
	else:
		var selected_contract := contract_deck[selected_contract_offer_index]
		_set_toast("OFERTA %d/%d · %s" % [selected_contract_offer_index + 1, offer_count, _contract_preview(selected_contract)], TOAST_PRIORITY_BRIEFING)
		_play_sfx(SFX_COLLECT, 0.9)
	_refresh_hud()


func _contract_result_report(success: bool, reward: int) -> String:
	var objective := ""
	match contract_type:
		ContractType.AMBER_HAUL:
			objective = "ÁMBAR %d/%d" % [mini(salvaged_by_kind[ScrapPickup.Kind.AMBER], CONTRACT_AMBER_TARGET), CONTRACT_AMBER_TARGET]
		ContractType.CORAL_HAUL:
			objective = "CORAL %d/%d" % [mini(salvaged_by_kind[ScrapPickup.Kind.CORAL], CONTRACT_CORAL_TARGET), CONTRACT_CORAL_TARGET]
		ContractType.HIGH_VALUE_HAUL:
			objective = "CARGA %d/%d CR." % [mini(cargo_value, CONTRACT_HAUL_TARGET), CONTRACT_HAUL_TARGET]
		ContractType.CLEAN_EXTRACTION:
			objective = "CASCO %d/%d · IMPACTOS %d/0 · CARGA %d/%d CR." % [hull, _max_hull(), damage_taken_this_run, mini(cargo_value, CONTRACT_CLEAN_TARGET), CONTRACT_CLEAN_TARGET]
		ContractType.FAST_EXTRACTION:
			objective = "RÁPIDA %s/%s · CARGA %d/%d CR." % [_format_time(elapsed_time), _format_time(CONTRACT_FAST_TIME_TARGET), mini(cargo_value, CONTRACT_FAST_CARGO_TARGET), CONTRACT_FAST_CARGO_TARGET]
	if objective.is_empty():
		return "CONTRATO SIN DATOS"
	if not success:
		if _contract_is_complete():
			return "CONTRATO %s · COMPLETADO, BONUS %d CR. PERDIDO" % [objective, _contract_reward()]
		return "CONTRATO %s · NO ASEGURADO" % objective
	if reward > 0:
		return "CONTRATO %s · CUMPLIDO" % objective
	return "CONTRATO %s · INCOMPLETO" % objective


func _contract_progress_text() -> String:
	var objective := ""
	var salvage_value_in_field := loot_field.active_salvage_value()
	match contract_type:
		ContractType.AMBER_HAUL:
			var amber_in_field := loot_field.active_pickup_count(ScrapPickup.Kind.AMBER)
			objective = "OBJETIVO: ÁMBAR %d/%d · CAMPO %d · %s · +%d CR." % [mini(salvaged_by_kind[ScrapPickup.Kind.AMBER], CONTRACT_AMBER_TARGET), CONTRACT_AMBER_TARGET, amber_in_field, _contract_target_guidance(ScrapPickup.Kind.AMBER), CONTRACT_AMBER_REWARD]
		ContractType.CORAL_HAUL:
			var coral_in_field := loot_field.active_pickup_count(ScrapPickup.Kind.CORAL)
			objective = "OBJETIVO: CORAL %d/%d · CAMPO %d · %s · +%d CR." % [mini(salvaged_by_kind[ScrapPickup.Kind.CORAL], CONTRACT_CORAL_TARGET), CONTRACT_CORAL_TARGET, coral_in_field, _contract_target_guidance(ScrapPickup.Kind.CORAL), CONTRACT_CORAL_REWARD]
		ContractType.HIGH_VALUE_HAUL:
			objective = "OBJETIVO: CARGA %d/%d · CAMPO %d CR. · %s · PREMIO %d CR." % [mini(cargo_value, CONTRACT_HAUL_TARGET), CONTRACT_HAUL_TARGET, salvage_value_in_field, _nearest_fitting_salvage_guidance(), CONTRACT_STANDARD_REWARD]
		ContractType.CLEAN_EXTRACTION:
			objective = "OBJETIVO: CASCO %d/%d · IMPACTOS %d/0 · CARGA %d/%d · CAMPO %d CR. · %s · PREMIO %d CR." % [hull, _max_hull(), damage_taken_this_run, mini(cargo_value, CONTRACT_CLEAN_TARGET), CONTRACT_CLEAN_TARGET, salvage_value_in_field, _nearest_fitting_salvage_guidance(), CONTRACT_STANDARD_REWARD]
		ContractType.FAST_EXTRACTION:
			objective = "OBJETIVO: EXTRAER ≤%s · TIEMPO %s · CARGA %d/%d · CAMPO %d CR. · %s · PREMIO %d CR." % [_format_time(CONTRACT_FAST_TIME_TARGET), _format_time(elapsed_time), mini(cargo_value, CONTRACT_FAST_CARGO_TARGET), CONTRACT_FAST_CARGO_TARGET, salvage_value_in_field, _nearest_fitting_salvage_guidance(), CONTRACT_FAST_REWARD]
	if objective.is_empty():
		return ""
	if _contract_is_complete():
		return "✓ CONTRATO COMPLETO · EXTRAER PARA COBRAR +%d CR." % _contract_reward()
	if contract_type == ContractType.CLEAN_EXTRACTION and damage_taken_this_run > 0:
		return "CONTRATO LIMPIO FALLIDO · CARGA %d/%d · CAMPO %d CR." % [mini(cargo_value, CONTRACT_CLEAN_TARGET), CONTRACT_CLEAN_TARGET, salvage_value_in_field]
	if contract_type == ContractType.FAST_EXTRACTION and elapsed_time > CONTRACT_FAST_TIME_TARGET:
		return "CONTRATO RÁPIDO FALLIDO · CARGA %d/%d · CAMPO %d CR." % [mini(cargo_value, CONTRACT_FAST_CARGO_TARGET), CONTRACT_FAST_CARGO_TARGET, salvage_value_in_field]
	return objective


func _contract_pause_summary() -> String:
	if _contract_is_complete():
		return "✓ CONTRATO LISTO · +%d CR." % _contract_reward()
	var salvage_value_in_field := loot_field.active_salvage_value()
	if contract_type == ContractType.CLEAN_EXTRACTION and damage_taken_this_run > 0:
		return "LIMPIO FALLIDO · CARGA %d/%d · CAMPO %d" % [mini(cargo_value, CONTRACT_CLEAN_TARGET), CONTRACT_CLEAN_TARGET, salvage_value_in_field]
	if contract_type == ContractType.FAST_EXTRACTION and elapsed_time > CONTRACT_FAST_TIME_TARGET:
		return "RÁPIDA FALLIDA · CARGA %d/%d · CAMPO %d" % [mini(cargo_value, CONTRACT_FAST_CARGO_TARGET), CONTRACT_FAST_CARGO_TARGET, salvage_value_in_field]
	match contract_type:
		ContractType.AMBER_HAUL:
			return "ÁMBAR %d/%d · %s" % [mini(salvaged_by_kind[ScrapPickup.Kind.AMBER], CONTRACT_AMBER_TARGET), CONTRACT_AMBER_TARGET, _contract_target_guidance(ScrapPickup.Kind.AMBER)]
		ContractType.CORAL_HAUL:
			return "CORAL %d/%d · %s" % [mini(salvaged_by_kind[ScrapPickup.Kind.CORAL], CONTRACT_CORAL_TARGET), CONTRACT_CORAL_TARGET, _contract_target_guidance(ScrapPickup.Kind.CORAL)]
		ContractType.HIGH_VALUE_HAUL:
			return "CARGA %d/%d CR. · CAMPO %d CR. · %s" % [mini(cargo_value, CONTRACT_HAUL_TARGET), CONTRACT_HAUL_TARGET, salvage_value_in_field, _nearest_fitting_salvage_guidance()]
		ContractType.CLEAN_EXTRACTION:
			return "LIMPIO · CASCO %d/%d · GOLPES %d · CARGA %d/%d · CAMPO %d · %s" % [hull, _max_hull(), damage_taken_this_run, mini(cargo_value, CONTRACT_CLEAN_TARGET), CONTRACT_CLEAN_TARGET, salvage_value_in_field, _nearest_fitting_salvage_guidance()]
		ContractType.FAST_EXTRACTION:
			return "RÁPIDA %s/%s · CARGA %d/%d · CAMPO %d · %s" % [_format_time(elapsed_time), _format_time(CONTRACT_FAST_TIME_TARGET), mini(cargo_value, CONTRACT_FAST_CARGO_TARGET), CONTRACT_FAST_CARGO_TARGET, salvage_value_in_field, _nearest_fitting_salvage_guidance()]
	return "CONTRATO ACTIVO"


func _contract_target_guidance(kind: int) -> String:
	var free_cargo_slots := _cargo_capacity() - cargo_slots
	var target := loot_field.nearest_fitting_salvage(player.global_position, free_cargo_slots, kind)
	if target == null:
		if free_cargo_slots <= 0:
			return "BODEGA LLENA · VUELVE A UNA BALIZA"
		var unavailable_target := loot_field.nearest_pickup(kind, player.global_position)
		if unavailable_target != null:
			return "%s REQUIERE %d HUECOS" % [ScrapPickup.LABELS[kind], unavailable_target.get_cargo_size()]
		return "SIN %s EN CAMPO" % ScrapPickup.LABELS[kind]
	var distance := roundi(player.global_position.distance_to(target.global_position))
	return "RUMBO %s · %d u." % [_direction_glyph(target.global_position), distance]


func _nearest_fitting_salvage_target() -> ScrapPickup:
	var free_cargo_slots := _cargo_capacity() - cargo_slots
	return loot_field.nearest_fitting_salvage(player.global_position, free_cargo_slots)


func _nearest_blocked_contract_target() -> ScrapPickup:
	var free_cargo_slots := _cargo_capacity() - cargo_slots
	if free_cargo_slots <= 0 or _contract_is_complete():
		return null
	var required_kind := -1
	match contract_type:
		ContractType.AMBER_HAUL:
			required_kind = ScrapPickup.Kind.AMBER
		ContractType.CORAL_HAUL:
			required_kind = ScrapPickup.Kind.CORAL
		ContractType.CLEAN_EXTRACTION:
			if damage_taken_this_run > 0:
				return null
		ContractType.FAST_EXTRACTION:
			if elapsed_time > CONTRACT_FAST_TIME_TARGET:
				return null
	if loot_field.nearest_fitting_salvage(player.global_position, free_cargo_slots, required_kind) != null:
		return null
	var target := loot_field.nearest_pickup(required_kind, player.global_position) if required_kind >= 0 else loot_field.nearest_salvage(player.global_position)
	if target != null and target.get_cargo_size() > free_cargo_slots:
		return target
	return null


func _nearest_blocked_diversity_target() -> ScrapPickup:
	var free_cargo_slots := _cargo_capacity() - cargo_slots
	if free_cargo_slots <= 0 or _salvage_diversity_bonus() > 0:
		return null
	var nearest_target: ScrapPickup
	var nearest_distance_squared := INF
	for kind in range(ScrapPickup.Kind.REPAIR):
		if salvaged_by_kind[kind] > 0:
			continue
		if loot_field.nearest_fitting_salvage(player.global_position, free_cargo_slots, kind) != null:
			continue
		var candidate := loot_field.nearest_pickup(kind, player.global_position)
		if candidate == null or candidate.get_cargo_size() <= free_cargo_slots:
			continue
		var distance_squared := player.global_position.distance_squared_to(candidate.global_position)
		if distance_squared < nearest_distance_squared:
			nearest_target = candidate
			nearest_distance_squared = distance_squared
	return nearest_target


func _nearest_fitting_salvage_guidance() -> String:
	var free_cargo_slots := _cargo_capacity() - cargo_slots
	var nearest_target := _nearest_fitting_salvage_target()
	if nearest_target == null:
		if free_cargo_slots <= 0:
			return "BODEGA LLENA · VUELVE A UNA BALIZA"
		var nearest_unavailable := loot_field.nearest_salvage(player.global_position)
		if nearest_unavailable == null:
			return "SIN CHATARRA EN CAMPO"
		var unavailable_distance := roundi(player.global_position.distance_to(nearest_unavailable.global_position))
		return "%s REQUIERE %d · LIBRES %d · %s %d u." % [ScrapPickup.LABELS[nearest_unavailable.kind], nearest_unavailable.get_cargo_size(), free_cargo_slots, _direction_glyph(nearest_unavailable.global_position), unavailable_distance]
	var distance := roundi(player.global_position.distance_to(nearest_target.global_position))
	return "%s %s · %d u." % [ScrapPickup.LABELS[nearest_target.kind], _direction_glyph(nearest_target.global_position), distance]


func _contract_start_message() -> String:
	var objective := ""
	match contract_type:
		ContractType.AMBER_HAUL:
			objective = "RECUPERA %d PIEZAS ÁMBAR" % CONTRACT_AMBER_TARGET
		ContractType.CORAL_HAUL:
			objective = "RECUPERA %d PIEZA CORAL" % CONTRACT_CORAL_TARGET
		ContractType.HIGH_VALUE_HAUL:
			objective = "ASEGURA %d CR. DE CARGA" % CONTRACT_HAUL_TARGET
		ContractType.CLEAN_EXTRACTION:
			objective = "EXTRAE SIN GOLPES Y CON %d CR." % CONTRACT_CLEAN_TARGET
		ContractType.FAST_EXTRACTION:
			objective = "EXTRAE EN ≤%s CON %d CR." % [_format_time(CONTRACT_FAST_TIME_TARGET), CONTRACT_FAST_CARGO_TARGET]
	if objective.is_empty():
		return "NUEVO CONTRATO"
	return "NUEVO CONTRATO · %s · PREMIO %d CR." % [objective, _contract_reward()]


func _apply_upgrades() -> void:
	player.max_speed = 270.0 + engine_level * 45.0
	player.acceleration = 720.0 + engine_level * 110.0
	player.boost_cooldown = 2.4 - capacitor_level * 0.3


func _set_toast(message: String, priority: int = TOAST_PRIORITY_INFO, force: bool = false) -> void:
	if not force and toast_time > 0.0 and priority < toast_priority:
		return
	toast = message
	toast_time = 2.4
	toast_priority = priority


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


func _play_sfx(stream: AudioStream, pitch_scale: float = 1.0, priority: int = TOAST_PRIORITY_INFO) -> void:
	if not sound_effects_enabled:
		return
	if sfx_player.playing and priority < sfx_priority:
		return
	sfx_priority = priority
	sfx_player.stream = stream
	sfx_player.pitch_scale = pitch_scale
	sfx_player.play()


func _refresh_hud() -> void:
	var status_panel_left := -365.0
	var status_label_left := -350.0
	var status_panel_bottom := 151.0
	var status_label_bottom := 142.0
	var controls_panel_top := -150.0
	var controls_label_top := -138.0
	var status_font_size := 13
	var controls_font_size := 14
	if state == GameState.BASE:
		status_panel_left = -465.0
		status_label_left = -450.0
		status_panel_bottom = 410.0
		status_label_bottom = 390.0
		status_font_size = 14
	elif state == GameState.EXPEDITION:
		status_panel_bottom = 238.0
		status_label_bottom = 228.0
	elif state == GameState.PAUSED:
		status_panel_bottom = 280.0
		status_label_bottom = 270.0
	elif state == GameState.RESULTS:
		controls_panel_top = -245.0
		controls_label_top = -233.0
	status_panel.offset_left = status_panel_left
	status_panel.offset_bottom = status_panel_bottom
	status_label.offset_left = status_label_left
	status_label.offset_bottom = status_label_bottom
	controls_panel.offset_top = controls_panel_top
	controls_label.offset_top = controls_label_top
	if status_label.get_theme_font_size("font_size") != status_font_size:
		status_label.add_theme_font_size_override("font_size", status_font_size)
	if controls_label.get_theme_font_size("font_size") != controls_font_size:
		controls_label.add_theme_font_size_override("font_size", controls_font_size)
	title_label.text = "CHATARRA ESPACIAL"
	subtitle_label.add_theme_color_override("font_color", Color("b0c2ca"))
	status_label.add_theme_color_override("font_color", Color("77d8d0"))
	pause_overlay.visible = state == GameState.PAUSED
	hazard_field.visible = state == GameState.EXPEDITION or state == GameState.PAUSED
	var expedition_active := state == GameState.EXPEDITION or state == GameState.PAUSED
	var cargo_at_risk := expedition_active and cargo_value > 0
	var bonus_ready := cargo_at_risk and (
		_contract_is_complete()
		or _salvage_diversity_bonus() > 0
		or _streak_reward_for(current_extraction_streak + 1) > 0
	)
	for beacon in beacons:
		beacon.set_extraction_status(cargo_at_risk, bonus_ready)
	var repair_target: ScrapPickup
	if expedition_active and hull < _max_hull():
		repair_target = loot_field.nearest_pickup(ScrapPickup.Kind.REPAIR, player.global_position)
	loot_field.set_repair_target(repair_target)
	var diversity_target: ScrapPickup
	if expedition_active:
		diversity_target = _nearest_salvage_diversity_target()
	loot_field.set_diversity_target(diversity_target)
	var cargo_guidance_target: ScrapPickup
	var cargo_contract_active := (
		contract_type == ContractType.HIGH_VALUE_HAUL
		or (contract_type == ContractType.CLEAN_EXTRACTION and damage_taken_this_run == 0)
		or (contract_type == ContractType.FAST_EXTRACTION and elapsed_time <= CONTRACT_FAST_TIME_TARGET)
	)
	if expedition_active and cargo_contract_active and not _contract_is_complete():
		cargo_guidance_target = _nearest_fitting_salvage_target()
	loot_field.set_cargo_guidance_target(cargo_guidance_target)
	var cargo_blocked_target: ScrapPickup
	if expedition_active:
		cargo_blocked_target = _nearest_blocked_contract_target()
		if cargo_blocked_target == null:
			cargo_blocked_target = _nearest_blocked_diversity_target()
	loot_field.set_cargo_blocked_target(cargo_blocked_target)
	match state:
		GameState.BASE:
			var offer_count := _contract_offer_count()
			selected_contract_offer_index = clampi(selected_contract_offer_index, 0, offer_count - 1)
			var upcoming_contract_type := contract_deck[selected_contract_offer_index]
			var contract_cycle_position := CONTRACTS_PER_CYCLE - contract_deck.size() + 1
			subtitle_label.text = "SONDA %02d · OFERTA %d/%d · %s" % [1 + engine_level, selected_contract_offer_index + 1, offer_count, _contract_preview(upcoming_contract_type)]
			subtitle_label.add_theme_color_override("font_color", _contract_preview_color(upcoming_contract_type))
			var fastest_display := _format_time(fastest_extraction_time) if fastest_extraction_time > 0.0 else "—"
			var best_salvage_rate_display := "%d CR/MIN" % best_salvage_rate_per_minute if best_salvage_rate_per_minute > 0 else "—"
			var extraction_rate := 0
			if total_expeditions > 0:
				extraction_rate = roundi(float(successful_extractions) / float(total_expeditions) * 100.0)
			status_label.text = "● CRÉDITOS %d · MEJOR %d\nSALIDAS %d · ÉXITO %d%%\nPERDIDAS %d · ABANDONOS %d\nCARGA PERDIDA %d CR.\nBONUS %d · RACHA %d (RÉCORD %d)\nCICLO %d/%d · ASEG. %d/%d\nOFERTA %d/%d · CICLOS %d\nRÁPIDO %s · RITMO %s\n%s" % [credits, best_run_value, total_expeditions, extraction_rate, lost_expeditions, abandoned_expeditions, total_lost_cargo_value, contract_bonuses_collected, current_extraction_streak, best_extraction_streak, contract_cycle_position, CONTRACTS_PER_CYCLE, _secured_contract_count(), CONTRACTS_PER_CYCLE, selected_contract_offer_index + 1, offer_count, completed_contract_cycles, fastest_display, best_salvage_rate_display, _best_runs_text()]
			status_label.text += "\nCHATARRA T/A/C %d/%d/%d" % [collected_salvage_by_kind[ScrapPickup.Kind.TURQUOISE], collected_salvage_by_kind[ScrapPickup.Kind.AMBER], collected_salvage_by_kind[ScrapPickup.Kind.CORAL]]
			if total_repair_kits_used > 0 or total_impacts_taken > 0 or total_successful_evasions > 0:
				status_label.text += "\nKITS %d · IMPACTOS %d · ESQUIVAS %d" % [total_repair_kits_used, total_impacts_taken, total_successful_evasions]
			if total_impacts_taken > 0:
				var impact_source_summary := "IMPACTOS · MINA %d · DRON %d" % [total_mine_impacts_taken, total_drone_impacts_taken]
				if total_unclassified_impacts_taken > 0:
					impact_source_summary += " · SIN DESGLOSE %d" % total_unclassified_impacts_taken
				status_label.text += "\n%s" % impact_source_summary
			status_label.text += "\n%s" % _contract_cycle_checklist_text()
			status_label.text += "\n✓ ASEG. · ▶ ACT. · ★ LISTO · × FALLIDO · — PEND."
			status_label.text += "\nMUESTRA 3 TIPOS +12 · CICLO +35 CR."
			var shake_status := "SÍ" if camera_shake_enabled else "NO"
			var sound_status := _sound_output_status()
			var offer_selection_hint := "[Q/E / ←/→] ELEGIR OFERTA" if offer_count > 1 else "OFERTA ÚNICA · ÚLTIMA DEL CICLO"
			if offer_count == 1 and _secured_contract_count() == CONTRACTS_PER_CYCLE - 1:
				offer_selection_hint = "OFERTA FINAL · +35 CR. AL CUMPLIR Y EXTRAER"
			controls_label.text = "[ENTER / A] INICIAR · %s\n[1 / X] BODEGA +6 / +1 SEÑAL · NIV %d/2 · %s   [2 / Y] MOTOR +45 VEL. / +110 ACEL. · NIV %d/2 · %s\n[3 / B] BATERÍA +20 s · NIV %d/2 · %s   [4 / LB] BLINDAJE +1 · NIV %d/2 · %s\n[5 / ↑] ESCÁNER +40 u. · NIV %d/2 · %s   [6 / ↓] CONDENSADOR −0,3 s · NIV %d/2 · %s\n[F5 / R3] SACUDIDA %s · [F6 / L3] SONIDOS %s · [F7/F8] VOLUMEN %d%% · [F11] PANTALLA\n%s" % [offer_selection_hint, capacity_level, _upgrade_price("capacity", capacity_level), engine_level, _upgrade_price("engine", engine_level), battery_level, _upgrade_price("battery", battery_level), armor_level, _upgrade_price("armor", armor_level), scanner_level, _upgrade_price("scanner", scanner_level), capacitor_level, _upgrade_price("capacitor", capacitor_level), shake_status, sound_status, sound_volume_percent, toast if toast_time > 0.0 else ""]
		GameState.EXPEDITION:
			var contract_marker := ""
			if _contract_is_complete():
				contract_marker = "✓ "
			elif (contract_type == ContractType.CLEAN_EXTRACTION and damage_taken_this_run > 0) or (contract_type == ContractType.FAST_EXTRACTION and elapsed_time > CONTRACT_FAST_TIME_TARGET):
				contract_marker = "× "
			subtitle_label.text = contract_marker + _beacon_guidance()
			var time_display := _format_time(remaining_time)
			if remaining_time <= 20.0:
				time_display = "⚠  " + time_display
			var hull_display := "CASCO  %d/%d" % [hull, _max_hull()]
			var hull_fill := float(hull) / float(_max_hull())
			if hull == 1:
				hull_display += "  ·  CRÍTICO"
			elif hull_fill <= 0.5:
				hull_display += "  ·  BAJO"
			status_label.text = "⏱  %s\n%s  ·  %s" % [time_display, _cargo_status_text(), hull_display]
			var remaining_field_objects := loot_field.active_pickup_count()
			var remaining_field_salvage_value := loot_field.active_salvage_value()
			status_label.text += "\n%s" % _field_composition_text()
			if remaining_field_salvage_value > 0:
				status_label.text += "\nVALOR EN CAMPO · %d CR." % remaining_field_salvage_value
			if remaining_field_objects == 0:
				status_label.text += " · CAMPO AGOTADO"
			else:
				status_label.text += _repair_kit_guidance()
			var projected_value := _projected_extraction_value()
			status_label.text += "\nCOBRO %d CR. (%d CARGA + %d BONUS) · MUESTRA %d/3" % [projected_value, cargo_value, projected_value - cargo_value, _salvage_diversity_count()]
			var projected_bonus_sources := _projected_extraction_bonus_text()
			if not projected_bonus_sources.is_empty():
				status_label.text += "\n%s" % projected_bonus_sources
			status_label.text += "\n%s" % _salvage_diversity_guidance()
			status_label.text += "\n%s" % _contract_cycle_checklist_text()
			if successful_evasions_this_run > 0:
				status_label.text += "\nEMBESTIDAS ESQUIVADAS %d" % successful_evasions_this_run
			var cargo_fill := float(cargo_slots) / float(_cargo_capacity())
			var nearest_mine := hazard_field.nearest_mine_to(player.global_position)
			var mine_distance := INF
			if nearest_mine != null:
				mine_distance = player.global_position.distance_to(nearest_mine.global_position)
			hazard_field.set_scanner_target(
				nearest_mine if mine_distance <= _mine_warning_distance() else null,
				mine_distance <= MINE_CRITICAL_DISTANCE
			)
			var current_mine_warning_level := 0
			if mine_distance <= MINE_CRITICAL_DISTANCE:
				current_mine_warning_level = 2
			elif mine_distance <= _mine_warning_distance():
				current_mine_warning_level = 1
			if nearest_mine != null:
				_update_mine_warning(nearest_mine, current_mine_warning_level)
			if nearest_mine != null:
				if mine_distance <= _mine_warning_distance():
					var mine_warning := "⚠ MINA" if mine_distance <= MINE_CRITICAL_DISTANCE else "MINA CERCA"
					status_label.text += "\n%s %d u. %s" % [mine_warning, roundi(mine_distance), _direction_glyph(nearest_mine.global_position)]
			var drone_entry_countdown := _drone_entry_countdown_seconds()
			if drone_entry_countdown >= 0:
				status_label.text += "\nRADAR · DRON ENTRA EN %d S" % drone_entry_countdown
			var drone_windup_countdown := drone.windup_countdown()
			if drone_windup_countdown >= 0.0:
				var drone_attack_label := "TE ANTICIPA" if drone.windup_is_intercepting() else "FIJA TU POSICIÓN"
				status_label.text += "\nDRON · %s · IMPACTO EN %0.1f S" % [drone_attack_label, drone_windup_countdown]
			var drone_recovery_countdown := drone.recovery_countdown()
			if drone_recovery_countdown >= 0.0:
				status_label.text += "\nDRON EN RECUPERACIÓN · REATAQUE EN %0.1f S" % drone_recovery_countdown
			var fast_contract_urgent := (
				contract_type == ContractType.FAST_EXTRACTION
				and elapsed_time >= CONTRACT_FAST_TIME_TARGET - CONTRACT_FAST_WARNING_LEAD
			)
			var drone_entry_urgent := drone_entry_countdown >= 0 and drone_entry_countdown <= 3
			var drone_attack_urgent := drone_windup_countdown >= 0.0
			var clean_contract_failed := contract_type == ContractType.CLEAN_EXTRACTION and damage_taken_this_run > 0
			if remaining_time <= 20.0 or hull <= 1 or cargo_fill >= 1.0 or mine_distance <= MINE_CRITICAL_DISTANCE or fast_contract_urgent or drone_entry_urgent or drone_attack_urgent or clean_contract_failed:
				status_label.add_theme_color_override("font_color", Color("f08268"))
			elif hull_fill <= 0.5 or cargo_fill >= 0.75 or mine_distance <= _mine_warning_distance():
				status_label.add_theme_color_override("font_color", Color("f2bb5d"))
			var navigation_critical := remaining_time <= 20.0 or hull <= 1 or cargo_fill >= 1.0 or mine_distance <= MINE_CRITICAL_DISTANCE or fast_contract_urgent or drone_entry_urgent or drone_attack_urgent or clean_contract_failed
			var navigation_warning := hull_fill <= 0.5 or cargo_fill >= 0.75 or mine_distance <= _mine_warning_distance()
			if navigation_critical:
				subtitle_label.add_theme_color_override("font_color", Color("f08268"))
			elif navigation_warning:
				subtitle_label.add_theme_color_override("font_color", Color("f2bb5d"))
			elif _contract_is_complete():
				subtitle_label.add_theme_color_override("font_color", Color("edbd65"))
			var boost_status := "ESQUIVA %0.1f s" % boost_evasion_remaining if boost_evasion_remaining > 0.0 else ("LISTO" if player.boost_cooldown_remaining <= 0.0 else "RECARGA %0.1f s" % maxf(0.1, player.boost_cooldown_remaining))
			var expedition_shake_status := "SÍ" if camera_shake_enabled else "NO"
			var expedition_sound_status := _sound_output_status()
			var current_salvage_rate := _salvage_rate_per_minute()
			var rate_record_status := _salvage_rate_record_status(current_salvage_rate)
			var expedition_hint := "MINAS Y DRON DAÑAN EL CASCO"
			if remaining_field_objects == 0:
				expedition_hint = "CAMPO AGOTADO · NO QUEDAN RECOGIBLES"
			if cargo_fill >= 1.0:
				expedition_hint = "BODEGA LLENA · VUELVE A UNA BALIZA"
			controls_label.text = "WASD / FLECHAS / STICK: MOVER    E / A: EXTRAER CON CARGA    ESC / START: PAUSA · F11: PANTALLA\nESPACIO / RB: IMPULSO-EVASIÓN %s · F5 / R3: SACUDIDA %s · F6 / L3: SONIDO %s · F7/F8: %d%%\n%s\n%s\nA BORDO: %d cr. · REPARACIONES %d · RITMO %d CR/MIN%s · %s · %s" % [boost_status, expedition_shake_status, expedition_sound_status, sound_volume_percent, ScrapPickup.hud_legend(salvaged_by_kind), _contract_progress_text(), cargo_value, repair_kits_used, current_salvage_rate, rate_record_status, _extraction_streak_status(), toast if toast_time > 0.0 else expedition_hint]
		GameState.PAUSED:
			subtitle_label.text = "EXPEDICIÓN EN PAUSA"
			var paused_field_object_count := loot_field.active_pickup_count()
			var paused_field_salvage_value := loot_field.active_salvage_value()
			var paused_salvage_rate := _salvage_rate_per_minute()
			var paused_pickup_status := "%s · %s" % [_field_composition_text(), _extraction_streak_status()]
			paused_pickup_status += " · RITMO %d CR/MIN%s" % [paused_salvage_rate, _salvage_rate_record_status(paused_salvage_rate)]
			paused_pickup_status += " · USADOS %d" % repair_kits_used
			if paused_field_object_count == 0:
				paused_pickup_status += " · CAMPO AGOTADO"
			else:
				paused_pickup_status += _repair_kit_guidance()
			var paused_projected_value := _projected_extraction_value()
			var paused_payout_summary := "COBRO %d CR. (%d CARGA + %d BONUS) · MUESTRA %d/3" % [paused_projected_value, cargo_value, paused_projected_value - cargo_value, _salvage_diversity_count()]
			var paused_boost_status := "IMPULSO LISTO" if player.boost_cooldown_remaining <= 0.0 else "IMPULSO · RECARGA %0.1f S" % maxf(0.1, player.boost_cooldown_remaining)
			var paused_nearest_mine := hazard_field.nearest_mine_to(player.global_position)
			var paused_mine_summary := "MINA MÁS CERCANA · —"
			var paused_mine_distance := INF
			if paused_nearest_mine != null:
				paused_mine_distance = player.global_position.distance_to(paused_nearest_mine.global_position)
				paused_mine_summary = "MINA MÁS CERCANA · %d u. %s" % [roundi(paused_mine_distance), _direction_glyph(paused_nearest_mine.global_position)]
			var paused_beacon_guidance := _beacon_guidance()
			var paused_drone_entry_seconds := _drone_entry_countdown_seconds()
			var paused_drone_countdown := "RADAR · DRON ENTRA EN %d S" % paused_drone_entry_seconds if paused_drone_entry_seconds >= 0 else ""
			var paused_drone_windup_countdown := drone.windup_countdown()
			var paused_drone_recovery_countdown := drone.recovery_countdown()
			var paused_drone_attack_urgent := paused_drone_windup_countdown >= 0.0
			var paused_hull_fill := float(hull) / float(_max_hull())
			var paused_cargo_fill := float(cargo_slots) / float(_cargo_capacity())
			var paused_fast_contract_urgent := (
				contract_type == ContractType.FAST_EXTRACTION
				and elapsed_time >= CONTRACT_FAST_TIME_TARGET - CONTRACT_FAST_WARNING_LEAD
			)
			var paused_drone_entry_urgent := paused_drone_entry_seconds >= 0 and paused_drone_entry_seconds <= 3
			var paused_clean_contract_failed := contract_type == ContractType.CLEAN_EXTRACTION and damage_taken_this_run > 0
			if remaining_time <= 20.0 or hull <= 1 or paused_cargo_fill >= 1.0 or paused_mine_distance <= MINE_CRITICAL_DISTANCE or paused_fast_contract_urgent or paused_drone_entry_urgent or paused_drone_attack_urgent or paused_clean_contract_failed:
				status_label.add_theme_color_override("font_color", Color("f08268"))
			elif paused_hull_fill <= 0.5 or paused_cargo_fill >= 0.75 or paused_mine_distance <= _mine_warning_distance():
				status_label.add_theme_color_override("font_color", Color("f2bb5d"))
			status_label.text = "⏸  %s · RIESGO %d CR.\n%s  ·  CASCO  %d/%d\n%s\n%s\n%s\n%s\n%s\n%s" % [_format_time(remaining_time), paused_projected_value, _cargo_status_text(), hull, _max_hull(), paused_pickup_status, _contract_pause_summary(), paused_payout_summary, paused_boost_status, paused_mine_summary, paused_beacon_guidance]
			if paused_field_salvage_value > 0:
				status_label.text += "\nVALOR EN CAMPO · %d CR." % paused_field_salvage_value
			if not paused_drone_countdown.is_empty():
				status_label.text += "\n%s" % paused_drone_countdown
			if paused_drone_windup_countdown >= 0.0:
				var paused_attack_label := "TE ANTICIPA" if drone.windup_is_intercepting() else "FIJA TU POSICIÓN"
				status_label.text += "\nDRON · %s · IMPACTO EN %0.1f S" % [paused_attack_label, paused_drone_windup_countdown]
			if paused_drone_recovery_countdown >= 0.0:
				status_label.text += "\nDRON EN RECUPERACIÓN · REATAQUE EN %0.1f S" % paused_drone_recovery_countdown
			if successful_evasions_this_run > 0:
				status_label.text += "\nEMBESTIDAS ESQUIVADAS %d" % successful_evasions_this_run
			var paused_bonus_sources := _projected_extraction_bonus_text()
			if not paused_bonus_sources.is_empty():
				status_label.text += "\n%s" % paused_bonus_sources
			status_label.text += "\n%s" % _contract_cycle_checklist_text()
			var shake_status := "ACTIVA" if camera_shake_enabled else "DESACTIVADA"
			var sound_status := _sound_output_status()
			var pause_heading := "PAUSA"
			if abandon_confirmation_pending:
				pause_heading = "¿ABANDONAR? · RIESGO %d CR." % paused_projected_value
			else:
				if paused_field_salvage_value > 0:
					pause_heading += " · CAMPO %d CR." % paused_field_salvage_value
				if paused_drone_entry_seconds >= 0:
					pause_heading += " · DRON ENTRA EN %d S" % paused_drone_entry_seconds
				if paused_drone_attack_urgent:
					pause_heading += " · IMPACTO EN %0.1f S" % paused_drone_windup_countdown
			var abandon_hint := "B / RETROCESO: ABANDONAR · PULSA DOS VECES SEGUIDAS"
			if abandon_confirmation_pending:
				abandon_hint = "B / RETROCESO OTRA VEZ: CONFIRMAR · %d S" % ceili(abandon_confirmation_remaining)
			pause_label.add_theme_color_override(
				"font_color",
				Color("f08268") if paused_drone_entry_urgent or paused_drone_attack_urgent or abandon_confirmation_pending else Color("77d8d0")
			)
			pause_label.text = "%s\nESC / ENTER / START / A PARA REANUDAR\nF5 / R3: SACUDIDA %s\nF6 / L3: SONIDOS %s\nF7 / CRUCETA ←: BAJAR · F8 / CRUCETA →: SUBIR VOLUMEN %d%%\n%s\n%s" % [pause_heading, shake_status, sound_status, sound_volume_percent, abandon_hint, ScrapPickup.diversity_checklist(salvaged_by_kind)]
			controls_label.text = "[ESC / ENTER / START / A] REANUDAR · [F5 / R3] SACUDIDA %s · [F6 / L3] SONIDOS %s · [F7 / CRUCETA ←] BAJAR / [F8 / CRUCETA →] SUBIR VOLUMEN %d%% · [F11] PANTALLA\n%s" % [shake_status, sound_status, sound_volume_percent, toast if toast_time > 0.0 else ""]
		GameState.RESULTS:
			title_label.text = "RESULTADO DE EXPEDICIÓN"
			var display_mode_text := "PANTALLA COMPLETA" if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN else "VENTANA"
			subtitle_label.text = "SALIDAS %d · EXTRAÍDAS %d · PERDIDAS %d · %s" % [total_expeditions, successful_extractions, lost_expeditions, display_mode_text]
			status_label.text = "●  SALDO  %d CR.\nMEJOR BOTÍN  %d CR.\nEXTRACCIONES %d" % [credits, best_run_value, successful_extractions]
			var result_shake_status := "ACTIVA" if camera_shake_enabled else "DESACTIVADA"
			var result_sound_status := _sound_output_status()
			controls_label.text = "%s\n[F5 / R3] SACUDIDA %s · [F6 / L3] SONIDOS %s · [F7 / CRUCETA ←] BAJAR · [F8 / CRUCETA →] SUBIR VOLUMEN %d%% · [ENTER / A / ESC] VOLVER A LA BASE · [F11] PANTALLA" % [result_message, result_shake_status, result_sound_status, sound_volume_percent]


func _update_mine_warning(mine: MineHazard, current_level: int) -> void:
	if current_level <= 0:
		return
	var mine_id := mine.get_instance_id()
	var previous_level := int(mine_warning_levels.get(mine_id, 0))
	if current_level > previous_level:
		var warning_priority := TOAST_PRIORITY_CRITICAL if current_level == 2 else TOAST_PRIORITY_ALERT
		_set_toast("ALERTA · MINA INMEDIATA" if current_level == 2 else "RADAR · MINA CERCANA", warning_priority)
		_play_sfx(SFX_WARNING, 1.0, warning_priority)
		mine_warning_levels[mine_id] = current_level


func _toggle_camera_shake() -> void:
	var previous_value := camera_shake_enabled
	camera_shake_enabled = not camera_shake_enabled
	if not _save_progress():
		camera_shake_enabled = previous_value
		if state == GameState.RESULTS:
			result_message += "\nNO SE PUDO GUARDAR EL AJUSTE DE SACUDIDA"
		else:
			_set_toast("NO SE PUDO GUARDAR EL AJUSTE", TOAST_PRIORITY_CRITICAL)
	else:
		if state == GameState.RESULTS:
			result_message += "\nSACUDIDA DE CÁMARA %s" % ("ACTIVADA" if camera_shake_enabled else "DESACTIVADA")
		else:
			_set_toast("SACUDIDA DE CÁMARA %s" % ("ACTIVADA" if camera_shake_enabled else "DESACTIVADA"))
	if not camera_shake_enabled:
		camera_shake_remaining = 0.0
		player_camera.offset = Vector2.ZERO
	_refresh_hud()


func _toggle_sound_effects() -> void:
	var previous_value := sound_effects_enabled
	sound_effects_enabled = not sound_effects_enabled
	if not _save_progress():
		sound_effects_enabled = previous_value
		if state == GameState.RESULTS:
			result_message += "\nNO SE PUDO GUARDAR EL AJUSTE DE SONIDO"
		else:
			_set_toast("NO SE PUDO GUARDAR EL AJUSTE", TOAST_PRIORITY_CRITICAL)
	else:
		player.set_sound_enabled(sound_effects_enabled)
		if not sound_effects_enabled:
			sfx_player.stop()
		var sound_message := "SILENCIADOS" if not sound_effects_enabled else ("ACTIVOS · VOLUMEN 0%" if sound_volume_percent == 0 else "ACTIVADOS")
		_set_toast("SONIDOS %s" % sound_message)
	_refresh_hud()


func _sound_output_status() -> String:
	if not sound_effects_enabled:
		return "SILENCIADOS"
	if sound_volume_percent == 0:
		return "SIN VOLUMEN"
	return "ACTIVOS"


func _adjust_sound_volume(direction: int) -> void:
	var previous_value := sound_volume_percent
	sound_volume_percent = clampi(sound_volume_percent + direction, 0, 100)
	if sound_volume_percent == previous_value:
		_set_toast("VOLUMEN %s" % ("MÍNIMO" if direction < 0 else "MÁXIMO"))
		_refresh_hud()
		return
	if not _save_progress():
		sound_volume_percent = previous_value
		if state == GameState.RESULTS:
			result_message += "\nNO SE PUDO GUARDAR EL VOLUMEN"
		else:
			_set_toast("NO SE PUDO GUARDAR EL AJUSTE", TOAST_PRIORITY_CRITICAL)
	else:
		_apply_sound_volume()
		if state != GameState.RESULTS:
			_set_toast("VOLUMEN %d%%" % sound_volume_percent)
		if state == GameState.BASE and sound_effects_enabled:
			_play_sfx(SFX_COLLECT, 1.0, TOAST_PRIORITY_BRIEFING)
	_refresh_hud()


func _apply_sound_volume() -> void:
	var volume_offset_db := linear_to_db(float(sound_volume_percent) / 100.0) if sound_volume_percent > 0 else -80.0
	var volume_db := BASE_SOUND_VOLUME_DB + volume_offset_db
	sfx_player.volume_db = volume_db
	player.set_sound_volume(volume_db)


func _toggle_fullscreen() -> void:
	var was_fullscreen := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	var previous_value := was_fullscreen
	fullscreen_enabled = not was_fullscreen
	if not _save_progress():
		fullscreen_enabled = previous_value
		if state == GameState.RESULTS:
			result_message += "\nNO SE PUDO GUARDAR EL AJUSTE DE PANTALLA"
		else:
			_set_toast("NO SE PUDO GUARDAR EL AJUSTE", TOAST_PRIORITY_CRITICAL)
	else:
		var new_window_mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen_enabled else DisplayServer.WINDOW_MODE_WINDOWED
		DisplayServer.window_set_mode(new_window_mode)
		if state != GameState.RESULTS:
			_set_toast("PANTALLA COMPLETA" if fullscreen_enabled else "MODO VENTANA")
	_refresh_hud()


func _upgrade_cost(upgrade: String, level: int) -> int:
	match upgrade:
		"capacity": return 25 + level * 20
		"engine": return 35 + level * 25
		"battery": return 30 + level * 20
		"armor": return 40 + level * 30
		"scanner": return 30 + level * 25
		"capacitor": return 35 + level * 25
	return 0


func _upgrade_price(upgrade: String, level: int) -> String:
	if level >= 2:
		return "MAX"
	return "%d cr." % _upgrade_cost(upgrade, level)


func _upgrade_confirmation(upgrade: String) -> String:
	match upgrade:
		"capacity":
			return "BODEGA +6 · +1 SEÑAL · TOTAL %d HUECOS" % _cargo_capacity()
		"engine":
			return "MOTOR · VELOCIDAD %d · ACELERACIÓN %d" % [roundi(player.max_speed), roundi(player.acceleration)]
		"battery":
			return "BATERÍA +20 S · EXPEDICIÓN %d S" % int(BASE_RUN_TIME + battery_level * 20.0)
		"armor":
			return "BLINDAJE +1 · CASCO %d PUNTOS" % _max_hull()
		"scanner":
			return "ESCÁNER +40 U. · AVISO %d U." % roundi(_mine_warning_distance())
		"capacitor":
			var cooldown_text := "%.1f" % player.boost_cooldown
			cooldown_text = cooldown_text.replace(".", ",")
			return "CONDENSADOR · RECARGA %s S" % cooldown_text
	return "MEJORA INSTALADA"


func _beacon_guidance() -> String:
	var nearest_beacon := _nearest_beacon_to_player()
	var distance := player.global_position.distance_to(nearest_beacon.global_position)
	var zone_label := "SUPERFICIAL · PIEZAS COMUNES"
	if distance >= 320.0:
		zone_label = "PROFUNDA · MÁS CHATARRA RARA"
	elif distance >= 180.0:
		zone_label = "INTERMEDIA · BOTÍN MIXTO"
	if distance <= nearest_beacon.interaction_radius:
		if cargo_value > 0:
			return "BALIZA ALCANZADA · COBRO %d CR. · PULSA E / A PARA EXTRAER" % _projected_extraction_value()
		return "BALIZA AQUÍ · RECOGE CHATARRA ANTES DE EXTRAER"
	var direction := _direction_glyph(nearest_beacon.global_position)
	var approach_distance := _distance_to_beacon_range(nearest_beacon)
	if cargo_value > 0:
		var estimated_return_time := _estimated_beacon_return_time(nearest_beacon)
		if remaining_time <= estimated_return_time + 8.0:
			return "RIESGO %d CR. · REGRESO ~%d S · QUEDAN %s · %s" % [_projected_extraction_value(), estimated_return_time, _format_time(remaining_time), direction]
		return "EN RIESGO %d CR. · %s · ALCANCE %d u. %s" % [_projected_extraction_value(), zone_label, approach_distance, direction]
	return "%s · ALCANCE %d u. %s" % [zone_label, approach_distance, direction]


func _estimated_beacon_return_time(beacon: ExtractionBeacon) -> int:
	var conservative_speed := maxf(1.0, player.max_speed * 0.75)
	var travel_seconds := _beacon_approach_distance(beacon) / conservative_speed
	return ceili(travel_seconds + 2.0)


func _drone_entry_countdown_seconds() -> int:
	if not drone_warning_sent or drone_active:
		return -1
	return ceili(maxf(0.0, DRONE_ENTRY_TIME - elapsed_time))


func _nearest_beacon_to_player() -> ExtractionBeacon:
	var nearest_beacon: ExtractionBeacon = beacons[0]
	var nearest_distance := _beacon_approach_distance(nearest_beacon)
	for beacon in beacons:
		var candidate_distance := _beacon_approach_distance(beacon)
		if candidate_distance < nearest_distance:
			nearest_beacon = beacon
			nearest_distance = candidate_distance
	return nearest_beacon


func _distance_to_beacon_range(beacon: ExtractionBeacon) -> int:
	return maxi(0, ceili(_beacon_approach_distance(beacon)))


func _beacon_approach_distance(beacon: ExtractionBeacon) -> float:
	var center_distance := player.global_position.distance_to(beacon.global_position)
	return maxf(0.0, center_distance - beacon.interaction_radius)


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
	var data: Variant = _read_progress_data(SAVE_PATH)
	var recovered_save := false
	if not _is_progress_data_valid(data):
		var recovery_paths: Array[String] = [SAVE_TEMP_PATH, SAVE_BACKUP_PATH]
		for recovery_path in recovery_paths:
			var recovery_data: Variant = _read_progress_data(recovery_path)
			if not _is_progress_data_valid(recovery_data):
				continue
			if FileAccess.file_exists(SAVE_PATH) and not _remove_file_if_exists(SAVE_PATH):
				_set_toast("NO SE PUDO RECUPERAR EL GUARDADO", TOAST_PRIORITY_CRITICAL)
				return
			var restore_error := DirAccess.rename_absolute(
				ProjectSettings.globalize_path(recovery_path),
				ProjectSettings.globalize_path(SAVE_PATH)
			)
			if restore_error != OK:
				_set_toast("NO SE PUDO RECUPERAR EL GUARDADO", TOAST_PRIORITY_CRITICAL)
				return
			data = recovery_data
			recovered_save = true
			break
		if not recovered_save:
			var save_files_exist := (
				FileAccess.file_exists(SAVE_PATH)
				or FileAccess.file_exists(SAVE_TEMP_PATH)
				or FileAccess.file_exists(SAVE_BACKUP_PATH)
			)
			if save_files_exist:
				_set_toast("GUARDADO DAÑADO · SE INICIA CAMPAÑA NUEVA", TOAST_PRIORITY_CRITICAL)
			return
	credits = maxi(0, int(data.get("credits", 0)))
	capacity_level = clampi(int(data.get("capacity_level", 0)), 0, 2)
	engine_level = clampi(int(data.get("engine_level", 0)), 0, 2)
	battery_level = clampi(int(data.get("battery_level", 0)), 0, 2)
	armor_level = clampi(int(data.get("armor_level", 0)), 0, 2)
	scanner_level = clampi(int(data.get("scanner_level", 0)), 0, 2)
	capacitor_level = clampi(int(data.get("capacitor_level", 0)), 0, 2)
	best_run_value = maxi(0, int(data.get("best_run_value", 0)))
	total_expeditions = maxi(0, int(data.get("total_expeditions", 0)))
	successful_extractions = mini(maxi(0, int(data.get("successful_extractions", 0))), total_expeditions)
	lost_expeditions = mini(maxi(0, int(data.get("lost_expeditions", 0))), total_expeditions - successful_extractions)
	abandoned_expeditions = clampi(int(data.get("abandoned_expeditions", 0)), 0, lost_expeditions)
	contract_bonuses_collected = clampi(int(data.get("contract_bonuses_collected", 0)), 0, successful_extractions)
	completed_contract_cycles = maxi(0, int(data.get("completed_contract_cycles", 0)))
	current_extraction_streak = clampi(int(data.get("current_extraction_streak", 0)), 0, successful_extractions)
	best_extraction_streak = maxi(current_extraction_streak, maxi(0, int(data.get("best_extraction_streak", 0))))
	total_lost_cargo_value = maxi(0, int(data.get("total_lost_cargo_value", 0)))
	total_impacts_taken = maxi(0, int(data.get("total_impacts_taken", 0)))
	if data.has("total_mine_impacts_taken") and data.has("total_drone_impacts_taken"):
		total_mine_impacts_taken = maxi(0, int(data.get("total_mine_impacts_taken", 0)))
		total_drone_impacts_taken = maxi(0, int(data.get("total_drone_impacts_taken", 0)))
		total_unclassified_impacts_taken = maxi(
			0,
			int(data.get("total_unclassified_impacts_taken", total_impacts_taken - total_mine_impacts_taken - total_drone_impacts_taken))
		)
	else:
		total_unclassified_impacts_taken = total_impacts_taken
	total_successful_evasions = maxi(0, int(data.get("total_successful_evasions", 0)))
	fastest_extraction_time = maxf(0.0, float(data.get("fastest_extraction_time", 0.0)))
	best_salvage_rate_per_minute = maxi(0, int(data.get("best_salvage_rate_per_minute", 0)))
	total_repair_kits_used = maxi(0, int(data.get("total_repair_kits_used", 0)))
	collected_salvage_by_kind = [0, 0, 0]
	var saved_collected_salvage: Variant = data.get("collected_salvage_by_kind", [])
	if saved_collected_salvage is Array:
		for index in mini(collected_salvage_by_kind.size(), saved_collected_salvage.size()):
			collected_salvage_by_kind[index] = maxi(0, int(saved_collected_salvage[index]))
	last_contract_type = clampi(int(data.get("last_contract_type", -1)), -1, ContractType.CORAL_HAUL)
	contract_deck.clear()
	var saved_contract_deck: Variant = data.get("contract_deck", [])
	if saved_contract_deck is Array:
		for saved_contract in saved_contract_deck:
			contract_deck.append(int(saved_contract))
	contract_deck.erase(last_contract_type)
	if contract_deck.is_empty():
		selected_contract_offer_index = 0
	else:
		selected_contract_offer_index = clampi(int(data.get("selected_contract_offer_index", 0)), 0, _contract_offer_count() - 1)
	secured_contracts_this_cycle.clear()
	var saved_secured_contracts: Variant = data.get("secured_contracts_this_cycle", [])
	if saved_secured_contracts is Array:
		for saved_contract in saved_secured_contracts:
			secured_contracts_this_cycle.append(int(saved_contract))
	camera_shake_enabled = bool(data.get("camera_shake_enabled", true))
	sound_effects_enabled = bool(data.get("sound_effects_enabled", true))
	var saved_sound_volume := clampi(int(data.get("sound_volume_percent", 100)), 0, 100)
	sound_volume_percent = roundi(float(saved_sound_volume) / 10.0) * 10
	fullscreen_enabled = bool(data.get("fullscreen_enabled", false))
	if fullscreen_enabled:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	var saved_best_runs: Variant = data.get("best_runs", [])
	if saved_best_runs is Array:
		for value in saved_best_runs:
			if value is int or value is float:
				_record_best_run(maxi(0, int(value)))
	if best_run_value > 0 and (best_runs.is_empty() or best_runs[0] < best_run_value):
		_record_best_run(best_run_value)
	if recovered_save:
		_set_toast("PROGRESO RECUPERADO DESDE COPIA", TOAST_PRIORITY_ALERT)


func _save_progress() -> bool:
	var current_save_data: Variant = _read_progress_data(SAVE_PATH)
	var backup_save_data: Variant = _read_progress_data(SAVE_BACKUP_PATH)
	var recovered_previous_save := false
	if not _is_progress_data_valid(current_save_data) and _is_progress_data_valid(backup_save_data):
		if FileAccess.file_exists(SAVE_PATH) and not _remove_file_if_exists(SAVE_PATH):
			return false
		var restore_error := DirAccess.rename_absolute(
			ProjectSettings.globalize_path(SAVE_BACKUP_PATH),
			ProjectSettings.globalize_path(SAVE_PATH)
		)
		if restore_error != OK:
			return false
		recovered_previous_save = true
	var file := FileAccess.open(SAVE_TEMP_PATH, FileAccess.WRITE)
	if file == null:
		return false
	var serialized := JSON.stringify({
		"credits": credits,
		"capacity_level": capacity_level,
		"engine_level": engine_level,
		"battery_level": battery_level,
		"armor_level": armor_level,
		"scanner_level": scanner_level,
		"capacitor_level": capacitor_level,
		"collected_salvage_by_kind": collected_salvage_by_kind,
		"total_repair_kits_used": total_repair_kits_used,
		"last_contract_type": last_contract_type,
		"contract_deck": contract_deck,
		"selected_contract_offer_index": selected_contract_offer_index,
		"secured_contracts_this_cycle": secured_contracts_this_cycle,
		"best_run_value": best_run_value,
		"total_expeditions": total_expeditions,
		"successful_extractions": successful_extractions,
		"lost_expeditions": lost_expeditions,
		"abandoned_expeditions": abandoned_expeditions,
		"total_impacts_taken": total_impacts_taken,
		"total_mine_impacts_taken": total_mine_impacts_taken,
		"total_drone_impacts_taken": total_drone_impacts_taken,
		"total_unclassified_impacts_taken": total_unclassified_impacts_taken,
		"total_successful_evasions": total_successful_evasions,
		"contract_bonuses_collected": contract_bonuses_collected,
		"completed_contract_cycles": completed_contract_cycles,
		"current_extraction_streak": current_extraction_streak,
		"best_extraction_streak": best_extraction_streak,
		"total_lost_cargo_value": total_lost_cargo_value,
		"best_runs": best_runs,
		"fastest_extraction_time": fastest_extraction_time,
		"best_salvage_rate_per_minute": best_salvage_rate_per_minute,
		"camera_shake_enabled": camera_shake_enabled,
		"sound_effects_enabled": sound_effects_enabled,
		"sound_volume_percent": sound_volume_percent,
		"fullscreen_enabled": fullscreen_enabled
	})
	file.store_string(serialized)
	file.flush()
	var write_succeeded := file.get_error() == OK
	file.close()
	if not write_succeeded:
		_remove_file_if_exists(SAVE_TEMP_PATH)
		return false
	if not _is_progress_data_valid(_read_progress_data(SAVE_TEMP_PATH)):
		_remove_file_if_exists(SAVE_TEMP_PATH)
		return false

	var save_absolute := ProjectSettings.globalize_path(SAVE_PATH)
	var temp_absolute := ProjectSettings.globalize_path(SAVE_TEMP_PATH)
	var backup_absolute := ProjectSettings.globalize_path(SAVE_BACKUP_PATH)
	var had_previous_save := FileAccess.file_exists(SAVE_PATH)
	if FileAccess.file_exists(SAVE_BACKUP_PATH) and DirAccess.remove_absolute(backup_absolute) != OK:
		_remove_file_if_exists(SAVE_TEMP_PATH)
		return false
	if had_previous_save and DirAccess.rename_absolute(save_absolute, backup_absolute) != OK:
		_remove_file_if_exists(SAVE_TEMP_PATH)
		return false
	if DirAccess.rename_absolute(temp_absolute, save_absolute) != OK:
		if had_previous_save:
			DirAccess.rename_absolute(backup_absolute, save_absolute)
		_remove_file_if_exists(SAVE_TEMP_PATH)
		return false
	if had_previous_save:
		DirAccess.remove_absolute(backup_absolute)
	if recovered_previous_save:
		if state == GameState.RESULTS:
			result_message += "\nPROGRESO RECUPERADO DESDE COPIA"
		else:
			_set_toast("PROGRESO RECUPERADO DESDE COPIA", TOAST_PRIORITY_ALERT)
	return true


func _read_progress_data(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var data: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	return data


func _is_finite_progress_number(value: Variant) -> bool:
	if not value is int and not value is float:
		return false
	var numeric_value := float(value)
	return numeric_value > -INF and numeric_value < INF


func _is_integer_progress_number(value: Variant) -> bool:
	if not _is_finite_progress_number(value):
		return false
	var numeric_value := float(value)
	return numeric_value == float(int(numeric_value))


func _is_progress_data_valid(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	var required_fields: Array[String] = [
		"credits",
		"capacity_level",
		"engine_level",
		"battery_level",
		"armor_level",
		"best_run_value",
		"total_expeditions",
		"successful_extractions",
		"lost_expeditions"
	]
	for field in required_fields:
		if not data.has(field):
			return false
		var value: Variant = data[field]
		if not _is_integer_progress_number(value):
			return false
	var optional_integer_fields: Array[String] = ["total_lost_cargo_value", "total_impacts_taken", "total_mine_impacts_taken", "total_drone_impacts_taken", "total_unclassified_impacts_taken", "total_successful_evasions", "total_repair_kits_used", "scanner_level", "capacitor_level", "last_contract_type", "selected_contract_offer_index", "contract_bonuses_collected", "completed_contract_cycles", "current_extraction_streak", "best_extraction_streak", "sound_volume_percent", "abandoned_expeditions", "best_salvage_rate_per_minute"]
	for field in optional_integer_fields:
		if not data.has(field):
			continue
		var optional_number: Variant = data[field]
		if not _is_integer_progress_number(optional_number):
			return false
	var has_mine_impact_total: bool = data.has("total_mine_impacts_taken")
	var has_drone_impact_total: bool = data.has("total_drone_impacts_taken")
	var has_unclassified_impact_total: bool = data.has("total_unclassified_impacts_taken")
	if has_mine_impact_total or has_drone_impact_total or has_unclassified_impact_total:
		if not has_mine_impact_total or not has_drone_impact_total or not data.has("total_impacts_taken"):
			return false
		var impact_source_total := int(data["total_mine_impacts_taken"]) + int(data["total_drone_impacts_taken"])
		if has_unclassified_impact_total:
			impact_source_total += int(data["total_unclassified_impacts_taken"])
		if impact_source_total != int(data["total_impacts_taken"]):
			return false
	if data.has("fastest_extraction_time") and not _is_finite_progress_number(data["fastest_extraction_time"]):
		return false
	var optional_boolean_fields: Array[String] = ["camera_shake_enabled", "sound_effects_enabled", "fullscreen_enabled"]
	for field in optional_boolean_fields:
		if data.has(field) and not data[field] is bool:
			return false
	if data.has("best_runs"):
		var saved_runs: Variant = data["best_runs"]
		if not saved_runs is Array:
			return false
		for best_run in saved_runs:
			if not _is_integer_progress_number(best_run):
				return false
	if data.has("collected_salvage_by_kind"):
		var saved_collected_salvage: Variant = data["collected_salvage_by_kind"]
		if not saved_collected_salvage is Array or saved_collected_salvage.size() != 3:
			return false
		for collected_count in saved_collected_salvage:
			if not _is_integer_progress_number(collected_count):
				return false
			if collected_count < 0:
				return false
	if data.has("contract_deck"):
		var saved_contract_deck: Variant = data["contract_deck"]
		if not saved_contract_deck is Array:
			return false
		var seen_contracts: Array[int] = []
		for saved_contract in saved_contract_deck:
			if not _is_integer_progress_number(saved_contract):
				return false
			var saved_contract_id := int(saved_contract)
			if saved_contract_id < ContractType.AMBER_HAUL or saved_contract_id > ContractType.CORAL_HAUL:
				return false
			if seen_contracts.has(saved_contract_id):
				return false
			seen_contracts.append(saved_contract_id)
	if data.has("secured_contracts_this_cycle"):
		var saved_secured_contracts: Variant = data["secured_contracts_this_cycle"]
		if not saved_secured_contracts is Array:
			return false
		var seen_secured_contracts: Array[int] = []
		for saved_contract in saved_secured_contracts:
			if not _is_integer_progress_number(saved_contract):
				return false
			var saved_contract_id := int(saved_contract)
			if saved_contract_id < ContractType.AMBER_HAUL or saved_contract_id > ContractType.CORAL_HAUL:
				return false
			if seen_secured_contracts.has(saved_contract_id):
				return false
			seen_secured_contracts.append(saved_contract_id)
	var deck_for_cycle: Variant = data.get("contract_deck", [])
	var secured_for_cycle: Variant = data.get("secured_contracts_this_cycle", [])
	if deck_for_cycle is Array and secured_for_cycle is Array:
		if deck_for_cycle.size() + secured_for_cycle.size() > CONTRACTS_PER_CYCLE:
			return false
		for saved_contract in deck_for_cycle:
			if secured_for_cycle.has(saved_contract):
				return false
	return true


func _remove_file_if_exists(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return true
	return DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK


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
