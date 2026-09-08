class_name DeterministicRng
extends RefCounted
## A small xorshift32 PRNG whose entire internal state is a single int.
##
## CLAUDE.md rule #6 forbids unseeded randomness in anything simulation-
## relevant. Godot's own RandomNumberGenerator is not used here because its
## internal state isn't something this project can freely read and write —
## and per rule #4, the global state object must hold every bit of state
## that affects simulation, including RNG state, so it can be snapshotted
## and restored frame-for-frame during rollback. A plain int is trivially
## part of that snapshot; an engine RNG object is not.

var state: int = 1


func _init(seed_value: int = 1) -> void:
	reseed(seed_value)


func reseed(seed_value: int) -> void:
	# xorshift requires a non-zero state or it gets stuck at 0 forever.
	state = seed_value if seed_value != 0 else 1


func next_u32() -> int:
	var x: int = state
	x ^= (x << 13) & 0xFFFFFFFF
	x ^= (x >> 17)
	x ^= (x << 5) & 0xFFFFFFFF
	x &= 0xFFFFFFFF
	state = x
	return x


## Inclusive on both ends: next_range(0, 5) can return 0..5.
func next_range(min_inclusive: int, max_inclusive: int) -> int:
	assert(max_inclusive >= min_inclusive, "DeterministicRng.next_range: max < min")
	var span: int = max_inclusive - min_inclusive + 1
	return min_inclusive + (next_u32() % span)
