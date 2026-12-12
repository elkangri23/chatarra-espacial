class_name GameInputBindings
extends RefCounted


static func configure_defaults() -> void:
	_bind_action("game_move_left", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], [[JOY_AXIS_LEFT_X, -1.0]])
	_bind_action("game_move_right", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], [[JOY_AXIS_LEFT_X, 1.0]])
	_bind_action("game_move_up", [KEY_W, KEY_UP], [JOY_BUTTON_DPAD_UP], [[JOY_AXIS_LEFT_Y, -1.0]])
	_bind_action("game_move_down", [KEY_S, KEY_DOWN], [JOY_BUTTON_DPAD_DOWN], [[JOY_AXIS_LEFT_Y, 1.0]])
	_bind_action("game_boost", [KEY_SPACE], [JOY_BUTTON_RIGHT_SHOULDER])
	_bind_action("game_start", [KEY_ENTER, KEY_KP_ENTER], [JOY_BUTTON_START])
	_bind_action("game_confirm", [KEY_ENTER, KEY_KP_ENTER], [JOY_BUTTON_A])
	_bind_action("game_pause", [KEY_ESCAPE], [JOY_BUTTON_START])
	_bind_action("game_abandon", [KEY_BACKSPACE], [JOY_BUTTON_B])
	_bind_action("game_toggle_shake", [KEY_F5], [JOY_BUTTON_RIGHT_STICK])
	_bind_action("game_toggle_sound", [KEY_F6], [JOY_BUTTON_LEFT_STICK])
	_bind_action("game_volume_down", [KEY_F7])
	_bind_action("game_volume_up", [KEY_F8])
	_bind_action("game_pause_volume_down", [], [JOY_BUTTON_DPAD_LEFT])
	_bind_action("game_pause_volume_up", [], [JOY_BUTTON_DPAD_RIGHT])
	_bind_action("game_toggle_fullscreen", [KEY_F11])
	_bind_action("game_extract", [KEY_E], [JOY_BUTTON_A])
	_bind_action("game_buy_capacity", [KEY_1], [JOY_BUTTON_X])
	_bind_action("game_buy_engine", [KEY_2], [JOY_BUTTON_Y])
	_bind_action("game_buy_battery", [KEY_3], [JOY_BUTTON_B])
	_bind_action("game_buy_armor", [KEY_4], [JOY_BUTTON_LEFT_SHOULDER])
	_bind_action("game_buy_scanner", [KEY_5], [JOY_BUTTON_DPAD_UP])
	_bind_action("game_buy_capacitor", [KEY_6], [JOY_BUTTON_DPAD_DOWN])
	_bind_action("game_contract_previous", [KEY_Q], [JOY_BUTTON_DPAD_LEFT])
	_bind_action("game_contract_next", [KEY_E], [JOY_BUTTON_DPAD_RIGHT])


static func _bind_action(action: StringName, keycodes: Array, joypad_buttons: Array = [], joypad_axes: Array = []) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.18)
	if not InputMap.action_get_events(action).is_empty():
		return
	for keycode in keycodes:
		var key_event := InputEventKey.new()
		key_event.physical_keycode = keycode
		InputMap.action_add_event(action, key_event)
	for button_index in joypad_buttons:
		var button_event := InputEventJoypadButton.new()
		button_event.button_index = button_index
		InputMap.action_add_event(action, button_event)
	for axis_binding in joypad_axes:
		var axis_event := InputEventJoypadMotion.new()
		axis_event.axis = axis_binding[0]
		axis_event.axis_value = axis_binding[1]
		InputMap.action_add_event(action, axis_event)
