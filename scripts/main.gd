extends Node2D

enum GameState { BASE, EXPEDITION, PAUSED, RESULTS }

const SAVE_PATH := "user://chatarra_save.json"
const EXTRACTORS := [Vector2(155.0, 360.0), Vector2(1125.0, 360.0)]
const MINE_POSITIONS := [
	Vector2(455.0, 145.0), Vector2(730.0, 285.0), Vector2(930.0, 535.0),
	Vector2(295.0, 565.0), Vector2(1010.0, 155.0), Vector2(680.0, 570.0)
]
const LOOT_SPAWNS := [
	Vector2(235.0, 165.0), Vector2(280.0, 365.0), Vector2(440.0, 125.0),
	Vector2(565.0, 325.0), Vector2(650.0, 180.0), Vector2(785.0, 430.0),
	Vector2(850.0, 590.0), Vector2(965.0, 340.0), Vector2(1085.0, 205.0),
	Vector2(1080.0, 560.0), Vector2(420.0, 420.0), Vector2(730.0, 545.0),
	Vector2(905.0, 145.0), Vector2(185.0, 550.0), Vector2(590.0, 585.0)
]
const LOOT_COLORS := [Color("77d8d0"), Color("edbd65"), Color("f08268")]
const LOOT_VALUES := [5, 12, 28]
const LOOT_SIZES := [1, 2, 3]
const SFX_COLLECT := preload("res://assets/audio/collect.wav")
const SFX_IMPACT := preload("res://assets/audio/impact.wav")
const SFX_WARNING := preload("res://assets/audio/warning.wav")
const SFX_EXTRACT := preload("res://assets/audio/extract.wav")
const BASE_CAPACITY := 18
const BASE_RUN_TIME := 100.0

@onready var player: CharacterBody2D = $Player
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
var best_run_value := 0

var loot: Array[Dictionary] = []
var cargo_slots := 0
var cargo_value := 0
var hull := 3
var remaining_time := BASE_RUN_TIME
var elapsed_time := 0.0
var invulnerability_time := 0.0
var drone_position := Vector2.ZERO
var drone_active := false
var drone_warning_sent := false
var toast := ""
var toast_time := 0.0
var result_message := ""
var particles: Array[Dictionary] = []
var visual_random := RandomNumberGenerator.new()


func _ready() -> void:
	visual_random.randomize()
	_load_progress()
	_apply_upgrades()
	_refresh_hud()


func _process(delta: float) -> void:
	var previous_toast_time := toast_time
	if toast_time > 0.0 and state != GameState.PAUSED:
		toast_time = maxf(0.0, toast_time - delta)
	if state == GameState.EXPEDITION:
		remaining_time -= delta
		elapsed_time += delta
		invulnerability_time = maxf(0.0, invulnerability_time - delta)
		_update_particles(delta)
		var flashing := invulnerability_time > 0.0 and int(invulnerability_time * 12.0) % 2 == 0
		player.modulate = Color(1.0, 0.42, 0.36, 0.82) if flashing else Color.WHITE
		if remaining_time <= 0.0:
			_finish_expedition(false, "TIEMPO AGOTADO · BOTÍN PERDIDO")
			return

		if elapsed_time >= 28.0 and not drone_warning_sent:
			drone_warning_sent = true
			_set_toast("RADAR · SEÑAL HOSTIL DETECTADA")
			_play_sfx(SFX_WARNING)
		if elapsed_time >= 36.0 and not drone_active:
			drone_active = true
			_set_toast("ALERTA · DRON DE CHATARRA ENTRANTE")
			_play_sfx(SFX_WARNING)
		if drone_active:
			var toward_player := player.global_position - drone_position
			drone_position += toward_player.normalized() * 74.0 * delta
			if toward_player.length() < 28.0:
				_damage_player(toward_player)
		if state != GameState.EXPEDITION:
			return

		_collect_nearby_scrap()
		if state != GameState.EXPEDITION:
			return
		_check_mines()
	if toast_time <= 0.0:
		toast = ""
	if state == GameState.EXPEDITION or previous_toast_time != toast_time:
		_refresh_hud()
	if state == GameState.EXPEDITION:
		queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		var button_event := event as InputEventJoypadButton
		if button_event.pressed:
			_handle_joypad_button(button_event.button_index)
		return
	if not event is InputEventKey:
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return

	if state == GameState.BASE:
		match key_event.keycode:
			KEY_ENTER, KEY_KP_ENTER:
				_start_expedition()
			KEY_1:
				_buy_upgrade("capacity")
			KEY_2:
				_buy_upgrade("engine")
			KEY_3:
				_buy_upgrade("battery")
	elif state == GameState.EXPEDITION:
		if key_event.keycode == KEY_E:
			_try_extract()
		elif key_event.keycode == KEY_ESCAPE:
			_pause_expedition()
	elif state == GameState.PAUSED and key_event.keycode in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER]:
		_resume_expedition()
	elif state == GameState.RESULTS and key_event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		_return_to_base()


