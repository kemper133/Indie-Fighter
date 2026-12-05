extends RefCounted
const Tools = preload("res://scripts/simulation/input/training_tools.gd")
const Profile = preload("res://scripts/simulation/input/binding_profile.gd")
const Replay = preload("res://scripts/diagnostics/replay_record.gd")
const Roster = preload("res://scripts/simulation/combat/character_roster.gd")
const Help = preload("res://scripts/rendering/input_help.gd")
const OUTPUT := "res://outputs/training-controls"

func run_all() -> void:
	DirAccess.make_dir_recursive_absolute(OUTPUT)
	test_training_dummy_matrix_is_recorded_and_replayable()
	test_training_position_resets_are_encoded_in_inputs()
	test_training_reset_request_releases_held_combo()
	test_binding_validation_rejects_conflicts_and_reserved_inputs()
	test_binding_disk_roundtrip_and_malformed_profiles()
	test_remapped_events_and_fixed_menu_recovery()
	test_every_remappable_action_routes_to_the_correct_player()
	test_training_dummy_disconnect_safety()
	test_malformed_preferences_fall_back_without_user_file_changes()
	test_resume_does_not_leak_menu_accept_into_combat()
	test_menu_boundary_filters_both_players_and_replays()
	test_release_repress_between_captures_is_not_swallowed()
	Tools.reset_session()

func test_training_dummy_matrix_is_recorded_and_replayable() -> void:
	var count := 0
	for id in Roster.PLAYTEST_IDS:
		for opponent in Roster.PLAYTEST_IDS:
			for facing in [true, false]:
				for mode in Tools.DUMMY_NAMES.size():
					GameState.reset(109, [id, opponent], 4, GameState.MatchMode.TRAINING)
					GameState.players[0].pos_x = Fx.from_int(160 if facing else 224)
					GameState.players[1].pos_x = GameState.players[0].pos_x + Fx.from_int(34 if facing else -34)
					CharacterStateMachine.update_facing(GameState.players)
					Tools.dummy = mode
					var replay := Replay.new()
					replay.begin("training_dummy")
					var health := GameState.players[1].health
					for tick in 90:
						var before := GameState.state_hash()
						var dummy := Tools.capture(1)
						assert(GameState.state_hash() == before)
						replay.tick([InputFrame.new(5, InputConfig.Btn.LP if tick == 3 else 0), dummy])
					if mode in [Tools.Dummy.STAND_GUARD, Tools.Dummy.LOW_GUARD]:
						assert(GameState.players[1].health == health, "Guard dummy failed against LP")
					# Changing the local input policy must not change recorded replay.
					Tools.dummy = Tools.Dummy.HUMAN
					assert(replay.verify().ok)
					count += 1
	print("test_training_dummy_matrix_is_recorded_and_replayable: PASS (%d cases)" % count)

func test_training_position_resets_are_encoded_in_inputs() -> void:
	var expected := [[120, 264], [168, 216], [32, 80], [304, 352], [264, 120]]
	for id in Roster.PLAYTEST_IDS:
		for opponent in Roster.PLAYTEST_IDS:
			for requester in 2:
				for position in 5:
					GameState.reset(119, [id, opponent], 4, GameState.MatchMode.TRAINING)
					GameState.players[0].health = 1
					GameState.players[1].health = 2
					var replay := Replay.new()
					replay.begin("training_reset")
					var inputs: Array[InputFrame] = [InputFrame.new(), InputFrame.new()]
					inputs[requester] = InputFrame.new(Tools.RESET_DIRECTIONS[position], InputConfig.Btn.LP | InputConfig.Btn.LK)
					replay.tick(inputs)
					for player in 2:
						assert(GameState.players[player].pos_x == Fx.from_int(expected[position][player]))
						assert(GameState.players[player].health == SimulationStep.character_data(player).max_health)
					assert(GameState.players[0].facing_right == (position != 4))
					assert(replay.verify().ok)
	print("test_training_position_resets_are_encoded_in_inputs: PASS (160 cases)")

func test_training_reset_request_releases_held_combo() -> void:
	GameState.reset(1, [10, 11], 4, GameState.MatchMode.TRAINING)
	GameState.players[0].previous_buttons = InputConfig.Btn.LP | InputConfig.Btn.LK
	Tools.position_index = 4
	Tools.request_reset()
	var replay := Replay.new()
	replay.begin("pending_reset")
	for frame in 2:
		replay.tick([Tools.capture(0), InputFrame.new()])
	assert(GameState.players[0].pos_x == Fx.from_int(264))
	assert(Tools.reset_pending == 0 and replay.verify().ok)
	Tools.reset_session()
	print("test_training_reset_request_releases_held_combo: PASS")

