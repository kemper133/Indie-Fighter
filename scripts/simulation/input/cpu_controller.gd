class_name CpuController
extends RefCounted
## Deterministic single-player opponent. The controller produces the same
## InputFrame values as a local player; it never edits fighter state directly.
##
## Decisions use only snapshotted GameState values plus prior recorded input.
## The match RNG is read as a seed but never advanced here, so live capture and
## rollback replay cannot disagree about RNG state.

const CharacterRoster = preload("res://scripts/simulation/combat/character_roster.gd")

const CPU_PLAYER_INDEX: int = 1

const _REACTION_FRAMES := [12, 7, 3]
const _ATTACK_DELAYS := [30, 18, 10]
const _GUARD_CHANCES := [35, 65, 90]
const _CORRECT_GUARD_CHANCES := [50, 82, 100]
const _SPECIAL_CHANCES := [0, 15, 28]
const _JUMP_CHANCES := [0, 8, 14]
const _ATTACK_RANGES_PX := [44, 52, 62]
const _APPROACH_RANGES_PX := [38, 44, 50]

const _EASY_ATTACKS := [InputConfig.Btn.LP, InputConfig.Btn.LK]
const _NORMAL_ATTACKS := [
	InputConfig.Btn.LP, InputConfig.Btn.MP, InputConfig.Btn.LK,
	InputConfig.Btn.MK, InputConfig.Btn.HP,
]
const _HARD_ATTACKS := [
	InputConfig.Btn.LP, InputConfig.Btn.MP, InputConfig.Btn.HP,
	InputConfig.Btn.LK, InputConfig.Btn.MK, InputConfig.Btn.HK,
]

const _FREE_STATES := [
	CharacterStateId.Id.IDLE,
	CharacterStateId.Id.WALK_FORWARD,
	CharacterStateId.Id.WALK_BACKWARD,
	CharacterStateId.Id.CROUCH,
	CharacterStateId.Id.BLOCK_STANDING,
	CharacterStateId.Id.BLOCK_CROUCHING,
]
const _GUARD_CAPABLE_STATES := [
	CharacterStateId.Id.IDLE,
	CharacterStateId.Id.WALK_FORWARD,
	CharacterStateId.Id.WALK_BACKWARD,
	CharacterStateId.Id.CROUCH,
	CharacterStateId.Id.BLOCK_STANDING,
	CharacterStateId.Id.BLOCK_CROUCHING,
	CharacterStateId.Id.BLOCKSTUN,
]

static var _character_data_cache: Dictionary = {}


static func generate_input(
	cpu_index: int = CPU_PLAYER_INDEX,
	difficulty: int = -1
) -> InputFrame:
	if not (GameState.is_exhibition() or GameState.is_dev_test() or GameState.is_demo()) \
			or GameState.round_phase != GameState.RoundPhase.FIGHT \
			or GameState.players.size() != 2:
		return InputFrame.new()

	var level := _difficulty_index(
		GameState.cpu_difficulty if difficulty < 0 else difficulty
	)
	var cpu: PlayerState = GameState.players[cpu_index]
	var opponent: PlayerState = GameState.players[1 - cpu_index]
	var guard := _guard_input(cpu, opponent, level)
	if guard != null:
		return guard

	if cpu.state_id in [
		CharacterStateId.Id.ATTACK,
		CharacterStateId.Id.HITSTUN,
		CharacterStateId.Id.BLOCKSTUN,
		CharacterStateId.Id.TAUNT,
	]:
		return InputFrame.new()

	var distance_fx := absi(opponent.pos_x - cpu.pos_x)
	if cpu.pos_y < 0 or cpu.state_id == CharacterStateId.Id.JUMP:
		return _airborne_input(cpu, distance_fx, level)

	var continuation := _qcf_continuation(cpu_index, cpu)
	if continuation != null:
		return continuation
	if cpu.state_id not in _FREE_STATES:
		return InputFrame.new()

	var attack_range_fx := Fx.from_int(_ATTACK_RANGES_PX[level])
	var forward_dx := _forward_dx(cpu)
	# Mirror-match CPUs otherwise make identical choices on identical frames
	# forever, producing repeated double KOs with no match winner. A small,
	# deterministic player-slot stagger breaks that symmetry in DEMO only;
	# ordinary exhibition/DEV opponent timings remain unchanged. The stagger
	# alternates by round so neither side always receives first initiative.
	var attack_delay: int = _ATTACK_DELAYS[level]
	if GameState.is_demo():
		attack_delay += posmod(cpu_index + GameState.round_number, 2) * 3
	if distance_fx <= attack_range_fx and cpu.state_frame >= attack_delay:
		var data := _data_for(cpu.character_id)
		if _wants_qcf_special(cpu, opponent, data, level):
			# Step one of a real 2, 3, 6 / 2, 1, 4 quarter-circle.
			# CROUCH plus the previous input frame encodes the remaining plan,
			# so no hidden AI timer exists outside GameState.
			return InputFrame.new(2, 0)
		var attack_button := _normal_attack_button(
			cpu, opponent, data, distance_fx, level
		)
		if attack_button != 0:
			return InputFrame.new(5, attack_button)

	var approach_range_fx := Fx.from_int(_APPROACH_RANGES_PX[level])
	if distance_fx > approach_range_fx:
		if _wants_jump(cpu, opponent, distance_fx, level):
			return InputFrame.new(_diagonal_dir(forward_dx, false), 0)
		return InputFrame.new(_horizontal_dir(forward_dx), 0)

	return InputFrame.new()


