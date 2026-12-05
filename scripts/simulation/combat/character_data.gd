class_name CharacterData
extends RefCounted
## A character's move list: six normal-button attacks plus special moves.
##
## Per CLAUDE.md's frame data conventions, every entry here is still just
## integer startup/active/recovery counts and frame-data-derived hit/block
## stun and pushback. Roster profiles clone placeholder()'s normal set, tune
## it, and add motion-command attacks; final authored kits can
## replace this programmer-data structure later.

var moves: Dictionary = {}  # normal button or signature move key -> AttackData

# Roster metadata and deterministic base stats. Names/notes are presentation
# data; numeric fields are the fixed-point/integer values used by simulation.
var character_id: int = -1
var display_name: String = "Generic Fighter"
var design_notes: String = "Shared development baseline."
var max_health: int = 1000
var walk_speed_fx: int = 196608
var gravity_fx: int = 13107
var jump_impulse_fx: int = -393216
var signature_move_key: int = -1
var signature_motion: int = MotionInput.Special.NONE
var signature_button: int = 0
var secondary_move_key: int = -1
var special_bindings: Array[Dictionary] = []
var air_attacks_enabled: bool = false
var taunt_enabled: bool = false
var air_normal_keys: Dictionary = {}  # normal button -> dedicated airborne move key

const SIGNATURE_KEY_BASE: int = 100
const SECONDARY_KEY_BASE: int = 200
const AIR_NORMAL_KEY_BASE: int = 300

# Collision geometry is immutable character data, not frame state. Boxes are
# authored facing right in Q16.16 coordinates relative to the fighter origin.
var standing_hurtbox: FxAABB
var crouching_hurtbox: FxAABB
var airborne_hurtbox: FxAABB
var standing_pushbox: FxAABB
var crouching_pushbox: FxAABB
var airborne_pushbox: FxAABB

# Checked in this order so only one move fires when multiple buttons are
# held in the same frame — heavier buttons win, matching the usual
# fighting-game convention of higher buttons overriding a lower one.
const PRIORITY := [
	InputConfig.Btn.HP, InputConfig.Btn.HK,
	InputConfig.Btn.MP, InputConfig.Btn.MK,
	InputConfig.Btn.LP, InputConfig.Btn.LK,
]


func get_move(move_key: int) -> AttackData:
	return moves.get(move_key)


## Returns the highest-priority pressed button with a bound move, or -1 if
## none are pressed. -1 (not 0) is the "nothing" sentinel because 0 is a
## real value in InputConfig.Btn's bitmask (LP == 1 << 0 == 1, so only LP
## itself is falsy-looking, and even that isn't 0 — kept explicit anyway).
func pressed_move_button(input: InputFrame, previous_buttons: int = 0) -> int:
	var pressed_buttons := input.buttons & ~previous_buttons
	for button in PRIORITY:
		if (pressed_buttons & button) != 0 and moves.has(button):
			return button
	return -1


func select_move_key(
	input: InputFrame,
	previous_buttons: int,
	input_buffer: InputBuffer = null,
	current_frame: int = -1,
	facing_right: bool = true
) -> int:
	var pressed_buttons := input.buttons & ~previous_buttons
	if input_buffer != null:
		var motion := MotionInput.check(input_buffer, current_frame, facing_right)
		for binding in special_bindings:
			if (pressed_buttons & binding["button"]) != 0 and motion == binding["motion"]:
				return binding["move_key"]
	return pressed_move_button(input, previous_buttons)


## Air attacks deliberately reuse the ordinary deterministic attack pipeline:
## no aerial physics body, grab state, or animation callback is involved. The
## roster flag keeps this first mobility advantage specific to Luchador while
## the remaining character kits are still placeholders.
func select_air_move_key(
	input: InputFrame,
	previous_buttons: int,
	input_buffer: InputBuffer = null,
	current_frame: int = -1,
	facing_right: bool = true
) -> int:
	if not air_attacks_enabled:
		return -1
	var selected := select_move_key(
		input, previous_buttons, input_buffer, current_frame, facing_right
	)
	if selected == signature_move_key or selected == secondary_move_key:
		return selected
	return int(air_normal_keys.get(selected, -1))


