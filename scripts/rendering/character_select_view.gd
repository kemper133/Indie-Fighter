extends Node2D
## Offline roster selector for local versus, training, and single-player
## exhibition. This is presentation/session flow, not simulation: variable-frame
## InputMap polling is safe because start_match() resets deterministic state.

const CharacterRoster = preload("res://scripts/simulation/combat/character_roster.gd")
const CharacterSpriteLibrary = preload("res://scripts/rendering/character_sprite_library.gd")
const StageLibrary = preload("res://scripts/rendering/stage_library.gd")
const MenuUi = preload("res://scripts/rendering/menu_ui.gd")
const InputHelp = preload("res://scripts/rendering/input_help.gd")
const COMBAT_SCENE := "res://scenes/Main.tscn"
const TITLE_SCENE := "res://scenes/menus/Title.tscn"

var selected_ids: Array[int] = []
var confirmed: Array[bool] = [false, false]
var starting: bool = false
var selected_mode: int = GameState.MatchMode.VERSUS
var selected_cpu_difficulty: int = GameState.CpuDifficulty.NORMAL


func _ready() -> void:
	MenuUi.enable_high_resolution(get_window())
	GameState.simulation_enabled = false
	selected_ids.assign(CharacterRoster.DEFAULT_MATCHUP)
	selected_mode = SessionSettings.pending_match_mode
	selected_cpu_difficulty = SessionSettings.pending_cpu_difficulty
	if _is_exhibition():
		confirmed[1] = true
	queue_redraw()


func _process(_delta: float) -> void:
	if starting:
		return
	if Input.is_action_just_pressed("menu_back"):
		starting = true
		get_tree().change_scene_to_file(TITLE_SCENE)
		return
	if _is_exhibition():
		_handle_exhibition()
	else:
		if not confirmed[0] and Input.is_action_just_pressed("select_p1_hp"):
			_toggle_mode()
		for player_index in 2:
			_handle_player(player_index)
	if _selection_complete():
		starting = true
		var match_seed := int(Time.get_ticks_usec())
		GameState.start_match(
			selected_ids,
			match_seed,
			StageLibrary.stage_for_seed(match_seed),
			selected_mode,
			selected_cpu_difficulty
		)
		get_tree().change_scene_to_file(COMBAT_SCENE)
	queue_redraw()


func _handle_exhibition() -> void:
	if confirmed[0]:
		return
	if Input.is_action_just_pressed("select_p1_left"):
		_move_selection(0, -1)
	if Input.is_action_just_pressed("select_p1_right"):
		_move_selection(0, 1)
	if Input.is_action_just_pressed("select_p1_up"):
		_move_selection(1, -1)
	if Input.is_action_just_pressed("select_p1_down"):
		_move_selection(1, 1)
	if Input.is_action_just_pressed("select_p1_hp"):
		_cycle_cpu_difficulty(1)
	if Input.is_action_just_pressed("select_p1_lp"):
		confirmed[0] = true


func _selection_complete() -> bool:
	return confirmed[0] and (confirmed[1] or _is_exhibition())


func _handle_player(player_index: int) -> void:
	var prefix := "select_p%d_" % (player_index + 1)
	if Input.is_action_just_pressed(prefix + "lk"):
		confirmed[player_index] = false
	if confirmed[player_index]:
		return
	if Input.is_action_just_pressed(prefix + "left"):
		_move_selection(player_index, -1)
	if Input.is_action_just_pressed(prefix + "right"):
		_move_selection(player_index, 1)
	if Input.is_action_just_pressed(prefix + "up"):
		_move_selection(player_index, -2)
	if Input.is_action_just_pressed(prefix + "down"):
		_move_selection(player_index, 2)
	if Input.is_action_just_pressed(prefix + "lp"):
		confirmed[player_index] = true


func _move_selection(player_index: int, direction: int) -> void:
	var current := CharacterRoster.PLAYTEST_IDS.find(selected_ids[player_index])
	var next := posmod(current + direction, CharacterRoster.PLAYTEST_IDS.size())
	selected_ids[player_index] = CharacterRoster.PLAYTEST_IDS[next]


func _toggle_mode() -> void:
	selected_mode = (
		GameState.MatchMode.TRAINING
		if selected_mode == GameState.MatchMode.VERSUS
		else GameState.MatchMode.VERSUS
	)


func _cycle_cpu_difficulty(direction: int) -> void:
	selected_cpu_difficulty = posmod(
		selected_cpu_difficulty + direction,
		GameState.CpuDifficulty.HARD + 1
	)
	SessionSettings.set_cpu_difficulty(selected_cpu_difficulty)


func _is_exhibition() -> bool:
	return selected_mode == GameState.MatchMode.EXHIBITION