static func difficulty_profile(difficulty: int) -> Dictionary:
	var level := _difficulty_index(difficulty)
	return {
		"reaction_frames": _REACTION_FRAMES[level],
		"attack_delay": _ATTACK_DELAYS[level],
		"guard_chance": _GUARD_CHANCES[level],
		"correct_guard_chance": _CORRECT_GUARD_CHANCES[level],
		"special_chance": _SPECIAL_CHANCES[level],
		"jump_chance": _JUMP_CHANCES[level],
		"attack_range_px": _ATTACK_RANGES_PX[level],
	}


static func _guard_input(
	cpu: PlayerState, opponent: PlayerState, level: int
) -> InputFrame:
	if cpu.state_id not in _GUARD_CAPABLE_STATES \
			or opponent.state_id != CharacterStateId.Id.ATTACK:
		return null
	var opponent_data := _data_for(opponent.character_id)
	var attack := opponent_data.get_move(opponent.active_attack_key)
	if attack == null:
		return null
	if opponent.state_frame < _REACTION_FRAMES[level] \
			or opponent.state_frame >= attack.startup_frames + attack.active_frames:
		return null
	var distance_fx := absi(opponent.pos_x - cpu.pos_x)
	if distance_fx > attack.local_box.max_x + Fx.from_int(24):
		return null

	var attack_start_frame := GameState.frame - opponent.state_frame
	var decision_key := attack_start_frame \
		+ opponent.character_id * 97 + cpu.character_id * 193 + level * 389
	if _stable_percent(decision_key) >= _GUARD_CHANCES[level]:
		return null

	var correct_height: bool = (
		_stable_percent(decision_key + 7919) < _CORRECT_GUARD_CHANCES[level]
	)
	var crouch := false
	match attack.guard_type:
		AttackData.GuardType.LOW:
			crouch = correct_height
		AttackData.GuardType.OVERHEAD:
			crouch = not correct_height

	var back_dx := -_forward_dx(cpu)
	return InputFrame.new(
		_diagonal_dir(back_dx, true) if crouch else _horizontal_dir(back_dx),
		0
	)


static func _qcf_continuation(cpu_index: int, cpu: PlayerState) -> InputFrame:
	if cpu.state_id != CharacterStateId.Id.CROUCH or GameState.frame <= 0:
		return null
	var previous := GameState.input_buffers[cpu_index].get_frame(GameState.frame - 1)
	if previous == null:
		return null
	var forward_dx := _forward_dx(cpu)
	var down_forward := _diagonal_dir(forward_dx, true)
	if cpu.state_frame == 0 and previous.dir == 2 and previous.buttons == 0:
		return InputFrame.new(down_forward, 0)
	if cpu.state_frame == 1 and previous.dir == down_forward and previous.buttons == 0:
		var data := _data_for(cpu.character_id)
		var binding := _qcf_binding(data)
		if not binding.is_empty():
			return InputFrame.new(_horizontal_dir(forward_dx), int(binding["button"]))
	return null


