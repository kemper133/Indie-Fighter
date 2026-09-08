class_name Fx
## Fixed-point (Q16.16) math for anything that affects simulation state.
##
## Per CLAUDE.md rule #3: no float or float-backed Vector2 in any code path
## that affects game state. A fixed-point value is a plain 64-bit GDScript
## int scaled by ONE (2^16) — 1.0 fixed-point unit == 1 pixel at the game's
## 384x224 internal resolution. Plain int add/sub already work correctly on
## these values; only multiply and divide need the helpers below.
##
## from_float()/to_float() exist for two things only: converting authored
## tuning constants (e.g. "walk speed = 2.5px/frame") into fixed-point once
## at load time, and formatting values for on-screen debug text. Never call
## them on a per-frame basis inside simulation code — that would reintroduce
## the exact non-determinism this type exists to avoid.

const SHIFT: int = 16
const ONE: int = 1 << SHIFT
const HALF: int = ONE >> 1


static func from_int(i: int) -> int:
	return i << SHIFT


static func to_int(fx: int) -> int:
	# Arithmetic right shift floors toward -infinity, and GDScript's int is
	# always a fixed-width 64-bit signed integer regardless of host platform,
	# so this is bit-for-bit identical on every machine.
	return fx >> SHIFT


static func from_float(f: float) -> int:
	return int(round(f * ONE))


static func to_float(fx: int) -> float:
	return float(fx) / float(ONE)


static func mul(a: int, b: int) -> int:
	return (a * b) >> SHIFT


static func div(a: int, b: int) -> int:
	assert(b != 0, "Fx.div: division by zero")
	return (a << SHIFT) / b


static func abs_fx(a: int) -> int:
	return absi(a)


static func sign_fx(a: int) -> int:
	return sign(a)


static func clamp_fx(a: int, lo: int, hi: int) -> int:
	return clampi(a, lo, hi)
