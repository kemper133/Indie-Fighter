extends Node
## Builds Godot's InputMap actions at startup and after validated user remapping.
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
## fighting games): LP=X, MP=Y, HP=RB, LK=A, MK=B, HK=LB, Taunt=View/Back.
## Nathan's keyboard taunt is T for player 1 and P for player 2. D-pad drives
## direction; the left stick also works, with a deadzone. Fightsticks are
## covered as long as they emulate an XInput controller, which is true of
## most modern sticks built for PC compatibility — a stick with a
## non-standard raw button layout can use Options > Combat Controls. Supported
## buttons and triggers are validated; left-stick axes retain a 0.5 deadzone.
##
## Device assignment: joypad device 0 -> player 1, device 1 -> player 2,
## per Godot's own controller connection order. Reassigning controllers
## between players is not implemented; remapping does not change device IDs.

const LEFT_STICK_DEADZONE: float = 0.5
const Profile = preload("res://scripts/simulation/input/binding_profile.gd")
const SETTINGS_PATH := "user://combat_bindings.cfg"
var profile := Profile.new()
var load_warning := ""
var suppressed_buttons: Dictionary = {}

# Local input-boundary state, never rollback state. Recorded frames contain
# the already-filtered input, so replay does not consult this dictionary.
func suppress_held_combat_buttons() -> void:
	for player in 2:
		for suffix in ["lp", "mp", "hp", "lk", "mk", "hk", "taunt"]:
			var action := Profile.action_name(player, suffix)
			if Input.is_action_pressed(action):
				suppressed_buttons[action] = true
			else:
				suppressed_buttons.erase(action)

func combat_button_pressed(action: String) -> bool:
	if not Input.is_action_pressed(action):
		suppressed_buttons.erase(action)
		return false
	return not suppressed_buttons.has(action)

func _input(event: InputEvent) -> void:
	# Observe releases even if a fresh press arrives before the next fixed tick.
	# Do not unblock if another physical binding still holds the same action.
	for action in suppressed_buttons.keys():
		if event.is_action_released(action) and not Input.is_action_pressed(action):
			suppressed_buttons.erase(action)

# action name -> [player_index, "left"/"right"/"up"/"down"/button-name]
# built directly from InputConfig's own constants below, not duplicated here.


func _ready() -> void:
	if FileAccess.file_exists(SETTINGS_PATH) and profile.load_path(SETTINGS_PATH) != OK:
		load_warning = "Saved bindings could not be read. Using defaults; file was not changed."
	apply_profile(profile, false)
	for player in 2:
		_build_player_actions(player, "select_p%d_" % (player + 1))
	_build_session_actions()