func _handle_joypad_button(button_index: int) -> void:
	if state == GameState.BASE:
		match button_index:
			JOY_BUTTON_A, JOY_BUTTON_START:
				_start_expedition()
			JOY_BUTTON_X:
				_buy_upgrade("capacity")
			JOY_BUTTON_Y:
				_buy_upgrade("engine")
			JOY_BUTTON_B:
				_buy_upgrade("battery")
	elif state == GameState.EXPEDITION:
		if button_index == JOY_BUTTON_A:
			_try_extract()
		elif button_index == JOY_BUTTON_START:
			_pause_expedition()
	elif state == GameState.PAUSED and button_index in [JOY_BUTTON_A, JOY_BUTTON_START]:
		_resume_expedition()
	elif state == GameState.RESULTS and button_index in [JOY_BUTTON_A, JOY_BUTTON_START]:
		_return_to_base()


func _pause_expedition() -> void:
	state = GameState.PAUSED
	player.controls_enabled = false
	player.velocity = Vector2.ZERO
	player.modulate = Color.WHITE
	_refresh_hud()
	queue_redraw()


func _resume_expedition() -> void:
	state = GameState.EXPEDITION
	player.controls_enabled = true
	_refresh_hud()
	queue_redraw()


func _return_to_base() -> void:
	state = GameState.BASE
	player.global_position = EXTRACTORS[0]
	player.velocity = Vector2.ZERO
	_refresh_hud()


func _start_expedition() -> void:
	state = GameState.EXPEDITION
	cargo_slots = 0
	cargo_value = 0
	hull = 3
	elapsed_time = 0.0
	remaining_time = BASE_RUN_TIME + battery_level * 20.0
	invulnerability_time = 0.0
	drone_active = false
	drone_warning_sent = false
	drone_position = Vector2(1125.0, 360.0)
	player.global_position = EXTRACTORS[0]
	player.velocity = Vector2.ZERO
	player.controls_enabled = true
	player.modulate = Color.WHITE
	loot.clear()
	particles.clear()
	var random := RandomNumberGenerator.new()
	random.randomize()
	var shuffled_spawns: Array = LOOT_SPAWNS.duplicate()
	shuffled_spawns.shuffle()
	for index in mini(12 + capacity_level, shuffled_spawns.size()):
		var spawn_position: Vector2 = shuffled_spawns[index]
		var distance_to_beacon := minf(
			spawn_position.distance_to(EXTRACTORS[0]),
			spawn_position.distance_to(EXTRACTORS[1])
		)
		var kind := _roll_loot_kind(random, distance_to_beacon)
		loot.append({
			"position": spawn_position,
			"kind": kind,
			"value": LOOT_VALUES[kind],
			"size": LOOT_SIZES[kind]
		})
	_refresh_hud()
	queue_redraw()


func _collect_nearby_scrap() -> void:
	for index in range(loot.size() - 1, -1, -1):
		var item: Dictionary = loot[index]
		var item_position: Vector2 = item["position"]
		if player.global_position.distance_to(item_position) > 25.0:
			continue
		if cargo_slots + int(item["size"]) > _cargo_capacity():
			_set_toast("BODEGA LLENA · VUELVE A UN EXTRACTOR")
			continue
		cargo_slots += int(item["size"])
		cargo_value += int(item["value"])
		loot.remove_at(index)
		_set_toast("CHATARRA RECUPERADA  +%d CRÉDITOS" % int(item["value"]))
		_spawn_burst(item_position, LOOT_COLORS[int(item["kind"])], 8)
		_play_sfx(SFX_COLLECT)
		queue_redraw()


func _check_mines() -> void:
	for mine_position in MINE_POSITIONS:
		var distance := player.global_position.distance_to(mine_position)
		if distance < 29.0:
			_damage_player(player.global_position - mine_position)
			return


