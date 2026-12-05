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
const CharacterRoster = preload("res://scripts/simulation/combat/character_roster.gd")
const KemperChokeslamPresentation = preload("res://scripts/rendering/kemper_chokeslam_presentation.gd")
const NathanFlatlinerPresentation = preload("res://scripts/rendering/nathan_flatliner_presentation.gd")
const PairedSpriteGeometry = preload("res://scripts/rendering/paired_sprite_geometry.gd")
const NATHAN_TAUNT_BUBBLE = preload("res://assets/characters/nathan_black_siiize_bubble.png")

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

var show_training_boxes: bool = true

## Override only these read accessors for an isolated recorded-state viewer.
func _view_players() -> Array[PlayerState]:
	return GameState.players

func _view_data(index: int) -> CharacterData:
	return SimulationStep.character_data(index)

func _view_frame() -> int:
	return GameState.frame

func _view_hitstop() -> int:
	return GameState.hitstop

func _view_training() -> bool:
	return GameState.is_training()


func _ready() -> void:
	for character_id in CharacterRoster.ALL_IDS:
		PairedSpriteGeometry.prepare_character(character_id)


func _process(_delta: float) -> void:
	if _view_training() \
			and Input.is_action_pressed("p1_mp") \
			and Input.is_action_just_pressed("p1_mk"):
		show_training_boxes = not show_training_boxes
	queue_redraw()


func _draw() -> void:
	draw_line(Vector2(0, GROUND_SCREEN_Y), Vector2(384, GROUND_SCREEN_Y), GROUND_LINE_COLOR, 1.0)

	var players := _view_players()
	var chokeslam_pair := _active_chokeslam_pair(players)
	var flatliner_pair := _active_flatliner_pair(players)
	for i in players.size():
		var player: PlayerState = players[i]
		var data := _view_data(i)
		if chokeslam_pair.x == i:
			_draw_chokeslam_victim(
				player,
				players[chokeslam_pair.y],
				_view_data(chokeslam_pair.y)
			)
		if flatliner_pair.x == i:
			_draw_flatliner_victim(
				player,
				players[flatliner_pair.y],
				_view_data(flatliner_pair.y)
			)
		if chokeslam_pair.y != i and flatliner_pair.y != i:
			_draw_player(player, i, data)
	_draw_impact_feedback()


func _draw_impact_feedback() -> void:
	if _view_hitstop() <= 0:
		return
	var pulse := 5.0 + float(_view_hitstop() % 4)
	for player in _view_players():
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
	if _view_hitstop() >= 8:
		draw_rect(Rect2(0, 0, 384, 224), Color(1, 1, 1, 0.08), true)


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
	if _view_hitstop() > 0:
		color = HITSTUN_FLASH

	_draw_character_sprite(player, character_data, origin, color)
	_draw_taunt_bubble(player, origin)
	_draw_attack_prop(player, character_data, origin)
	if _view_training() and show_training_boxes:
		draw_rect(body_rect, HURTBOX_OUTLINE, false, 1.0)

	# Facing indicator: a small triangle pointing the way this player faces.
	var nose_x := body_rect.position.x + (body_rect.size.x + 6.0 if player.facing_right else -6.0)
	var nose_y := origin.y - (Fx.to_float(-body_local.min_y) * 0.5)
	draw_circle(Vector2(nose_x, nose_y), 2.0, BODY_COLOR[index])

	if _view_training() and show_training_boxes \
			and player.state_id == CharacterStateId.Id.ATTACK:
		var attack := character_data.get_move(player.active_attack_key)
		if attack != null and attack.is_active_on(player.state_frame):
			var box := attack.to_hitbox(index).world_box(player.pos_x, player.pos_y, player.facing_right)
			var rect := Rect2(
				Vector2(Fx.to_float(box.min_x), GROUND_SCREEN_Y + Fx.to_float(box.min_y)),
				Vector2(Fx.to_float(box.max_x - box.min_x), Fx.to_float(box.max_y - box.min_y))
			)
			draw_rect(rect, HITBOX_COLOR, true)


func _draw_taunt_bubble(player: PlayerState, origin: Vector2) -> void:
	if player.character_id != CharacterRoster.Id.NATHAN_BLACK \
			or player.state_id != CharacterStateId.Id.TAUNT:
		return
	if player.state_frame < 12 or player.state_frame >= 60:
		return
	var bubble_size := Vector2(96.0, 32.0)
	var bubble_x := clampf(origin.x - bubble_size.x * 0.5, 2.0, 382.0 - bubble_size.x)
	var bubble_y := maxf(46.0, origin.y - 132.0)
	draw_texture_rect(
		NATHAN_TAUNT_BUBBLE,
		Rect2(Vector2(bubble_x, bubble_y), bubble_size),
		false
	)


