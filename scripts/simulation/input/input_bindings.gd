extends Node
## Builds Godot's InputMap actions in code, once, at startup.
##
## This autoload exists specifically so InputConfig's keyboard scheme (see
## input_config.gd) can be extended to gamepads/fightsticks WITHOUT hand-
## editing project.godot's [input] section. That section serializes each
## bound event as a verbose InputEventKey/InputEventJoypadButton resource
## blob — easy to corrupt by hand, awkward to diff or review as text, and
## it lives in the same project.godot file the Godot editor is already
## known to silently rewrite on every open/reload (see CLAUDE.md's "File &
## repo hygiene" note on physics_ticks_per_second). Building the map here
## keeps the entire binding scheme in reviewable, deterministic GDScript,
## generated fresh every run, so there is nothing in project.godot to
## drift or get stripped.
##
## Registered FIRST in project.godot's [autoload] list (before GameState /
## SimClock) so these actions exist before InputConfig.capture() is ever
## called from a physics tick.
##
## Determinism note: this only widens WHERE a physical input can come from
## (keyboard key, gamepad button, analog stick). Reading it via
## Input.is_action_pressed() is exactly as deterministic as the raw
## Input.is_physical_key_pressed() calls it replaces — still one
## synchronous local-hardware sample per fixed tick, never smoothed,
## time-scaled, or dependent on render framerate.
##
## Gamepad mapping (Xbox/XInput face-button convention, common for
## fighting games): LP=X, MP=Y, HP=RB, LK=A, MK=B, HK=LB. D-pad drives
## direction; the left stick also works, with a deadzone. Fightsticks are
## covered as long as they emulate an XInput controller, which is true of
## most modern sticks built for PC compatibility — a stick with a
## non-standard raw button layout would need a future remapping UI (not
## built yet) to work correctly.
##
## Device assignment: joypad device 0 -> player 1, device 1 -> player 2,
## per Godot's own controller connection order. Reassigning controllers
## between players is also a future remapping-UI concern.

const LEFT_STICK_DEADZONE: float = 0.5

# action name -> [player_index, "left"/"right"/"up"/"down"/button-name]
# built directly from InputConfig's own constants below, not duplicated here.


func _ready() -> void:
	for player_index in [0, 1]:
		_build_player_actions(player_index)
	_build_session_actions()


func _build_session_actions() -> void:
	_ensure_action("playtest_pause")
	var escape_event := InputEventKey.new()
	escape_event.physical_keycode = KEY_ESCAPE
	InputMap.action_add_event("playtest_pause", escape_event)
	# Device -1 accepts Start from either locally connected controller.
	var start_event := InputEventJoypadButton.new()
	start_event.device = -1
	start_event.button_index = JOY_BUTTON_START
	InputMap.action_add_event("playtest_pause", start_event)

	_bind_menu_direction("menu_up", [KEY_UP, KEY_W], JOY_BUTTON_DPAD_UP)
	_bind_menu_direction("menu_down", [KEY_DOWN, KEY_S], JOY_BUTTON_DPAD_DOWN)
	_bind_menu_direction("menu_left", [KEY_LEFT, KEY_A], JOY_BUTTON_DPAD_LEFT)
	_bind_menu_direction("menu_right", [KEY_RIGHT, KEY_D], JOY_BUTTON_DPAD_RIGHT)
	_bind_menu_action("menu_accept", [KEY_ENTER, KEY_SPACE, KEY_Z], JOY_BUTTON_A)
	_bind_menu_action("menu_back", [KEY_ESCAPE, KEY_BACKSPACE, KEY_V], JOY_BUTTON_B)


func _bind_menu_direction(action: String, keys: Array, joy_button: JoyButton) -> void:
	_bind_menu_action(action, keys, joy_button)


