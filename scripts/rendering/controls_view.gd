extends Control
const Profile = preload("res://scripts/simulation/input/binding_profile.gd")
const MenuUi = preload("res://scripts/rendering/menu_ui.gd")
var draft := Profile.new()
var player := 0
var waiting_action := ""
var waiting_kind := ""
var rows: Array = []
var status: Label
var dirty := false
var settings_path := InputBindings.SETTINGS_PATH
var discard_dialog: ConfirmationDialog

func _ready() -> void:
	MenuUi.enable_high_resolution(get_window())
	GameState.simulation_enabled = false
	draft.bindings = InputBindings.profile.bindings.duplicate(true)
	theme = MenuUi.create_theme()
	# Compact binding rows still need separation at the font's minimum height.
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var style := theme.get_stylebox(state, "Button")
		style.content_margin_top = 4
		style.content_margin_bottom = 4
	MenuUi.add_control_backdrop(self)
	var decoration := Node2D.new()
	decoration.draw.connect(_draw_decoration.bind(decoration))
	add_child(decoration)
	_label("INDIE FIGHTER / INPUT", Vector2(80, 56), Vector2(1376, 34), 24).add_theme_color_override("font_color", MenuUi.ACCENT)
	_label("COMBAT CONTROLS", Vector2(78, 102), Vector2(1376, 80), 66).add_theme_font_override("font", MenuUi.font(800))
	_label("Menus keep their default controls. Escape / Start always remain available.", Vector2(80, 188), Vector2(1376, 38), 24)
	var picker := OptionButton.new()
	picker.position = Vector2(80, 242)
	picker.size = Vector2(410, 55)
	picker.add_item("Player 1 / controller device 0")
	picker.add_item("Player 2 / controller device 1")
	picker.item_selected.connect(func(index: int): player = index; waiting_action = ""; _refresh())
	add_child(picker)
	_label("KEYBOARD / PHYSICAL KEY", Vector2(550, 242), Vector2(420, 50), 24)
	_label("CONTROLLER / FIGHTSTICK", Vector2(1020, 242), Vector2(436, 50), 24)
	for index in Profile.ACTIONS.size():
		var action: String = Profile.ACTIONS[index]
		var y := 324.0 + index * 46.0
		_label(Profile.LABELS[index].capitalize(), Vector2(80, y), Vector2(440, 40), 25)
		var keyboard := _button("", Vector2(550, y), Vector2(420, 40), func(): listen(action, "key"))
		var pad := _button("", Vector2(1020, y), Vector2(436, 40), func(): listen(action, "pad"))
		rows.append([keyboard, pad])
	status = _label("Changes are a draft until you save. Left stick remains available for movement.", Vector2(80, 858), Vector2(1000, 90), 23)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not InputBindings.load_warning.is_empty(): status.text = InputBindings.load_warning
	_button("Cancel capture", Vector2(1120, 870), Vector2(336, 55), cancel_capture)
	_button("Restore defaults (both players)", Vector2(80, 978), Vector2(466, 64), func():
		draft = Profile.new(); dirty = true; status.text = "Defaults restored to draft. Save to apply."; _refresh())
	var save := _button("Save & apply", Vector2(578, 978), Vector2(430, 64), save_changes)
	save.add_theme_stylebox_override("normal", MenuUi.control_box(MenuUi.ACCENT))
	save.add_theme_stylebox_override("hover", MenuUi.control_box(MenuUi.ACCENT.lightened(0.12)))
	save.add_theme_stylebox_override("pressed", MenuUi.control_box(MenuUi.ACCENT.darkened(0.1)))
	save.add_theme_stylebox_override("focus", MenuUi.control_box(Color.TRANSPARENT, MenuUi.TEXT))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		save.add_theme_color_override(state, MenuUi.BG)
	save.add_theme_font_override("font", MenuUi.font(600))
	_button("Back", Vector2(1040, 978), Vector2(416, 64), go_back)
	_label("Tab / arrows: focus    Enter / A: select    Esc: cancel capture / back    |    Remap on the selected player's controller",
		Vector2(80, 1090), Vector2(1376, 38), 21)
	discard_dialog = ConfirmationDialog.new()
	discard_dialog.dialog_text = "Discard unsaved combat-control changes?"
	discard_dialog.confirmed.connect(_leave)
	add_child(discard_dialog)
	_refresh()
	picker.grab_focus()
	print("CONTROLS READY")