func _active_chokeslam_pair(players: Array[PlayerState]) -> Vector2i:
	if players.size() != 2:
		return Vector2i(-1, -1)
	for attacker_index in players.size():
		var attacker: PlayerState = players[attacker_index]
		if attacker.character_id != CharacterRoster.Id.KEMPER:
			continue
		if attacker.state_id != CharacterStateId.Id.ATTACK:
			continue
		var attacker_data := _view_data(attacker_index)
		if attacker.active_attack_key != attacker_data.signature_move_key:
			continue
		var victim_index := 1 - attacker_index
		if attacker.attack_active_hit_landed \
				and players[victim_index].state_id == CharacterStateId.Id.HITSTUN:
			return Vector2i(attacker_index, victim_index)
	return Vector2i(-1, -1)


func _draw_chokeslam_victim(
	attacker: PlayerState,
	victim: PlayerState,
	victim_data: CharacterData,
	preview_attack: AttackData = null
) -> void:
	var attack := preview_attack
	if attack == null:
		attack = _view_data(
			0 if _view_players()[0] == attacker else 1
		).get_move(attacker.active_attack_key)
	if attack == null:
		return
	var frame_index := KemperChokeslamPresentation.frame_for_attack(
		attacker.state_frame, attack.total_frames()
	)
	var direction := 1.0 if attacker.facing_right else -1.0
	var offset := KemperChokeslamPresentation.victim_offset(frame_index)
	var origin := Vector2(
		Fx.to_float(attacker.pos_x) + offset.x * direction,
		GROUND_SCREEN_Y + Fx.to_float(attacker.pos_y) + offset.y
	)
	var rotation := KemperChokeslamPresentation.victim_rotation(frame_index) * direction
	var scale := KemperChokeslamPresentation.victim_scale(frame_index)
	var facing_scale := 1.0 if victim.facing_right else -1.0
	var texture: Texture2D = CharacterSpriteLibrary.texture_for(victim.character_id)
	if texture == null:
		return
	var victim_frame_size := CharacterSpriteLibrary.frame_size(victim.character_id)
	var sprite_frame := KemperChokeslamPresentation.victim_sprite_frame(frame_index)
	var draw_scale := Vector2(facing_scale * scale, scale)
	var floor_y := GROUND_SCREEN_Y + Fx.to_float(attacker.pos_y)
	var grounded_y := floor_y - PairedSpriteGeometry.bottom_offset(victim.character_id, sprite_frame, rotation, draw_scale)
	if frame_index == KemperChokeslamPresentation.IMPACT_FRAME:
		origin.y = grounded_y
	else:
		origin.y = minf(origin.y, grounded_y)
	var destination := Rect2(
		-victim_frame_size.x / 2.0,
		-victim_frame_size.y + CharacterSpriteLibrary.FRAME_HEIGHT / 2.0,
		victim_frame_size.x,
		victim_frame_size.y
	)
	draw_set_transform(origin, rotation, draw_scale)
	draw_texture_rect_region(
		texture,
		destination,
		CharacterSpriteLibrary.animation_region(
			victim_data.character_id,
			CharacterSpriteLibrary.ANIM_HIT,
			sprite_frame
		),
		HITSTUN_FLASH if preview_attack == null and _view_hitstop() > 0 else Color("ffd8d8")
	)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _active_flatliner_pair(players: Array[PlayerState]) -> Vector2i:
	if players.size() != 2:
		return Vector2i(-1, -1)
	for attacker_index in players.size():
		var attacker: PlayerState = players[attacker_index]
		if attacker.character_id != CharacterRoster.Id.NATHAN_BLACK:
			continue
		if attacker.state_id != CharacterStateId.Id.ATTACK:
			continue
		var attacker_data := _view_data(attacker_index)
		if attacker.active_attack_key != attacker_data.signature_move_key:
			continue
		var victim_index := 1 - attacker_index
		if attacker.attack_active_hit_landed \
				and players[victim_index].state_id == CharacterStateId.Id.HITSTUN:
			return Vector2i(attacker_index, victim_index)
	return Vector2i(-1, -1)


