class_name PauseOverlay
extends Node2D
## Presentation/session pause. We stop SimClock through simulation_enabled;
## no pause bit enters rollback state and no gameplay runs while this is open.

const CHARACTER_SELECT_SCENE := "res://scenes/menus/CharacterSelect.tscn"
const TITLE_SCENE := "res://scenes/menus/Title.tscn"
const ITEMS := ["RESUME", "RESTART MATCH", "CHARACTER SELECT", "TITLE SCREEN"]

var is_open: bool = false
var selected_index: int = 0
var transitioning: bool = false


func _process(_delta: float) -> void:
	if transitioning:
		return
	if not is_open:
		if GameState.round_phase != GameState.RoundPhase.MATCH_OVER \
				and Input.is_action_just_pressed("playtest_pause"):
			open_pause()
		return
	if Input.is_action_just_pressed("playtest_pause") \
			or Input.is_action_just_pressed("p1_lk") \
			or Input.is_action_just_pressed("p2_lk"):
		close_pause()
		return
	if Input.is_action_just_pressed("p1_up") or Input.is_action_just_pressed("p2_up"):
		selected_index = posmod(selected_index - 1, ITEMS.size())
	if Input.is_action_just_pressed("p1_down") or Input.is_action_just_pressed("p2_down"):
		selected_index = posmod(selected_index + 1, ITEMS.size())
	if Input.is_action_just_pressed("p1_lp") or Input.is_action_just_pressed("p2_lp"):
		activate_selection()
	queue_redraw()


func open_pause() -> void:
	is_open = true
	selected_index = 0
	GameState.simulation_enabled = false
	queue_redraw()


func close_pause() -> void:
	is_open = false
	GameState.simulation_enabled = true
	queue_redraw()


func activate_selection() -> void:
	match selected_index:
		0:
			close_pause()
		1:
			var ids := [GameState.players[0].character_id, GameState.players[1].character_id]
			GameState.start_match(ids, int(Time.get_ticks_usec()), GameState.stage_id, GameState.match_mode)
			is_open = false
		2:
			_leave_for(CHARACTER_SELECT_SCENE)
		3:
			_leave_for(TITLE_SCENE)


func _leave_for(scene_path: String) -> void:
	transitioning = true
	is_open = false
	GameState.simulation_enabled = false
	get_tree().change_scene_to_file(scene_path)


func _draw() -> void:
	if not is_open:
		return
	draw_rect(Rect2(0, 0, 384, 224), Color(0.02, 0.02, 0.04, 0.82), true)
	draw_rect(Rect2(88, 44, 208, 136), Color("171722"), true)
	draw_rect(Rect2(88, 44, 208, 136), Color("d8c98f"), false, 2)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(0, 69), "PAUSED", HORIZONTAL_ALIGNMENT_CENTER, 384, 18, Color("fff0b0"))
	for item_index in ITEMS.size():
		var y := 96.0 + item_index * 19.0
		var selected := item_index == selected_index
		if selected:
			draw_rect(Rect2(108, y - 12, 168, 16), Color("713b55"), true)
		draw_string(font, Vector2(0, y), ("> " if selected else "  ") + ITEMS[item_index], HORIZONTAL_ALIGNMENT_CENTER, 384, 10, Color("fff0b0") if selected else Color.WHITE)
	draw_string(font, Vector2(0, 171), "LP SELECT   LK/ESC BACK", HORIZONTAL_ALIGNMENT_CENTER, 384, 8, Color("8f99ad"))
