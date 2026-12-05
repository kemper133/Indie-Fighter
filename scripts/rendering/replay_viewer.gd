extends Control
## Verified QA capture browser; all playback is local presentation state.
const Model = preload("res://scripts/rendering/replay_viewer_model.gd")
const Canvas = preload("res://scripts/rendering/replay_canvas.gd")
const Stage = preload("res://scripts/rendering/replay_stage.gd")
const MenuUi = preload("res://scripts/rendering/menu_ui.gd")
var model := Model.new()
var canvas: Canvas
var preview_viewport: SubViewport
var frame_slider: HSlider
var status: Label
var timeline: Label
var details: Label
var input_history: Label
var filename: Label
var play_button: Button
var dialog: FileDialog
static var launch_path_consumed := false

func _ready() -> void:
	MenuUi.enable_high_resolution(get_window())
	GameState.simulation_enabled = false
	theme = MenuUi.create_theme()
	MenuUi.add_control_backdrop(self)
	_label("Replay viewer", Vector2(48, 30), Vector2(1000, 55), 38)
	status = _label("Open an .ifr capture. Inputs and every stored frame are checked before playback.",
		Vector2(48, 92), Vector2(1440, 42), 22)
	preview_viewport = SubViewport.new()
	preview_viewport.size = Vector2i(384, 224)
	preview_viewport.disable_3d = true
	preview_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	preview_viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(preview_viewport)
	var stage := Stage.new()
	stage.model = model
	preview_viewport.add_child(stage)
	canvas = Canvas.new()
	canvas.model = model
	preview_viewport.add_child(canvas)
	var preview := TextureRect.new()
	preview.position = Vector2(48, 160)
	preview.size = Vector2(960, 720)
	preview.texture = preview_viewport.get_texture()
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(preview)
	_button("Open capture...", Vector2(1040, 160), Vector2(448, 60), _open_dialog)
	var boxes := CheckButton.new()
	boxes.text = "Show hit / hurt boxes"
	boxes.position = Vector2(1040, 236)
	boxes.size = Vector2(448, 52)
	boxes.focus_mode = Control.FOCUS_NONE
	boxes.toggled.connect(func(value: bool): canvas.show_boxes = value)
	add_child(boxes)
	details = _label("No capture loaded.\n\nRecord a match with --record-qa,\nthen press F12 to save its recent\ninputs and state.",
		Vector2(1040, 308), Vector2(448, 310), 22)
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label("RECENT INPUTS  /  numpad directions", Vector2(1040, 642), Vector2(448, 40), 22)
	input_history = _label("5 = neutral; T = taunt", Vector2(1040, 695), Vector2(448, 180), 18)
	input_history.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	filename = _label("No file selected", Vector2(48, 895), Vector2(1440, 36), 21)
	filename.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	timeline = _label("Frame 0 / 0", Vector2(1040, 944), Vector2(448, 46), 23)
	frame_slider = HSlider.new()
	frame_slider.position = Vector2(48, 952)
	frame_slider.size = Vector2(960, 35)
	frame_slider.min_value = 0
	frame_slider.step = 1
	frame_slider.focus_mode = Control.FOCUS_NONE
	frame_slider.value_changed.connect(func(value: float):
		model.playing = false
		model.seek(int(value))
		_refresh())
	add_child(frame_slider)
	_button("< Frame", Vector2(48, 1008), Vector2(175, 60), func(): model.step(-1))
	play_button = _button("Play", Vector2(237, 1008), Vector2(175, 60), model.toggle_play)
	_button("Frame >", Vector2(426, 1008), Vector2(175, 60), func(): model.step(1))
	_button("First frame", Vector2(615, 1008), Vector2(220, 60), func(): model.step(-model.frame_count()))
	var speeds := OptionButton.new()
	speeds.position = Vector2(855, 1008)
	speeds.size = Vector2(153, 60)
	speeds.focus_mode = Control.FOCUS_NONE
	for label in ["0.1x", "0.25x", "0.5x", "1x"]:
		speeds.add_item(label)
	speeds.select(1)
	speeds.item_selected.connect(func(index: int): model.speed = [0.1, 0.25, 0.5, 1.0][index])
	add_child(speeds)
	_button("Back to title", Vector2(1040, 1008), Vector2(448, 60), _back)
	_label("Space: play / pause    Left / Right: step    Home / End: first / last    Esc: title    |    No live match is running",
		Vector2(48, 1090), Vector2(1440, 38), 21)
	dialog = FileDialog.new()
	dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.display_mode = FileDialog.DISPLAY_LIST
	dialog.filters = PackedStringArray(["*.ifr ; Indie Fighter QA replay"])
	dialog.title = "Open a saved QA replay"
	var captures := ProjectSettings.globalize_path("user://qa-captures")
	dialog.current_dir = captures if DirAccess.dir_exists_absolute(captures) else ProjectSettings.globalize_path("user://")
	dialog.file_selected.connect(load_capture)
	add_child(dialog)
	_refresh()
	var args := OS.get_cmdline_user_args()
	if not launch_path_consumed and "--replay-file" in args:
		launch_path_consumed = true
		var index := args.find("--replay-file")
		if index + 1 < args.size():
			load_capture(args[index + 1])
	print("REPLAY VIEWER READY")