func apply_profile(candidate: Profile, persist: bool = true, path: String = SETTINGS_PATH) -> Error:
	if not candidate.validate():
		return ERR_INVALID_DATA
	if persist:
		var error := candidate.save_path(path)
		if error != OK:
			return error
	profile = Profile.new()
	suppressed_buttons.clear()
	profile.bindings = candidate.bindings.duplicate(true)
	for player in 2:
		_build_player_actions(player)
		for action in Profile.ACTIONS:
			var name := Profile.action_name(player, action)
			Input.action_release(name)
			for event in InputMap.action_get_events(name):
				if event is InputEventKey or event is InputEventJoypadButton:
					InputMap.action_erase_event(name, event)
			var key := InputEventKey.new()
			key.physical_keycode = profile.bindings[name].key
			InputMap.action_add_event(name, key)
			var code: int = profile.bindings[name].pad
			if code >= 100:
				var trigger := InputEventJoypadMotion.new()
				trigger.device = player
				trigger.axis = code - 100
				trigger.axis_value = 1.0
				InputMap.action_add_event(name, trigger)
			else:
				var button := InputEventJoypadButton.new()
				button.device = player
				button.button_index = code
				InputMap.action_add_event(name, button)
			InputMap.action_set_deadzone(name, LEFT_STICK_DEADZONE)
	return OK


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

	_bind_menu_direction("menu_up", KEY_UP, JOY_BUTTON_DPAD_UP, JOY_AXIS_LEFT_Y, -1.0)
	_bind_menu_direction("menu_down", KEY_DOWN, JOY_BUTTON_DPAD_DOWN, JOY_AXIS_LEFT_Y, 1.0)
	_bind_menu_direction("menu_left", KEY_LEFT, JOY_BUTTON_DPAD_LEFT, JOY_AXIS_LEFT_X, -1.0)
	_bind_menu_direction("menu_right", KEY_RIGHT, JOY_BUTTON_DPAD_RIGHT, JOY_AXIS_LEFT_X, 1.0)
	_bind_menu_action("menu_accept", KEY_ENTER, JOY_BUTTON_A)
	_bind_menu_action("menu_back", KEY_ESCAPE, JOY_BUTTON_B)

	# Hidden developer-test controls. They are deliberately keyboard-only and
	# never appear in the player-facing menus or command list.
	_bind_key_action("dev_toggle_panel", KEY_F1)
	_bind_key_action("dev_p1_previous", KEY_F2)
	_bind_key_action("dev_p1_next", KEY_F3)
	_bind_key_action("dev_p2_previous", KEY_F4)
	_bind_key_action("dev_p2_next", KEY_F5)
	_bind_key_action("dev_opponent_mode", KEY_F6)
	_bind_key_action("dev_stage_previous", KEY_F7)
	_bind_key_action("dev_stage_next", KEY_F8)
	_bind_key_action("dev_commands", KEY_F9)
	_bind_key_action("dev_commands_page", KEY_F10)


func _bind_key_action(action: String, key: Key) -> void:
	_ensure_action(action)
	var key_event := InputEventKey.new()
	key_event.physical_keycode = key
	InputMap.action_add_event(action, key_event)


func _bind_menu_direction(action: String, key: Key, joy_button: JoyButton, axis: JoyAxis, axis_sign: float) -> void:
	_bind_menu_action(action, key, joy_button)
	# D-pad and left-stick direction are the sole intentional duplicate input.
	var stick_event := InputEventJoypadMotion.new()
	stick_event.device = -1
	stick_event.axis = axis
	stick_event.axis_value = axis_sign
	InputMap.action_add_event(action, stick_event)
	InputMap.action_set_deadzone(action, LEFT_STICK_DEADZONE)


func _bind_menu_action(action: String, key: Key, joy_button: JoyButton) -> void:
	_ensure_action(action)
	var key_event := InputEventKey.new()
	key_event.physical_keycode = key
	InputMap.action_add_event(action, key_event)
	var joy_event := InputEventJoypadButton.new()
	joy_event.device = -1
	joy_event.button_index = joy_button
	InputMap.action_add_event(action, joy_event)


func _build_player_actions(player_index: int, prefix_override: String = "") -> void:
	var prefix: String = "p%d_" % (player_index + 1) if prefix_override.is_empty() else prefix_override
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
	var taunt_key: Key = InputConfig.P1_TAUNT if player_index == 0 else InputConfig.P2_TAUNT

	_bind_button(prefix + "lp", device, lp_key, JOY_BUTTON_X)
	_bind_button(prefix + "mp", device, mp_key, JOY_BUTTON_Y)
	_bind_button(prefix + "hp", device, hp_key, JOY_BUTTON_RIGHT_SHOULDER)
	_bind_button(prefix + "lk", device, lk_key, JOY_BUTTON_A)
	_bind_button(prefix + "mk", device, mk_key, JOY_BUTTON_B)
	_bind_button(prefix + "hk", device, hk_key, JOY_BUTTON_LEFT_SHOULDER)
	_bind_button(prefix + "taunt", device, taunt_key, JOY_BUTTON_BACK)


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
