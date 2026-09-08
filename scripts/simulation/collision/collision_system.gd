class_name CollisionSystem
## Static fixed-point collision queries and resolution. Per CLAUDE.md rule
## #2, this — and only this — drives gameplay collision; nothing here queries
## Physics2D. Hit queries return events, while pushbox resolution applies the
## deterministic position correction directly to the two PlayerStates.

const Pushbox = preload("res://scripts/simulation/collision/pushbox.gd")

## active_hitboxes: Array[Hitbox] live this frame (usually 0 or 1 per
## player). hurtboxes: Array[Hurtbox], one per player.
## Returns an Array of {hitbox: Hitbox, attacker_index: int, defender_index: int}.
static func resolve_hits(
	players: Array[PlayerState],
	active_hitboxes: Array[Hitbox],
	hurtboxes: Array[Hurtbox]
) -> Array:
	var events: Array = []
	for hitbox: Hitbox in active_hitboxes:
		var attacker: PlayerState = players[hitbox.owner_index]
		if attacker.attack_active_hit_landed:
			continue
		var hb: FxAABB = hitbox.world_box(attacker.pos_x, attacker.pos_y, attacker.facing_right)
		for hurtbox: Hurtbox in hurtboxes:
			if hurtbox.owner_index == hitbox.owner_index:
				continue
			var defender: PlayerState = players[hurtbox.owner_index]
			var hu: FxAABB = hurtbox.world_box(defender.pos_x, defender.pos_y, defender.facing_right)
			if hb.intersects(hu):
				events.append({
					"hitbox": hitbox,
					"attacker_index": hitbox.owner_index,
					"defender_index": hurtbox.owner_index,
				})
				break  # one hurtbox hit is enough to resolve this hitbox this frame
	return events


## Separates the two players horizontally when their pushboxes overlap.
## Half the penetration is assigned to each fighter; if one is pinned at a
## stage edge, the remainder is transferred to the other. Equal-position ties
## are resolved by player index, so identical inputs always produce the same
## result without relying on unstable ordering.
static func resolve_pushboxes(
	players: Array[PlayerState],
	pushboxes: Array[Pushbox]
) -> void:
	assert(players.size() == 2, "Pushbox resolution currently supports exactly two players")
	assert(pushboxes.size() == 2, "Pushbox resolution requires one box per player")

	var world_boxes: Array[FxAABB] = []
	for pushbox: Pushbox in pushboxes:
		var owner := players[pushbox.owner_index]
		world_boxes.append(pushbox.world_box(owner.pos_x, owner.pos_y, owner.facing_right))

	if not world_boxes[0].intersects(world_boxes[1]):
		return

	var left_index := 0
	if players[1].pos_x < players[0].pos_x:
		left_index = 1
	var right_index := 1 - left_index
	var overlap := world_boxes[left_index].max_x - world_boxes[right_index].min_x
	if overlap <= 0:
		return

	var left_capacity := players[left_index].pos_x - CharacterStateMachine.STAGE_MIN_X_FX
	var right_capacity := CharacterStateMachine.STAGE_MAX_X_FX - players[right_index].pos_x
	var move_left := mini(overlap / 2, left_capacity)
	var move_right := mini(overlap - move_left, right_capacity)
	var remaining := overlap - move_left - move_right

	if remaining > 0:
		var extra_left := mini(remaining, left_capacity - move_left)
		move_left += extra_left
		remaining -= extra_left
	if remaining > 0:
		var extra_right := mini(remaining, right_capacity - move_right)
		move_right += extra_right

	players[left_index].pos_x -= move_left
	players[right_index].pos_x += move_right
