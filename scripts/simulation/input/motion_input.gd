class_name MotionInput
## Classic-notation special-move motion detection over an InputBuffer.
##
## Integer/enum-driven only (CLAUDE.md rule #6): no timers in seconds, no
## floats — "recent" means a fixed number of past simulation frames, and
## matching is a plain ordered-subsequence scan.
##
## Phase 2 provides this as a primitive tested in isolation (see
## tests/desync/). Wiring it to an actual per-character move list is Phase 3
## ("Frame Data and Character Tooling"), once real attack data tables exist.

enum Special {
	NONE,
	QCF,  # quarter-circle forward: down, down-forward, forward
	QCB,  # quarter-circle back: down, down-back, back
	DP,   # dragon punch: forward, down, down-forward
	RDP,  # reverse dragon punch: back, down, down-back
	CHARGE_BACK_FORWARD,
	CHARGE_DOWN_UP,
}

const DEFAULT_WINDOW: int = 15
const DEFAULT_CHARGE_FRAMES: int = 45
const DEFAULT_CHARGE_RELEASE_WINDOW: int = 10

# Patterns are authored screen-relative assuming the player faces right
# (6 = forward); _to_relative() mirrors buffered input against actual facing
# before matching, so the same table works for both players either way.
const _PATTERNS := {
	Special.QCF: [2, 3, 6],
	Special.QCB: [2, 1, 4],
	Special.DP: [6, 2, 3],
	Special.RDP: [4, 2, 1],
}
# Check order matters: DP's tail (2,3) overlaps QCF, and QCF is a strict
# subsequence of DP's [6,2,3] only when a leading 6 preceded the QCF motion,
# so checking DP/RDP first avoids a DP input also being reported as QCF/QCB.
const _CHECK_ORDER := [Special.DP, Special.RDP, Special.QCF, Special.QCB]


static func _mirror(dir: int) -> int:
	match dir:
		1: return 3
		3: return 1
		4: return 6
		6: return 4
		7: return 9
		9: return 7
		_: return dir


static func _to_relative(dir: int, facing_right: bool) -> int:
	return dir if facing_right else _mirror(dir)


## Returns the most specific Special whose pattern appears, in order (not
## necessarily contiguously), among the direction changes recorded in the
## last `window` frames up to and including current_frame. Repeated/held
## directions collapse to a single entry, and neutral is ignored.
static func check(
	buffer: InputBuffer,
	current_frame: int,
	facing_right: bool,
	window: int = DEFAULT_WINDOW
) -> int:
	if _has_charge(
		buffer, current_frame, facing_right,
		[1, 4, 7], [3, 6, 9],
		DEFAULT_CHARGE_FRAMES, DEFAULT_CHARGE_RELEASE_WINDOW
	):
		return Special.CHARGE_BACK_FORWARD
	if _has_charge(
		buffer, current_frame, facing_right,
		[1, 2, 3], [7, 8, 9],
		DEFAULT_CHARGE_FRAMES, DEFAULT_CHARGE_RELEASE_WINDOW
	):
		return Special.CHARGE_DOWN_UP

	var seq: Array = []
	var last := -1
	var start := current_frame - window + 1
	if start < 0:
		start = 0
	for f in range(start, current_frame + 1):
		var input := buffer.get_frame(f)
		if input == null:
			continue
		var rel := _to_relative(input.dir, facing_right)
		if rel == InputFrame.DIR_NEUTRAL or rel == last:
			continue
		seq.append(rel)
		last = rel

	for special in _CHECK_ORDER:
		if _contains_subsequence(seq, _PATTERNS[special]):
			return special
	return Special.NONE


## Charge recognition requires a continuous hold before a completion direction
## on the current frame. A short neutral/transition gap is allowed after the
## hold, but interruptions during the charged portion reset it. The scan never
## exceeds InputBuffer capacity and uses only frame-indexed integer input.
static func _has_charge(
	buffer: InputBuffer,
	current_frame: int,
	facing_right: bool,
	hold_dirs: Array,
	completion_dirs: Array,
	charge_frames: int,
	release_window: int
) -> bool:
	var current := buffer.get_frame(current_frame)
	if current == null:
		return false
	var current_relative := _to_relative(current.dir, facing_right)
	if current_relative not in completion_dirs:
		return false

	var held_frames := 0
	var transition_frames := 0
	var found_hold := false
	var earliest := maxi(0, current_frame - InputBuffer.CAPACITY + 1)
	for frame in range(current_frame - 1, earliest - 1, -1):
		var input := buffer.get_frame(frame)
		if input == null:
			break
		var relative := _to_relative(input.dir, facing_right)
		if relative in hold_dirs:
			found_hold = true
			held_frames += 1
			if held_frames >= charge_frames:
				return true
		elif not found_hold and transition_frames < release_window:
			transition_frames += 1
		else:
			break
	return false


static func _contains_subsequence(seq: Array, pattern: Array) -> bool:
	var i := 0
	for v in seq:
		if i >= pattern.size():
			break
		if v == pattern[i]:
			i += 1
	return i == pattern.size()
