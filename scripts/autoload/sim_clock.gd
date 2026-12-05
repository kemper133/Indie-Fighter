extends Node
## SimClock — the fixed-timestep driver, and nothing else.
##
## Per CLAUDE.md rule #1: simulation runs at exactly 60Hz, decoupled from
## render framerate. This node's only job is guaranteeing _physics_process
## fires at that rate and is the one place gameplay code hooks into the tick.
##
## Frame count itself deliberately does NOT live here — GameState.frame is
## the single source of truth per rule #4. An earlier draft of this file
## kept its own counter, which would have meant two "current frame" values
## that could drift; that duplication has been removed.

const TICK_RATE: int = 60


func _ready() -> void:
	assert(
		Engine.physics_ticks_per_second == TICK_RATE,
		"physics_ticks_per_second must stay %d — see CLAUDE.md rule #1" % TICK_RATE
	)


func _physics_process(_delta: float) -> void:
	# _delta is intentionally unused for simulation purposes: every tick is
	# exactly 1/60s by construction, so gameplay code must never read _delta.
	if not GameState.simulation_enabled:
		return
	QaDiagnostics.before_tick()
	GameState.frame += 1
	var captured := SimulationStep.run()
	QaDiagnostics.after_tick(captured)
