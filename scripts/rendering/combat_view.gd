extends Node2D
## Placeholder character renderer. Generated four-frame idle strips now stand
## in for authored sprite animation; see assets/characters/README.md for their
## provenance and tools/lint_sprite_palette.py for the enforced palette limit.
##
## Exists mainly to demonstrate CLAUDE.md rule #5 concretely: everything
## drawn here comes from reading GameState/PlayerState and CharacterData —
## nothing in this file ever assigns to a PlayerState field or otherwise
## feeds back into simulation. _draw() runs off _process (real, variable
## framerate) rather than _physics_process on purpose: it's cosmetic-only,
## exactly the case CLAUDE.md rule #3 carves out for using Fx.to_float().

const CharacterSpriteLibrary = preload("res://scripts/rendering/character_sprite_library.gd")
const StageLibrary = preload("res://scripts/rendering/stage_library.gd")

const GROUND_SCREEN_Y: float = 192.0  # where "pos_y == 0" sits on the ring
                                       # 384x224 internal viewport — purely
                                       # a rendering choice, not a
                                       # simulation value.

const BODY_COLOR := [Color(0.25, 0.55, 0.95), Color(0.95, 0.35, 0.3)]  # P1, P2
const HITBOX_COLOR := Color(1.0, 0.9, 0.1, 0.85)
const HURTBOX_OUTLINE := Color(1.0, 1.0, 1.0, 0.4)
const HITSTUN_FLASH := Color(1.0, 1.0, 1.0, 0.9)
const BLOCKSTUN_TINT := Color(0.7, 0.7, 0.9)
const GROUND_LINE_COLOR := Color(0.4, 0.4, 0.4, 0.6)
const IDLE_FRAME_HOLD: int = 12
const WALK_FRAME_HOLD: int = 6

const STATE_NAMES := {
	CharacterStateId.Id.IDLE: "IDLE",
	CharacterStateId.Id.WALK_FORWARD: "WALK FWD",
	CharacterStateId.Id.WALK_BACKWARD: "WALK BACK",
	CharacterStateId.Id.CROUCH: "CROUCH",
	CharacterStateId.Id.JUMP: "JUMP",
	CharacterStateId.Id.ATTACK: "ATTACK",
	CharacterStateId.Id.HITSTUN: "HITSTUN",
	CharacterStateId.Id.BLOCKSTUN: "BLOCKSTUN",
	CharacterStateId.Id.BLOCK_STANDING: "STAND GUARD",
	CharacterStateId.Id.BLOCK_CROUCHING: "LOW GUARD",
}

var show_training_boxes: bool = true


func _process(_delta: float) -> void:
	if GameState.is_training() \
			and Input.is_action_pressed("p1_mp") \
			and Input.is_action_just_pressed("p1_mk"):
		show_training_boxes = not show_training_boxes
	queue_redraw()


func _draw() -> void:
	draw_line(Vector2(0, GROUND_SCREEN_Y), Vector2(384, GROUND_SCREEN_Y), GROUND_LINE_COLOR, 1.0)

	var players := GameState.players
	for i in players.size():
		var player: PlayerState = players[i]
		var data := SimulationStep.character_data(i)
		_draw_player(player, i, data)
		_draw_player_hud(player, i, data)
	_draw_impact_feedback()
	_draw_match_hud()
	if GameState.is_training():
		_draw_training_overlay()


func _draw_player_hud(player: PlayerState, index: int, data: CharacterData) -> void:
	var font := ThemeDB.fallback_font
	var x := 12.0 if index == 0 else 202.0
	var alignment := HORIZONTAL_ALIGNMENT_LEFT if index == 0 else HORIZONTAL_ALIGNMENT_RIGHT
	draw_string(font, Vector2(x, 12), data.display_name, alignment, 170.0, 9, BODY_COLOR[index])
	_draw_health_bar(player, index, data)
	if player.state_id == CharacterStateId.Id.ATTACK:
		var attack := data.get_move(player.active_attack_key)
		if attack != null:
			draw_string(font, Vector2(x, 35), attack.move_name, alignment, 170.0, 8, Color("f3e6a2"))


