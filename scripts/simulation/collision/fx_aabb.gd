class_name FxAABB
extends RefCounted
## Axis-aligned bounding box in Q16.16 fixed-point (see math/fixed.gd).
##
## Per CLAUDE.md rule #2: this is the entire collision primitive for the
## game. Nothing here ever touches Physics2D, Area2D, or any built-in
## physics query — overlap is a plain integer comparison.

var min_x: int
var min_y: int
var max_x: int
var max_y: int


func _init(p_min_x: int, p_min_y: int, p_max_x: int, p_max_y: int) -> void:
	min_x = p_min_x
	min_y = p_min_y
	max_x = p_max_x
	max_y = p_max_y


static func from_pos_size(pos_x: int, pos_y: int, width: int, height: int) -> FxAABB:
	return FxAABB.new(pos_x, pos_y, pos_x + width, pos_y + height)


func translated(dx: int, dy: int) -> FxAABB:
	return FxAABB.new(min_x + dx, min_y + dy, max_x + dx, max_y + dy)


## Half-open overlap test: boxes that only touch at an edge do not count as
## intersecting. Deliberate — a hitbox flush against a hurtbox edge with no
## overlap should not register a hit.
func intersects(other: FxAABB) -> bool:
	return min_x < other.max_x and max_x > other.min_x \
		and min_y < other.max_y and max_y > other.min_y
