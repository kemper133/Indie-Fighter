class_name InputConfig
## Local binding scheme: which physical key each player's actions map to.
##
## These Key constants are the single source of truth for keyboard bindings
## — InputBindings (autoload, scripts/simulation/input/input_bindings.gd)
## reads them directly when it builds Godot's InputMap actions at startup,
## rather than duplicating the scheme. InputBindings also layers gamepad
## (Xbox/XInput-style) and fightstick support onto the same actions, so
## capture() below reads through InputMap rather than raw keycodes — see
## InputBindings' header comment for why that's built in code instead of
## project.godot's [input] section, and for the full keyboard+gamepad
## mapping.
##
## Defaults remain here. BindingProfile validates user overrides, installed by
## InputBindings without changing simulation's resolved direction/button format.

enum Btn {
	LP = 1 << 0,
	MP = 1 << 1,
	HP = 1 << 2,
	LK = 1 << 3,
	MK = 1 << 4,
	HK = 1 << 5,
	TAUNT = 1 << 6,
}

const P1_LEFT: Key = KEY_LEFT
const P1_RIGHT: Key = KEY_RIGHT
const P1_UP: Key = KEY_UP
const P1_DOWN: Key = KEY_DOWN
const P1_LP: Key = KEY_Z
const P1_MP: Key = KEY_X
const P1_HP: Key = KEY_C
const P1_LK: Key = KEY_V
const P1_MK: Key = KEY_B
const P1_HK: Key = KEY_N
const P1_TAUNT: Key = KEY_T

const P2_LEFT: Key = KEY_A
const P2_RIGHT: Key = KEY_D
const P2_UP: Key = KEY_W
const P2_DOWN: Key = KEY_S
const P2_LP: Key = KEY_U
const P2_MP: Key = KEY_I
const P2_HP: Key = KEY_O
const P2_LK: Key = KEY_J
const P2_MK: Key = KEY_K
const P2_HK: Key = KEY_L
const P2_TAUNT: Key = KEY_P

## Reads real local input (keyboard, gamepad, or fightstick — whatever
## InputBindings registered under this player's InputMap actions) and
## resolves it to numpad notation plus a button bitmask. This is the one
## place non-deterministic local input enters the simulation — everything
## downstream of the returned InputFrame is pure, deterministic logic over
## that captured value. Input.is_action_pressed() is a single synchronous
## hardware sample per call, exactly like the raw physical-keycode reads
## it replaces, so this is equally safe under fixed-tick determinism.
static func capture(player_index: int) -> InputFrame:
	var prefix: String = "p%d_" % (player_index + 1)

	var dx := 0
	if Input.is_action_pressed(prefix + "left"):
		dx -= 1
	if Input.is_action_pressed(prefix + "right"):
		dx += 1
	var dy := 0
	if Input.is_action_pressed(prefix + "up"):
		dy -= 1
	if Input.is_action_pressed(prefix + "down"):
		dy += 1

	# Map (dx, dy) to numpad notation (7/8/9, 4/5/6, 1/2/3).
	var dir := InputFrame.DIR_NEUTRAL
	if dy > 0:
		dir = 1 if dx < 0 else (3 if dx > 0 else 2)
	elif dy < 0:
		dir = 7 if dx < 0 else (9 if dx > 0 else 8)
	else:
		dir = 4 if dx < 0 else (6 if dx > 0 else 5)

	var buttons := 0
	if InputBindings.combat_button_pressed(prefix + "lp"):
		buttons |= Btn.LP
	if InputBindings.combat_button_pressed(prefix + "mp"):
		buttons |= Btn.MP
	if InputBindings.combat_button_pressed(prefix + "hp"):
		buttons |= Btn.HP
	if InputBindings.combat_button_pressed(prefix + "lk"):
		buttons |= Btn.LK
	if InputBindings.combat_button_pressed(prefix + "mk"):
		buttons |= Btn.MK
	if InputBindings.combat_button_pressed(prefix + "hk"):
		buttons |= Btn.HK
	if InputBindings.combat_button_pressed(prefix + "taunt"):
		buttons |= Btn.TAUNT

	return InputFrame.new(dir, buttons)
