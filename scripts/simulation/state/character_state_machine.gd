class_name CharacterStateMachine
## Owns per-player state transitions and grounded/airborne movement.
##
## Split out of simulation_step.gd in Phase 3 once there was enough state
## logic (jump/gravity, proactive block states, move lookup) to be its own
## concern — SimulationStep now just orchestrates the per-frame order of
## operations (input -> this -> facing -> collision -> hit resolution).
##
## Every constant below is a precomputed Q16.16 int (CLAUDE.md rule #3: no
## float in any simulation code path) — the comment on each shows the
## intended real-world value.

const WALK_SPEED_FX: int = 196608     # Fx.from_int(3)   — 3px/frame
const GRAVITY_FX: int = 13107         # ~Fx.from_float(0.2) — 0.2px/frame^2
const JUMP_IMPULSE_FX: int = -393216  # -Fx.from_int(6)  — 6px/frame upward
const STAGE_MIN_X_FX: int = 1048576   # Fx.from_int(16)
const STAGE_MAX_X_FX: int = 24117248  # Fx.from_int(368)
const MAX_JUMP_HEIGHT_FX: int = -13107200  # -Fx.from_int(200), a sanity
                                            # clamp well above what the
                                            # constants above actually reach
const TAUNT_FRAMES: int = 72

const _LOCKED_FACING_STATES := [
	CharacterStateId.Id.ATTACK,
	CharacterStateId.Id.HITSTUN,
	CharacterStateId.Id.BLOCKSTUN,
	CharacterStateId.Id.TAUNT,
]


## Advances one player by one frame. character_data supplies the move bound
## to whichever attack button (if any) is pressed.
static func step(
	player: PlayerState,
	input: InputFrame,
	character_data: CharacterData,
	input_buffer: InputBuffer = null,
	current_frame: int = -1
) -> void:
	var previous_buttons := player.previous_buttons
	match player.state_id:
		CharacterStateId.Id.HITSTUN:
			_step_hitstun(player, character_data)
		CharacterStateId.Id.BLOCKSTUN:
			_step_blockstun(player)
		CharacterStateId.Id.ATTACK:
			_step_attack(player, character_data)
		CharacterStateId.Id.TAUNT:
			_step_taunt(player)
		CharacterStateId.Id.JUMP:
			_step_airborne(
				player, input, character_data, previous_buttons, input_buffer, current_frame
			)
		_:
			_step_grounded_free(
				player, input, character_data, previous_buttons, input_buffer, current_frame
			)
	player.previous_buttons = input.buttons


static func _step_hitstun(player: PlayerState, character_data: CharacterData) -> void:
	player.hitstun -= 1
	player.vel_x = 0
	if player.pos_y < 0:
		_advance_vertical(player, character_data)
	if player.hitstun <= 0:
		# Airborne hitstun returns to the airborne state so gravity continues;
		# otherwise a player hit in the air could become IDLE above the ground.
		_enter(
			player,
			CharacterStateId.Id.JUMP if player.pos_y < 0 else CharacterStateId.Id.IDLE
		)
	else:
		player.state_frame += 1
	_apply_position(player)


static func _step_blockstun(player: PlayerState) -> void:
	player.blockstun -= 1
	player.vel_x = 0
	if player.blockstun <= 0:
		_enter(player, CharacterStateId.Id.IDLE)
	else:
		player.state_frame += 1
	_apply_position(player)


static func _step_attack(player: PlayerState, character_data: CharacterData) -> void:
	var attack := character_data.get_move(player.active_attack_key)
	var airborne := player.pos_y < 0
	if airborne:
		_advance_vertical(player, character_data)
		player.pos_x = Fx.clamp_fx(
			player.pos_x + player.vel_x, STAGE_MIN_X_FX, STAGE_MAX_X_FX
		)
	else:
		player.vel_x = 0
	player.state_frame += 1
	if attack == null or player.state_frame >= attack.total_frames():
		_enter(
			player,
			CharacterStateId.Id.JUMP if player.pos_y < 0 else CharacterStateId.Id.IDLE
		)
		player.active_attack_key = -1
		player.attack_active_hit_landed = false
		player.armor_hits_remaining = 0
	if not airborne:
		_apply_position(player)


static func _step_taunt(player: PlayerState) -> void:
	player.vel_x = 0
	player.state_frame += 1
	if player.state_frame >= TAUNT_FRAMES:
		_enter(player, CharacterStateId.Id.IDLE)
	_apply_position(player)


