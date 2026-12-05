extends Node
const Controls = preload("res://scripts/rendering/controls_view.gd")
const Profile = preload("res://scripts/simulation/input/binding_profile.gd")
const Tools = preload("res://scripts/simulation/input/training_tools.gd")
const OUTPUT := "res://outputs/training-controls"
var failures: Array[String] = []
var checks := 0
var original_profile: Profile
var settings_hashes: Dictionary = {}

func _ready() -> void:
	GameState.simulation_enabled = false
	original_profile = InputBindings.profile
	InputBindings.apply_profile(Profile.new(), false)
	for path in [InputBindings.SETTINGS_PATH, SessionSettings.SETTINGS_PATH]:
		settings_hashes[path] = FileAccess.get_sha256(path) if FileAccess.file_exists(path) else "absent"
	DirAccess.make_dir_recursive_absolute(OUTPUT)
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)

func settle() -> void:
	for tick in 3: await get_tree().process_frame

func action(name: String) -> void:
	await get_tree().process_frame
	Input.action_press(name)
	await settle()
	Input.action_release(name)
	await settle()

func key(code: Key, pressed: bool = true) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await get_tree().process_frame

func tap(code: Key) -> void:
	await key(code)
	await key(code, false)

func pad(device: int, code: JoyButton, pressed: bool = true) -> void:
	var event := InputEventJoypadButton.new()
	event.device = device
	event.button_index = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await get_tree().process_frame

