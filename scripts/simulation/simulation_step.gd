class_name SimulationStep
## The one place per-frame gameplay logic runs. Called from
## SimClock._physics_process, after GameState.frame has already been
## incremented for this tick, so InputBuffer entries line up with the frame
## number they were sampled for.
##
## Order per frame: capture input -> (hitstop freeze check) -> per-player
## state/movement step (CharacterStateMachine) -> resolve player pushboxes ->
## facing -> build this frame's hit/hurtboxes -> resolve hits -> apply results.
##
## Phase 3 moved the actual per-player transition/movement logic out to
## CharacterStateMachine (see scripts/simulation/state/) once jump/gravity
## and proactive block states made it substantial enough to be its own
## file; this class is now purely the per-frame orchestrator.

const Pushbox = preload("res://scripts/simulation/collision/pushbox.gd")
const CharacterRoster = preload("res://scripts/simulation/combat/character_roster.gd")
const CpuControllerScript = preload("res://scripts/simulation/input/cpu_controller.gd")
const TrainingTools = preload("res://scripts/simulation/input/training_tools.gd")
const TRAINING_RESET_BUTTONS: int = InputConfig.Btn.LP | InputConfig.Btn.LK

static var _character_data_cache: Dictionary = {}

## Read-only accessor for the rendering layer (CLAUDE.md rule #5: rendering
## reads simulation state/data, never writes to or duplicates it). Exposes
## the same CharacterData instance _collect_active_hitboxes() itself uses,
## so a renderer can independently ask "is this player's move active right
## now" from the same frame data without simulation_step needing to publish
## a separate per-frame hitbox list just for drawing.
static func character_data(player_index: int = 0) -> CharacterData:
	return _data_for_player(GameState.players[player_index])


## Same rationale as character_data() above. The visible programmer-art body
## follows the exact state-specific hurtbox selected by simulation.
static func body_hurtbox_local(player: PlayerState) -> FxAABB:
	return _data_for_player(player).hurtbox_for(player)


static func run() -> Array[InputFrame]:
	var players := GameState.players
	var buffers := GameState.input_buffers
	var frame := GameState.frame

	var inputs: Array[InputFrame] = []
	for i in players.size():
		var captured := live_input_for_player(i)
		buffers[i].set_frame(frame, captured)
		inputs.append(captured)

	advance(inputs)
	return inputs


static func live_input_for_player(player_index: int) -> InputFrame:
	if GameState.is_training():
		return TrainingTools.capture(player_index)
	if GameState.is_demo():
		return CpuControllerScript.generate_input(player_index, GameState.cpu_difficulty)
	if player_index == CpuControllerScript.CPU_PLAYER_INDEX:
		if GameState.is_dev_test() and GameState.cpu_difficulty == GameState.CpuDifficulty.STATIC:
			return InputFrame.new()
		if GameState.is_exhibition() or GameState.is_dev_test():
			return CpuControllerScript.generate_input(player_index, GameState.cpu_difficulty)
	return InputConfig.capture(player_index)


## Advances one deterministic frame from already-resolved inputs. Keeping
## hardware capture out of this function is essential for rollback: a resim
## must replay the historical InputFrames supplied by the rollback manager,
## never sample current keyboard/controller state and overwrite history.
## The caller owns GameState.frame so both the live clock and a future
## rollback loop can select the exact frame being simulated.
static func advance(inputs: Array[InputFrame]) -> void:
	var players := GameState.players
	assert(inputs.size() == players.size(), "SimulationStep.advance requires one input per player")
	if _training_reset_requested(players, inputs):
		GameState.reset_training_fighters(inputs)
		return

	# Round announcements, between-round resets, and match-over are deterministic
	# frozen phases. Hitstop also freezes the visible round clock.
	if GameState.round_phase != GameState.RoundPhase.FIGHT:
		GameState.tick_round_flow()
		return
	if GameState.hitstop > 0:
		GameState.hitstop -= 1
		return
	if not GameState.tick_round_flow():
		return

	for i in players.size():
		CharacterStateMachine.step(
			players[i], inputs[i], _data_for_player(players[i]),
			GameState.input_buffers[i], GameState.frame
		)

	var pushboxes := _collect_pushboxes(players)
	CollisionSystem.resolve_pushboxes(players, pushboxes)
	CharacterStateMachine.update_facing(players)

	var active_hitboxes := _collect_active_hitboxes(players)
	var hurtboxes := _collect_hurtboxes(players)
	if not active_hitboxes.is_empty():
		var events := CollisionSystem.resolve_hits(players, active_hitboxes, hurtboxes)
		for event in events:
			_apply_hit(players, inputs, event)
	GameState.evaluate_round_end()


