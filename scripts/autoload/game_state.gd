extends Node
## GameState — the single global state object.
##
## Per CLAUDE.md rule #4: one serializable struct holds the complete frame
## state for both characters, all timers, and game variables. This is what
## gets hashed for desync testing and snapshotted for rollback, so it must
## stay the single source of truth: nothing simulation-relevant may live
## anywhere else (not on SimClock, not on any node, nowhere).

var frame: int = 0
var players: Array[PlayerState] = []
var rng: DeterministicRng


func _ready() -> void:
	reset(1)


## Resets to match start. seed_value should come from matchmaking/replay
## data once that exists (Phase 4); 1 is a placeholder for solo dev/testing.
func reset(seed_value: int) -> void:
	frame = 0
	players = [PlayerState.new(), PlayerState.new()]
	rng = DeterministicRng.new(seed_value)


func snapshot() -> Dictionary:
	return {
		"frame": frame,
		"players": [players[0].to_dict(), players[1].to_dict()],
		"rng_state": rng.state,
	}


func restore(state: Dictionary) -> void:
	frame = state["frame"]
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
	var h: int = 17
	for p in players:
		h = h * 31 + p.pos_x
		h = h * 31 + p.pos_y
		h = h * 31 + p.vel_x
		h = h * 31 + p.vel_y
		h = h * 31 + int(p.facing_right)
		h = h * 31 + p.state_id
		h = h * 31 + p.state_frame
		h = h * 31 + p.health
		h = h * 31 + p.meter
	h = h * 31 + rng.state
	h = h * 31 + frame
	return h