static func _wants_qcf_special(
	cpu: PlayerState, opponent: PlayerState, data: CharacterData, level: int
) -> bool:
	if _SPECIAL_CHANCES[level] <= 0 or _qcf_binding(data).is_empty():
		return false
	var state_entry_frame := GameState.frame - cpu.state_frame
	var decision_key := state_entry_frame \
		+ cpu.character_id * 151 + opponent.character_id * 313 + level * 557
	return _stable_percent(decision_key) < _SPECIAL_CHANCES[level]


static func _qcf_binding(data: CharacterData) -> Dictionary:
	for binding: Dictionary in data.special_bindings:
		if int(binding["motion"]) == MotionInput.Special.QCF:
			return binding
	return {}


static func _normal_attack_button(
	cpu: PlayerState,
	opponent: PlayerState,
	data: CharacterData,
	distance_fx: int,
	level: int
) -> int:
	var pool: Array = _EASY_ATTACKS
	if level == GameState.CpuDifficulty.NORMAL:
		pool = _NORMAL_ATTACKS
	elif level == GameState.CpuDifficulty.HARD:
		pool = _HARD_ATTACKS
	var opponent_box := _data_for(opponent.character_id).hurtbox_for(opponent)
	var opponent_half_width_fx := maxi(
		absi(opponent_box.min_x), absi(opponent_box.max_x)
	)
	var reachable: Array[int] = []
	for button: int in pool:
		var attack := data.get_move(button)
		if attack != null \
				and attack.local_box.max_x + opponent_half_width_fx >= distance_fx:
			reachable.append(button)
	if reachable.is_empty():
		return 0
	var state_entry_frame := GameState.frame - cpu.state_frame
	var choice := _stable_percent(
		state_entry_frame + cpu.character_id * 43 + opponent.character_id * 71 + level * 101
	)
	return reachable[choice % reachable.size()]


static func _wants_jump(
	cpu: PlayerState, opponent: PlayerState, distance_fx: int, level: int
) -> bool:
	if _JUMP_CHANCES[level] <= 0 \
			or distance_fx > Fx.from_int(128) \
			or cpu.state_frame < _ATTACK_DELAYS[level]:
		return false
	var state_entry_frame := GameState.frame - cpu.state_frame
	return _stable_percent(
		state_entry_frame + cpu.character_id * 211 + opponent.character_id * 421 + level * 631
	) < _JUMP_CHANCES[level]


static func _airborne_input(
	cpu: PlayerState, distance_fx: int, level: int
) -> InputFrame:
	var forward_dx := _forward_dx(cpu)
	var buttons := 0
	var data := _data_for(cpu.character_id)
	if level > GameState.CpuDifficulty.EASY \
			and data.air_attacks_enabled \
			and distance_fx <= Fx.from_int(_ATTACK_RANGES_PX[level] + 8) \
			and cpu.state_frame == 4:
		buttons = InputConfig.Btn.MK if level == GameState.CpuDifficulty.HARD \
			else InputConfig.Btn.LK
	return InputFrame.new(_horizontal_dir(forward_dx), buttons)


static func _data_for(character_id: int) -> CharacterData:
	if not _character_data_cache.has(character_id):
		_character_data_cache[character_id] = CharacterRoster.create(character_id)
	return _character_data_cache[character_id]


static func _stable_percent(key: int) -> int:
	var seed_state := 1 if GameState.rng == null else GameState.rng.state
	var mixed: int = key * 1103515245 + seed_state * 12345 + 0x5f356495
	mixed = mixed ^ (mixed >> 17)
	return posmod(mixed, 100)


static func _difficulty_index(difficulty: int) -> int:
	return clampi(
		difficulty, GameState.CpuDifficulty.EASY, GameState.CpuDifficulty.HARD
	)


static func _forward_dx(cpu: PlayerState) -> int:
	return 1 if cpu.facing_right else -1


static func _horizontal_dir(dx: int) -> int:
	return 4 if dx < 0 else (6 if dx > 0 else InputFrame.DIR_NEUTRAL)


static func _diagonal_dir(dx: int, down: bool) -> int:
	if down:
		return 1 if dx < 0 else 3
	return 7 if dx < 0 else 9
