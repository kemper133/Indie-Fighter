class_name CombatHud
extends Node2D
## Native 4x combat HUD. The fight itself is rendered in a dedicated 384x224
## SubViewport, while this overlay stays sharp on the 1536x896 game canvas.

const StageLibrary = preload("res://scripts/rendering/stage_library.gd")
const InputHelp = preload("res://scripts/rendering/input_help.gd")
const MenuUi = preload("res://scripts/rendering/menu_ui.gd")

const BODY_COLOR := [Color("38a8ff"), Color("ff595f")]
const GOLD := Color("f5c85b")
const GOLD_BRIGHT := Color("fff4b0")
const TEXT := Color("edf2fb")
const MUTED := Color("8795ae")

const STATE_NAMES := {
	CharacterStateId.Id.IDLE: "IDLE",
	CharacterStateId.Id.WALK_FORWARD: "WALK FWD",
	CharacterStateId.Id.WALK_BACKWARD: "WALK BACK",
	CharacterStateId.Id.CROUCH: "CROUCH",
	CharacterStateId.Id.JUMP: "JUMP",
	CharacterStateId.Id.ATTACK: "ATTACK",
	CharacterStateId.Id.HITSTUN: "HITSTUN",
	CharacterStateId.Id.BLOCKSTUN: "BLOCKSTUN",
	CharacterStateId.Id.TAUNT: "TAUNT",
	CharacterStateId.Id.BLOCK_STANDING: "STAND GUARD",
	CharacterStateId.Id.BLOCK_CROUCHING: "LOW GUARD",
}


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	_draw_top_frame()
	for player_index in GameState.players.size():
		_draw_player_hud(
			GameState.players[player_index],
			player_index,
			SimulationStep.character_data(player_index)
		)
	_draw_match_hud()
	if GameState.is_training():
		_draw_training_overlay()


func _draw_top_frame() -> void:
	draw_rect(MenuUi.rect(0, 0, 384, 47), Color(0.015, 0.025, 0.055, 0.54), true)
	draw_rect(MenuUi.rect(0, 0, 384, 2), Color("a52e66"), true)
	draw_rect(MenuUi.rect(0, 2, 384, 1), GOLD, true)
	draw_line(MenuUi.point(6, 46), MenuUi.point(378, 46), Color(0.35, 0.45, 0.62, 0.55), MenuUi.px(0.5))


func _draw_player_hud(player: PlayerState, index: int, data: CharacterData) -> void:
	var font := ThemeDB.fallback_font
	var x := 12.0 if index == 0 else 202.0
	var alignment := HORIZONTAL_ALIGNMENT_LEFT if index == 0 else HORIZONTAL_ALIGNMENT_RIGHT
	var display_name := data.display_name.to_upper()
	if GameState.is_demo():
		display_name = "CPU %d  %s" % [index + 1, display_name]
	elif (GameState.is_exhibition() or GameState.is_dev_test()) \
			and index == CpuController.CPU_PLAYER_INDEX:
		display_name = "CPU-%s  %s" % [
			GameState.cpu_difficulty_name(GameState.cpu_difficulty), display_name
		]
	_draw_text(font, MenuUi.point(x, 15), display_name, alignment, 170, 9, BODY_COLOR[index])
	_draw_health_bar(player, index, data)
	if player.state_id == CharacterStateId.Id.ATTACK:
		var attack := data.get_move(player.active_attack_key)
		if attack != null:
			_draw_text(font, MenuUi.point(x, 43), attack.move_name.to_upper(), alignment, 170, 7, GOLD_BRIGHT)