func listen(action: String, kind: String) -> void:
	waiting_action = action
	waiting_kind = kind
	status.text = "Press a %s for P%d %s. Esc / Start cancels. Menu/system inputs remain reserved." % ["key" if kind == "key" else "button or trigger", player + 1, action.to_upper()]

func cancel_capture() -> void:
	waiting_action = ""
	status.text = "Capture cancelled. Draft unchanged."

func _input(event: InputEvent) -> void:
	if waiting_action.is_empty(): return
	if event is InputEventMouse: return
	get_viewport().set_input_as_handled()
	if (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE) \
			or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START):
		cancel_capture()
		return
	var code := -1
	if waiting_kind == "key" and event is InputEventKey and event.pressed and not event.echo:
		if event.ctrl_pressed or event.alt_pressed or event.meta_pressed or event.shift_pressed:
			status.text = "Use a single unmodified physical key. Escape cancels."
			return
		code = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	elif waiting_kind == "pad" and event is InputEventJoypadButton and event.pressed:
		if event.device != player:
			status.text = "Use controller device %d for P%d. Escape cancels." % [player, player + 1]
			return
		code = event.button_index
	elif waiting_kind == "pad" and event is InputEventJoypadMotion and event.device == player \
			and event.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT] and event.axis_value > 0.7:
		code = 100 + event.axis
	if code == -1: return
	var error := draft.assign(player, waiting_action, waiting_kind, code)
	if not error.is_empty():
		status.text = error
		return
	dirty = true
	waiting_action = ""
	status.text = "Draft updated. Save & apply when ready."
	_refresh()

func save_changes() -> void:
	waiting_action = ""
	var error := InputBindings.apply_profile(draft, true, settings_path)
	if error != OK:
		status.text = "Could not save (%s). Active controls are unchanged." % error_string(error)
		return
	dirty = false
	InputBindings.load_warning = ""
	status.text = "Saved. Combat prompts now use these bindings; menu controls are unchanged."

func go_back() -> void:
	waiting_action = ""
	if dirty:
		discard_dialog.popup_centered(Vector2i(720, 260))
	else:
		_leave()

func _leave() -> void:
	get_tree().change_scene_to_file("res://scenes/menus/Options.tscn")

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE and not discard_dialog.visible:
		get_viewport().set_input_as_handled()
		go_back()

func _unhandled_input(event: InputEvent) -> void:
	if waiting_action.is_empty() and not discard_dialog.visible and event is InputEventJoypadButton \
			and event.pressed and event.button_index == JOY_BUTTON_B:
		get_viewport().set_input_as_handled()
		go_back()

func _refresh() -> void:
	for index in rows.size():
		rows[index][0].text = draft.label(player, Profile.ACTIONS[index], "key")
		rows[index][1].text = draft.label(player, Profile.ACTIONS[index], "pad")

func _label(value: String, pos: Vector2, dimensions: Vector2, font_size: int) -> Label:
	var label := Label.new()
	label.text = value
	label.position = pos
	label.size = dimensions
	label.add_theme_font_size_override("font_size", font_size)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(label)
	return label

func _button(value: String, pos: Vector2, dimensions: Vector2, action: Callable) -> Button:
	var button := Button.new()
	button.text = value
	button.position = pos
	button.size = dimensions
	button.pressed.connect(func():
		waiting_action = ""
		action.call())
	add_child(button)
	return button


func _draw_decoration(canvas: Node2D) -> void:
	# Native controls use square-pixel screen coordinates.
	canvas.draw_line(Vector2(80, 307), Vector2(1456, 307), MenuUi.ACCENT, 4.0)
	for index in Profile.ACTIONS.size():
		if index % 2 == 0:
			canvas.draw_style_box(MenuUi.control_box(MenuUi.SURFACE), Rect2(64, 320 + index * 46, 1408, 44))
	canvas.draw_line(Vector2(80, 1065), Vector2(1456, 1065), MenuUi.ACCENT, 3.0)
