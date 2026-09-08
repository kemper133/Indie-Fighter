extends Node2D
## Placeholder "programmer art" renderer — colored rectangles standing in
## for sprites until there's real character art to import (see CLAUDE.md's
## CPS-1 sprite constraints, and tools/lint_sprite_palette.py for the
## palette-limit check that art will need to pass once it exists).
##
## Exists mainly to demonstrate CLAUDE.md rule #5 concretely: everything
## drawn here comes from reading GameState/PlayerState and CharacterData —
## nothing in this file ever assigns to a PlayerState field or otherwise
## feeds back into simulation. _draw() runs off _process (real, variable
## framerate) rather than _physics_process on purpose: it's cosmetic-only,
## exactly the case CLAUDE.md rule #3 carves out for using Fx.to_float().

const GROUND_SCREEN_Y: float = 200.0  # where "pos_y == 0" sits in the
                                       # 384x224 internal viewport — purely
                                       # a rendering choice, not a
                                       # simulation value.

const BODY_COLOR := [Color(0.25, 0.55, 0.95), Color(0.95, 0.35, 0.3)]  # P1, P2
const HITBOX_COLOR := Color(1.0, 0.9, 0.1, 0.85)
const HURTBOX_OUTLINE := Color(1.0, 1.0, 1.0, 0.4)
const HITSTUN_FLASH := Color(1.0, 1.0, 1.0, 0.9)
const BLOCKSTUN_TINT := Color(0.7, 0.7, 0.9)
const GROUND_LINE_COLOR := Color(0.4, 0.4, 0.4, 0.6)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	draw_line(Vector2(0, GROUND_SCREEN_Y), Vector2(384, GROUND_SCREEN_Y), GROUND_LINE_COLOR, 1.0)

	var players := GameState.players
	for i in players.size():
		var player: PlayerState = players[i]
		var data := SimulationStep.character_data(i)
		_draw_player(player, i, data)
		_draw_player_hud(player, i, data)


func _draw_player_hud(player: PlayerState, index: int, data: CharacterData) -> void:
	var font := ThemeDB.fallback_font
	var x := 8.0 if index == 0 else 206.0
	var alignment := HORIZONTAL_ALIGNMENT_LEFT if index == 0 else HORIZONTAL_ALIGNMENT_RIGHT
	draw_string(font, Vector2(x, 14), data.display_name, alignment, 170.0, 10, BODY_COLOR[index])
	draw_string(font, Vector2(x, 25), "HP %d/%d" % [player.health, data.max_health], alignment, 170.0, 9, Color.WHITE)
	if player.state_id == CharacterStateId.Id.ATTACK:
		var attack := data.get_move(player.active_attack_key)
		if attack != null:
			draw_string(font, Vector2(x, 36), attack.move_name, alignment, 170.0, 8, Color("f3e6a2"))


func _draw_player(player: PlayerState, index: int, character_data: CharacterData) -> void:
	var origin := Vector2(Fx.to_float(player.pos_x), GROUND_SCREEN_Y + Fx.to_float(player.pos_y))

	var body_local := _hurtbox_local_rect(player)
	var body_rect := Rect2(
		origin + Vector2(Fx.to_float(body_local.min_x), Fx.to_float(body_local.min_y)),
		Vector2(
			Fx.to_float(body_local.max_x - body_local.min_x),
			Fx.to_float(body_local.max_y - body_local.min_y)
		)
	)

	var color: Color = BODY_COLOR[index]
	match player.state_id:
		CharacterStateId.Id.HITSTUN:
			color = color.lerp(HITSTUN_FLASH, 0.5)
		CharacterStateId.Id.BLOCKSTUN, CharacterStateId.Id.BLOCK_STANDING, CharacterStateId.Id.BLOCK_CROUCHING:
			color = color.lerp(BLOCKSTUN_TINT, 0.5)
	if GameState.hitstop > 0:
		color = color.lerp(HITSTUN_FLASH, 0.6)

	draw_rect(body_rect, color, true)
	draw_rect(body_rect, HURTBOX_OUTLINE, false, 1.0)

	# Facing indicator: a small triangle pointing the way this player faces.
	var nose_x := body_rect.position.x + (body_rect.size.x + 6.0 if player.facing_right else -6.0)
	var nose_y := origin.y - (Fx.to_float(-body_local.min_y) * 0.5)
	draw_circle(Vector2(nose_x, nose_y), 2.0, color)

	if player.state_id == CharacterStateId.Id.ATTACK:
		var attack := character_data.get_move(player.active_attack_key)
		if attack != null and attack.is_active_on(player.state_frame):
			var box := attack.to_hitbox(index).world_box(player.pos_x, player.pos_y, player.facing_right)
			var rect := Rect2(
				Vector2(Fx.to_float(box.min_x), GROUND_SCREEN_Y + Fx.to_float(box.min_y)),
				Vector2(Fx.to_float(box.max_x - box.min_x), Fx.to_float(box.max_y - box.min_y))
			)
			draw_rect(rect, HITBOX_COLOR, true)


func _hurtbox_local_rect(player: PlayerState) -> FxAABB:
	# Mirrors Hurtbox.world_box()'s own mirroring but returns local
	# (position-relative) coordinates since this file draws relative to
	# `origin`, not in world space, for the body box specifically.
	var local := SimulationStep.body_hurtbox_local(player)
	if player.facing_right:
		return local
	return FxAABB.new(-local.max_x, local.min_y, -local.min_x, local.max_y)
