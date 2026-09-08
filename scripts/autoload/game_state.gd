extends Node
## GameState — the single global state object.
##
## Per CLAUDE.md rule #4: one serializable struct holds the complete frame
## state for both characters, all timers, and game variables. This is what
## gets hashed for desync testing and snapshotted for rollback, so it must
## stay the single source of truth: nothing simulation-relevant may live
## anywhere else.
##
## Scaffolding only — the real per-character state shape belongs in Phase 1.
## Keep this a plain, trivially-serializable structure (fixed-point ints,
## bools, enums) — no floats, no engine object references.

var frame: int = 0
var players: Array = []  # Phase 1: array of per-character deterministic state
var rng_seed: int = 0


func snapshot() -> Dictionary:
	# Placeholder for the rollback snapshot format (Phase 4). Must be a deep,
	# fully-owned copy — no references back into live nodes.
	return {
		"frame": frame,
		"players": players.duplicate(true),
		"rng_seed": rng_seed,
	}


func restore(state: Dictionary) -> void:
	frame = state["frame"]
	players = state["players"].duplicate(true)
	rng_seed = state["rng_seed"]
