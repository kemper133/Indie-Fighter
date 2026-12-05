extends Node
const Viewer = preload("res://scripts/rendering/replay_viewer.gd")
const Replay = preload("res://scripts/diagnostics/replay_record.gd")
const Combat = preload("res://scripts/rendering/combat_view.gd")
const Stage = preload("res://scripts/rendering/stage_view.gd")
const Roster = preload("res://scripts/simulation/combat/character_roster.gd")
const OUTPUT := "res://outputs/replay-viewer"
var viewer: Viewer
var failures: Array[String] = []
var checks := 0
var samples: Array[String] = []
var memory_samples: Array[int] = []
var node_samples: Array[int] = []
var pixel_comparisons := 0

func _ready() -> void:
	GameState.simulation_enabled = false
	DirAccess.make_dir_recursive_absolute(OUTPUT)
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	await get_tree().process_frame
	event = InputEventKey.new()
	event.keycode = code
	event.pressed = false
	Input.parse_input_event(event)
	await get_tree().process_frame

func rendered() -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw

func make_samples() -> void:
	for attacker in [10, 11]:
		for opponent in Roster.PLAYTEST_IDS:
			for facing in [true, false]:
				GameState.reset(333, [attacker, opponent], 4, GameState.MatchMode.VERSUS)
				GameState.players[0].pos_x = Fx.from_int(160 if facing else 224)
				GameState.players[1].pos_x = GameState.players[0].pos_x + Fx.from_int(34 if facing else -34)
				CharacterStateMachine.update_facing(GameState.players)
				var replay := Replay.new()
				replay.begin("paired_replay_visual")
				for dir in [2, 3 if facing else 1, 6 if facing else 4]:
					var button := (InputConfig.Btn.MP if attacker == 10 else InputConfig.Btn.HP) if dir in [4, 6] else 0
					replay.tick([InputFrame.new(dir, button), InputFrame.new()])
				for tick in 107:
					replay.tick([InputFrame.new(), InputFrame.new()])
				var path := OUTPUT + "/sample_%d_%d_%s.ifr" % [attacker, opponent, facing]
				check(replay.save(path) == OK, "Could not save paired sample")
				samples.append(path)

