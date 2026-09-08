class_name CollisionSystem
## Pure, static fixed-point overlap resolution. Per CLAUDE.md rule #2, this
## — and only this — is what drives hit detection; nothing here queries
## Physics2D.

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