func _draw_health_bar(player: PlayerState, index: int, data: CharacterData) -> void:
	var inner := MenuUi.rect(12.0 if index == 0 else 222.0, 20, 150, 8)
	draw_rect(inner, Color("28151e"), true)
	var fill_width := floorf(inner.size.x * float(player.health) / float(data.max_health))
	var fill_x := inner.position.x if index == 0 else inner.end.x - fill_width
	var low_health := _health_is_low(player, data)
	var fill_color := Color("ef4545") if low_health else GOLD
	if low_health and (GameState.frame / 10) % 2 == 0:
		fill_color = GOLD_BRIGHT
	draw_rect(Rect2(fill_x, inner.position.y, fill_width, inner.size.y), fill_color, true)
	# Fine highlight and segment marks are only possible on the native HUD canvas.
	draw_line(Vector2(fill_x, inner.position.y + MenuUi.px(1)), Vector2(fill_x + fill_width, inner.position.y + MenuUi.px(1)), Color(1, 1, 1, 0.38), MenuUi.px(0.5))
	for segment in range(1, 5):
		var marker_x := inner.position.x + inner.size.x * float(segment) / 5.0
		draw_line(Vector2(marker_x, inner.position.y), Vector2(marker_x, inner.end.y), Color(0, 0, 0, 0.35), MenuUi.px(0.5))
	if low_health and player.health > 0:
		var font := ThemeDB.fallback_font
		var text_x := 12.0 if index == 0 else 202.0
		var alignment := HORIZONTAL_ALIGNMENT_LEFT if index == 0 else HORIZONTAL_ALIGNMENT_RIGHT
		_draw_text(font, MenuUi.point(text_x, 39), "DANGER", alignment, 170, 7, Color("ff665b"))


func _health_is_low(player: PlayerState, data: CharacterData) -> bool:
	return player.health * 4 <= data.max_health


func _draw_match_hud() -> void:
	var font := ThemeDB.fallback_font
	var timer_text := "--" if GameState.is_training() or GameState.is_dev_test() \
		else "%02d" % ceili(float(GameState.round_timer) / 60.0)
	draw_rect(MenuUi.rect(169, 7, 46, 27), Color("090e19"), true)
	draw_rect(MenuUi.rect(169, 7, 46, 27), Color("60769a"), false, MenuUi.px(1))
	_draw_text(font, MenuUi.point(169, 28), timer_text, HORIZONTAL_ALIGNMENT_CENTER, 46, 16, TEXT)
	for player_index in (0 if GameState.is_dev_test() else 2):
		var start_x := 16.0 if player_index == 0 else 368.0
		var direction := 1.0 if player_index == 0 else -1.0
		for win_index in GameState.ROUNDS_TO_WIN:
			var color := GOLD if win_index < GameState.round_wins[player_index] else Color("3d4658")
			draw_circle(MenuUi.point(start_x + direction * win_index * 9, 37), MenuUi.px(3), color)
			draw_circle(MenuUi.point(start_x + direction * win_index * 9, 37), MenuUi.px(3), Color("fff1b2"), false, MenuUi.px(0.5))

	var announcement := ""
	match GameState.round_phase:
		GameState.RoundPhase.INTRO:
			announcement = "ROUND %d" % GameState.round_number if GameState.phase_timer > 30 else "FIGHT!"
		GameState.RoundPhase.ROUND_OVER:
			announcement = _round_result_text()
		GameState.RoundPhase.MATCH_OVER:
			announcement = "%s WINS THE MATCH" % _competitor_name(GameState.match_winner)
	if not announcement.is_empty():
		_draw_announcement(font, announcement, 82, 18)
	if GameState.round_phase == GameState.RoundPhase.INTRO:
		_draw_text(font, MenuUi.point(0, 99), StageLibrary.name_for(GameState.stage_id).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 384, 7, TEXT)
	if GameState.is_demo():
		draw_rect(MenuUi.rect(0, 204, 384, 20), Color(0.02, 0.03, 0.06, 0.9), true)
		var exit_hint := "B / START" if InputHelp.has_gamepad() else "ESC"
		_draw_text(font, MenuUi.point(0, 217), "DEMO MODE   |   CPU VS CPU   |   %s EXIT" % exit_hint, HORIZONTAL_ALIGNMENT_CENTER, 384, 8, GOLD_BRIGHT)
		if GameState.round_phase == GameState.RoundPhase.MATCH_OVER:
			_draw_text(font, MenuUi.point(0, 104), "NEXT MATCH STARTING SOON", HORIZONTAL_ALIGNMENT_CENTER, 384, 7, TEXT)
	elif GameState.round_phase == GameState.RoundPhase.MATCH_OVER:
		_draw_text(font, MenuUi.point(0, 104), InputHelp.match_over(), HORIZONTAL_ALIGNMENT_CENTER, 384, 7, TEXT)


func _round_result_text() -> String:
	var ko := GameState.players[0].health == 0 or GameState.players[1].health == 0
	var reason := "KO" if ko else "TIME UP"
	if GameState.round_winner < 0:
		return "%s - DRAW" % reason
	return "%s - %s WINS" % [reason, _competitor_name(GameState.round_winner)]