func _draw_health_bar(player: PlayerState, index: int, data: CharacterData) -> void:
	var outer := Rect2(12.0 if index == 0 else 222.0, 17.0, 150.0, 10.0)
	draw_rect(outer, Color("d7d0b5"), true)
	var inner := Rect2(outer.position + Vector2(2, 2), Vector2(146, 6))
	draw_rect(inner, Color("391b20"), true)
	var fill_width: float = floorf(146.0 * float(player.health) / float(data.max_health))
	var fill_x: float = inner.position.x if index == 0 else inner.end.x - fill_width
	var low_health := _health_is_low(player, data)
	var fill_color := Color("ef4545") if low_health else Color("e7b83b")
	if low_health and (GameState.frame / 10) % 2 == 0:
		fill_color = Color("fff0a6")
	draw_rect(Rect2(fill_x, inner.position.y, fill_width, inner.size.y), fill_color, true)
	if low_health and player.health > 0:
		var font := ThemeDB.fallback_font
		var x := 12.0 if index == 0 else 202.0
		var alignment := HORIZONTAL_ALIGNMENT_LEFT if index == 0 else HORIZONTAL_ALIGNMENT_RIGHT
		draw_string(font, Vector2(x, 44), "DANGER", alignment, 170, 8, Color("ff665b"))


func _health_is_low(player: PlayerState, data: CharacterData) -> bool:
	return player.health * 4 <= data.max_health


func _draw_match_hud() -> void:
	var font := ThemeDB.fallback_font
	var timer_text := "--" if GameState.is_training() else "%02d" % ceili(float(GameState.round_timer) / 60.0)
	draw_string(font, Vector2(172, 22), timer_text, HORIZONTAL_ALIGNMENT_CENTER, 40, 16, Color.WHITE)
	for player_index in 2:
		var start_x := 15.0 if player_index == 0 else 354.0
		var direction := 1.0 if player_index == 0 else -1.0
		for win_index in GameState.ROUNDS_TO_WIN:
			var color := Color("f3e6a2") if win_index < GameState.round_wins[player_index] else Color("463f45")
			draw_circle(Vector2(start_x + direction * win_index * 9.0, 34), 3.0, color)

	var announcement := ""
	match GameState.round_phase:
		GameState.RoundPhase.INTRO:
			announcement = (
				"ROUND %d" % GameState.round_number
				if GameState.phase_timer > 30 else "FIGHT!"
			)
		GameState.RoundPhase.ROUND_OVER:
			announcement = _round_result_text()
		GameState.RoundPhase.MATCH_OVER:
			announcement = "PLAYER %d WINS THE MATCH" % (GameState.match_winner + 1)
	if not announcement.is_empty():
		draw_string(font, Vector2(0, 82), announcement, HORIZONTAL_ALIGNMENT_CENTER, 384, 18, Color("f3e6a2"))
	if GameState.round_phase == GameState.RoundPhase.INTRO:
		draw_string(font, Vector2(0, 98), StageLibrary.name_for(GameState.stage_id), HORIZONTAL_ALIGNMENT_CENTER, 384, 8, Color.WHITE)
	if GameState.round_phase == GameState.RoundPhase.MATCH_OVER:
		draw_string(font, Vector2(0, 103), "P1: Z REMATCH   V SELECT   C TITLE", HORIZONTAL_ALIGNMENT_CENTER, 384, 8, Color.WHITE)


func _draw_impact_feedback() -> void:
	if GameState.hitstop <= 0:
		return
	var pulse := 5.0 + float(GameState.hitstop % 4)
	for player in GameState.players:
		if player.state_id not in [CharacterStateId.Id.HITSTUN, CharacterStateId.Id.BLOCKSTUN]:
			continue
		var center := Vector2(
			Fx.to_float(player.pos_x),
			GROUND_SCREEN_Y + Fx.to_float(player.pos_y) - 38.0
		)
		var color := Color("82d9ff") \
			if player.state_id == CharacterStateId.Id.BLOCKSTUN else Color("ffe066")
		draw_circle(center, pulse * 0.45, Color(color, 0.75))
		draw_line(center + Vector2(-pulse * 2.0, 0), center + Vector2(pulse * 2.0, 0), color, 2)
		draw_line(center + Vector2(0, -pulse * 1.5), center + Vector2(0, pulse * 1.5), color, 2)
		draw_line(center + Vector2(-pulse, -pulse), center + Vector2(pulse, pulse), color, 1)
		draw_line(center + Vector2(pulse, -pulse), center + Vector2(-pulse, pulse), color, 1)
	if GameState.hitstop >= 8:
		draw_rect(Rect2(0, 0, 384, 224), Color(1, 1, 1, 0.08), true)


