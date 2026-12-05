extends Node
## GameState — the single global state object.
##
## Per CLAUDE.md rule #4: one serializable struct holds the complete frame
## state for both characters, all timers, and game variables. This is what
## gets hashed for desync testing and snapshotted for rollback, so it must
## stay the single source of truth: nothing simulation-relevant may live
## anywhere else (not on SimClock, not on any node, nowhere).

const CharacterRoster = preload("res://scripts/simulation/combat/character_roster.gd")

var frame: int = 0
var players: Array[PlayerState] = []
var rng: DeterministicRng

# Session flow, not rollback state. Character selection disables ticking;
# start_match() resets deterministic state before enabling combat again.
var simulation_enabled: bool = true

enum RoundPhase {
	INTRO,
	FIGHT,
	ROUND_OVER,
	MATCH_OVER,
}

enum MatchMode {
	VERSUS,
	TRAINING,
	EXHIBITION,
	DEV_TEST,
	DEMO,
}

enum CpuDifficulty {
	STATIC = -1,
	EASY = 0,
	NORMAL = 1,
	HARD = 2,
}

const ROUND_TIME_FRAMES: int = 99 * 60
const INTRO_FRAMES: int = 90
const ROUND_OVER_FRAMES: int = 120
const ROUNDS_TO_WIN: int = 2

# Deterministic match flow. All values are frame-counted and serialized so a
# rollback restore cannot disagree about whether combat is live or who won.
var round_phase: int = RoundPhase.FIGHT
var phase_timer: int = 0
var round_timer: int = ROUND_TIME_FRAMES
var round_number: int = 1
var round_wins: Array[int] = [0, 0]
var round_winner: int = -1
var match_winner: int = -1
var stage_id: int = 0
var match_mode: int = MatchMode.VERSUS
var cpu_difficulty: int = CpuDifficulty.NORMAL

# Added Phase 2. Global (not per-player) hitstop: on a landed hit both
# players freeze together for this many remaining frames — simplest correct
# model, and it keeps hit resolution single-source-of-truth on GameState
# rather than needing to reconcile two independent per-player freeze timers.
# Part of simulation state: included in snapshot()/restore()/state_hash().
var hitstop: int = 0

# Added Phase 2. Per-player input history (see input/input_buffer.gd).
# Deliberately NOT part of snapshot()/restore()/state_hash(): this is the
# input log driving the simulation, not simulation state itself, and it must
# survive a rollback restore untouched so already-received future inputs
# aren't lost when resimulating from an earlier snapshot.
var input_buffers: Array[InputBuffer] = []

# Schema 7 adds the exhibition CPU difficulty. It changes future deterministic
# inputs, so a rollback snapshot must restore the same setting before play
# resumes even though the controller itself is a pure input producer.
const STATE_SCHEMA_VERSION: int = 7


func _ready() -> void:
	reset(1)


## Resets to match start. seed_value should come from matchmaking/replay
## data once that exists (Phase 4); 1 is a placeholder for solo dev/testing.
func reset(
	seed_value: int,
	character_ids: Array = CharacterRoster.DEFAULT_MATCHUP,
	p_stage_id: int = 0,
	p_match_mode: int = MatchMode.VERSUS,
	p_cpu_difficulty: int = CpuDifficulty.NORMAL
) -> void:
	assert(character_ids.size() == 2, "GameState.reset requires two character ids")
	frame = 0
	hitstop = 0
	round_phase = RoundPhase.FIGHT
	phase_timer = 0
	round_timer = ROUND_TIME_FRAMES
	round_number = 1
	round_wins = [0, 0]
	round_winner = -1
	match_winner = -1
	stage_id = p_stage_id
	match_mode = p_match_mode
	if match_mode == MatchMode.EXHIBITION or is_demo():
		cpu_difficulty = clampi(p_cpu_difficulty, CpuDifficulty.EASY, CpuDifficulty.HARD)
	elif match_mode == MatchMode.DEV_TEST:
		cpu_difficulty = clampi(p_cpu_difficulty, CpuDifficulty.STATIC, CpuDifficulty.HARD)
	else:
		cpu_difficulty = CpuDifficulty.NORMAL
	_reset_round_fighters(character_ids)
	rng = DeterministicRng.new(seed_value)


func _reset_round_fighters(character_ids: Array) -> void:
	players = [PlayerState.new(), PlayerState.new()]
	for i in players.size():
		players[i].character_id = character_ids[i]
		players[i].health = CharacterRoster.create(players[i].character_id).max_health
	# P1 on the left facing right, P2 on the right facing left — the usual
	# fighting-game start. Auto-facing (SimulationStep._update_facing) keeps
	# this correct as soon as the first frame runs regardless, but starting
	# right avoids a one-frame wrong-facing hitbox on frame 0.
	players[0].pos_x = Fx.from_int(120)
	players[1].pos_x = Fx.from_int(264)
	players[0].facing_right = true
	players[1].facing_right = false
	input_buffers = [InputBuffer.new(), InputBuffer.new()]