func test_binding_validation_rejects_conflicts_and_reserved_inputs() -> void:
	var profile := Profile.new()
	assert(profile.validate())
	var original := profile.bindings.duplicate(true)
	assert(not profile.assign(0, "lp", "key", KEY_X).is_empty())
	assert(not profile.assign(0, "lp", "key", KEY_U).is_empty())
	assert(not profile.assign(0, "lp", "key", KEY_ESCAPE).is_empty())
	assert(not profile.assign(0, "lp", "key", KEY_F2).is_empty())
	assert(not profile.assign(0, "lp", "pad", JOY_BUTTON_START).is_empty())
	assert(not profile.assign(0, "lp", "pad", JOY_BUTTON_Y).is_empty())
	assert(profile.bindings == original)
	assert(profile.assign(0, "lp", "key", KEY_Q).is_empty())
	assert(profile.assign(0, "hp", "pad", 100 + JOY_AXIS_TRIGGER_RIGHT).is_empty())
	assert(profile.validate())
	print("test_binding_validation_rejects_conflicts_and_reserved_inputs: PASS")

func test_binding_disk_roundtrip_and_malformed_profiles() -> void:
	var path := OUTPUT + "/bindings.cfg"
	var profile := Profile.new()
	assert(profile.save_path(path) == OK)
	assert(profile.assign(0, "lp", "key", KEY_Q).is_empty())
	assert(profile.save_path(path) == OK) # replace existing settings atomically
	var restored := Profile.new()
	assert(restored.load_path(path) == OK and restored.bindings == profile.bindings)
	var config := ConfigFile.new()
	config.set_value("combat", "format", 1)
	config.set_value("combat", "bindings", {"unexpected": true})
	assert(config.save(OUTPUT + "/malformed.cfg") == OK)
	assert(restored.load_path(OUTPUT + "/malformed.cfg") == ERR_FILE_CORRUPT)
	assert(restored.bindings == profile.bindings)
	assert(restored.load_path(OUTPUT + "/missing.cfg") != OK)
	print("test_binding_disk_roundtrip_and_malformed_profiles: PASS")