func _draw_flatliner_victim(
	attacker: PlayerState,
	victim: PlayerState,
	victim_data: CharacterData,
	preview_attack: AttackData = null
) -> void:
	var attack := preview_attack
	if attack == null:
		var attacker_index := 0 if _view_players()[0] == attacker else 1
		attack = _view_data(attacker_index).get_move(attacker.active_attack_key)
	if attack == null:
		return
	var frame_index := NathanFlatlinerPresentation.frame_for_attack(
		attacker.state_frame, attack.total_frames()
	)
	var direction := 1.0 if attacker.facing_right else -1.0
	var offset := NathanFlatlinerPresentation.victim_offset(frame_index)
	var origin := Vector2(
		Fx.to_float(attacker.pos_x) + offset.x * direction,
		GROUND_SCREEN_Y + Fx.to_float(attacker.pos_y) + offset.y
	)
	var rotation := NathanFlatlinerPresentation.victim_rotation(frame_index) * direction
	var scale := NathanFlatlinerPresentation.victim_scale(frame_index)
	var texture: Texture2D = CharacterSpriteLibrary.texture_for(victim.character_id)
	if texture == null:
		return
	var victim_frame_size := CharacterSpriteLibrary.frame_size(victim.character_id)
	var sprite_frame := NathanFlatlinerPresentation.victim_sprite_frame(frame_index)
	var draw_scale := Vector2(direction * scale, scale)
	var floor_y := GROUND_SCREEN_Y + Fx.to_float(attacker.pos_y)
	var grounded_y := floor_y - PairedSpriteGeometry.bottom_offset(victim.character_id, sprite_frame, rotation, draw_scale)
	origin.y = grounded_y if frame_index == 3 else minf(origin.y, grounded_y)
	var destination := Rect2(
		-victim_frame_size.x / 2.0,
		-victim_frame_size.y + CharacterSpriteLibrary.FRAME_HEIGHT / 2.0,
		victim_frame_size.x,
		victim_frame_size.y
	)
	# A reverse STO turns the victim away from Nathan during the fall.
	draw_set_transform(origin, rotation, draw_scale)
	draw_texture_rect_region(
		texture,
		destination,
		CharacterSpriteLibrary.animation_region(
			victim_data.character_id,
			CharacterSpriteLibrary.ANIM_HIT,
			sprite_frame
		),
		HITSTUN_FLASH if preview_attack == null and _view_hitstop() > 0 else Color("ffd8d8")
	)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_attack_prop(player: PlayerState, character_data: CharacterData, origin: Vector2) -> void:
	if player.state_id != CharacterStateId.Id.ATTACK:
		return
	var attack := character_data.get_move(player.active_attack_key)
	if attack == null or attack.prop_type == AttackData.PropType.NONE:
		return
	# These authored secondary-special rows already contain their weapon.
	if player.character_id in [CharacterRoster.Id.NATHAN_BLACK, CharacterRoster.Id.KEMPER] \
			and player.active_attack_key == character_data.secondary_move_key:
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
	var frame_size := CharacterSpriteLibrary.frame_size(character_data.character_id)
	var destination := Rect2(
		-frame_size.x / 2.0,
		-frame_size.y,
		frame_size.x,
		frame_size.y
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
		CharacterStateId.Id.TAUNT:
			return CharacterSpriteLibrary.ANIM_TAUNT
		CharacterStateId.Id.ATTACK:
			if (
				player.character_id in [CharacterRoster.Id.NATHAN_BLACK, CharacterRoster.Id.KEMPER]
				and player.active_attack_key >= CharacterData.SECONDARY_KEY_BASE
				and player.active_attack_key < CharacterData.AIR_NORMAL_KEY_BASE
			):
				return CharacterSpriteLibrary.ANIM_SECONDARY_SPECIAL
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
				if player.character_id == CharacterRoster.Id.KEMPER \
						and player.active_attack_key == character_data.signature_move_key:
					return KemperChokeslamPresentation.frame_for_attack(
						player.state_frame, attack.total_frames()
					)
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
		CharacterStateId.Id.TAUNT:
			return mini(
				CharacterSpriteLibrary.FRAME_COUNT - 1,
				player.state_frame * CharacterSpriteLibrary.FRAME_COUNT
				/ CharacterStateMachine.TAUNT_FRAMES
			)
	return _view_frame() / IDLE_FRAME_HOLD + player.character_id


func _hurtbox_local_rect(player: PlayerState) -> FxAABB:
	# Mirrors Hurtbox.world_box()'s own mirroring but returns local
	# (position-relative) coordinates since this file draws relative to
	# `origin`, not in world space, for the body box specifically.
	var local := SimulationStep.body_hurtbox_local(player)
	if player.facing_right:
		return local
	return FxAABB.new(-local.max_x, local.min_y, -local.min_x, local.max_y)
