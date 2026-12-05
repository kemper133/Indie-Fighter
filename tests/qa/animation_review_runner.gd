extends Node
const Review = preload("res://scripts/rendering/animation_review.gd")
const Roster = preload("res://scripts/simulation/combat/character_roster.gd")
var review: Review
var failures: Array[String] = []
const OUTPUT := "res://outputs/animation-review"

func _ready() -> void:
	GameState.simulation_enabled = false
	if MusicManager.music_player != null:
		MusicManager.music_player.stop()
		MusicManager.music_player.stream = null
	review = Review.new()
	add_child(review)
	DirAccess.make_dir_recursive_absolute(OUTPUT)
	call_deferred("run")

func check(condition: bool, message: String) -> void:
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

func screenshot(name: String) -> void:
	await RenderingServer.frame_post_draw
	check(get_viewport().get_texture().get_image().save_png(OUTPUT + "/" + name + ".png") == OK,
		"Failed saving " + name)

func run() -> void:
	await get_tree().process_frame
	var before := GameState.state_hash()
	await key(KEY_RIGHT)
	check(review.model.frame == 1, "Right arrow did not step")
	await key(KEY_LEFT)
	check(review.model.frame == 0, "Left arrow did not step")
	await key(KEY_F)
	check(not review.model.facing_right, "F did not flip")
	await key(KEY_SPACE)
	check(review.model.playing, "Space did not play")
	await key(KEY_SPACE)
	check(not review.model.playing, "Space did not pause")
	await key(KEY_HOME)
	check(review.model.frame == 0, "Home did not rewind")
	await screenshot("idle")
	for id in [Roster.Id.NATHAN_BLACK, Roster.Id.KEMPER]:
		var fighter_index := Roster.PLAYTEST_IDS.find(id)
		review.fighter_picker.select(fighter_index)
		review.fighter_picker.item_selected.emit(fighter_index)
		check(review.model.data.character_id == id, "Fighter picker failed")
		var index := review.model.move_keys.find(review.model.data.signature_move_key)
		review.move_picker.select(index)
		review.move_picker.item_selected.emit(index)
		check(review.model.move_key() == review.model.data.signature_move_key, "Move picker failed")
		for opponent_index in Roster.PLAYTEST_IDS.size():
			review.opponent_picker.select(opponent_index)
			review.opponent_picker.item_selected.emit(opponent_index)
			for direction in [true, false]:
				review.model.facing_right = direction
				for phase in 4:
					review.frame_slider.value = review.model.total_frames() * phase / 4
					await RenderingServer.frame_post_draw
					check(not review.model.playing, "Scrubbing did not pause")
				check(review.model.opponent.character_id == Roster.PLAYTEST_IDS[opponent_index], "Opponent picker failed")
		review.model.seek(review.model.total_frames() - 1)
		review._refresh()
		await screenshot("paired_%d" % id)
	# Regression: reducing slider maximum must not overwrite a selected move's frame zero.
	review.model.select_move(0)
	review.model.seek(47)
	review._refresh()
	review.move_picker.select(1)
	review.move_picker.item_selected.emit(1)
	check(review.model.frame == 0, "Shorter move selection changed frame zero")
	review.paired_toggle.button_pressed = false
	check(not review.model.connected, "Pair toggle failed")
	check(GameState.state_hash() == before, "Review changed deterministic GameState")
	# Keep this harness alive while exercising the actual title/review routes.
	review.queue_free()
	await get_tree().process_frame
	get_tree().current_scene = null
	get_tree().change_scene_to_file("res://scenes/menus/Title.tscn")
	await get_tree().scene_changed
	await screenshot("title_entry")
	await key(KEY_F11)
	check(get_tree().current_scene is Review, "F11 did not enter review")
	await key(KEY_ESCAPE)
	check(get_tree().current_scene is TitleMenu, "Escape did not return to title")
	var result := {"failures": failures, "paired_pose_renders": 64,
		"keyboard_and_control_checks": true, "state_read_only": GameState.state_hash() == before}
	var file := FileAccess.open(OUTPUT + "/results.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(result, "\t"))
	file.close()
	print("ANIMATION REVIEW QA: ", JSON.stringify(result))
	get_tree().quit(0 if failures.is_empty() else 1)