func start_match(
	character_ids: Array,
	seed_value: int = 1,
	p_stage_id: int = 0,
	p_match_mode: int = MatchMode.VERSUS,
	p_cpu_difficulty: int = CpuDifficulty.NORMAL
) -> void:
	reset(seed_value, character_ids, p_stage_id, p_match_mode, p_cpu_difficulty)
	round_phase = RoundPhase.INTRO
	phase_timer = INTRO_FRAMES
	simulation_enabled = true


## Advances non-combat phase timers and the 99-second fight clock. Returns
## true only when fighter state/collision should run on this frame.
func tick_round_flow() -> bool:
	match round_phase:
		RoundPhase.INTRO:
			phase_timer = maxi(0, phase_timer - 1)
			if phase_timer == 0:
				round_phase = RoundPhase.FIGHT
			return false
		RoundPhase.ROUND_OVER:
			phase_timer = maxi(0, phase_timer - 1)
			if phase_timer == 0:
				_begin_next_round()
			return false
		RoundPhase.MATCH_OVER:
			return false
	if is_training() or is_dev_test():
		return true

	round_timer = maxi(0, round_timer - 1)
	if round_timer == 0:
		evaluate_round_end()
		return false
	return true


## Resolves KO or timeout. Timeout compares remaining-health proportions with
## integer cross multiplication because roster members have different maxima.
func evaluate_round_end() -> void:
	if is_training() or is_dev_test():
		return
	if round_phase != RoundPhase.FIGHT:
		return
	if round_timer > 0 and players[0].health > 0 and players[1].health > 0:
		return

	var p0_score := players[0].health * CharacterRoster.create(players[1].character_id).max_health
	var p1_score := players[1].health * CharacterRoster.create(players[0].character_id).max_health
	round_winner = 0 if p0_score > p1_score else (1 if p1_score > p0_score else -1)
	if round_winner >= 0:
		round_wins[round_winner] += 1
		if round_wins[round_winner] >= ROUNDS_TO_WIN:
			match_winner = round_winner
			round_phase = RoundPhase.MATCH_OVER
			phase_timer = 0
			return
	round_phase = RoundPhase.ROUND_OVER
	phase_timer = ROUND_OVER_FRAMES


func _begin_next_round() -> void:
	var character_ids := [players[0].character_id, players[1].character_id]
	round_number += 1
	round_winner = -1
	round_timer = ROUND_TIME_FRAMES
	hitstop = 0
	_reset_round_fighters(character_ids)
	round_phase = RoundPhase.INTRO
	phase_timer = INTRO_FRAMES


func is_training() -> bool:
	return match_mode == MatchMode.TRAINING


func is_exhibition() -> bool:
	return match_mode == MatchMode.EXHIBITION


func is_demo() -> bool:
	return match_mode == MatchMode.DEMO


func is_dev_test() -> bool:
	return match_mode == MatchMode.DEV_TEST


static func cpu_difficulty_name(value: int) -> String:
	match value:
		CpuDifficulty.STATIC:
			return "STATIC"
		CpuDifficulty.EASY:
			return "EASY"
		CpuDifficulty.HARD:
			return "HARD"
		_:
			return "NORMAL"


## Developer-only hot swapping. The replacement starts neutral at the same
## location so a developer can compare reach and presentation without leaving
## the live scene. All mutable fighter state remains inside GameState.
func replace_dev_character(player_index: int, character_id: int) -> void:
	assert(is_dev_test(), "Live character replacement is restricted to dev-test mode")
	assert(player_index >= 0 and player_index < players.size())
	assert(CharacterRoster.PLAYTEST_IDS.has(character_id))
	var old_player: PlayerState = players[player_index]
	var replacement := PlayerState.new()
	replacement.character_id = character_id
	replacement.health = CharacterRoster.create(character_id).max_health
	replacement.pos_x = old_player.pos_x
	replacement.facing_right = old_player.facing_right
	players[player_index] = replacement
	input_buffers[player_index] = InputBuffer.new()
	hitstop = 0