func screenshot(name: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	check(get_viewport().get_texture().get_image().save_png(OUTPUT + "/" + name + ".png") == OK, "Screenshot failed")

func run() -> void:
	get_tree().current_scene = null
	get_tree().change_scene_to_file("res://scenes/menus/Options.tscn")
	await get_tree().scene_changed
	await settle()
	await screenshot("options")
	get_tree().current_scene.selected_index = 2
	await action("menu_accept")
	var screen := get_tree().current_scene as Controls
	check(screen != null, "Options did not enter controls")
	if screen == null:
		finish()
		return
	screen.settings_path = OUTPUT + "/gui-bindings.cfg"
	var before := GameState.state_hash()
	screen.rows[4][0].pressed.emit()
	await tap(KEY_X)
	check(not screen.waiting_action.is_empty() and screen.status.text.contains("Already used"), "Conflict was not rejected")
	await tap(KEY_ESCAPE)
	check(screen.waiting_action.is_empty() and not screen.dirty, "Escape did not cancel cleanly")
	screen.rows[4][0].pressed.emit()
	await tap(KEY_Q)
	check(screen.draft.bindings.p1_lp.key == KEY_Q and InputBindings.profile.bindings.p1_lp.key == KEY_Z, "Draft changed active input map")
	screen.rows[4][1].pressed.emit()
	await pad(1, JOY_BUTTON_LEFT_STICK)
	await pad(1, JOY_BUTTON_LEFT_STICK, false)
	check(not screen.waiting_action.is_empty(), "Wrong controller assigned a binding")
	await pad(0, JOY_BUTTON_LEFT_STICK)
	await pad(0, JOY_BUTTON_LEFT_STICK, false)
	check(screen.draft.bindings.p1_lp.pad == JOY_BUTTON_LEFT_STICK, "Controller binding capture failed")
	screen.rows[6][1].pressed.emit()
	var trigger := InputEventJoypadMotion.new()
	trigger.device = 0
	trigger.axis = JOY_AXIS_TRIGGER_RIGHT
	trigger.axis_value = 0.9
	Input.parse_input_event(trigger)
	Input.flush_buffered_events()
	await settle()
	trigger.axis_value = 0.0
	Input.parse_input_event(trigger)
	Input.flush_buffered_events()
	check(screen.draft.bindings.p1_hp.pad == 100 + JOY_AXIS_TRIGGER_RIGHT, "Trigger capture failed")
	await screenshot("controls")
	screen.save_changes()
	check(not screen.dirty and InputBindings.profile.bindings.p1_lp.key == KEY_Q, "Save did not apply")
	var disk := Profile.new()
	check(disk.load_path(screen.settings_path) == OK and disk.bindings == screen.draft.bindings, "Disk profile differed")
	await key(KEY_Q)
	check(InputConfig.capture(0).has_button(InputConfig.Btn.LP), "Saved keyboard binding did not drive input")
	await key(KEY_Q, false)
	screen.listen("mp", "pad")
	await pad(0, JOY_BUTTON_START)
	await pad(0, JOY_BUTTON_START, false)
	check(screen.waiting_action.is_empty(), "Controller Start did not cancel capture")
	screen.draft.assign(1, "lp", "key", KEY_R)
	screen.dirty = true
	screen.go_back()
	await settle()
	check(screen.discard_dialog.visible, "Unsaved changes lacked discard confirmation")
	screen.discard_dialog.hide()
	check(screen.dirty, "Cancelling discard lost the draft")
	screen.go_back()
	screen.discard_dialog.confirmed.emit()
	await get_tree().scene_changed
	check(get_tree().current_scene is OptionsView, "Discard did not return to options")
	check(InputBindings.profile.bindings.p2_lp.key == KEY_U, "Discarded mapping became active")
	check(GameState.state_hash() == before, "Controls UI changed deterministic state")
	# Fixed selection actions remain usable after combat LP is remapped.
	SessionSettings.pending_match_mode = GameState.MatchMode.TRAINING
	get_tree().change_scene_to_file("res://scenes/menus/CharacterSelect.tscn")
	await get_tree().scene_changed
	await settle()
	await action("select_p1_lp")
	await action("select_p2_lp")
	var combat := get_tree().current_scene
	check(combat.has_node("TrainingOverlay"), "Fixed selection inputs did not enter training")
	var pause := combat.get_node("PauseOverlay") as PauseOverlay
	if pause.is_open: pause.close_pause()
	await tap(KEY_F2)
	check(Tools.dummy == Tools.Dummy.IDLE, "F2 did not change dummy")
	await tap(KEY_F3)
	check(Tools.position_index == 1, "F3 did not change reset position")
	await tap(KEY_F4)
	await settle()
	check(Tools.reset_pending == 0 and GameState.round_phase == GameState.RoundPhase.FIGHT, "F4 did not reset training")
	await screenshot("training")
	await action("playtest_pause")
	check(pause.is_open, "Training pause failed")
	pause.selected_index = 5
	await action("menu_right")
	check(Tools.dummy == Tools.Dummy.STAND_GUARD, "Pause dummy controls failed")
	pause.selected_index = 6
	await action("menu_right")
	check(Tools.position_index == 2, "Pause position controls failed")
	await screenshot("training-pause")
	Input.action_press("p1_hp")
	Input.action_press("p1_hk")
	await settle()
	check(get_tree().current_scene == combat and pause.is_open, "Held training exit chord bypassed pause")
	Input.action_release("p1_hp")
	Input.action_release("p1_hk")
	pause.selected_index = 7
	await action("menu_accept")
	check(not pause.is_open and Tools.reset_pending == 0, "Reset & resume did not run")
	check(Fx.to_int(GameState.players[0].pos_x) <= 40 and Fx.to_int(GameState.players[1].pos_x) <= 90, "Corner drill reset failed")
	# Real menu A is also combat LK. Hold it across several fixed ticks after
	# resume: only a release and fresh press may enter the recorded fight input.
	await action("playtest_pause")
	pause.selected_index = 0
	await pad(0, JOY_BUTTON_A)
	await settle()
	check(not pause.is_open and GameState.simulation_enabled, "Controller A failed to resume")
	check(InputConfig.capture(0).buttons == 0, "Resume leaked controller A into combat input")
	check(GameState.players[0].state_id != CharacterStateId.Id.ATTACK, "Resume triggered an unwanted kick")
	await pad(0, JOY_BUTTON_A, false)
	await pad(0, JOY_BUTTON_A)
	await settle()
	check(InputConfig.capture(0).has_button(InputConfig.Btn.LK), "Fresh A press was swallowed after resume")
	check(GameState.players[0].state_id == CharacterStateId.Id.ATTACK, "Fresh A press did not kick")
	await pad(0, JOY_BUTTON_A, false)
	await action("playtest_pause")
	pause.selected_index = 2
	await pad(0, JOY_BUTTON_A)
	check(not pause.is_open and InputConfig.capture(0).buttons == 0, "Restart leaked menu accept into combat")
	await pad(0, JOY_BUTTON_A, false)
	finish()

func finish() -> void:
	GameState.simulation_enabled = false
	InputBindings.apply_profile(original_profile, false)
	Tools.reset_session()
	var settings_unchanged := true
	for path in settings_hashes:
		var after := FileAccess.get_sha256(path) if FileAccess.file_exists(path) else "absent"
		settings_unchanged = settings_unchanged and after == settings_hashes[path]
		check(after == settings_hashes[path], "QA changed user settings: " + path)
	var result := {"checks": checks, "failures": failures, "user_settings_preserved": settings_unchanged,
		"version": SessionSettings.PLAYTEST_VERSION}
	var file := FileAccess.open(OUTPUT + "/results.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(result, "\t"))
	print("TRAINING CONTROLS QA COMPLETE: ", JSON.stringify(result))
	if failures.is_empty():
		# Exercise the real main-window close handler while combat audio is live.
		get_window().close_requested.emit()
	else:
		SessionSettings.quit_cleanly(1)