func load_capture(path: String) -> void:
	var result := model.load_path(path)
	status.text = result.message
	status.modulate = Color("9ce3b0") if result.ok else Color("ffb1a8")
	if result.ok:
		filename.text = "%s  |  captured in v%s" % [path, model.replay.record.version]
		filename.tooltip_text = path
		print("REPLAY VIEWER VERIFIED: %d frames" % result.frames)
	_refresh()

func _open_dialog() -> void:
	model.playing = false
	dialog.popup_centered(Vector2i(1120, 800))

func _process(delta: float) -> void:
	model.advance(delta)
	_refresh()

func _refresh() -> void:
	if frame_slider == null:
		return
	frame_slider.set_block_signals(true)
	frame_slider.max_value = maxi(1, model.frame_count())
	frame_slider.set_value_no_signal(model.index)
	frame_slider.set_block_signals(false)
	frame_slider.editable = model.frame_count() > 0
	play_button.disabled = model.frame_count() == 0
	play_button.text = "Pause" if model.playing else "Play"
	if model.snapshot.is_empty():
		return
	var state := model.snapshot
	timeline.text = "Frame %d / %d  (game %d)" % [model.index, model.frame_count(), state.frame]
	details.text = "Round %d | %s | %ds | Hitstop %d" % [state.round_number,
		GameState.RoundPhase.keys()[state.round_phase], (state.round_timer + 59) / 60, state.hitstop]
	for player in 2:
		var p := model.players[player]
		var move := model.data[player].get_move(p.active_attack_key)
		details.text += "\n\nP%d  %s\nHP %d  |  Meter %d  |  %s\n%s (%df)" % [player + 1,
			model.data[player].display_name, p.health, p.meter, "right" if p.facing_right else "left",
			move.move_name if move != null and p.state_id == CharacterStateId.Id.ATTACK else CharacterStateId.Id.keys()[p.state_id], p.state_frame]
	input_history.text = ""
	for index in range(maxi(0, model.index - 2), model.index + 1):
		input_history.text += "%s%d: %s\n" % ["> " if index == model.index else "  ", index, model.inputs_at(index).replace("   |   ", "\n        ")]
	input_history.tooltip_text = input_history.text

func _back() -> void:
	get_tree().change_scene_to_file("res://scenes/menus/Title.tscn")

func _unhandled_key_input(event: InputEvent) -> void:
	if dialog.visible or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode not in [KEY_SPACE, KEY_LEFT, KEY_RIGHT, KEY_HOME, KEY_END, KEY_ESCAPE]:
		return
	# Scene replacement detaches this Control immediately; consume first.
	get_viewport().set_input_as_handled()
	match event.keycode:
		KEY_SPACE: model.toggle_play()
		KEY_LEFT: model.step(-1)
		KEY_RIGHT: model.step(1)
		KEY_HOME: model.step(-model.frame_count())
		KEY_END: model.step(model.frame_count())
		KEY_ESCAPE: _back()
		_: return

func _label(value: String, origin: Vector2, dimensions: Vector2, font_size: int) -> Label:
	var label := Label.new()
	label.text = value
	label.position = origin
	label.size = dimensions
	label.add_theme_font_size_override("font_size", font_size)
	if font_size >= 38:
		label.add_theme_font_override("font", MenuUi.font(800))
	add_child(label)
	return label

func _button(value: String, origin: Vector2, dimensions: Vector2, action: Callable) -> Button:
	var button := Button.new()
	button.text = value
	button.position = origin
	button.size = dimensions
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	add_child(button)
	return button
