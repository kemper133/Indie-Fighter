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
}

const DEFAULT_WINDOW: int = 15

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


static func _contains_subsequence(seq: Array, pattern: Array) -> bool:
	var i := 0
	for v in seq:
		if i >= pattern.size():
			break
		if v == pattern[i]:
			i += 1
	return i == pattern.size()