func _round_result_text() -> String:
	var ko := GameState.players[0].health == 0 or GameState.players[1].health == 0
	var reason := "KO" if ko else "TIME UP"
	if GameState.round_winner < 0:
		return "%s - DRAW" % reason
	return "%s - PLAYER %d WINS" % [reason, GameState.round_winner + 1]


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

	var color := Color.WHITE
	match player.state_id:
		CharacterStateId.Id.HITSTUN:
			color = Color("ffd8d8")
		CharacterStateId.Id.BLOCKSTUN, CharacterStateId.Id.BLOCK_STANDING, CharacterStateId.Id.BLOCK_CROUCHING:
			color = BLOCKSTUN_TINT
	if GameState.hitstop > 0:
		color = HITSTUN_FLASH

	_draw_character_sprite(player, character_data, origin, color)
	_draw_attack_prop(player, character_data, origin)
	if GameState.is_training() and show_training_boxes:
		draw_rect(body_rect, HURTBOX_OUTLINE, false, 1.0)

	# Facing indicator: a small triangle pointing the way this player faces.
	var nose_x := body_rect.position.x + (body_rect.size.x + 6.0 if player.facing_right else -6.0)
	var nose_y := origin.y - (Fx.to_float(-body_local.min_y) * 0.5)
	draw_circle(Vector2(nose_x, nose_y), 2.0, BODY_COLOR[index])

	if GameState.is_training() and show_training_boxes \
			and player.state_id == CharacterStateId.Id.ATTACK:
		var attack := character_data.get_move(player.active_attack_key)
		if attack != null and attack.is_active_on(player.state_frame):
			var box := attack.to_hitbox(index).world_box(player.pos_x, player.pos_y, player.facing_right)
			var rect := Rect2(
				Vector2(Fx.to_float(box.min_x), GROUND_SCREEN_Y + Fx.to_float(box.min_y)),
				Vector2(Fx.to_float(box.max_x - box.min_x), Fx.to_float(box.max_y - box.min_y))
			)
			draw_rect(rect, HITBOX_COLOR, true)


func _draw_training_overlay() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(4, 105, 376, 42), Color(0.04, 0.05, 0.08, 0.78), true)
	for player_index in 2:
		var player: PlayerState = GameState.players[player_index]
		var data := SimulationStep.character_data(player_index)
		var input: InputFrame = GameState.input_buffers[player_index].get_frame(GameState.frame)
		if input == null:
			input = InputFrame.new()
		var x := 8.0 if player_index == 0 else 196.0
		var state_name: String = STATE_NAMES.get(player.state_id, "UNKNOWN")
		draw_string(font, Vector2(x, 116), "P%d %s F%02d" % [player_index + 1, state_name, player.state_frame], HORIZONTAL_ALIGNMENT_LEFT, 180, 8, Color.WHITE)
		draw_string(font, Vector2(x, 127), _input_label(input), HORIZONTAL_ALIGNMENT_LEFT, 180, 8, BODY_COLOR[player_index])
		draw_string(font, Vector2(x, 138), _frame_data_label(player, data), HORIZONTAL_ALIGNMENT_LEFT, 180, 8, Color("f3e6a2"))
	var boxes := "ON" if show_training_boxes else "OFF"
	draw_string(font, Vector2(0, 220), "P1 Z+V RESET   X+B BOXES %s   C+N EXIT" % boxes, HORIZONTAL_ALIGNMENT_CENTER, 384, 8, Color.WHITE)


