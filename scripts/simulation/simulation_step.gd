class_name SimulationStep
## The one place per-frame gameplay logic runs. Called from
## SimClock._physics_process, after GameState.frame has already been
## incremented for this tick, so InputBuffer entries line up with the frame
## number they were sampled for.
##
## Order per frame: capture input -> (hitstop freeze check) -> movement/
## attack state -> build this frame's hit/hurtboxes -> resolve collisions ->
## apply hit results. Every step here is integer/enum-driven per CLAUDE.md
## rule #6 — no _delta, no floats, no native physics.

const WALK_SPEED_FX: int = 196608  # Fx.from_int(3) — 3px/frame, precomputed
                                    # so this file has zero float literals.
const STAGE_MIN_X_FX: int = 1048576   # Fx.from_int(16)
const STAGE_MAX_X_FX: int = 24117248  # Fx.from_int(368)

# Standing hurtbox, authored facing right, feet at pos_y == 0 ("grounded"):
# head-to-feet in Y, centered in X. Fixed for all of Phase 2 — per-state
# hurtboxes (e.g. a shorter crouching box) are Phase 3 work.
static var _body_hurtbox_local := FxAABB.new(
	Fx.from_int(-14), Fx.from_int(-70), Fx.from_int(14), Fx.from_int(0)
)


static func run() -> void:
	var players := GameState.players
	var buffers := GameState.input_buffers
	var frame := GameState.frame

	var inputs: Array[InputFrame] = []
	for i in players.size():
		var captured := InputConfig.capture(i)
		buffers[i].set_frame(frame, captured)
		inputs.append(captured)

	if GameState.hitstop > 0:
		GameState.hitstop -= 1
		return

	for i in players.size():
		_step_player(players[i], inputs[i])

	_update_facing(players)

	var active_hitboxes := _collect_active_hitboxes(players)
	var hurtboxes := _collect_hurtboxes(players)
	if not active_hitboxes.is_empty():
		var events := CollisionSystem.resolve_hits(players, active_hitboxes, hurtboxes)
		for event in events:
			_apply_hit(players, inputs, event)


static func _step_player(player: PlayerState, input: InputFrame) -> void:
	match player.state_id:
		CharacterStateId.Id.HITSTUN:
			player.hitstun -= 1
			player.vel_x = 0
			if player.hitstun <= 0:
				player.state_id = CharacterStateId.Id.IDLE
				player.state_frame = 0
			else:
				player.state_frame += 1
			_apply_position(player)
			return
		CharacterStateId.Id.BLOCKSTUN:
			player.blockstun -= 1
			player.vel_x = 0
			if player.blockstun <= 0:
				player.state_id = CharacterStateId.Id.IDLE
				player.state_frame = 0
			else:
				player.state_frame += 1
			_apply_position(player)
			return
		CharacterStateId.Id.ATTACK:
			var attack := AttackData.test_jab()
			player.vel_x = 0
			player.state_frame += 1
			if player.state_frame >= attack.total_frames():
				player.state_id = CharacterStateId.Id.IDLE
				player.state_frame = 0
				player.attack_active_hit_landed = false
			_apply_position(player)
			return

	# IDLE / WALK_FORWARD / WALK_BACKWARD / CROUCH: free to move or attack.
	if input.has_button(InputConfig.Btn.LP):
		player.state_id = CharacterStateId.Id.ATTACK
		player.state_frame = 0
		player.attack_active_hit_landed = false
		player.vel_x = 0
		return

	var dx := input.dx()
	if dx == 0:
		player.vel_x = 0
		player.state_id = CharacterStateId.Id.CROUCH if input.dy() > 0 else CharacterStateId.Id.IDLE
	else:
		player.vel_x = Fx.mul(Fx.from_int(dx), WALK_SPEED_FX)
		var moving_forward := (dx > 0) == player.facing_right
		player.state_id = CharacterStateId.Id.WALK_FORWARD if moving_forward \
			else CharacterStateId.Id.WALK_BACKWARD
	player.state_frame += 1
	_apply_position(player)


static func _apply_position(player: PlayerState) -> void:
	player.pos_x = Fx.clamp_fx(player.pos_x + player.vel_x, STAGE_MIN_X_FX, STAGE_MAX_X_FX)


## Facing locks during ATTACK/HITSTUN/BLOCKSTUN so a hitbox never mirrors
## mid-active-window; otherwise each player faces whichever way the other
## currently is.
static func _update_facing(players: Array[PlayerState]) -> void:
	for i in players.size():
		var player: PlayerState = players[i]
		var locked := [
			CharacterStateId.Id.ATTACK,
			CharacterStateId.Id.HITSTUN,
			CharacterStateId.Id.BLOCKSTUN,
		]
		if player.state_id in locked:
			continue
		var opponent: PlayerState = players[1 - i]
		player.facing_right = opponent.pos_x >= player.pos_x


static func _collect_active_hitboxes(players: Array[PlayerState]) -> Array[Hitbox]:
	var boxes: Array[Hitbox] = []
	for i in players.size():
		var player: PlayerState = players[i]
		if player.state_id != CharacterStateId.Id.ATTACK:
			continue
		var attack := AttackData.test_jab()
		if attack.is_active_on(player.state_frame):
			boxes.append(attack.to_hitbox(i))
	return boxes


static func _collect_hurtboxes(players: Array[PlayerState]) -> Array[Hurtbox]:
	var boxes: Array[Hurtbox] = []
	for i in players.size():
		boxes.append(Hurtbox.new(i, _body_hurtbox_local))
	return boxes


## Defender always faces the attacker (see _update_facing), so "away from
## the attacker" for the defender is simply the opposite of their own
## facing: negative X if they face right, positive X if they face left.
static func _apply_hit(players: Array[PlayerState], inputs: Array[InputFrame], event: Dictionary) -> void:
	var hitbox: Hitbox = event["hitbox"]
	var attacker: PlayerState = players[event["attacker_index"]]
	var defender: PlayerState = players[event["defender_index"]]
	var defender_input: InputFrame = inputs[event["defender_index"]]

	attacker.attack_active_hit_landed = true

	var holding_back := defender_input.dx() != 0 \
		and defender_input.dx() == (-1 if defender.facing_right else 1)
	var blocked := holding_back and defender.state_id != CharacterStateId.Id.HITSTUN

	var push := -hitbox.pushback_fx if defender.facing_right else hitbox.pushback_fx

	if blocked:
		defender.blockstun = hitbox.blockstun_frames
		defender.state_id = CharacterStateId.Id.BLOCKSTUN
	else:
		defender.health = maxi(0, defender.health - hitbox.damage)
		defender.hitstun = hitbox.hitstun_frames
		defender.state_id = CharacterStateId.Id.HITSTUN

	defender.state_frame = 0
	defender.pos_x = Fx.clamp_fx(defender.pos_x + push, STAGE_MIN_X_FX, STAGE_MAX_X_FX)

	GameState.hitstop = hitbox.hitstop_frames
