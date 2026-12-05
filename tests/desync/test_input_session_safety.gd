extends RefCounted
const Pause = preload("res://scripts/rendering/pause_overlay.gd")
const Recorder = preload("res://scripts/autoload/qa_diagnostics.gd")
const Replay = preload("res://scripts/diagnostics/replay_record.gd")

func run_all() -> void:
	test_synthetic_controller_buttons_are_player_isolated()
	test_synthetic_stick_deadzone_and_opposite_directions()
	test_controller_disconnect_and_focus_pause()
	test_diagnostic_recorder_is_bounded_and_read_only()

func button(device: int, index: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.device = device
	event.button_index = index
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func axis(device: int, index: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = device
	event.axis = index
	event.axis_value = value
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func test_synthetic_controller_buttons_are_player_isolated() -> void:
	var map := {JOY_BUTTON_X: InputConfig.Btn.LP, JOY_BUTTON_Y: InputConfig.Btn.MP,
		JOY_BUTTON_RIGHT_SHOULDER: InputConfig.Btn.HP, JOY_BUTTON_A: InputConfig.Btn.LK,
		JOY_BUTTON_B: InputConfig.Btn.MK, JOY_BUTTON_LEFT_SHOULDER: InputConfig.Btn.HK,
		JOY_BUTTON_BACK: InputConfig.Btn.TAUNT}
	for device in 2:
		for key: int in map:
			button(device, key, true)
			assert(InputConfig.capture(device).buttons == map[key])
			assert(InputConfig.capture(1 - device).buttons == 0)
			button(device, key, false)
			assert(InputConfig.capture(device).buttons == 0)
	print("test_synthetic_controller_buttons_are_player_isolated: PASS")

func test_synthetic_stick_deadzone_and_opposite_directions() -> void:
	for device in 2:
		axis(device, JOY_AXIS_LEFT_X, 0.3)
		assert(InputConfig.capture(device).dir == 5)
		axis(device, JOY_AXIS_LEFT_X, 0.8)
		assert(InputConfig.capture(device).dir == 6)
		assert(InputConfig.capture(1 - device).dir == 5)
		axis(device, JOY_AXIS_LEFT_X, -0.8)
		axis(device, JOY_AXIS_LEFT_Y, 0.8)
		assert(InputConfig.capture(device).dir == 1)
		axis(device, JOY_AXIS_LEFT_X, 0.0)
		axis(device, JOY_AXIS_LEFT_Y, 0.0)
		button(device, JOY_BUTTON_DPAD_LEFT, true)
		button(device, JOY_BUTTON_DPAD_RIGHT, true)
		assert(InputConfig.capture(device).dir == 5)
		button(device, JOY_BUTTON_DPAD_LEFT, false)
		button(device, JOY_BUTTON_DPAD_RIGHT, false)
	print("test_synthetic_stick_deadzone_and_opposite_directions: PASS")

func test_controller_disconnect_and_focus_pause() -> void:
	var pause := Pause.new()
	for mode in [GameState.MatchMode.VERSUS, GameState.MatchMode.EXHIBITION,
		GameState.MatchMode.TRAINING, GameState.MatchMode.DEV_TEST, GameState.MatchMode.DEMO]:
		GameState.start_match([0, 2], 9, 0, mode)
		pause.is_open = false
		pause._on_joy_connection_changed(0, true)
		assert(GameState.simulation_enabled)
		pause._on_joy_connection_changed(7, false)
		assert(GameState.simulation_enabled)
		pause._on_joy_connection_changed(1, false)
		assert(pause.is_open == (mode in [GameState.MatchMode.VERSUS, GameState.MatchMode.TRAINING]))
		pause.close_pause()
		pause._on_joy_connection_changed(0, false)
		assert(pause.is_open == (mode != GameState.MatchMode.DEMO))
		pause.close_pause()
		pause._on_focus_exited()
		assert(pause.is_open == (mode != GameState.MatchMode.DEMO))
		pause.close_pause()
	GameState.simulation_enabled = false
	pause.free()
	print("test_controller_disconnect_and_focus_pause: PASS")

func test_diagnostic_recorder_is_bounded_and_read_only() -> void:
	GameState.reset(941, [10, 11])
	var recorder := Recorder.new()
	recorder.enabled = true
	for tick in 650:
		var before := GameState.state_hash()
		recorder.before_tick()
		assert(GameState.state_hash() == before)
		var inputs: Array[InputFrame] = [InputFrame.new(), InputFrame.new()]
		Replay.advance(inputs)
		before = GameState.state_hash()
		recorder.after_tick(inputs)
		assert(GameState.state_hash() == before)
	assert(recorder.current.record.frames.size() == 50)
	assert(recorder.previous.record.frames.size() == Recorder.CHUNK_FRAMES)
	assert(recorder.current.verify().ok and recorder.previous.verify().ok)
	GameState.reset(12, [11, 10])
	recorder.before_tick()
	assert(recorder.current.record.frames.is_empty())
	assert(recorder.current.record.initial.players[0].character_id == 11)
	recorder.free()
	print("test_diagnostic_recorder_is_bounded_and_read_only: PASS")
