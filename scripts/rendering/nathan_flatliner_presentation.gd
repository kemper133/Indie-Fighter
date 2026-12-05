class_name NathanFlatlinerPresentation
extends RefCounted
## Rendering-only victim choreography for Nathan Black's reverse-STO Flatliner.
##
## Nathan's authored attacker strip supplies the grab and backward fall. The
## defender keeps their own hit-reaction art and is repositioned here once the
## signature connects, so the paired move works with every roster character.

const FRAME_COUNT: int = 4

# Local to Nathan while facing right. Each point is the centre pivot of the
# victim's 64x96 hit-reaction cel.
const VICTIM_OFFSETS := [
	Vector2(27.0, -48.0),  # head-and-neck capture
	Vector2(23.0, -50.0),  # reverse headlock secured
	Vector2(35.0, -38.0),  # both bodies falling backward
	Vector2(39.0, -16.0),  # face-first mat impact
]

const VICTIM_ROTATIONS := [
	0.0,
	0.16,
	1.02,
	1.55,
]

const VICTIM_SCALES := [
	1.0,
	1.0,
	1.0,
	1.0,
]

# Rotate an upright reaction into the fall. A pre-folded reaction rotated by
# another quarter-turn can put the victim upside down instead of on the mat.
const VICTIM_SPRITE_FRAMES := [0, 0, 0, 0]


static func frame_for_attack(state_frame: int, total_frames: int) -> int:
	return mini(FRAME_COUNT - 1, maxi(0, state_frame) * FRAME_COUNT / maxi(1, total_frames))


static func victim_offset(frame_index: int) -> Vector2:
	return VICTIM_OFFSETS[clampi(frame_index, 0, FRAME_COUNT - 1)]


static func victim_rotation(frame_index: int) -> float:
	return VICTIM_ROTATIONS[clampi(frame_index, 0, FRAME_COUNT - 1)]


static func victim_scale(frame_index: int) -> float:
	return VICTIM_SCALES[clampi(frame_index, 0, FRAME_COUNT - 1)]


static func victim_sprite_frame(frame_index: int) -> int:
	return VICTIM_SPRITE_FRAMES[clampi(frame_index, 0, FRAME_COUNT - 1)]