func _competitor_name(player_index: int) -> String:
	if GameState.is_demo():
		return "CPU %d" % (player_index + 1)
	if (GameState.is_exhibition() or GameState.is_dev_test()) \
			and player_index == CpuController.CPU_PLAYER_INDEX:
		return "CPU"
	return "PLAYER %d" % (player_index + 1)


func _draw_training_overlay() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(MenuUi.rect(4, 104, 376, 45), Color(0.02, 0.035, 0.07, 0.88), true)
	draw_rect(MenuUi.rect(4, 104, 376, 45), Color("60769a"), false, MenuUi.px(0.75))
	draw_rect(MenuUi.rect(191.5, 108, 1, 36), Color("435775"), true)
	for player_index in 2:
		var player: PlayerState = GameState.players[player_index]
		var data := SimulationStep.character_data(player_index)
		var input: InputFrame = GameState.input_buffers[player_index].get_frame(GameState.frame)
		if input == null:
			input = InputFrame.new()
		var x := 9.0 if player_index == 0 else 197.0
		var state_name: String = STATE_NAMES.get(player.state_id, "UNKNOWN")
		_draw_text(font, MenuUi.point(x, 117), "P%d  %s  F%02d" % [player_index + 1, state_name, player.state_frame], HORIZONTAL_ALIGNMENT_LEFT, 178, 7, TEXT)
		_draw_text(font, MenuUi.point(x, 129), _input_label(input), HORIZONTAL_ALIGNMENT_LEFT, 178, 7, BODY_COLOR[player_index])
		_draw_text(font, MenuUi.point(x, 141), _frame_data_label(player, data), HORIZONTAL_ALIGNMENT_LEFT, 178, 7, GOLD_BRIGHT)
	_draw_text(font, MenuUi.point(0, 220), InputHelp.training_shortcuts(_training_boxes_visible()), HORIZONTAL_ALIGNMENT_CENTER, 384, 7, TEXT)


func _training_boxes_visible() -> bool:
	var combat_view := get_node_or_null("../WorldViewportContainer/WorldViewport/CombatView")
	return true if combat_view == null else combat_view.show_training_boxes


func _input_label(input: InputFrame) -> String:
	var labels: Array[String] = []
	for entry in [
		[InputConfig.Btn.LP, "LP"], [InputConfig.Btn.MP, "MP"],
		[InputConfig.Btn.HP, "HP"], [InputConfig.Btn.LK, "LK"],
		[InputConfig.Btn.MK, "MK"], [InputConfig.Btn.HK, "HK"],
	]:
		if input.has_button(entry[0]):
			labels.append(entry[1])
	return "INPUT  %d     %s" % [input.dir, "  ".join(labels)]


func _frame_data_label(player: PlayerState, data: CharacterData) -> String:
	if player.state_id != CharacterStateId.Id.ATTACK:
		return "POS %d     HP %d" % [Fx.to_int(player.pos_x), player.health]
	var attack := data.get_move(player.active_attack_key)
	if attack == null:
		return "NO MOVE DATA"
	var phase := "STARTUP"
	if attack.is_active_on(player.state_frame):
		phase = "ACTIVE"
	elif player.state_frame >= attack.startup_frames + attack.active_frames:
		phase = "RECOVERY"
	var armor_text := " ARMOR %d" % player.armor_hits_remaining if player.armor_hits_remaining > 0 else ""
	return "%s%s  %s  %d/%d/%d" % [
		phase, armor_text, attack.move_name,
		attack.startup_frames, attack.active_frames, attack.recovery_frames,
	]


func _draw_announcement(font: Font, value: String, baseline: float, logical_size: int) -> void:
	draw_rect(MenuUi.rect(68, baseline - 19, 248, 26), Color(0.02, 0.03, 0.07, 0.78), true)
	draw_rect(MenuUi.rect(68, baseline - 19, 248, 26), Color("a52e66"), false, MenuUi.px(1))
	_draw_text(font, MenuUi.point(0, baseline), value, HORIZONTAL_ALIGNMENT_CENTER, 384, logical_size, GOLD_BRIGHT)


func _draw_text(font: Font, position: Vector2, value: String, alignment: HorizontalAlignment, width: float, logical_size: int, color: Color) -> void:
	draw_string(font, position + Vector2(2, 2), value, alignment, MenuUi.px(width), MenuUi.font_size(logical_size), Color(0, 0, 0, 0.82))
	draw_string(font, position, value, alignment, MenuUi.px(width), MenuUi.font_size(logical_size), color)
