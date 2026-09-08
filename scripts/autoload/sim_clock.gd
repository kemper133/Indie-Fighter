extends Node
## SimClock — the single authority for "what frame is it".
##
## Per CLAUDE.md rule #1: simulation runs at exactly 60Hz, decoupled from
## render framerate. Gameplay code reads `current_frame` and hooks into
## `_physics_process`; nothing that affects game state may live in `_process`.
##
## This is scaffolding only — Phase 1 ("Deterministic Foundation") is where
## this gets wired into the actual state machine and rollback snapshotting.

const TICK_RATE: int = 60

var current_frame: int = 0


func _ready() -> void:
	assert(
		Engine.physics_ticks_per_second == TICK_RATE,
		"physics_ticks_per_second must stay %d — see CLAUDE.md rule #1" % TICK_RATE
	)


func _physics_process(_delta: float) -> void:
	# _delta is intentionally unused for simulation purposes: every tick is
	# exactly 1/60s by construction, so gameplay code must never read _delta.
	current_frame += 1
