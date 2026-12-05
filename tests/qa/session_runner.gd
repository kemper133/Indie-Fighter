extends Node
const OUTPUT := "res://outputs/development-qa"
const Roster = preload("res://scripts/simulation/combat/character_roster.gd")
const Replay = preload("res://scripts/diagnostics/replay_record.gd")
var failures: Array[String] = []
var checks := 0
var samples: Array[int] = []
var memory_samples: Array[int] = []

func _ready() -> void:
	GameState.simulation_enabled = false
	if MusicManager.music_player != null:
		MusicManager.music_player.stop()
		MusicManager.music_player.stream = null
	DirAccess.make_dir_recursive_absolute(OUTPUT)
	call_deferred("run")

func require(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)

func settle() -> void:
	for tick in 3:
		await get_tree().process_frame

func action(name: String) -> void:
	# Inject before scene _process, not from a post-draw callback whose
	# just-pressed edge would otherwise expire before the next process pass.
	await get_tree().process_frame
	Input.action_press(name)
	await settle()
	Input.action_release(name)
	await settle()

func screenshot(name: String) -> Image:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	require(image.save_png(OUTPUT + "/" + name + ".png") == OK, "Screenshot save " + name)
	return image

func title_route(index: int) -> void:
	var title := get_tree().current_scene as TitleMenu
	require(title != null, "Expected title before route")
	if title == null:
		return
	for tick in posmod(index - title.selected_index, TitleMenu.ITEMS.size()):
		await action("menu_down")
	await action("menu_accept")

func run() -> void:
	# Keep the QA harness alive while real scenes replace one another.
	get_tree().current_scene = null
	get_tree().change_scene_to_file("res://scenes/menus/Title.tscn")
	await get_tree().scene_changed
	await settle()
	await title_route(4)
	require(get_tree().current_scene.command_list_open, "Title commands did not open")
	await action("menu_right")
	await action("menu_back")
	require(not get_tree().current_scene.command_list_open, "Title commands did not close")
	await title_route(5)
	require(get_tree().current_scene is OptionsView, "Options route failed")
	await action("menu_back")
	for menu_index in [0, 1, 2]:
		await title_route(menu_index)
		var selection = get_tree().current_scene
		require(selection.has_method("_selection_complete"), "Character-select route failed")
		await action("select_p1_lp")
		if menu_index != 0:
			await action("select_p2_lp")
		var combat = get_tree().current_scene
		require(combat.has_method("rematch"), "Selection did not enter combat")
		await action("playtest_pause")
		var pause := combat.get_node("PauseOverlay") as PauseOverlay
		require(pause.is_open and not GameState.simulation_enabled, "Pause failed")
		var before := GameState.state_hash()
		await settle()
		require(GameState.state_hash() == before, "Paused state advanced")
		await action("menu_down")
		await action("menu_accept")
		require(pause.command_list_open, "Pause commands did not open")
		await action("menu_back")
		require(pause.is_open and not pause.command_list_open, "Commands back resumed combat")
		await action("menu_down")
		await action("menu_accept")
		require(not pause.is_open and GameState.simulation_enabled, "Restart failed")
		require(GameState.round_phase == GameState.RoundPhase.INTRO, "Restart did not reset round")
		await action("playtest_pause")
		for step in 3:
			await action("menu_down")
		await action("menu_accept")
		require(get_tree().current_scene.has_method("_selection_complete"), "Pause-to-select failed")
		await action("menu_back")
		require(get_tree().current_scene is TitleMenu, "Select-to-title failed")
	# GPU samples from an actual continuously running CPU match, not headless steps.
	await title_route(3)
	var window := get_window()
	for window_size in [Vector2i(768, 576), Vector2i(1152, 864)]:
		window.size = window_size
		await settle()
		require(get_tree().current_scene.get_node("WorldViewportContainer/WorldViewport").size == Vector2i(384, 224),
			"Window resize changed gameplay viewport")
	var last_time := Time.get_ticks_usec()
	for tick in 240:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		if tick >= 60:
			samples.append(now - last_time)
		last_time = now
		if tick % 60 == 0:
			memory_samples.append(int(Performance.get_monitor(Performance.MEMORY_STATIC)))
	await screenshot("demo_combat")
	# Static scene repeat capture must be pixel-identical and read-only.
	GameState.simulation_enabled = false
	await settle()
	var frozen_hash := GameState.state_hash()
	var first := await screenshot("combat_frozen")
	var second := await screenshot("combat_repeat")
	require(first.get_data() == second.get_data(), "Static combat capture was not repeatable")
	require(GameState.state_hash() == frozen_hash, "Rendering changed state")
	if QaDiagnostics.enabled:
		await QaDiagnostics.save_capture()
		require(not QaDiagnostics.last_capture_path.is_empty(), "Diagnostic save failed")
		var loaded := Replay.new()
		require(loaded.load_record(QaDiagnostics.last_capture_path + "/current.ifr") == OK, "Live capture load failed")
		require(loaded.verify().ok, "Live capture replay failed")
	await action("menu_back")
	require(get_tree().current_scene is TitleMenu, "Demo exit failed")
	await screenshot("session_title")
	samples.sort()
	var result := {"checks": checks, "failures": failures, "render_samples": samples.size(),
		"frame_us_median": samples[samples.size() / 2], "frame_us_p95": samples[samples.size() * 95 / 100],
		"frame_us_max": samples[-1], "memory_bytes": memory_samples,
		"note": "Short local GPU sample, includes presentation pacing; not a minimum-spec benchmark or leak proof."}
	var file := FileAccess.open(OUTPUT + "/sessions_and_render_performance.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(result, "\t"))
	file.close()
	print("SESSION QA COMPLETE: ", JSON.stringify(result))
	get_tree().quit(0 if failures.is_empty() else 1)
