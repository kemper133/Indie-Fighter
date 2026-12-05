extends RefCounted
## Validated combat mappings. Menu navigation, Escape/Start and developer
## function keys remain fixed so a bad choice cannot strand the player.
const ACTIONS := ["left", "right", "up", "down", "lp", "mp", "hp", "lk", "mk", "hk", "taunt"]
const LABELS := ["Move left", "Move right", "Jump / up", "Crouch / down", "Light punch", "Medium punch", "Heavy punch", "Light kick", "Medium kick", "Heavy kick", "Taunt"]
const PAD_NAMES := {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_BACK: "VIEW", JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_DPAD_UP: "D-UP", JOY_BUTTON_DPAD_DOWN: "D-DOWN", JOY_BUTTON_DPAD_LEFT: "D-LEFT", JOY_BUTTON_DPAD_RIGHT: "D-RIGHT",
	100 + JOY_AXIS_TRIGGER_LEFT: "LT", 100 + JOY_AXIS_TRIGGER_RIGHT: "RT"}
var bindings: Dictionary = {}

func _init() -> void:
	var keys := [[InputConfig.P1_LEFT, InputConfig.P1_RIGHT, InputConfig.P1_UP, InputConfig.P1_DOWN,
		InputConfig.P1_LP, InputConfig.P1_MP, InputConfig.P1_HP, InputConfig.P1_LK, InputConfig.P1_MK, InputConfig.P1_HK, InputConfig.P1_TAUNT],
		[InputConfig.P2_LEFT, InputConfig.P2_RIGHT, InputConfig.P2_UP, InputConfig.P2_DOWN,
		InputConfig.P2_LP, InputConfig.P2_MP, InputConfig.P2_HP, InputConfig.P2_LK, InputConfig.P2_MK, InputConfig.P2_HK, InputConfig.P2_TAUNT]]
	var pads := [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN,
		JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_BACK]
	for player in 2:
		for index in ACTIONS.size():
			bindings[action_name(player, ACTIONS[index])] = {"key": keys[player][index], "pad": pads[index]}

static func action_name(player: int, action: String) -> String:
	return "p%d_%s" % [player + 1, action]

static func valid_key(code: int) -> bool:
	return (code >= KEY_A and code <= KEY_Z) or (code >= KEY_0 and code <= KEY_9) \
		or (code >= KEY_KP_0 and code <= KEY_KP_9) \
		or code in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_SPACE, KEY_COMMA, KEY_PERIOD,
		KEY_MINUS, KEY_EQUAL, KEY_SLASH, KEY_SEMICOLON, KEY_APOSTROPHE, KEY_BRACKETLEFT, KEY_BRACKETRIGHT, KEY_BACKSLASH]

func validate() -> bool:
	if bindings.size() != ACTIONS.size() * 2:
		return false
	var keys: Array = []
	for player in 2:
		var pads: Array = []
		for action in ACTIONS:
			var value: Variant = bindings.get(action_name(player, action))
			if not value is Dictionary or value.size() != 2 or not value.get("key") is int or not value.get("pad") is int:
				return false
			if not valid_key(value.key) or value.key in keys or not PAD_NAMES.has(value.pad) or value.pad in pads:
				return false
			keys.append(value.key)
			pads.append(value.pad)
	return true

func assign(player: int, action: String, kind: String, code: int) -> String:
	if player not in [0, 1] or action not in ACTIONS or kind not in ["key", "pad"]:
		return "Unknown binding."
	if (kind == "key" and not valid_key(code)) or (kind == "pad" and not PAD_NAMES.has(code)):
		return "Reserved or unsupported input. Escape cancels."
	var target := action_name(player, action)
	for name in bindings:
		if name == target or (kind == "pad" and not name.begins_with("p%d_" % (player + 1))):
			continue
		if bindings[name][kind] == code:
			return "Already used by %s. Choose an unused input." % name.to_upper()
	bindings[target][kind] = code
	return ""

func label(player: int, action: String, kind: String) -> String:
	var code: int = bindings[action_name(player, action)][kind]
	return OS.get_keycode_string(code) if kind == "key" else PAD_NAMES.get(code, "?")

func load_path(path: String) -> Error:
	var config := ConfigFile.new()
	var error := config.load(path)
	if error != OK:
		return error
	var value: Variant = config.get_value("combat", "bindings", {})
	if config.get_value("combat", "format", 0) != 1 or not value is Dictionary:
		return ERR_FILE_CORRUPT
	var original := bindings
	bindings = value
	if not validate():
		bindings = original
		return ERR_FILE_CORRUPT
	return OK

func save_path(path: String) -> Error:
	if not validate():
		return ERR_INVALID_DATA
	var config := ConfigFile.new()
	config.set_value("combat", "format", 1)
	config.set_value("combat", "bindings", bindings)
	var error := config.save(path + ".tmp")
	if error != OK:
		return error
	return DirAccess.rename_absolute(path + ".tmp", path)
