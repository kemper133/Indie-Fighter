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

# First explicitly versioned snapshot schema. Snapshots created before this
# version lack PlayerState.previous_buttons and are intentionally incompatible.
const STATE_SCHEMA_VERSION: int = 2


func _ready() -> void:
	reset(1)


## Resets to match start. seed_value should come from matchmaking/replay
## data once that exists (Phase 4); 1 is a placeholder for solo dev/testing.
func reset(seed_value: int, character_ids: Array = CharacterRoster.DEFAULT_MATCHUP) -> void:
	assert(character_ids.size() == 2, "GameState.reset requires two character ids")
	frame = 0
	hitstop = 0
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
	rng = DeterministicRng.new(seed_value)
	input_buffers = [InputBuffer.new(), InputBuffer.new()]


func start_match(character_ids: Array, seed_value: int = 1) -> void:
	reset(seed_value, character_ids)
	simulation_enabled = true


func snapshot() -> Dictionary:
	return {
		"schema_version": STATE_SCHEMA_VERSION,
		"frame": frame,
		"hitstop": hitstop,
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
		h = h * 31 + p.previous_buttons
	h = h * 31 + hitstop
	h = h * 31 + rng.state
	h = h * 31 + frame
	return h