func reset_training_fighters(current_inputs: Array[InputFrame]) -> void:
	assert(is_training(), "Training reset requires a training match")
	assert(current_inputs.size() == 2, "Training reset requires two inputs")
	var reset_direction := 5
	var combo := InputConfig.Btn.LP | InputConfig.Btn.LK
	for player_index in 2:
		if current_inputs[player_index].buttons & combo == combo \
				and players[player_index].previous_buttons & combo != combo:
			reset_direction = current_inputs[player_index].dir
			break
	var character_ids := [players[0].character_id, players[1].character_id]
	_reset_round_fighters(character_ids)
	# Position choices are encoded in the reset input, not a menu-only flag.
	# Neutral retains the original reset behavior; snapshot layout is unchanged.
	match reset_direction:
		1, 4, 7:
			players[0].pos_x = Fx.from_int(32)
			players[1].pos_x = Fx.from_int(80)
		3, 6, 9:
			players[0].pos_x = Fx.from_int(304)
			players[1].pos_x = Fx.from_int(352)
		2:
			players[0].pos_x = Fx.from_int(168)
			players[1].pos_x = Fx.from_int(216)
		8:
			players[0].pos_x = Fx.from_int(264)
			players[1].pos_x = Fx.from_int(120)
	CharacterStateMachine.update_facing(players)
	for player_index in players.size():
		players[player_index].previous_buttons = current_inputs[player_index].buttons
		input_buffers[player_index].set_frame(frame, current_inputs[player_index])
	hitstop = 0
	round_phase = RoundPhase.FIGHT
	phase_timer = 0
	round_timer = ROUND_TIME_FRAMES
	round_winner = -1
	match_winner = -1


func snapshot() -> Dictionary:
	return {
		"schema_version": STATE_SCHEMA_VERSION,
		"frame": frame,
		"hitstop": hitstop,
		"round_phase": round_phase,
		"phase_timer": phase_timer,
		"round_timer": round_timer,
		"round_number": round_number,
		"round_wins": round_wins.duplicate(),
		"round_winner": round_winner,
		"match_winner": match_winner,
		"stage_id": stage_id,
		"match_mode": match_mode,
		"cpu_difficulty": cpu_difficulty,
		"players": [players[0].to_dict(), players[1].to_dict()],
		"rng_state": rng.state,
	}


func restore(state: Dictionary) -> void:
	assert(
		state.get("schema_version", -1) == STATE_SCHEMA_VERSION,
		"GameState.restore: incompatible snapshot schema"
	)
	frame = state["frame"]
	hitstop = state["hitstop"]
	round_phase = state["round_phase"]
	phase_timer = state["phase_timer"]
	round_timer = state["round_timer"]
	round_number = state["round_number"]
	round_wins = [state["round_wins"][0], state["round_wins"][1]]
	round_winner = state["round_winner"]
	match_winner = state["match_winner"]
	stage_id = state["stage_id"]
	match_mode = state["match_mode"]
	cpu_difficulty = state["cpu_difficulty"]
	players[0].from_dict(state["players"][0])
	players[1].from_dict(state["players"][1])
	rng.state = state["rng_state"]


## Placeholder for the Phase 4 desync test suite: a cheap, fully deterministic
## fingerprint of the whole simulation state. Deliberately not Godot's
## built-in hash() on a Dictionary — that isn't documented as stable across
## engine versions, and this needs to stay bit-identical between peers on
## potentially different Godot builds. Multiplicative combining below relies
## only on 64-bit integer wraparound, which GDScript's fixed-width int
## guarantees regardless of host platform (unlike float rounding).
func state_hash() -> int:
	var h: int = 17 * 31 + STATE_SCHEMA_VERSION
	for p in players:
		h = h * 31 + p.pos_x
		h = h * 31 + p.pos_y
		h = h * 31 + p.vel_x
		h = h * 31 + p.vel_y
		h = h * 31 + int(p.facing_right)
		h = h * 31 + p.character_id
		h = h * 31 + p.state_id
		h = h * 31 + p.state_frame
		h = h * 31 + p.health
		h = h * 31 + p.meter
		h = h * 31 + p.hitstun
		h = h * 31 + p.blockstun
		h = h * 31 + int(p.attack_active_hit_landed)
		h = h * 31 + p.active_attack_key
		h = h * 31 + p.armor_hits_remaining
		h = h * 31 + p.previous_buttons
	h = h * 31 + hitstop
	h = h * 31 + round_phase
	h = h * 31 + phase_timer
	h = h * 31 + round_timer
	h = h * 31 + round_number
	h = h * 31 + round_wins[0]
	h = h * 31 + round_wins[1]
	h = h * 31 + round_winner
	h = h * 31 + match_winner
	h = h * 31 + stage_id
	h = h * 31 + match_mode
	h = h * 31 + cpu_difficulty
	h = h * 31 + rng.state
	h = h * 31 + frame
	return h