func key_event(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func test_remapped_events_and_fixed_menu_recovery() -> void:
	var original = InputBindings.profile
	var profile := Profile.new()
	assert(profile.assign(0, "lp", "key", KEY_Q).is_empty())
	assert(profile.assign(0, "hp", "pad", 100 + JOY_AXIS_TRIGGER_RIGHT).is_empty())
	Input.action_press("p1_lp")
	assert(InputBindings.apply_profile(profile, false) == OK)
	assert(not Input.is_action_pressed("p1_lp"))
	key_event(KEY_Q, true)
	assert(InputConfig.capture(0).has_button(InputConfig.Btn.LP))
	assert(not InputConfig.capture(1).has_button(InputConfig.Btn.LP))
	key_event(KEY_Q, false)
	key_event(KEY_Z, true)
	assert(not InputConfig.capture(0).has_button(InputConfig.Btn.LP))
	assert(Input.is_action_pressed("select_p1_lp"))
	key_event(KEY_Z, false)
	var event := InputEventJoypadMotion.new()
	event.device = 0
	event.axis = JOY_AXIS_TRIGGER_RIGHT
	event.axis_value = 1.0
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	assert(InputConfig.capture(0).has_button(InputConfig.Btn.HP))
	assert(not InputConfig.capture(1).has_button(InputConfig.Btn.HP))
	event = event.duplicate()
	event.axis_value = 0.0
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	assert(not InputConfig.capture(0).has_button(InputConfig.Btn.HP))
	if not Help.player_has_gamepad(0): assert(Help.attack_control(InputConfig.Btn.LP, 0) == "Q")
	key_event(KEY_ESCAPE, true)
	assert(Input.is_action_pressed("playtest_pause") and Input.is_action_pressed("menu_back"))
	key_event(KEY_ESCAPE, false)
	assert(InputBindings.apply_profile(original, false) == OK)
	print("test_remapped_events_and_fixed_menu_recovery: PASS")

func test_every_remappable_action_routes_to_the_correct_player() -> void:
	var original = InputBindings.profile
	for player in 2:
		for index in Profile.ACTIONS.size():
			for kind in ["key", "pad", "trigger"]:
				var profile := Profile.new()
				var code: int = KEY_Q if kind == "key" else (JOY_BUTTON_LEFT_STICK if kind == "pad" else 100 + JOY_AXIS_TRIGGER_LEFT)
				assert(profile.assign(player, Profile.ACTIONS[index], "key" if kind == "key" else "pad", code).is_empty())
				assert(InputBindings.apply_profile(profile, false) == OK)
				var event: InputEvent
				if kind == "key":
					var press := InputEventKey.new()
					press.physical_keycode = KEY_Q
					press.pressed = true
					event = press
				elif kind == "pad":
					var press := InputEventJoypadButton.new()
					press.device = player
					press.button_index = JOY_BUTTON_LEFT_STICK
					press.pressed = true
					event = press
				else:
					var press := InputEventJoypadMotion.new()
					press.device = player
					press.axis = JOY_AXIS_TRIGGER_LEFT
					press.axis_value = 1.0
					event = press
				Input.parse_input_event(event)
				Input.flush_buffered_events()
				var captured := InputConfig.capture(player)
				assert(captured.dir == ([4, 6, 8, 2][index] if index < 4 else 5))
				assert(captured.buttons == (0 if index < 4 else 1 << (index - 4)))
				assert(InputConfig.capture(1 - player).dir == 5 and InputConfig.capture(1 - player).buttons == 0)
				event = event.duplicate()
				if event is InputEventJoypadMotion: event.axis_value = 0.0
				else: event.pressed = false
				Input.parse_input_event(event)
				Input.flush_buffered_events()
	InputBindings.apply_profile(original, false)
	print("test_every_remappable_action_routes_to_the_correct_player: PASS (66 mappings)")

func test_training_dummy_disconnect_safety() -> void:
	GameState.reset(1, [10, 11], 4, GameState.MatchMode.TRAINING)
	GameState.simulation_enabled = true
	var pause := PauseOverlay.new()
	Tools.dummy = Tools.Dummy.STAND_GUARD
	pause._on_joy_connection_changed(1, false)
	assert(not pause.is_open and GameState.simulation_enabled)
	Tools.dummy = Tools.Dummy.HUMAN
	pause._on_joy_connection_changed(1, false)
	assert(pause.is_open and not GameState.simulation_enabled)
	pause.free()
	print("test_training_dummy_disconnect_safety: PASS")

func test_malformed_preferences_fall_back_without_user_file_changes() -> void:
	var path := OUTPUT + "/malformed-preferences.cfg"
	var config := ConfigFile.new()
	config.set_value("presentation", "master_volume", [99])
	config.set_value("presentation", "fullscreen", "false")
	config.set_value("gameplay", "cpu_difficulty", {"unexpected": 1})
	assert(config.save(path) == OK)
	var preferences = load("res://scripts/autoload/session_settings.gd").new()
	preferences.load_settings(path)
	assert(preferences.master_volume == 8 and not preferences.fullscreen)
	assert(preferences.pending_cpu_difficulty == GameState.CpuDifficulty.NORMAL)
	preferences.free()
	print("test_malformed_preferences_fall_back_without_user_file_changes: PASS")

func test_resume_does_not_leak_menu_accept_into_combat() -> void:
	GameState.reset(1, [10, 11], 4, GameState.MatchMode.TRAINING)
	var pause := PauseOverlay.new()
	pause.open_pause()
	var event := InputEventJoypadButton.new()
	event.device = 0
	event.button_index = JOY_BUTTON_A
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	assert(Input.is_action_pressed("menu_accept"))
	pause.activate_selection()
	var captured := InputConfig.capture(0)
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	pause.free()
	assert(captured.buttons == 0, "Resume A leaked into LK: %d" % captured.buttons)
	print("test_resume_does_not_leak_menu_accept_into_combat: PASS")

func test_menu_boundary_filters_both_players_and_replays() -> void:
	for player in 2:
		for index in 7:
			var action: String = Profile.action_name(player, Profile.ACTIONS[index + 4])
			GameState.reset(21, [10, 11], 4, GameState.MatchMode.TRAINING)
			Input.action_press(action)
			Input.action_press("p%d_left" % (player + 1))
			var before := GameState.state_hash()
			InputBindings.suppress_held_combat_buttons()
			assert(GameState.state_hash() == before)
			var replay := Replay.new()
			replay.begin("menu_boundary")
			for tick in 3:
				assert(InputConfig.capture(player).buttons == 0)
				assert(InputConfig.capture(player).dir == 4)
				replay.tick([InputConfig.capture(0), InputConfig.capture(1)])
			Input.action_release(action)
			assert(InputConfig.capture(player).buttons == 0)
			Input.action_press(action)
			assert(InputConfig.capture(player).buttons == 1 << index)
			assert(InputConfig.capture(1 - player).buttons == 0)
			replay.tick([InputConfig.capture(0), InputConfig.capture(1)])
			Input.action_release(action)
			Input.action_release("p%d_left" % (player + 1))
			assert(replay.verify().ok)
	print("test_menu_boundary_filters_both_players_and_replays: PASS (14 buttons)")

func test_release_repress_between_captures_is_not_swallowed() -> void:
	key_event(KEY_Z, true)
	InputBindings.suppress_held_combat_buttons()
	assert(InputConfig.capture(0).buttons == 0)
	key_event(KEY_Z, false)
	key_event(KEY_Z, true)
	assert(InputConfig.capture(0).has_button(InputConfig.Btn.LP))
	key_event(KEY_Z, false)
	print("test_release_repress_between_captures_is_not_swallowed: PASS")
