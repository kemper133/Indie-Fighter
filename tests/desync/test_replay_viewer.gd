extends RefCounted
const Model = preload("res://scripts/rendering/replay_viewer_model.gd")
const Replay = preload("res://scripts/diagnostics/replay_record.gd")
const OUTPUT := "res://outputs/replay-viewer"

func run_all() -> void:
	DirAccess.make_dir_recursive_absolute(OUTPUT)
	test_viewer_seeks_and_plays_without_live_state_changes()
	test_viewer_rejects_bad_capture_and_preserves_loaded_file()
	test_replay_verifies_stored_snapshot_not_only_hash()
	test_viewer_checks_old_version_before_accepting()

func capture() -> Replay:
	GameState.reset(522, [10, 11])
	var result := Replay.new()
	result.begin("viewer_test")
	for frame in 80:
		result.tick([InputFrame.new(6, InputConfig.Btn.HP if frame == 10 else 0), InputFrame.new()])
	assert(result.save(OUTPUT + "/test.ifr") == OK)
	return result

func test_viewer_seeks_and_plays_without_live_state_changes() -> void:
	var replay := capture()
	var before := GameState.snapshot()
	var history := Replay.capture_history()
	var model := Model.new()
	assert(model.load_path(OUTPUT + "/test.ifr").ok)
	assert(model.index == 0 and model.frame_count() == 80)
	for index in range(80, -1, -1):
		model.seek(index)
		var expected: Dictionary = replay.record.initial if index == 0 else replay.record.frames[index - 1].state
		assert(model.snapshot == expected)
		assert(model.players[0].to_dict() == expected.players[0])
	model.step(-20)
	assert(model.index == 0)
	model.speed = 1.0
	model.toggle_play()
	model.advance(0.5)
	assert(model.index == 30 and model.playing)
	model.advance(10.0)
	assert(model.index == 80 and not model.playing)
	model.toggle_play()
	assert(model.index == 0 and model.playing)
	model.step(1)
	assert(model.index == 1 and not model.playing)
	assert(model.inputs_at(11).contains("HP"))
	assert(GameState.snapshot() == before and Replay.capture_history() == history)
	print("test_viewer_seeks_and_plays_without_live_state_changes: PASS")

func test_viewer_rejects_bad_capture_and_preserves_loaded_file() -> void:
	var replay := capture()
	var model := Model.new()
	assert(model.load_path(OUTPUT + "/test.ifr").ok)
	model.seek(50)
	var before := GameState.snapshot()
	replay.record.frames[0].inputs[0][0] = 90
	assert(replay.save(OUTPUT + "/invalid-input.ifr") == OK)
	assert(not model.load_path(OUTPUT + "/invalid-input.ifr").ok)
	assert(model.index == 50 and model.source_path.ends_with("/test.ifr"))
	assert(not model.load_path(OUTPUT + "/does-not-exist.ifr").ok)
	assert(GameState.snapshot() == before)
	print("test_viewer_rejects_bad_capture_and_preserves_loaded_file: PASS")

func test_replay_verifies_stored_snapshot_not_only_hash() -> void:
	var replay := capture()
	var before := GameState.snapshot()
	var history := Replay.capture_history()
	replay.record.frames[7].state.players[0].health -= 1
	var result := replay.verify()
	assert(not result.ok and result.frame == 8)
	assert(result.differences.has("p1.health"))
	assert(replay.save(OUTPUT + "/invalid-snapshot.ifr") == OK)
	assert(not Model.new().load_path(OUTPUT + "/invalid-snapshot.ifr").ok)
	assert(GameState.snapshot() == before and Replay.capture_history() == history)
	print("test_replay_verifies_stored_snapshot_not_only_hash: PASS")

func test_viewer_checks_old_version_before_accepting() -> void:
	var replay := capture()
	replay.record.version = "older-test-build"
	assert(replay.save(OUTPUT + "/older.ifr") == OK)
	assert(Replay.new().load_record(OUTPUT + "/older.ifr") == ERR_FILE_UNRECOGNIZED)
	assert(Model.new().load_path(OUTPUT + "/older.ifr").ok)
	replay.record.frames[2].hash = 0
	assert(replay.save(OUTPUT + "/older-divergent.ifr") == OK)
	assert(not Model.new().load_path(OUTPUT + "/older-divergent.ifr").ok)
	print("test_viewer_checks_old_version_before_accepting: PASS")