func run() -> void:
	make_samples()
	viewer = Viewer.new()
	add_child(viewer)
	var live := SubViewport.new()
	live.size = Vector2i(384, 224)
	live.disable_3d = true
	live.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	live.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(live)
	live.add_child(Stage.new())
	live.add_child(Combat.new())
	for path in samples:
		viewer.load_capture(path)
		check(viewer.model.source_path == path, "Sample did not load")
		var paired_frames := 0
		for index in range(0, 111, 3):
			viewer.model.seek(index)
			GameState.restore(viewer.model.snapshot)
			var hash_before := GameState.state_hash()
			await rendered()
			var recorded := viewer.preview_viewport.get_texture().get_image().get_data()
			check(recorded == live.get_texture().get_image().get_data(), "Live/replay pixels differ: %s frame %d" % [path, index])
			check(GameState.state_hash() == hash_before, "Drawing changed live state")
			check(viewer.details.get_rect().end.y <= 642, "Fighter details overlapped input history")
			pixel_comparisons += 1
			if viewer.model.players[0].attack_active_hit_landed and viewer.model.players[1].state_id == CharacterStateId.Id.HITSTUN:
				paired_frames += 1
		check(paired_frames > 0, "Sample never exercised connected paired rendering")
	live.queue_free()
	await get_tree().process_frame
	viewer.model.seek(30)
	await rendered()
	var pixels_before := viewer.preview_viewport.get_texture().get_image().get_data()
	GameState.reset(991, [0, 2], 1)
	var before := GameState.state_hash()
	var history := Replay.capture_history()
	await rendered()
	check(pixels_before == viewer.preview_viewport.get_texture().get_image().get_data(), "Viewer pixels depended on unrelated live state")
	await key(KEY_HOME)
	check(viewer.model.index == 0, "Home did not seek")
	await key(KEY_RIGHT)
	check(viewer.model.index == 1, "Right did not step")
	await key(KEY_LEFT)
	check(viewer.model.index == 0, "Left did not step")
	await key(KEY_SPACE)
	check(viewer.model.playing, "Space did not play")
	await key(KEY_SPACE)
	check(not viewer.model.playing, "Space did not pause")
	await key(KEY_END)
	check(viewer.model.index == 110, "End did not seek")
	viewer.frame_slider.value = 25
	check(viewer.model.index == 25 and not viewer.model.playing, "Slider did not seek and pause")
	viewer.load_capture(OUTPUT + "/missing.ifr")
	check(viewer.status.text.contains("Could not read") and viewer.model.index == 25, "Invalid load lost existing capture or failed silently")
	viewer.load_capture(samples[0])
	viewer.model.seek(27)
	await rendered()
	check(get_viewport().get_texture().get_image().save_png(OUTPUT + "/viewer.png") == OK, "Could not save UI capture")
	viewer._open_dialog()
	await rendered()
	check(viewer.dialog.visible and not viewer.model.playing, "Open dialog did not pause")
	check(get_viewport().get_texture().get_image().save_png(OUTPUT + "/file-dialog.png") == OK, "Could not save dialog capture")
	viewer.dialog.hide()
	viewer.dialog.file_selected.emit(samples[1])
	check(viewer.model.source_path == samples[1], "File dialog selection did not load capture")
	viewer.queue_free()
	await get_tree().process_frame
	# Bounded graphical lifecycle pass, with a full second of playback per
	# cycle. Sample only after disposal so replay length doesn't skew memory.
	var started := Time.get_ticks_msec()
	for cycle in 90:
		viewer = Viewer.new()
		add_child(viewer)
		viewer.load_capture(samples[cycle % samples.size()])
		viewer.model.speed = 1.0
		viewer.model.toggle_play()
		for tick in 60:
			await get_tree().process_frame
		check(viewer.model.index > 0, "Playback did not advance during lifecycle run")
		viewer.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
		if cycle >= 10:
			memory_samples.append(int(Performance.get_monitor(Performance.MEMORY_STATIC)))
			node_samples.append(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
		if cycle % 30 == 29:
			print("REPLAY LIFECYCLE: %d/90 cycles" % (cycle + 1))
	var early := memory_samples.slice(0, 8)
	var late := memory_samples.slice(-8)
	early.sort()
	late.sort()
	var growth: int = late[4] - early[4]
	check(growth <= 8 * 1024 * 1024, "Viewer lifecycle memory grew by more than 8 MiB")
	check(node_samples.max() == node_samples.min(), "Viewer lifecycle leaked nodes")
	check(GameState.state_hash() == before and Replay.capture_history() == history, "Viewer changed simulation or input history")
	get_tree().current_scene = null
	get_tree().change_scene_to_file("res://scenes/menus/Title.tscn")
	await get_tree().scene_changed
	await key(KEY_F10)
	check(get_tree().current_scene is Viewer, "F10 did not open viewer")
	await key(KEY_ESCAPE)
	check(get_tree().current_scene is TitleMenu, "Escape did not return to title")
	var result := {"checks": checks, "failures": failures, "pixel_comparisons": pixel_comparisons,
		"lifecycle_cycles": 90, "lifecycle_elapsed_ms": Time.get_ticks_msec() - started,
		"memory_bytes_after_warmup": memory_samples, "memory_growth_bytes": growth,
		"node_counts_after_warmup": node_samples}
	var file := FileAccess.open(OUTPUT + "/results.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(result, "\t"))
	print("REPLAY VIEWER QA COMPLETE: %d checks, %d pixel comparisons, %d failures" % [checks, pixel_comparisons, failures.size()])
	get_tree().quit(0 if failures.is_empty() else 1)