func enable_air_attacks() -> CharacterData:
	air_attacks_enabled = true
	return self


func enable_taunt() -> CharacterData:
	taunt_enabled = true
	return self


func add_air_normal(button: int, attack: AttackData) -> CharacterData:
	var move_key := AIR_NORMAL_KEY_BASE + button
	air_normal_keys[button] = move_key
	moves[move_key] = attack
	return self


func add_signature_move(
	p_move_name: String,
	motion: int,
	button: int,
	attack: AttackData,
	prop_type: int = AttackData.PropType.NONE
) -> CharacterData:
	signature_move_key = SIGNATURE_KEY_BASE + character_id
	signature_motion = motion
	signature_button = button
	_register_special(signature_move_key, p_move_name, motion, button, attack, prop_type)
	return self


func add_secondary_move(
	p_move_name: String,
	motion: int,
	button: int,
	attack: AttackData,
	prop_type: int = AttackData.PropType.NONE
) -> CharacterData:
	secondary_move_key = SECONDARY_KEY_BASE + character_id
	_register_special(secondary_move_key, p_move_name, motion, button, attack, prop_type)
	return self


func _register_special(
	move_key: int,
	p_move_name: String,
	motion: int,
	button: int,
	attack: AttackData,
	prop_type: int
) -> void:
	attack.move_name = p_move_name
	attack.prop_type = prop_type
	moves[move_key] = attack
	special_bindings.append({"move_key": move_key, "motion": motion, "button": button})


func hurtbox_for(player: PlayerState) -> FxAABB:
	if player.pos_y < 0 or player.state_id == CharacterStateId.Id.JUMP:
		return airborne_hurtbox
	if player.state_id in [CharacterStateId.Id.CROUCH, CharacterStateId.Id.BLOCK_CROUCHING]:
		return crouching_hurtbox
	return standing_hurtbox


func pushbox_for(player: PlayerState) -> FxAABB:
	if player.pos_y < 0 or player.state_id == CharacterStateId.Id.JUMP:
		return airborne_pushbox
	if player.state_id in [CharacterStateId.Id.CROUCH, CharacterStateId.Id.BLOCK_CROUCHING]:
		return crouching_pushbox
	return standing_pushbox


## Applies coarse placeholder differentiation to an independently-created
## moveset. These are development profiles, not final balance values.
func configure_profile(
	p_character_id: int,
	p_display_name: String,
	p_design_notes: String,
	p_max_health: int,
	p_walk_speed_fx: int,
	p_jump_impulse_fx: int,
	p_gravity_fx: int,
	damage_percent: int,
	startup_adjust: int,
	reach_bonus_fx: int,
	body_half_width_px: int = 14,
	body_height_px: int = 70
) -> CharacterData:
	character_id = p_character_id
	display_name = p_display_name
	design_notes = p_design_notes
	max_health = p_max_health
	walk_speed_fx = p_walk_speed_fx
	jump_impulse_fx = p_jump_impulse_fx
	gravity_fx = p_gravity_fx
	standing_hurtbox = FxAABB.new(
		Fx.from_int(-body_half_width_px), Fx.from_int(-body_height_px),
		Fx.from_int(body_half_width_px), 0
	)
	crouching_hurtbox = FxAABB.new(
		Fx.from_int(-body_half_width_px - 2), Fx.from_int(-(body_height_px * 3 / 5)),
		Fx.from_int(body_half_width_px + 2), 0
	)
	airborne_hurtbox = FxAABB.new(
		Fx.from_int(-body_half_width_px + 1), Fx.from_int(-(body_height_px - 12)),
		Fx.from_int(body_half_width_px - 1), Fx.from_int(-8)
	)
	standing_pushbox = FxAABB.new(
		Fx.from_int(-body_half_width_px + 2), Fx.from_int(-(body_height_px - 2)),
		Fx.from_int(body_half_width_px - 2), 0
	)
	crouching_pushbox = FxAABB.new(
		Fx.from_int(-body_half_width_px), Fx.from_int(-(body_height_px * 3 / 5 - 2)),
		Fx.from_int(body_half_width_px), 0
	)
	airborne_pushbox = FxAABB.new(
		Fx.from_int(-body_half_width_px + 3), Fx.from_int(-(body_height_px - 16)),
		Fx.from_int(body_half_width_px - 3), Fx.from_int(-8)
	)
	for attack: AttackData in moves.values():
		attack.damage = maxi(1, attack.damage * damage_percent / 100)
		attack.startup_frames = maxi(1, attack.startup_frames + startup_adjust)
		attack.local_box.max_x += reach_bonus_fx
	return self


