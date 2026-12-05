extends Control
## Standalone, mouse-friendly developer tool. No simulation stepping or inputs.
const Model = preload("res://scripts/rendering/animation_review_model.gd")
const Canvas = preload("res://scripts/rendering/animation_review_canvas.gd")
const MenuUi = preload("res://scripts/rendering/menu_ui.gd")
const Roster = preload("res://scripts/simulation/combat/character_roster.gd")
var model := Model.new()
var canvas: Canvas
var fighter_picker: OptionButton
var move_picker: OptionButton
var opponent_picker: OptionButton
var paired_toggle: CheckButton
var frame_slider: HSlider
var status: Label
var details: Label
var play_button: Button
var facing_button: Button

func _ready() -> void:
	MenuUi.enable_high_resolution(get_window())
	GameState.simulation_enabled = false
	theme = MenuUi.create_theme()
	MenuUi.add_control_backdrop(self)
	_label("Animation review", Vector2(48, 30), Vector2(1400, 55), 38)
	_label("Developer pose viewer  /  gameplay and hit detection are not running", Vector2(48, 90), Vector2(1440, 40))
	var viewport := SubViewport.new()
	viewport.size = Vector2i(384, 224)
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(viewport)
	canvas = Canvas.new()
	canvas.model = model
	viewport.add_child(canvas)
	var preview := TextureRect.new()
	preview.position = Vector2(48, 160)
	preview.size = Vector2(960, 720)
	preview.texture = viewport.get_texture()
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(preview)
	_label("FIGHTER", Vector2(1040, 150), Vector2(440, 40))
	fighter_picker = _picker(Vector2(1040, 200))
	for id in Roster.PLAYTEST_IDS:
		fighter_picker.add_item(Roster.create(id).display_name)
	fighter_picker.item_selected.connect(func(index: int):
		model.select_fighter(Roster.PLAYTEST_IDS[index])
		_rebuild_moves())
	_label("MOVE", Vector2(1040, 275), Vector2(440, 40))
	move_picker = _picker(Vector2(1040, 325))
	move_picker.item_selected.connect(func(index: int):
		model.select_move(index)
		_refresh())
	_label("PAIRED SPECIAL OPPONENT", Vector2(1040, 400), Vector2(440, 40))
	opponent_picker = _picker(Vector2(1040, 450))
	for id in Roster.PLAYTEST_IDS:
		opponent_picker.add_item(Roster.create(id).display_name)
	opponent_picker.select(1)
	opponent_picker.item_selected.connect(func(index: int):
		model.opponent = Roster.create(Roster.PLAYTEST_IDS[index]))
	paired_toggle = CheckButton.new()
	paired_toggle.text = "Connected sequence preview"
	paired_toggle.position = Vector2(1040, 525)
	paired_toggle.size = Vector2(448, 55)
	paired_toggle.button_pressed = true
	paired_toggle.focus_mode = Control.FOCUS_NONE
	paired_toggle.toggled.connect(func(value: bool): model.connected = value)
	add_child(paired_toggle)
	var boxes := CheckButton.new()
	boxes.text = "Attacker hit / hurt boxes"
	boxes.position = Vector2(1040, 590)
	boxes.size = Vector2(448, 55)
	boxes.focus_mode = Control.FOCUS_NONE
	boxes.toggled.connect(func(value: bool): canvas.show_boxes = value)
	add_child(boxes)
	details = _label("", Vector2(1040, 675), Vector2(448, 205))
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status = _label("", Vector2(48, 895), Vector2(1400, 40))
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
	_button("< Frame", Vector2(48, 1008), Vector2(175, 60), func(): _step(-1))
	play_button = _button("Play", Vector2(237, 1008), Vector2(175, 60), _toggle_play)
	_button("Frame >", Vector2(426, 1008), Vector2(175, 60), func(): _step(1))
	facing_button = _button("Facing right", Vector2(615, 1008), Vector2(220, 60), _flip)
	var speeds := _picker(Vector2(855, 1008), Vector2(153, 60))
	for label in ["0.1x", "0.25x", "0.5x", "1x"]:
		speeds.add_item(label)
	speeds.select(1)
	speeds.item_selected.connect(func(index: int): model.speed = [0.1, 0.25, 0.5, 1.0][index])
	_button("Back to title", Vector2(1040, 1008), Vector2(448, 60), _back)
	_label("Space: play / pause    Left / Right: step    F: flip    Home: first frame    Esc: title",
		Vector2(48, 1090), Vector2(1440, 38), 23)
	_rebuild_moves()
	print("ANIMATION REVIEW READY")

