class_name InputConfig
## Local keyboard binding scheme, expressed as plain Godot key constants.
##
## Placeholder defaults for solo/local-dev testing only — Phase 4 (network)
## and any later input-remapping UI will need a real per-player, user-
## configurable scheme. Kept as data here (not scattered through
## simulation_step) so remapping later is a data change, not a logic change.

enum Btn {
	LP = 1 << 0,
	MP = 1 << 1,
	HP = 1 << 2,
	LK = 1 << 3,
	MK = 1 << 4,
	HK = 1 << 5,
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


## Reads the real keyboard for one player and resolves it to numpad notation
## plus a button bitmask. This is the one place non-deterministic local input
## enters the simulation — everything downstream of the returned InputFrame
## is pure, deterministic logic over that captured value.
static func capture(player_index: int) -> InputFrame:
	var left: Key = P1_LEFT if player_index == 0 else P2_LEFT
	var right: Key = P1_RIGHT if player_index == 0 else P2_RIGHT
	var up: Key = P1_UP if player_index == 0 else P2_UP
	var down: Key = P1_DOWN if player_index == 0 else P2_DOWN

	var dx := 0
	if Input.is_physical_key_pressed(left):
		dx -= 1
	if Input.is_physical_key_pressed(right):
		dx += 1
	var dy := 0
	if Input.is_physical_key_pressed(up):
		dy -= 1
	if Input.is_physical_key_pressed(down):
		dy += 1

	# Map (dx, dy) to numpad notation. dy == -1 (up) collapses to the
	# horizontal-only 4/6/5 rows for now: Phase 2 has no jump/gravity system
	# yet (see simulation_step.gd), so "up" is captured faithfully for future
	# motion-input use but does not affect movement this phase.
	var dir := InputFrame.DIR_NEUTRAL
	if dy > 0:
		dir = 1 if dx < 0 else (3 if dx > 0 else 2)
	elif dy < 0:
		dir = 7 if dx < 0 else (9 if dx > 0 else 8)
	else:
		dir = 4 if dx < 0 else (6 if dx > 0 else 5)

	var buttons := 0
	var lp: Key = P1_LP if player_index == 0 else P2_LP
	var mp: Key = P1_MP if player_index == 0 else P2_MP
	var hp: Key = P1_HP if player_index == 0 else P2_HP
	var lk: Key = P1_LK if player_index == 0 else P2_LK
	var mk: Key = P1_MK if player_index == 0 else P2_MK
	var hk: Key = P1_HK if player_index == 0 else P2_HK
	if Input.is_physical_key_pressed(lp):
		buttons |= Btn.LP
	if Input.is_physical_key_pressed(mp):
		buttons |= Btn.MP
	if Input.is_physical_key_pressed(hp):
		buttons |= Btn.HP
	if Input.is_physical_key_pressed(lk):
		buttons |= Btn.LK
	if Input.is_physical_key_pressed(mk):
		buttons |= Btn.MK
	if Input.is_physical_key_pressed(hk):
		buttons |= Btn.HK

	return InputFrame.new(dir, buttons)