func _input_label(input: InputFrame) -> String:
	var labels: Array[String] = []
	for entry in [
		[InputConfig.Btn.LP, "LP"], [InputConfig.Btn.MP, "MP"],
		[InputConfig.Btn.HP, "HP"], [InputConfig.Btn.LK, "LK"],
		[InputConfig.Btn.MK, "MK"], [InputConfig.Btn.HK, "HK"],
	]:
		if input.has_button(entry[0]):
			labels.append(entry[1])
	return "INPUT %d %s" % [input.dir, " ".join(labels)]


func _frame_data_label(player: PlayerState, data: CharacterData) -> String:
	if player.state_id != CharacterStateId.Id.ATTACK:
		return "POS %d  HP %d" % [Fx.to_int(player.pos_x), player.health]
	var attack := data.get_move(player.active_attack_key)
	if attack == null:
		return "NO MOVE DATA"
	var phase := "STARTUP"
	if attack.is_active_on(player.state_frame):
		phase = "ACTIVE"
	elif player.state_frame >= attack.startup_frames + attack.active_frames:
		phase = "RECOVERY"
	var armor_text := " ARMOR %d" % player.armor_hits_remaining \
		if player.armor_hits_remaining > 0 else ""
	return "%s%s %s %d/%d/%d" % [
		phase,
		armor_text,
		attack.move_name,
		attack.startup_frames,
		attack.active_frames,
		attack.recovery_frames,
	]