func _damage_player(direction: Vector2) -> void:
	if invulnerability_time > 0.0:
		return
	hull -= 1
	invulnerability_time = 1.3
	player.velocity += direction.normalized() * 260.0
	_set_toast("IMPACTO · CASCO %d/3" % hull)
	_spawn_burst(player.global_position, Color("f08268"), 14)
	_play_sfx(SFX_IMPACT)
	if hull <= 0:
		_finish_expedition(false, "SONDA DESTRUIDA · BOTÍN PERDIDO")


func _try_extract() -> void:
	for extractor in EXTRACTORS:
		if player.global_position.distance_to(extractor) <= 68.0:
			_finish_expedition(true, "EXTRACCIÓN COMPLETADA")
			return
	_set_toast("ACÉRCATE A UN EXTRACTOR PARA ASEGURAR EL BOTÍN")


func _finish_expedition(success: bool, message: String) -> void:
	state = GameState.RESULTS
	player.controls_enabled = false
	player.modulate = Color.WHITE
	if success:
		_play_sfx(SFX_EXTRACT)
		credits += cargo_value
		best_run_value = maxi(best_run_value, cargo_value)
		result_message = "%s\nBotín asegurado: %d créditos · carga %d/%d" % [message, cargo_value, cargo_slots, _cargo_capacity()]
		if not _save_progress():
			result_message += "\nNo se pudo guardar el progreso."
	else:
		result_message = "%s\nBotín perdido: %d créditos" % [message, cargo_value]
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
	if level >= 2:
		_set_toast("MEJORA AL MÁXIMO")
	elif credits < cost:
		_set_toast("FALTAN CRÉDITOS · NECESITAS %d" % cost)
	else:
		credits -= cost
		match upgrade:
			"capacity": capacity_level += 1
			"engine": engine_level += 1
			"battery": battery_level += 1
		_apply_upgrades()
		if _save_progress():
			_set_toast("MEJORA INSTALADA")
			_play_sfx(SFX_COLLECT)
		else:
			_set_toast("MEJORA INSTALADA · ERROR AL GUARDAR")
	_refresh_hud()


func _cargo_capacity() -> int:
	return BASE_CAPACITY + capacity_level * 6


func _roll_loot_kind(random: RandomNumberGenerator, distance_to_beacon: float) -> int:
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
		return 2
	if roll < rare_chance + uncommon_chance:
		return 1
	return 0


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
	pause_overlay.visible = state == GameState.PAUSED
	match state:
		GameState.BASE:
			subtitle_label.text = "BASE DE OPERACIONES  /  SONDA %02d" % (1 + engine_level)
			status_label.text = "●  CRÉDITOS  %d\nMEJOR BOTÍN  %d" % [credits, best_run_value]
			controls_label.text = "[ENTER / A] INICIAR EXPEDICIÓN\n[1 / X] BODEGA +6 · %s   [2 / Y] MOTOR +45 · %s   [3 / B] BATERÍA +20 s · %s   %s" % [_upgrade_price(capacity_level, 25, 20), _upgrade_price(engine_level, 35, 25), _upgrade_price(battery_level, 30, 20), toast if toast_time > 0.0 else ""]
		GameState.EXPEDITION:
			subtitle_label.text = _beacon_guidance()
			var time_display := _format_time(remaining_time)
			if remaining_time <= 20.0:
				time_display = "⚠  " + time_display
			var hull_display := "CASCO  %d/3" % hull
			if hull == 1:
				hull_display += "  ·  CRÍTICO"
			status_label.text = "⏱  %s\nCARGA  %d/%d  ·  %s" % [time_display, cargo_slots, _cargo_capacity(), hull_display]
			controls_label.text = "WASD / FLECHAS / STICK: MOVER    E / A: EXTRAER    ESC / START: PAUSA\nCHATARRA: TURQUESA 5 cr./1 · ÁMBAR 12 cr./2 · CORAL 28 cr./3\nA BORDO: %d cr.     ·     %s" % [cargo_value, toast if toast_time > 0.0 else "MINAS Y DRON DAÑAN EL CASCO"]
		GameState.PAUSED:
			subtitle_label.text = "EXPEDICIÓN EN PAUSA"
			status_label.text = "⏸  %s\nCARGA  %d/%d  ·  CASCO  %d/3" % [_format_time(remaining_time), cargo_slots, _cargo_capacity(), hull]
			controls_label.text = "[ESC / ENTER / START / A] REANUDAR EXPEDICIÓN"
		GameState.RESULTS:
			subtitle_label.text = "RESUMEN DE EXPEDICIÓN"
			status_label.text = "●  SALDO  %d CR.\nMEJOR BOTÍN  %d CR." % [credits, best_run_value]
			controls_label.text = "%s\n[ENTER / A] VOLVER A LA BASE" % result_message


