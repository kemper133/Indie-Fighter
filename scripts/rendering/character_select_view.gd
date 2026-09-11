extends Node2D
## Minimal local two-player roster selector. This is presentation/session flow,
## not simulation: variable-frame InputMap polling is safe because start_match()
## resets deterministic state before the combat scene begins.

const CharacterRoster = preload("res://scripts/simulation/combat/character_roster.gd")
const CharacterSpriteLibrary = preload("res://scripts/rendering/character_sprite_library.gd")
const StageLibrary = preload("res://scripts/rendering/stage_library.gd")
const COMBAT_SCENE := "res://scenes/Main.tscn"

var selected_ids: Array[int] = []
var confirmed: Array[bool] = [false, false]
var starting: bool = false
var selected_mode: int = GameState.MatchMode.VERSUS


func _ready() -> void:
	GameState.simulation_enabled = false
	selected_ids.assign(CharacterRoster.DEFAULT_MATCHUP)
	selected_mode = SessionSettings.pending_match_mode
	queue_redraw()


func _process(_delta: float) -> void:
	if starting:
		return
	if not confirmed[0] and Input.is_action_just_pressed("p1_hp"):
		_toggle_mode()
	for player_index in 2:
		_handle_player(player_index)
	if confirmed[0] and confirmed[1]:
		starting = true
		var match_seed := int(Time.get_ticks_usec())
		GameState.start_match(
			selected_ids,
			match_seed,
			StageLibrary.stage_for_seed(match_seed),
			selected_mode
		)
		get_tree().change_scene_to_file(COMBAT_SCENE)
	queue_redraw()


func _handle_player(player_index: int) -> void:
	var prefix := "p%d_" % (player_index + 1)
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


func _draw() -> void:
	draw_rect(Rect2(0, 0, 384, 224), Color("10131a"), true)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(0, 22), "SELECT YOUR WRESTLERS", HORIZONTAL_ALIGNMENT_CENTER, 384, 18, Color("f3e6a2"))
	var mode_name := "TRAINING" if selected_mode == GameState.MatchMode.TRAINING else "VERSUS"
	draw_string(font, Vector2(0, 35), "MODE: %s   P1 C CHANGES MODE" % mode_name, HORIZONTAL_ALIGNMENT_CENTER, 384, 8, Color("c3cad6"))

	for roster_index in CharacterRoster.PLAYTEST_IDS.size():
		var character_id: int = CharacterRoster.PLAYTEST_IDS[roster_index]
		var data := CharacterRoster.create(character_id)
		var column := roster_index % 2
		var row := roster_index / 2
		var rect := Rect2(18 + column * 182, 45 + row * 66, 166, 60)
		var selected_p1 := selected_ids[0] == character_id
		var selected_p2 := selected_ids[1] == character_id
		var fill := Color("242b38")
		if selected_p1 and selected_p2:
			fill = Color("754f83")
		elif selected_p1:
			fill = Color("285a8a")
		elif selected_p2:
			fill = Color("8a3934")
		draw_rect(rect, fill, true)
		draw_rect(rect, Color("8993a5"), false, 1.0)
		var portrait_texture: Texture2D = CharacterSpriteLibrary.texture_for(character_id)
		if portrait_texture != null:
			draw_texture_rect_region(
				portrait_texture,
				Rect2(rect.position + Vector2(67, 2), Vector2(32, 48)),
				CharacterSpriteLibrary.frame_region(0)
			)
		draw_string(font, rect.position + Vector2(0, 57), data.display_name, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 9, Color.WHITE)

	var p1 := CharacterRoster.create(selected_ids[0]).display_name
	var p2 := CharacterRoster.create(selected_ids[1]).display_name
	var p1_state := "READY" if confirmed[0] else "CHOOSE"
	var p2_state := "READY" if confirmed[1] else "CHOOSE"
	draw_string(font, Vector2(8, 191), "P1 %s: %s" % [p1_state, p1], HORIZONTAL_ALIGNMENT_LEFT, 180, 9, Color("5aaeff"))
	draw_string(font, Vector2(196, 191), "P2 %s: %s" % [p2_state, p2], HORIZONTAL_ALIGNMENT_RIGHT, 180, 9, Color("ff756c"))
	draw_string(font, Vector2(0, 207), "P1: ARROWS + Z READY    P2: WASD + U READY", HORIZONTAL_ALIGNMENT_CENTER, 384, 8, Color("c3cad6"))
	draw_string(font, Vector2(0, 217), "CANCEL: P1 V / P2 J   BOTH PLAYERS MUST BE READY", HORIZONTAL_ALIGNMENT_CENTER, 384, 7, Color("8993a5"))
