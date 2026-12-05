class_name KemperChokeslamPresentation
extends RefCounted
## Rendering-only choreography for Kemper's paired Chokeslam presentation.
##
## The simulation remains an ordinary deterministic strike. Once that strike
## lands, CombatView temporarily draws the defender's own hit-reaction sprite
## at these authored offsets, so every roster member can be the victim without
## baking a second character into Kemper's 15-colour atlas.

const FRAME_COUNT: int = 4
const IMPACT_FRAME: int = 3

# These phase boundaries are tuned to Kemper's 39-frame Chokeslam. Keeping the
# catch through the active hit frame means the paired presentation begins with
# his hand at the defender's throat instead of skipping straight to the lift.
const LIFT_PHASE_NUMERATOR: int = 15
const APEX_PHASE_NUMERATOR: int = 24
const IMPACT_PHASE_NUMERATOR: int = 30
const REFERENCE_TOTAL_FRAMES: int = 39

# Local to Kemper while he faces right. CombatView mirrors X and rotation when
# he faces left. Each point is the centre pivot of the victim's cel. During the
# lift the body centre stays below Kemper's raised hand so the defender visibly
# hangs from the throat rather than floating above him.
const VICTIM_OFFSETS := [
	Vector2(31.0, -48.0),  # upright throat catch, feet still grounded
	Vector2(23.0, -61.0),  # upright body rising beneath Kemper's hand
	Vector2(9.0, -72.0),   # upright apex, feet clearly off the mat
	Vector2(35.0, -31.0),  # mat impact
]

const VICTIM_ROTATIONS := [
	0.0,
	-0.05,
	0.08,
	1.57,  # quarter-turn onto the back; head travels away from Kemper
]

const VICTIM_SCALES := [
	1.0,
	1.0,
	1.0,
	1.0,
]

# Rotate an upright pose onto the mat. Rotating a pre-folded hit cel again
# put Nathan/Kemper's legs overhead and their heads through the floor.
const VICTIM_SPRITE_FRAMES := [0, 0, 1, 0]


static func frame_for_attack(state_frame: int, total_frames: int) -> int:
	var safe_frame := maxi(0, state_frame)
	var safe_total := maxi(1, total_frames)
	var lift_start := LIFT_PHASE_NUMERATOR * safe_total / REFERENCE_TOTAL_FRAMES
	var apex_start := APEX_PHASE_NUMERATOR * safe_total / REFERENCE_TOTAL_FRAMES
	var impact_start := IMPACT_PHASE_NUMERATOR * safe_total / REFERENCE_TOTAL_FRAMES
	if safe_frame < lift_start:
		return 0
	if safe_frame < apex_start:
		return 1
	if safe_frame < impact_start:
		return 2
	return IMPACT_FRAME


static func victim_offset(frame_index: int) -> Vector2:
	return VICTIM_OFFSETS[clampi(frame_index, 0, FRAME_COUNT - 1)]


static func victim_rotation(frame_index: int) -> float:
	return VICTIM_ROTATIONS[clampi(frame_index, 0, FRAME_COUNT - 1)]


static func victim_scale(frame_index: int) -> float:
	return VICTIM_SCALES[clampi(frame_index, 0, FRAME_COUNT - 1)]


static func victim_sprite_frame(frame_index: int) -> int:
	return VICTIM_SPRITE_FRAMES[clampi(frame_index, 0, FRAME_COUNT - 1)]