## Airborne movement: horizontal input still steers vel_x (simplified air
## control — real momentum/air-control rules are tuning work for later, not
## a determinism concern either way since it's still pure integer math).
## Landing snaps pos_y to exactly 0 the frame gravity would carry it past
## ground level, so the character never rests at a nonzero height.
static func _step_airborne(
	player: PlayerState,
	input: InputFrame,
	character_data: CharacterData,
	previous_buttons: int = 0,
	input_buffer: InputBuffer = null,
	current_frame: int = -1
) -> void:
	var move_key := character_data.select_air_move_key(
		input, previous_buttons, input_buffer, current_frame, player.facing_right
	)
	if move_key != -1:
		player.active_attack_key = move_key
		player.attack_active_hit_landed = false
		player.armor_hits_remaining = character_data.get_move(move_key).startup_armor_hits
		_enter(player, CharacterStateId.Id.ATTACK)
		# Preserve the existing jump's horizontal momentum and advance gravity on
		# the input frame so an air strike never suspends the fighter in place.
		_advance_vertical(player, character_data)
		player.pos_x = Fx.clamp_fx(
			player.pos_x + player.vel_x, STAGE_MIN_X_FX, STAGE_MAX_X_FX
		)
		return

	var dx := input.dx()
	player.vel_x = Fx.mul(Fx.from_int(dx), character_data.walk_speed_fx)
	if _advance_vertical(player, character_data):
		_enter(player, CharacterStateId.Id.IDLE)
	else:
		player.state_frame += 1
	player.pos_x = Fx.clamp_fx(player.pos_x + player.vel_x, STAGE_MIN_X_FX, STAGE_MAX_X_FX)


## Applies one gravity/vertical-motion frame and returns true on landing.
static func _advance_vertical(player: PlayerState, character_data: CharacterData) -> bool:
	player.vel_y += character_data.gravity_fx
	var next_pos_y := player.pos_y + player.vel_y
	if next_pos_y >= 0:
		player.pos_y = 0
		player.vel_y = 0
		return true
	player.pos_y = Fx.clamp_fx(next_pos_y, MAX_JUMP_HEIGHT_FX, 0)
	return false


## Every state a grounded, uninterrupted player can freely leave this frame:
## IDLE, WALK_FORWARD, WALK_BACKWARD, CROUCH, BLOCK_STANDING, BLOCK_CROUCHING.
static func _step_grounded_free(
	player: PlayerState,
	input: InputFrame,
	character_data: CharacterData,
	previous_buttons: int = 0,
	input_buffer: InputBuffer = null,
	current_frame: int = -1
) -> void:
	var taunt_pressed := input.has_button(InputConfig.Btn.TAUNT) \
		and (previous_buttons & InputConfig.Btn.TAUNT) == 0
	if character_data.taunt_enabled and taunt_pressed:
		_enter(player, CharacterStateId.Id.TAUNT)
		player.vel_x = 0
		_apply_position(player)
		return

	var move_key := character_data.select_move_key(
		input, previous_buttons, input_buffer, current_frame, player.facing_right
	)
	if move_key != -1:
		player.active_attack_key = move_key
		player.attack_active_hit_landed = false
		player.armor_hits_remaining = character_data.get_move(move_key).startup_armor_hits
		_enter(player, CharacterStateId.Id.ATTACK)
		player.vel_x = 0
		_apply_position(player)
		return

	var dx := input.dx()
	var dy := input.dy()

	if dy < 0:  # holding up: jump. (Diagonal jumps keep whatever dx is held.)
		player.vel_x = Fx.mul(Fx.from_int(dx), character_data.walk_speed_fx)
		player.vel_y = character_data.jump_impulse_fx
		_enter(player, CharacterStateId.Id.JUMP)
		_apply_position(player)
		return

	var holding_back := dx != 0 and dx == (-1 if player.facing_right else 1)
	var new_state: int
	if holding_back:
		new_state = CharacterStateId.Id.BLOCK_CROUCHING if dy > 0 else CharacterStateId.Id.BLOCK_STANDING
		player.vel_x = 0
	elif dy > 0:
		new_state = CharacterStateId.Id.CROUCH
		player.vel_x = 0
	elif dx == 0:
		new_state = CharacterStateId.Id.IDLE
		player.vel_x = 0
	else:
		var moving_forward := (dx > 0) == player.facing_right
		new_state = CharacterStateId.Id.WALK_FORWARD if moving_forward else CharacterStateId.Id.WALK_BACKWARD
		player.vel_x = Fx.mul(Fx.from_int(dx), character_data.walk_speed_fx)

	if new_state != player.state_id:
		_enter(player, new_state)
	else:
		player.state_frame += 1
	_apply_position(player)


static func _enter(player: PlayerState, state_id: int) -> void:
	player.state_id = state_id
	player.state_frame = 0


static func _apply_position(player: PlayerState) -> void:
	player.pos_x = Fx.clamp_fx(player.pos_x + player.vel_x, STAGE_MIN_X_FX, STAGE_MAX_X_FX)


## Facing locks during ATTACK/HITSTUN/BLOCKSTUN so a hitbox never mirrors
## mid-active-window; otherwise each player faces whichever way the other
## currently is (including while airborne).
static func update_facing(players: Array[PlayerState]) -> void:
	for i in players.size():
		var player: PlayerState = players[i]
		if player.state_id in _LOCKED_FACING_STATES:
			continue
		var opponent: PlayerState = players[1 - i]
		player.facing_right = opponent.pos_x >= player.pos_x