func _bind_menu_action(action: String, keys: Array, joy_button: JoyButton) -> void:
	_ensure_action(action)
	for key: Key in keys:
		var key_event := InputEventKey.new()
		key_event.physical_keycode = key
		InputMap.action_add_event(action, key_event)
	var joy_event := InputEventJoypadButton.new()
	joy_event.device = -1
	joy_event.button_index = joy_button
	InputMap.action_add_event(action, joy_event)


func _build_player_actions(player_index: int) -> void:
	var prefix: String = "p%d_" % (player_index + 1)
	var device: int = player_index

	var left_key: Key = InputConfig.P1_LEFT if player_index == 0 else InputConfig.P2_LEFT
	var right_key: Key = InputConfig.P1_RIGHT if player_index == 0 else InputConfig.P2_RIGHT
	var up_key: Key = InputConfig.P1_UP if player_index == 0 else InputConfig.P2_UP
	var down_key: Key = InputConfig.P1_DOWN if player_index == 0 else InputConfig.P2_DOWN

	_bind_direction(prefix + "left", device, left_key, JOY_BUTTON_DPAD_LEFT, JOY_AXIS_LEFT_X, -1.0)
	_bind_direction(prefix + "right", device, right_key, JOY_BUTTON_DPAD_RIGHT, JOY_AXIS_LEFT_X, 1.0)
	_bind_direction(prefix + "up", device, up_key, JOY_BUTTON_DPAD_UP, JOY_AXIS_LEFT_Y, -1.0)
	_bind_direction(prefix + "down", device, down_key, JOY_BUTTON_DPAD_DOWN, JOY_AXIS_LEFT_Y, 1.0)

	var lp_key: Key = InputConfig.P1_LP if player_index == 0 else InputConfig.P2_LP
	var mp_key: Key = InputConfig.P1_MP if player_index == 0 else InputConfig.P2_MP
	var hp_key: Key = InputConfig.P1_HP if player_index == 0 else InputConfig.P2_HP
	var lk_key: Key = InputConfig.P1_LK if player_index == 0 else InputConfig.P2_LK
	var mk_key: Key = InputConfig.P1_MK if player_index == 0 else InputConfig.P2_MK
	var hk_key: Key = InputConfig.P1_HK if player_index == 0 else InputConfig.P2_HK

	_bind_button(prefix + "lp", device, lp_key, JOY_BUTTON_X)
	_bind_button(prefix + "mp", device, mp_key, JOY_BUTTON_Y)
	_bind_button(prefix + "hp", device, hp_key, JOY_BUTTON_RIGHT_SHOULDER)
	_bind_button(prefix + "lk", device, lk_key, JOY_BUTTON_A)
	_bind_button(prefix + "mk", device, mk_key, JOY_BUTTON_B)
	_bind_button(prefix + "hk", device, hk_key, JOY_BUTTON_LEFT_SHOULDER)


func _bind_direction(action: String, device: int, key: Key, joy_dpad_button: JoyButton, axis: JoyAxis, axis_sign: float) -> void:
	_ensure_action(action)

	var key_event := InputEventKey.new()
	key_event.physical_keycode = key
	InputMap.action_add_event(action, key_event)

	var dpad_event := InputEventJoypadButton.new()
	dpad_event.device = device
	dpad_event.button_index = joy_dpad_button
	InputMap.action_add_event(action, dpad_event)

	var stick_event := InputEventJoypadMotion.new()
	stick_event.device = device
	stick_event.axis = axis
	stick_event.axis_value = axis_sign
	InputMap.action_add_event(action, stick_event)
	InputMap.action_set_deadzone(action, LEFT_STICK_DEADZONE)


func _bind_button(action: String, device: int, key: Key, joy_button: JoyButton) -> void:
	_ensure_action(action)

	var key_event := InputEventKey.new()
	key_event.physical_keycode = key
	InputMap.action_add_event(action, key_event)

	var joy_event := InputEventJoypadButton.new()
	joy_event.device = device
	joy_event.button_index = joy_button
	InputMap.action_add_event(action, joy_event)


func _ensure_action(action: String) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	else:
		InputMap.action_erase_events(action)