func _draw() -> void:
	MenuUi.background(self, false)
	# Selected fighters face off above a compact, shared roster strip.
	MenuUi.header(self, "MATCH SETUP", "Wrestler select")
	var mode := "EXHIBITION / CPU " + GameState.cpu_difficulty_name(selected_cpu_difficulty) if _is_exhibition() else _mode_name().to_upper() + " / " + InputHelp.character_mode_control()
	MenuUi.text(self, Vector2(224, 18), mode, 6.2, MenuUi.MUTED, 140, HORIZONTAL_ALIGNMENT_RIGHT, 600)
	for player in 2:
		var color := MenuUi.P1 if player == 0 else MenuUi.P2
		var x := 22.0 if player == 0 else 209.0
		var fighter := CharacterRoster.create(selected_ids[player])
		MenuUi.panel(self, Rect2(x, 47, 153, 119), Color("15293780") if player == 0 else Color("371c2480"), 11)
		MenuUi.rule(self, x, 47, 153, color)
		MenuUi.text(self, Vector2(x + 7, 58), "PLAYER 1" if player == 0 else ("CPU" if _is_exhibition() else "PLAYER 2"), 6.5, color, 100, HORIZONTAL_ALIGNMENT_LEFT, 600)
		_draw_portrait(selected_ids[player], Vector2(52 if player == 0 else 244, 48), 1.10, player == 1)
		MenuUi.panel(self, Rect2(x - 2, 145, 157, 19), Color("071018ee"), 4)
		MenuUi.headline(self, Vector2(x + 6, 159), fighter.display_name, 14, 143)
		var state := "READY" if confirmed[player] else "SELECT"
		if player == 1 and _is_exhibition():
			state = GameState.cpu_difficulty_name(selected_cpu_difficulty)
		MenuUi.text(self, Vector2(x + 80, 58), state, 6.3, MenuUi.TEXT if confirmed[player] else color, 65, HORIZONTAL_ALIGNMENT_RIGHT, 600)
	MenuUi.headline(self, Vector2(175, 106), "VS", 25, 37, MenuUi.ACCENT)
	MenuUi.text(self, Vector2(173, 119), "LOCAL", 5.7, MenuUi.MUTED, 39, HORIZONTAL_ALIGNMENT_CENTER, 600)

	for index in CharacterRoster.PLAYTEST_IDS.size():
		var id: int = CharacterRoster.PLAYTEST_IDS[index]
		var x := 22 + index * 86
		var first := selected_ids[0] == id
		var second := selected_ids[1] == id
		MenuUi.panel(self, Rect2(x, 175, 82, 25), MenuUi.SURFACE_RAISED if first or second else MenuUi.SURFACE, 3, MenuUi.TEXT if first or second else MenuUi.BORDER)
		if first:
			MenuUi.rule(self, x, 173, 40, MenuUi.P1)
		if second:
			MenuUi.rule(self, x + 42, 173, 40, MenuUi.P2)
		MenuUi.headline(self, Vector2(x + 5, 186), CharacterRoster.create(id).display_name, 8, 71)
		MenuUi.text(self, Vector2(x + 5, 196), ("P1" if first else "") + ("  CPU" if _is_exhibition() else "  P2") if second else ("P1" if first else "%02d" % (index + 1)), 5.8, MenuUi.TEXT if first or second else MenuUi.MUTED, 68, HORIZONTAL_ALIGNMENT_LEFT, 600)
	if _is_exhibition():
		MenuUi.footer(self, InputHelp.exhibition_selection())
	else:
		MenuUi.footer(self, "")
		MenuUi.text(self, Vector2(20, 217.5), "P1  %s" % InputHelp.character_selection(0), 6.4, MenuUi.MUTED, 166)
		MenuUi.text(self, Vector2(198, 217.5), "P2  %s" % InputHelp.character_selection(1), 6.4, MenuUi.MUTED, 166, HORIZONTAL_ALIGNMENT_RIGHT)


func _draw_portrait(character_id: int, origin: Vector2, zoom: float, mirrored: bool) -> void:
	var texture: Texture2D = CharacterSpriteLibrary.texture_for(character_id)
	if texture == null:
		return
	var frame := CharacterSpriteLibrary.frame_size(character_id)
	var reference := character_id in [CharacterRoster.Id.NATHAN_BLACK, CharacterRoster.Id.KEMPER]
	var crop_width := 96.0 if reference else 64.0
	var width := (76.0 if reference else 64.0) * zoom
	var region := Rect2((frame.x - crop_width) / 2.0, frame.y - 96.0, crop_width, 96.0)
	# Preserve the existing source cels and nearest-neighbor sprite presentation.
	if mirrored:
		draw_set_transform(MenuUi.point(origin.x + width, origin.y), 0.0, Vector2(-1, 1))
		draw_texture_rect_region(texture, MenuUi.rect(0, 0, width, 96 * zoom), region)
		draw_set_transform(Vector2.ZERO)
	else:
		draw_texture_rect_region(texture, MenuUi.rect(origin.x, origin.y, width, 96 * zoom), region)


func _mode_name() -> String:
	return "Training" if selected_mode == GameState.MatchMode.TRAINING else "Versus"