func _draw_attack_prop(player: PlayerState, character_data: CharacterData, origin: Vector2) -> void:
	if player.state_id != CharacterStateId.Id.ATTACK:
		return
	var attack := character_data.get_move(player.active_attack_key)
	if attack == null or attack.prop_type == AttackData.PropType.NONE:
		return
	var facing_scale := Vector2(1.0 if player.facing_right else -1.0, 1.0)
	draw_set_transform(origin, 0.0, facing_scale)
	match attack.prop_type:
		AttackData.PropType.CANE:
			draw_line(Vector2(8, -53), Vector2(49, -28), Color("e7b83b"), 3.0)
			draw_arc(Vector2(48, -32), 6.0, -1.4, 1.2, 8, Color("fff0a6"), 2.0)
		AttackData.PropType.LOADED_GLOVE:
			draw_rect(Rect2(19, -52, 14, 11), Color("38323d"), true)
			draw_rect(Rect2(21, -50, 10, 7), Color("b8bec9"), false, 2.0)
		AttackData.PropType.CHAIN:
			draw_polyline(PackedVector2Array([
				Vector2(7, -50), Vector2(20, -43), Vector2(34, -53),
				Vector2(49, -40), Vector2(65, -48),
			]), Color("c3cad6"), 3.0)
		AttackData.PropType.LANTERN:
			draw_line(Vector2(12, -50), Vector2(27, -42), Color("756b72"), 2.0)
			draw_rect(Rect2(23, -43, 16, 19), Color("493244"), true)
			draw_rect(Rect2(27, -39, 8, 10), Color("e7b83b"), true)
		AttackData.PropType.CHAIR:
			draw_rect(Rect2(18, -65, 32, 25), Color("8993a5"), false, 3.0)
			draw_line(Vector2(22, -40), Vector2(17, -18), Color("8993a5"), 3.0)
			draw_line(Vector2(46, -40), Vector2(53, -18), Color("8993a5"), 3.0)
		AttackData.PropType.STAFF:
			draw_line(Vector2(7, -62), Vector2(72, -24), Color("7b4a2c"), 4.0)
			draw_circle(Vector2(70, -25), 4.0, Color("e7b83b"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_character_sprite(
	player: PlayerState,
	character_data: CharacterData,
	origin: Vector2,
	modulate: Color
) -> void:
	var texture: Texture2D = CharacterSpriteLibrary.texture_for(character_data.character_id)
	if texture == null:
		return
	var animation_id := _animation_id(player)
	var frame_index := _animation_frame(player, character_data)
	var destination := Rect2(
		-CharacterSpriteLibrary.FRAME_WIDTH / 2.0,
		-CharacterSpriteLibrary.FRAME_HEIGHT,
		CharacterSpriteLibrary.FRAME_WIDTH,
		CharacterSpriteLibrary.FRAME_HEIGHT
	)
	var facing_scale := Vector2(1.0 if player.facing_right else -1.0, 1.0)
	draw_set_transform(origin, 0.0, facing_scale)
	draw_texture_rect_region(
		texture,
		destination,
		CharacterSpriteLibrary.animation_region(
			character_data.character_id, animation_id, frame_index
		),
		modulate
	)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _animation_id(player: PlayerState) -> int:
	match player.state_id:
		CharacterStateId.Id.WALK_FORWARD, CharacterStateId.Id.WALK_BACKWARD:
			return CharacterSpriteLibrary.ANIM_WALK
		CharacterStateId.Id.JUMP:
			return CharacterSpriteLibrary.ANIM_JUMP
		CharacterStateId.Id.CROUCH:
			return CharacterSpriteLibrary.ANIM_CROUCH
		CharacterStateId.Id.BLOCK_STANDING, CharacterStateId.Id.BLOCK_CROUCHING, CharacterStateId.Id.BLOCKSTUN:
			return CharacterSpriteLibrary.ANIM_BLOCK
		CharacterStateId.Id.HITSTUN:
			return CharacterSpriteLibrary.ANIM_HIT
		CharacterStateId.Id.ATTACK:
			if (
				player.active_attack_key >= CharacterData.SIGNATURE_KEY_BASE
				and player.active_attack_key < CharacterData.AIR_NORMAL_KEY_BASE
			):
				return CharacterSpriteLibrary.ANIM_SPECIAL
			var normal_button := player.active_attack_key
			if normal_button >= CharacterData.AIR_NORMAL_KEY_BASE:
				normal_button -= CharacterData.AIR_NORMAL_KEY_BASE
			match normal_button:
				InputConfig.Btn.MP:
					return CharacterSpriteLibrary.ANIM_MP
				InputConfig.Btn.HP:
					return CharacterSpriteLibrary.ANIM_HP
				InputConfig.Btn.LK:
					return CharacterSpriteLibrary.ANIM_LK
				InputConfig.Btn.MK:
					return CharacterSpriteLibrary.ANIM_MK
				InputConfig.Btn.HK:
					return CharacterSpriteLibrary.ANIM_HK
			return CharacterSpriteLibrary.ANIM_LP
	return CharacterSpriteLibrary.ANIM_IDLE


func _animation_frame(player: PlayerState, character_data: CharacterData) -> int:
	match player.state_id:
		CharacterStateId.Id.ATTACK:
			var attack := character_data.get_move(player.active_attack_key)
			if attack != null:
				return mini(
					CharacterSpriteLibrary.FRAME_COUNT - 1,
					player.state_frame * CharacterSpriteLibrary.FRAME_COUNT / maxi(1, attack.total_frames())
				)
		CharacterStateId.Id.WALK_FORWARD, CharacterStateId.Id.WALK_BACKWARD:
			return player.state_frame / WALK_FRAME_HOLD
		CharacterStateId.Id.JUMP:
			var estimated_airtime := maxi(
				1, 2 * -character_data.jump_impulse_fx / character_data.gravity_fx
			)
			return mini(
				CharacterSpriteLibrary.FRAME_COUNT - 1,
				player.state_frame * CharacterSpriteLibrary.FRAME_COUNT / estimated_airtime
			)
		CharacterStateId.Id.CROUCH:
			return mini(3, player.state_frame / 4)
		CharacterStateId.Id.BLOCK_STANDING:
			return 1
		CharacterStateId.Id.BLOCK_CROUCHING:
			return 3
		CharacterStateId.Id.BLOCKSTUN:
			return 2
		CharacterStateId.Id.HITSTUN:
			return mini(3, player.state_frame / 4)
	return GameState.frame / IDLE_FRAME_HOLD + player.character_id


func _hurtbox_local_rect(player: PlayerState) -> FxAABB:
	# Mirrors Hurtbox.world_box()'s own mirroring but returns local
	# (position-relative) coordinates since this file draws relative to
	# `origin`, not in world space, for the body box specifically.
	var local := SimulationStep.body_hurtbox_local(player)
	if player.facing_right:
		return local
	return FxAABB.new(-local.max_x, local.min_y, -local.min_x, local.max_y)