static func placeholder() -> CharacterData:
	var data := CharacterData.new()
	data.standing_hurtbox = FxAABB.new(
		Fx.from_int(-14), Fx.from_int(-70), Fx.from_int(14), Fx.from_int(0)
	)
	data.crouching_hurtbox = FxAABB.new(
		Fx.from_int(-16), Fx.from_int(-42), Fx.from_int(16), Fx.from_int(0)
	)
	data.airborne_hurtbox = FxAABB.new(
		Fx.from_int(-13), Fx.from_int(-58), Fx.from_int(13), Fx.from_int(-8)
	)
	data.standing_pushbox = FxAABB.new(
		Fx.from_int(-12), Fx.from_int(-68), Fx.from_int(12), Fx.from_int(0)
	)
	data.crouching_pushbox = FxAABB.new(
		Fx.from_int(-14), Fx.from_int(-40), Fx.from_int(14), Fx.from_int(0)
	)
	data.airborne_pushbox = FxAABB.new(
		Fx.from_int(-11), Fx.from_int(-54), Fx.from_int(11), Fx.from_int(-8)
	)
	# Punches: chest-height box, reach grows with weight. HP is the current
	# placeholder overhead so the local prototype has a real high/low mixup.
	data.moves[InputConfig.Btn.LP] = AttackData.new(
		4, 3, 8,
		FxAABB.new(Fx.from_int(10), Fx.from_int(-42), Fx.from_int(30), Fx.from_int(-18)),
		60, 10, 6, 3, Fx.from_int(4), AttackData.GuardType.MID, "Light Punch"
	)
	data.moves[InputConfig.Btn.MP] = AttackData.new(
		6, 4, 10,
		FxAABB.new(Fx.from_int(10), Fx.from_int(-44), Fx.from_int(36), Fx.from_int(-16)),
		90, 14, 8, 5, Fx.from_int(6), AttackData.GuardType.MID, "Medium Punch"
	)
	data.moves[InputConfig.Btn.HP] = AttackData.new(
		9, 5, 16,
		FxAABB.new(Fx.from_int(10), Fx.from_int(-58), Fx.from_int(44), Fx.from_int(-18)),
		130, 18, 10, 8, Fx.from_int(9), AttackData.GuardType.OVERHEAD, "Heavy Punch"
	)
	# Kicks: lower-body attacks that must be blocked crouching.
	data.moves[InputConfig.Btn.LK] = AttackData.new(
		5, 3, 9,
		FxAABB.new(Fx.from_int(10), Fx.from_int(-26), Fx.from_int(34), Fx.from_int(-4)),
		65, 10, 6, 3, Fx.from_int(4), AttackData.GuardType.LOW, "Light Kick"
	)
	data.moves[InputConfig.Btn.MK] = AttackData.new(
		7, 4, 12,
		FxAABB.new(Fx.from_int(10), Fx.from_int(-28), Fx.from_int(40), Fx.from_int(-4)),
		95, 15, 8, 6, Fx.from_int(7), AttackData.GuardType.LOW, "Medium Kick"
	)
	data.moves[InputConfig.Btn.HK] = AttackData.new(
		10, 6, 18,
		FxAABB.new(Fx.from_int(10), Fx.from_int(-30), Fx.from_int(48), Fx.from_int(-4)),
		140, 20, 11, 9, Fx.from_int(10), AttackData.GuardType.LOW, "Heavy Kick"
	)
	return data
