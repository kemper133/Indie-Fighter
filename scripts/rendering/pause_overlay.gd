class_name PauseOverlay
extends Node2D
## Presentation/session pause. We stop SimClock through simulation_enabled;
## no pause bit enters rollback state and no gameplay runs while this is open.

const CHARACTER_SELECT_SCENE := "res://scenes/menus/CharacterSelect.tscn"
const TITLE_SCENE := "res://scenes/menus/Title.tscn"
const ITEMS := ["RESUME", "COMMAND LIST", "RESTART MATCH", "CHARACTER SELECT", "TITLE SCREEN"]
const MenuUi = preload("res://scripts/rendering/menu_ui.gd")
const InputHelp = preload("res://scripts/rendering/input_help.gd")
const CommandListOverlay = preload("res://scripts/rendering/command_list_overlay.gd")
const TrainingTools = preload("res://scripts/simulation/input/training_tools.gd")

var is_open: bool = false
var selected_index: int = 0
var transitioning: bool = false
var command_list_open: bool = false
var command_list: CommandListOverlay
var pause_reason := "OFFLINE BOUT SUSPENDED"

func items() -> Array:
	if not GameState.is_training():
		return ITEMS
	return ITEMS + ["DUMMY: " + TrainingTools.DUMMY_NAMES[TrainingTools.dummy],
		"RESET: " + TrainingTools.POSITION_NAMES[TrainingTools.position_index], "RESET & RESUME"]


func _ready() -> void:
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	get_window().focus_exited.connect(_on_focus_exited)
	command_list = CommandListOverlay.new()
	command_list.visible = false
	command_list.z_index = 100
	add_child(command_list)


func _process(_delta: float) -> void:
	if GameState.is_demo():
		return
	if transitioning:
		return
	if not is_open:
		if GameState.round_phase != GameState.RoundPhase.MATCH_OVER \
				and Input.is_action_just_pressed("playtest_pause"):
			open_pause()
		return
	if command_list_open:
		if Input.is_action_just_pressed("menu_left"):
			command_list.change_page(-1)
		if Input.is_action_just_pressed("menu_right"):
			command_list.change_page(1)
		if Input.is_action_just_pressed("menu_back"):
			close_command_list()
		elif Input.is_action_just_pressed("playtest_pause"):
			close_command_list()
			close_pause()
		return
	if Input.is_action_just_pressed("playtest_pause"):
		close_pause()
		return
	if Input.is_action_just_pressed("menu_up"):
		selected_index = posmod(selected_index - 1, items().size())
	if Input.is_action_just_pressed("menu_down"):
		selected_index = posmod(selected_index + 1, items().size())
	if GameState.is_training() and selected_index in [5, 6]:
		var direction := int(Input.is_action_just_pressed("menu_right")) - int(Input.is_action_just_pressed("menu_left"))
		if selected_index == 5:
			TrainingTools.cycle_dummy(direction)
		else:
			TrainingTools.cycle_position(direction)
	if Input.is_action_just_pressed("menu_accept"):
		activate_selection()
	queue_redraw()


func open_pause() -> void:
	pause_reason = "OFFLINE BOUT SUSPENDED"
	is_open = true
	selected_index = 0
	GameState.simulation_enabled = false
	queue_redraw()


func _on_joy_connection_changed(device: int, connected: bool) -> void:
	if connected or device not in [0, 1] or GameState.is_demo():
		return
	if device == 1 and (GameState.is_exhibition() or GameState.is_dev_test()):
		return
	if device == 1 and GameState.is_training() and TrainingTools.dummy != TrainingTools.Dummy.HUMAN:
		return
	_safety_pause("P%d CONTROLLER DISCONNECTED" % (device + 1))


func _on_focus_exited() -> void:
	if not GameState.is_demo():
		_safety_pause("WINDOW LOST FOCUS")


func _safety_pause(reason: String) -> void:
	if transitioning or not GameState.simulation_enabled \
			or GameState.round_phase == GameState.RoundPhase.MATCH_OVER:
		return
	open_pause()
	pause_reason = reason


func close_pause() -> void:
	close_command_list()
	is_open = false
	InputBindings.suppress_held_combat_buttons()
	GameState.simulation_enabled = true
	queue_redraw()


func activate_selection() -> void:
	match selected_index:
		0:
			close_pause()
		1:
			open_command_list()
		2:
			var ids := [GameState.players[0].character_id, GameState.players[1].character_id]
			GameState.start_match(
				ids,
				int(Time.get_ticks_usec()),
				GameState.stage_id,
				GameState.match_mode,
				GameState.cpu_difficulty
			)
			close_pause()
		3:
			_leave_for(CHARACTER_SELECT_SCENE)
		4:
			_leave_for(TITLE_SCENE)
		5:
			if GameState.is_training(): TrainingTools.cycle_dummy(1)
		6:
			if GameState.is_training(): TrainingTools.cycle_position(1)
		7:
			if GameState.is_training():
				TrainingTools.request_reset()
				close_pause()


func open_command_list() -> void:
	command_list_open = true
	command_list.configure(
		[GameState.players[0].character_id, GameState.players[1].character_id],
		[0, 1],
		"CURRENT MATCH"
	)


func close_command_list() -> void:
	command_list_open = false
	if command_list != null:
		command_list.visible = false


func _leave_for(scene_path: String) -> void:
	transitioning = true
	is_open = false
	close_command_list()
	GameState.simulation_enabled = false
	get_tree().change_scene_to_file(scene_path)


func _draw() -> void:
	if not is_open:
		return
	draw_rect(MenuUi.rect(0, 0, 384, 224), Color(0.015, 0.025, 0.04, 0.62), true)
	var training := GameState.is_training()
	var top := 31.0 if training else 43.0
	var row_height := 13.0 if training else 15.0
	var labels := items()
	var bottom := top + 30 + labels.size() * row_height
	MenuUi.panel(self, Rect2(82, top, 224, bottom - top + 3), Color("081019ed"), 0)
	MenuUi.rule(self, 77, top, 234, MenuUi.ACCENT)
	MenuUi.headline(self, Vector2(96, top + 19), "PAUSE / TRAINING" if training else "MATCH PAUSED", 17, 192)
	MenuUi.rule(self, 82, top + 26, 224, MenuUi.BORDER)
	for item_index in labels.size():
		var y := top + 29 + item_index * row_height
		var selected := item_index == selected_index
		if selected:
			MenuUi.panel(self, Rect2(72, y - 1, 244, row_height), MenuUi.ACCENT, 5)
		MenuUi.headline(self, Vector2(97, y + row_height * 0.69), String(labels[item_index]), 8.5 if training else 10, 188, MenuUi.TEXT if selected else MenuUi.MUTED)
		if selected:
			MenuUi.text(self, Vector2(283, y + row_height * 0.67), "< >" if training and item_index in [5, 6] else ">", 8, MenuUi.TEXT, 17, HORIZONTAL_ALIGNMENT_RIGHT)
	MenuUi.rule(self, 77, bottom + 3, 234, MenuUi.ACCENT)
	draw_rect(MenuUi.rect(0, 191, 384, 16), Color("081019ed"))
	MenuUi.text(self, Vector2(20, 202), pause_reason, 6.5, MenuUi.MUTED, 344)
	MenuUi.footer(self, InputHelp.pause_navigation())
