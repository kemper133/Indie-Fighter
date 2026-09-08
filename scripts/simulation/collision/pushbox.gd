extends RefCounted
## A fighter's solid body region. Unlike a Hurtbox, this does not receive
## attacks; overlapping pushboxes are separated by CollisionSystem so players
## cannot occupy the same grounded space or walk through one another.

var owner_index: int
var local_box: FxAABB


func _init(p_owner_index: int, p_local_box: FxAABB) -> void:
	owner_index = p_owner_index
	local_box = p_local_box


func world_box(pos_x: int, pos_y: int, facing_right: bool) -> FxAABB:
	if facing_right:
		return local_box.translated(pos_x, pos_y)
	return FxAABB.new(
		pos_x - local_box.max_x, pos_y + local_box.min_y,
		pos_x - local_box.min_x, pos_y + local_box.max_y
	)
