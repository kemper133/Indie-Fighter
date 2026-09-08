class_name Hurtbox
extends RefCounted
## A body region that can be hit. Phase 2 gives every player exactly one,
## fixed regardless of state; per-state hurtboxes (e.g. a smaller crouching
## box) belong to Phase 3's real state machine.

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
