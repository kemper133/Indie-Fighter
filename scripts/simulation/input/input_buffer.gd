class_name InputBuffer
extends RefCounted
## Fixed-size, frame-indexed history of one player's InputFrames.
##
## Deliberately NOT part of GameState / snapshot() / state_hash(): this is
## the input log driving the simulation, not simulation state itself (see
## CLAUDE.md's networking section — "only the deterministic input array is
## ever sent over the network"). Rollback restores GameState from a snapshot
## and then replays inputs already sitting in here forward; the buffer must
## therefore survive a state restore untouched, which keeping it off
## GameState guarantees for free.
##
## Slots are addressed by absolute frame number modulo CAPACITY, with the
## frame number itself stored alongside each slot so a stale (unwritten or
## long-since-overwritten) slot can be told apart from a real one.

const CAPACITY: int = 120  # 2s at 60Hz: comfortably covers motion-input
                            # detection windows and Phase 4 rollback resim.

var _frames: Array = []
var _frame_numbers: Array = []


func _init() -> void:
	_frames.resize(CAPACITY)
	_frame_numbers.resize(CAPACITY)
	for i in CAPACITY:
		_frame_numbers[i] = -1


func set_frame(frame_number: int, input: InputFrame) -> void:
	var slot := frame_number % CAPACITY
	_frames[slot] = input
	_frame_numbers[slot] = frame_number


## Returns null if that frame was never recorded or has since been
## overwritten by a newer frame CAPACITY ticks later.
func get_frame(frame_number: int) -> InputFrame:
	if frame_number < 0:
		return null
	var slot := frame_number % CAPACITY
	if _frame_numbers[slot] != frame_number:
		return null
	return _frames[slot]