static func _collect_active_hitboxes(players: Array[PlayerState]) -> Array[Hitbox]:
	var boxes: Array[Hitbox] = []
	for i in players.size():
		var player: PlayerState = players[i]
		if player.state_id != CharacterStateId.Id.ATTACK:
			continue
		var attack := _data_for_player(player).get_move(player.active_attack_key)
		if attack != null and attack.is_active_on(player.state_frame):
			boxes.append(attack.to_hitbox(i))
	return boxes


static func _training_reset_requested(
	players: Array[PlayerState], inputs: Array[InputFrame]
) -> bool:
	if not GameState.is_training():
		return false
	for player_index in players.size():
		var current_combo := (
			inputs[player_index].buttons & TRAINING_RESET_BUTTONS
		) == TRAINING_RESET_BUTTONS
		var previous_combo := (
			players[player_index].previous_buttons & TRAINING_RESET_BUTTONS
		) == TRAINING_RESET_BUTTONS
		if current_combo and not previous_combo:
			return true
	return false


static func _collect_hurtboxes(players: Array[PlayerState]) -> Array[Hurtbox]:
	var boxes: Array[Hurtbox] = []
	for i in players.size():
		boxes.append(Hurtbox.new(i, _data_for_player(players[i]).hurtbox_for(players[i])))
	return boxes


static func _collect_pushboxes(players: Array[PlayerState]) -> Array[Pushbox]:
	var boxes: Array[Pushbox] = []
	for i in players.size():
		boxes.append(Pushbox.new(i, _data_for_player(players[i]).pushbox_for(players[i])))
	return boxes


static func _data_for_player(player: PlayerState) -> CharacterData:
	if not _character_data_cache.has(player.character_id):
		_character_data_cache[player.character_id] = CharacterRoster.create(player.character_id)
	return _character_data_cache[player.character_id]


## Defender always faces the attacker (see CharacterStateMachine.
## update_facing), so "away from the attacker" for the defender is simply
## the opposite of their own facing: negative X if they face right,
## positive X if they face left.
##
## Guarding requires both a back direction and a guard-capable state. BLOCKSTUN
## remains guard-capable so a player who keeps holding back can chain-block a
## follow-up; ATTACK, JUMP, and HITSTUN cannot block just because back is held.
## AttackData.GuardType then decides whether the current standing/crouching
## posture is valid for this hit.
static func _apply_hit(players: Array[PlayerState], inputs: Array[InputFrame], event: Dictionary) -> void:
	var hitbox: Hitbox = event["hitbox"]
	var attacker: PlayerState = players[event["attacker_index"]]
	var defender: PlayerState = players[event["defender_index"]]
	var defender_input: InputFrame = inputs[event["defender_index"]]

	attacker.attack_active_hit_landed = true

	var holding_back := defender_input.dx() != 0 \
		and defender_input.dx() == (-1 if defender.facing_right else 1)
	var guard_capable := defender.state_id in [
		CharacterStateId.Id.BLOCK_STANDING,
		CharacterStateId.Id.BLOCK_CROUCHING,
		CharacterStateId.Id.BLOCKSTUN,
	]
	var crouching_guard := defender_input.dy() > 0
	var correct_guard_height := true
	match hitbox.guard_type:
		AttackData.GuardType.LOW:
			correct_guard_height = crouching_guard
		AttackData.GuardType.OVERHEAD:
			correct_guard_height = not crouching_guard
	var blocked := holding_back and guard_capable and correct_guard_height

	var push := -hitbox.pushback_fx if defender.facing_right else hitbox.pushback_fx

	if blocked:
		defender.blockstun = hitbox.blockstun_frames
		defender.state_id = CharacterStateId.Id.BLOCKSTUN
		defender.state_frame = 0
	else:
		if GameState.is_dev_test():
			var max_health := _data_for_player(defender).max_health
			defender.health = posmod(defender.health - hitbox.damage - 1, max_health) + 1
		else:
			var minimum_health := 1 if GameState.is_training() else 0
			defender.health = maxi(minimum_health, defender.health - hitbox.damage)
		var armored := _consume_startup_armor(defender)
		if not armored:
			defender.hitstun = hitbox.hitstun_frames
			defender.state_id = CharacterStateId.Id.HITSTUN
			defender.armor_hits_remaining = 0
			defender.state_frame = 0

	# Armor absorbs the reaction, not the damage. Preserve the ongoing attack's
	# frame so a hit does not rewind startup or replay its early animation cels.
	defender.pos_x = Fx.clamp_fx(
		defender.pos_x + push,
		CharacterStateMachine.STAGE_MIN_X_FX,
		CharacterStateMachine.STAGE_MAX_X_FX
	)

	GameState.hitstop = hitbox.hitstop_frames


static func _consume_startup_armor(defender: PlayerState) -> bool:
	if defender.state_id != CharacterStateId.Id.ATTACK or defender.armor_hits_remaining <= 0:
		return false
	var attack := _data_for_player(defender).get_move(defender.active_attack_key)
	if attack == null or defender.state_frame >= attack.startup_frames:
		return false
	defender.armor_hits_remaining -= 1
	return true
