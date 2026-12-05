extends Node2D
const Tools = preload("res://scripts/simulation/input/training_tools.gd")
const MenuUi = preload("res://scripts/rendering/menu_ui.gd")

func _process(_delta: float) -> void:
	visible = GameState.is_training()
	queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if not GameState.is_training() or not GameState.simulation_enabled \
			or not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_F2: Tools.cycle_dummy(1)
		KEY_F3: Tools.cycle_position(1)
		KEY_F4: Tools.request_reset()
		_: return
	get_viewport().set_input_as_handled()

func _draw() -> void:
	if not GameState.is_training():
		return
	draw_rect(MenuUi.rect(4, 49, 376, 29), Color(0.02, 0.03, 0.07, 0.85))
	var font := ThemeDB.fallback_font
	draw_string(font, MenuUi.point(10, 60), "F2 DUMMY: %s    |    F3 RESET: %s" % [Tools.DUMMY_NAMES[Tools.dummy], Tools.POSITION_NAMES[Tools.position_index]], HORIZONTAL_ALIGNMENT_LEFT, MenuUi.px(364), 26, Color("f5c85b"))
	draw_string(font, MenuUi.point(10, 73), "F4 RESET NOW    |    CONTROLLER: PAUSE MENU > TRAINING OPTIONS", HORIZONTAL_ALIGNMENT_LEFT, MenuUi.px(364), 22, Color("edf2fb"))
