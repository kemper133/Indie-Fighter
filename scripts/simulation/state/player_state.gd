class_name PlayerState
extends RefCounted
## One character's complete deterministic per-frame state.
##
## Per CLAUDE.md rule #4, this is a piece of the single global state object
## (see GameState) and must stay trivially serializable: fixed-point ints,
## bools, and enums only — no floats, no Node/engine object references.
## Position and velocity are Q16.16 fixed-point (scripts/simulation/math/fixed.gd),
## with 1.0 fixed-point unit == 1 pixel at the 384x224 internal resolution.

var pos_x: int = 0
var pos_y: int = 0
var vel_x: int = 0
var vel_y: int = 0

var facing_right: bool = true
var character_id: int = 0

var state_id: int = CharacterStateId.Id.IDLE
var state_frame: int = 0  # frames elapsed since entering state_id

var health: int = 1000
var meter: int = 0

# Added Phase 2 for hit resolution (see SimulationStep, CollisionSystem).
var hitstun: int = 0             # frames remaining reacting to an unblocked hit
var blockstun: int = 0           # frames remaining reacting to a blocked hit
var attack_active_hit_landed: bool = false  # true once the current ATTACK's
                                             # active window has connected,
                                             # so it can't hit twice

# Added Phase 3, once there was more than one possible move (see
# combat/character_data.gd). -1 means "no attack active" — matches
# CharacterData.pressed_move_button()'s sentinel. Which InputConfig.Btn is
# live during the ATTACK state; CollisionSystem/SimulationStep look this up
# in CharacterData rather than assuming a single hardcoded move.
var active_attack_key: int = -1

# Number of startup hits the current attack may absorb without entering
# hitstun. Seeded from immutable AttackData on attack entry and serialized so
# rollback cannot restore the armor after it has already been consumed.
var armor_hits_remaining: int = 0

# Button mask consumed on the previous non-hitstop simulation step. Keeping
# this in serialized state makes press-edge detection deterministic under
# snapshot restore and rollback replay.
var previous_buttons: int = 0


func duplicate_state() -> PlayerState:
	var copy := PlayerState.new()
	copy.from_dict(to_dict())
	return copy


func to_dict() -> Dictionary:
	return {
		"pos_x": pos_x, "pos_y": pos_y,
		"vel_x": vel_x, "vel_y": vel_y,
		"facing_right": facing_right,
		"character_id": character_id,
		"state_id": state_id, "state_frame": state_frame,
		"health": health, "meter": meter,
		"hitstun": hitstun, "blockstun": blockstun,
		"attack_active_hit_landed": attack_active_hit_landed,
		"active_attack_key": active_attack_key,
		"armor_hits_remaining": armor_hits_remaining,
		"previous_buttons": previous_buttons,
	}


func from_dict(d: Dictionary) -> void:
	pos_x = d["pos_x"]
	pos_y = d["pos_y"]
	vel_x = d["vel_x"]
	vel_y = d["vel_y"]
	facing_right = d["facing_right"]
	character_id = d["character_id"]
	state_id = d["state_id"]
	state_frame = d["state_frame"]
	health = d["health"]
	meter = d["meter"]
	hitstun = d["hitstun"]
	blockstun = d["blockstun"]
	attack_active_hit_landed = d["attack_active_hit_landed"]
	active_attack_key = d["active_attack_key"]
	armor_hits_remaining = d["armor_hits_remaining"]
	previous_buttons = d["previous_buttons"]
