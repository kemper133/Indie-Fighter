class_name AttackData
extends RefCounted
## Frame-data-driven definition of one attack.
##
## Per CLAUDE.md's frame data conventions: startup/active/recovery are
## explicit integer frame counts, never seconds; hit/block stun and pushback
## come from this table, never a tuning float.
##
## test_jab() below was Phase 2's single placeholder move, kept as-is because
## tests/desync/test_phase2_combat.gd still references it directly. Phase 3
## superseded it with a real six-button move list — see CharacterData in
## character_data.gd, which is where new moves belong now, not here.

enum GuardType {
	MID,       # may be blocked standing or crouching
	LOW,       # must be blocked crouching
	OVERHEAD,  # must be blocked standing
}

enum PropType {
	NONE,
	CANE,
	LOADED_GLOVE,
	CHAIN,
	LANTERN,
	CHAIR,
	STAFF,
	MICROPHONE,
}

var startup_frames: int
var active_frames: int
var recovery_frames: int
var local_box: FxAABB
var damage: int
var hitstun_frames: int
var blockstun_frames: int
var hitstop_frames: int
var pushback_fx: int
var guard_type: int
var move_name: String
var prop_type: int = PropType.NONE
var startup_armor_hits: int = 0


func _init(
	p_startup_frames: int,
	p_active_frames: int,
	p_recovery_frames: int,
	p_local_box: FxAABB,
	p_damage: int,
	p_hitstun_frames: int,
	p_blockstun_frames: int,
	p_hitstop_frames: int,
	p_pushback_fx: int,
	p_guard_type: int = GuardType.MID,
	p_move_name: String = "Unnamed Attack"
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
	guard_type = p_guard_type
	move_name = p_move_name


func total_frames() -> int:
	return startup_frames + active_frames + recovery_frames


func is_active_on(state_frame: int) -> bool:
	return state_frame >= startup_frames and state_frame < startup_frames + active_frames


func to_hitbox(owner_index: int) -> Hitbox:
	return Hitbox.new(
		owner_index, local_box, damage,
		hitstun_frames, blockstun_frames, hitstop_frames, pushback_fx, guard_type
	)


## Gives an attack a finite number of hits of armor during startup only.
## Remaining armor lives on PlayerState; this immutable value merely seeds it
## when the attack begins.
func with_startup_armor(hit_count: int = 1) -> AttackData:
	startup_armor_hits = maxi(0, hit_count)
	return self


## 4f startup, 3f active, 8f recovery — a fast poke, roughly SFII-jab weight.
## Box: chest-height, extending from just past the body out to ~24px.
static func test_jab() -> AttackData:
	return AttackData.new(
		4, 3, 8,
		FxAABB.new(Fx.from_int(10), Fx.from_int(-40), Fx.from_int(34), Fx.from_int(-16)),
		80, 12, 8, 4, Fx.from_int(6)
	)
