class_name AttackData
extends RefCounted
## Frame-data-driven definition of one attack.
##
## Per CLAUDE.md's frame data conventions: startup/active/recovery are
## explicit integer frame counts, never seconds; hit/block stun and pushback
## come from this table, never a tuning float.
##
## TEST_JAB below is a single placeholder move so Phase 2's input->collision
## ->hitstop pipeline has something real to exercise end to end. Phase 3
## ("Frame Data and Character Tooling") replaces this with real per-character
## move lists, almost certainly authored as .tres resources rather than a
## hardcoded constant — do not build more moves on top of this constant.

var startup_frames: int
var active_frames: int
var recovery_frames: int
var local_box: FxAABB
var damage: int
var hitstun_frames: int
var blockstun_frames: int
var hitstop_frames: int
var pushback_fx: int


func _init(
	p_startup_frames: int,
	p_active_frames: int,
	p_recovery_frames: int,
	p_local_box: FxAABB,
	p_damage: int,
	p_hitstun_frames: int,
	p_blockstun_frames: int,
	p_hitstop_frames: int,
	p_pushback_fx: int
) -> void:
	startup_frames = p_startup_frames
	active_frames = p_active_frames
	recovery_frames = p_recovery_frames
	local_box = p_local_box
	damage = p_damage
	hitstun_frames = p_hitstun_frames
	blockstun_frames = p_blockstun_frames
	hitstop_frames = p_hitstop_frames
	pushback_fx = p_pushback_fx


func total_frames() -> int:
	return startup_frames + active_frames + recovery_frames


func is_active_on(state_frame: int) -> bool:
	return state_frame >= startup_frames and state_frame < startup_frames + active_frames


func to_hitbox(owner_index: int) -> Hitbox:
	return Hitbox.new(
		owner_index, local_box, damage,
		hitstun_frames, blockstun_frames, hitstop_frames, pushback_fx
	)


## 4f startup, 3f active, 8f recovery — a fast poke, roughly SFII-jab weight.
## Box: chest-height, extending from just past the body out to ~24px.
static func test_jab() -> AttackData:
	return AttackData.new(
		4, 3, 8,
		FxAABB.new(Fx.from_int(10), Fx.from_int(-40), Fx.from_int(34), Fx.from_int(-16)),
		80, 12, 8, 4, Fx.from_int(6)
	)
