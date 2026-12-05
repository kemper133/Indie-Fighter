class_name CharacterStateId
## Placeholder state identifiers only — Phase 3 ("Frame Data and Character
## Tooling") owns the real, per-move hierarchical state machine. This exists
## purely so PlayerState.state_id is a well-typed enum instead of a bare int
## with no meaning.
##
## HITSTUN/BLOCKSTUN were added in Phase 2 because SimulationStep needs real
## hit-reaction states to resolve CollisionSystem hit events — everything
## else here is still an unstructured placeholder Phase 3 will replace.

enum Id {
	IDLE,
	WALK_FORWARD,
	WALK_BACKWARD,
	JUMP,
	CROUCH,
	BLOCK_STANDING,
	BLOCK_CROUCHING,
	ATTACK,
	HITSTUN,   # added Phase 2: reacting to an unblocked hit
	BLOCKSTUN, # added Phase 2: reacting to a blocked hit
	TAUNT,     # non-attacking, frame-counted character flourish
}
