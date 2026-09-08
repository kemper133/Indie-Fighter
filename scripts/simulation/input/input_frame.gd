class_name InputFrame
extends RefCounted
## One player's fully-resolved input for a single simulation frame.
##
## Deliberately NOT read straight from Godot's InputMap: InputMap actions are
## serialized as verbose InputEventKey resource blobs in project.godot, which
## are easy to corrupt by hand and awkward to review as text. Reading raw
## physical keycodes here instead keeps the entire binding scheme in
## reviewable GDScript (see InputConfig) while staying just as deterministic
## — a local human keypress is still sampled once, synchronously, per fixed
## tick, never smoothed or time-scaled.
##
## dir uses classic fighting-game numpad notation (as if player 1, facing
## right, is at the keyboard): 7 8 9 / 4 5 6 / 1 2 3, where 5 is neutral.
## This is screen-relative, not facing-relative — MotionInput mirrors it
## against a player's actual facing before pattern-matching.

const DIR_NEUTRAL: int = 5

var dir: int = DIR_NEUTRAL
var buttons: int = 0  # bitmask of InputConfig.Btn


func _init(p_dir: int = DIR_NEUTRAL, p_buttons: int = 0) -> void:
	dir = p_dir
	buttons = p_buttons


## Screen-relative horizontal component: -1 (left), 0, or 1 (right).
func dx() -> int:
	match dir:
		1, 4, 7:
			return -1
		3, 6, 9:
			return 1
		_:
			return 0


## Screen-relative vertical component: -1 (up), 0, or 1 (down/crouch).
func dy() -> int:
	match dir:
		7, 8, 9:
			return -1
		1, 2, 3:
			return 1
		_:
			return 0


func has_button(button: int) -> bool:
	return (buttons & button) != 0


func is_equal(other: InputFrame) -> bool:
	return other != null and dir == other.dir and buttons == other.buttons