func _upgrade_price(level: int, first_cost: int, cost_step: int) -> String:
	if level >= 2:
		return "MAX"
	return "%d cr." % (first_cost + level * cost_step)


func _beacon_guidance() -> String:
	var target: Vector2 = EXTRACTORS[0]
	var distance := player.global_position.distance_to(target)
	for extractor in EXTRACTORS:
		var candidate_distance := player.global_position.distance_to(extractor)
		if candidate_distance < distance:
			target = extractor
			distance = candidate_distance
	if distance <= 68.0:
		return "BALIZA ALCANZADA · PULSA E PARA EXTRAER" if cargo_value > 0 else "BALIZA AQUÍ · AÚN NO LLEVAS CARGA"
	var direction := "→" if target.x > player.global_position.x else "←"
	if cargo_value > 0:
		return "ASEGURA %d CR. · BALIZA %d u. %s" % [cargo_value, roundi(distance), direction]
	var zone_label := "SUPERFICIAL · PIEZAS COMUNES"
	if distance >= 320.0:
		zone_label = "PROFUNDA · MÁS CHATARRA RARA"
	elif distance >= 180.0:
		zone_label = "INTERMEDIA · BOTÍN MIXTO"
	return "%s · BALIZA %d u. %s" % [zone_label, roundi(distance), direction]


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
	best_run_value = maxi(0, int(data.get("best_run_value", 0)))


func _save_progress() -> bool:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify({
		"credits": credits,
		"capacity_level": capacity_level,
		"engine_level": engine_level,
		"battery_level": battery_level,
		"best_run_value": best_run_value
	}))
	return true


func _draw() -> void:
	for extractor in EXTRACTORS:
		draw_circle(extractor, 35.0, Color(0.18, 0.82, 0.75, 0.12))
		draw_arc(extractor, 35.0, 0.0, TAU, 48, Color("77d8d0"), 2.0)
		draw_arc(extractor, 25.0, 0.0, TAU, 48, Color(0.47, 0.9, 0.83, 0.45), 1.0)
		for spoke in 4:
			var angle := TAU * float(spoke) / 4.0
			draw_line(extractor + Vector2.from_angle(angle) * 29.0, extractor + Vector2.from_angle(angle) * 35.0, Color("77d8d0"), 2.0)

	if state != GameState.EXPEDITION and state != GameState.PAUSED:
		return
	for particle in particles:
		var life_ratio := float(particle["life"]) / float(particle["max_life"])
		var color: Color = particle["color"]
		color.a *= life_ratio
		draw_circle(particle["position"], 2.6 * life_ratio, color)
	for item in loot:
		var kind := int(item["kind"])
		var item_position: Vector2 = item["position"]
		var pulse := 1.0 + (sin(elapsed_time * 4.0 + item_position.x * 0.03) + 1.0) * 0.1
		var radius := (5.0 + float(kind) * 1.4) * pulse
		draw_circle(item_position, radius + 5.0, Color(LOOT_COLORS[kind].r, LOOT_COLORS[kind].g, LOOT_COLORS[kind].b, 0.18))
		draw_circle(item_position, radius, LOOT_COLORS[kind])
		draw_arc(item_position, radius + 5.0, 0.0, TAU, 24, LOOT_COLORS[kind], 1.5)

	for mine_position in MINE_POSITIONS:
		draw_circle(mine_position, 17.0, Color(0.84, 0.25, 0.2, 0.16))
		draw_arc(mine_position, 16.0, 0.0, TAU, 24, Color("f08268"), 1.5)
		draw_line(mine_position + Vector2(-6.0, -6.0), mine_position + Vector2(6.0, 6.0), Color("f08268"), 2.0)
		draw_line(mine_position + Vector2(6.0, -6.0), mine_position + Vector2(-6.0, 6.0), Color("f08268"), 2.0)

	if drone_active:
		var points := PackedVector2Array([
			drone_position + Vector2(0.0, -14.0),
			drone_position + Vector2(13.0, 10.0),
			drone_position + Vector2(0.0, 5.0),
			drone_position + Vector2(-13.0, 10.0)
		])
		draw_colored_polygon(points, Color("f08268"))
		draw_arc(drone_position, 20.0 + sin(elapsed_time * 5.0) * 3.0, 0.0, TAU, 28, Color(0.94, 0.42, 0.3, 0.65), 1.5)