func _process(delta: float) -> void:
	model.advance(delta)
	_refresh()

func _refresh() -> void:
	if frame_slider == null:
		return
	frame_slider.set_block_signals(true)
	frame_slider.max_value = model.total_frames() - 1
	frame_slider.set_value_no_signal(model.frame)
	frame_slider.set_block_signals(false)
	play_button.text = "Pause" if model.playing else "Play"
	facing_button.text = "Facing right" if model.facing_right else "Facing left"
	paired_toggle.disabled = not model.can_pair()
	opponent_picker.disabled = not model.can_pair()
	status.text = "%s   |   Frame %d / %d   |   Cel %d / 4   |   %s" % [
		model.move_label(model.move_index), model.frame + 1, model.total_frames(),
		canvas._animation_frame(model.make_player(), model.data) % 4 + 1, model.phase()]
	var attack := model.attack()
	details.text = "384 x 224 source\n4:3 presentation; fixed sprite scale."
	if attack != null:
		details.text = "Startup %d / Active %d / Recovery %d\n\n" % [
			attack.startup_frames, attack.active_frames, attack.recovery_frames]
		if model.can_pair() and model.connected:
			details.text += "Forced paired poses, including startup. Not proof of a successful hit."
		elif model.move_key() >= CharacterData.AIR_NORMAL_KEY_BASE:
			details.text += "Air pose held at fixed height; jump trajectory is not simulated."
		else:
			details.text += "Solo animation. Boxes show authored attacker geometry only."

func _rebuild_moves() -> void:
	move_picker.clear()
	for index in model.move_keys.size():
		move_picker.add_item(model.move_label(index))
	move_picker.select(model.move_index)
	_refresh()

func _toggle_play() -> void:
	model.playing = not model.playing
	_refresh()

func _step(direction: int) -> void:
	model.step(direction)
	_refresh()

func _flip() -> void:
	model.facing_right = not model.facing_right
	_refresh()

func _back() -> void:
	get_tree().change_scene_to_file("res://scenes/menus/Title.tscn")

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode not in [KEY_SPACE, KEY_LEFT, KEY_RIGHT, KEY_F, KEY_HOME, KEY_ESCAPE]:
		return
	get_viewport().set_input_as_handled()
	match event.keycode:
		KEY_SPACE: _toggle_play()
		KEY_LEFT: _step(-1)
		KEY_RIGHT: _step(1)
		KEY_F: _flip()
		KEY_HOME:
			model.playing = false
			model.seek(0)
		KEY_ESCAPE: _back()
		_: return

func _label(value: String, origin: Vector2, dimensions: Vector2, font_size: int = 24) -> Label:
	var label := Label.new()
	label.text = value
	label.position = origin
	label.size = dimensions
	label.add_theme_font_size_override("font_size", font_size)
	if font_size >= 38:
		label.add_theme_font_override("font", MenuUi.font(800))
	add_child(label)
	return label

func _picker(origin: Vector2, dimensions: Vector2 = Vector2(448, 60)) -> OptionButton:
	var picker := OptionButton.new()
	picker.position = origin
	picker.size = dimensions
	picker.fit_to_longest_item = false
	picker.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	picker.focus_mode = Control.FOCUS_NONE
	add_child(picker)
	return picker

func _button(value: String, origin: Vector2, dimensions: Vector2, action: Callable) -> Button:
	var button := Button.new()
	button.text = value
	button.position = origin
	button.size = dimensions
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	add_child(button)
	return button
