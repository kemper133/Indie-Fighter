class_name Hitbox
extends RefCounted
## An attack's active damage-dealing box for the frame(s) it's live.
##
## local_box is authored assuming the owner faces right; world_box() mirrors
## it across the owner's position when facing left, so attack data is only
## ever written once per move.

var owner_index: int
var local_box: FxAABB
var damage: int
var hitstun_frames: int
var blockstun_frames: int
var hitstop_frames: int
var pushback_fx: int  # Q16.16 horizontal pushback applied to the defender
var guard_type: int   # AttackData.GuardType: MID, LOW, or OVERHEAD


func _init(
	p_owner_index: int,
	p_local_box: FxAABB,
	p_damage: int,
	p_hitstun_frames: int,
	p_blockstun_frames: int,
	p_hitstop_frames: int,
	p_pushback_fx: int,
	p_guard_type: int = 0
) -> void:
	owner_index = p_owner_index
	local_box = p_local_box
	damage = p_damage
	hitstun_frames = p_hitstun_frames
	blockstun_frames = p_blockstun_frames
	hitstop_frames = p_hitstop_frames
	pushback_fx = p_pushback_fx
	guard_type = p_guard_type


func world_box(pos_x: int, pos_y: int, facing_right: bool) -> FxAABB:
	if facing_right:
		return local_box.translated(pos_x, pos_y)
	# Mirror horizontally around the owner's origin: a box authored at
	# [min_x, max_x] facing right becomes [-max_x, -min_x] facing left.
	return FxAABB.new(
		pos_x - local_box.max_x, pos_y + local_box.min_y,
		pos_x - local_box.min_x, pos_y + local_box.max_y
	)
