extends RefCounted
const Roster = preload("res://scripts/simulation/combat/character_roster.gd")
const Replay = preload("res://scripts/diagnostics/replay_record.gd")

func run_all() -> void:
	test_armor_keeps_attack_progress()
	test_trade_and_double_ko_round_flow()
	test_hitstop_freezes_combat_not_input_history()
	test_corner_collision_all_pairings()
	test_replay_disk_roundtrip_and_divergence()

func setup(ids: Array = [0, 10]) -> void:
	GameState.reset(91, ids)
	GameState.players[0].pos_x = Fx.from_int(160)
	GameState.players[1].pos_x = Fx.from_int(194)

func test_armor_keeps_attack_progress() -> void:
	setup()
	Replay.advance([InputFrame.new(5, InputConfig.Btn.HP), InputFrame.new(5, InputConfig.Btn.LP)])
	var monster: PlayerState = GameState.players[0]
	var jab := SimulationStep.character_data(1).get_move(InputConfig.Btn.LP)
	for tick in jab.startup_frames:
		Replay.advance([InputFrame.new(), InputFrame.new()])
	assert(monster.health < SimulationStep.character_data(0).max_health)
	assert(monster.state_id == CharacterStateId.Id.ATTACK and monster.armor_hits_remaining == 0)
	assert(monster.state_frame == jab.startup_frames, "Armored hit restarted startup instead of retaining attack progress")
	print("test_armor_keeps_attack_progress: PASS")

func test_trade_and_double_ko_round_flow() -> void:
	setup([10, 10])
	GameState.players[0].health = 1
	GameState.players[1].health = 1
	Replay.advance([InputFrame.new(5, InputConfig.Btn.LP), InputFrame.new(5, InputConfig.Btn.LP)])
	for tick in 12:
		Replay.advance([InputFrame.new(), InputFrame.new()])
	assert(GameState.players[0].health == 0 and GameState.players[1].health == 0)
	assert(GameState.round_winner == -1 and GameState.round_wins == [0, 0])
	assert(GameState.round_phase == GameState.RoundPhase.ROUND_OVER)
	for tick in GameState.ROUND_OVER_FRAMES + GameState.INTRO_FRAMES:
		Replay.advance([InputFrame.new(), InputFrame.new()])
	assert(GameState.round_number == 2 and GameState.round_phase == GameState.RoundPhase.FIGHT)
	assert(GameState.players[0].health == SimulationStep.character_data(0).max_health)
	print("test_trade_and_double_ko_round_flow: PASS")

func test_hitstop_freezes_combat_not_input_history() -> void:
	setup([10, 11])
	GameState.hitstop = 5
	var player_before := GameState.players[0].to_dict()
	var timer := GameState.round_timer
	for tick in 5:
		Replay.advance([InputFrame.new(6, InputConfig.Btn.HP), InputFrame.new()])
		assert(GameState.players[0].to_dict() == player_before)
		assert(GameState.round_timer == timer)
		assert(GameState.input_buffers[0].get_frame(GameState.frame).buttons == InputConfig.Btn.HP)
	assert(GameState.hitstop == 0)
	Replay.advance([InputFrame.new(5, InputConfig.Btn.HP), InputFrame.new()])
	assert(GameState.players[0].state_id == CharacterStateId.Id.ATTACK)
	print("test_hitstop_freezes_combat_not_input_history: PASS")

func test_corner_collision_all_pairings() -> void:
	for p1 in Roster.PLAYTEST_IDS:
		for p2 in Roster.PLAYTEST_IDS:
			for corner in [CharacterStateMachine.STAGE_MIN_X_FX, CharacterStateMachine.STAGE_MAX_X_FX]:
				setup([p1, p2])
				for player in GameState.players:
					player.pos_x = corner
				Replay.advance([InputFrame.new(), InputFrame.new()])
				var boxes := SimulationStep._collect_pushboxes(GameState.players)
				var left := boxes[0].world_box(GameState.players[0].pos_x, 0, true)
				var right := boxes[1].world_box(GameState.players[1].pos_x, 0, false)
				assert(not left.intersects(right))
				for player in GameState.players:
					assert(player.pos_x >= CharacterStateMachine.STAGE_MIN_X_FX)
					assert(player.pos_x <= CharacterStateMachine.STAGE_MAX_X_FX)
	print("test_corner_collision_all_pairings: PASS")

func test_replay_disk_roundtrip_and_divergence() -> void:
	setup([10, 11])
	var replay := Replay.new()
	# Checkpoint partway through a motion: history is necessary, not just state.
	Replay.advance([InputFrame.new(2), InputFrame.new()])
	Replay.advance([InputFrame.new(3), InputFrame.new()])
	replay.begin("motion_checkpoint")
	replay.tick([InputFrame.new(6, InputConfig.Btn.MP), InputFrame.new()])
	for tick in 60:
		replay.tick([InputFrame.new(), InputFrame.new()])
	var before := GameState.state_hash()
	assert(replay.verify().ok and GameState.state_hash() == before)
	assert(replay.save("user://qa_replay_roundtrip.ifr") == OK)
	var loaded := Replay.new()
	assert(loaded.load_record("user://qa_replay_roundtrip.ifr") == OK)
	assert(loaded.verify().ok)
	loaded.record.frames[0].inputs[0][1] = InputConfig.Btn.HP
	var mismatch := loaded.verify()
	assert(not mismatch.ok and mismatch.frames == 1)
	assert(mismatch.differences.has("p1.active_attack_key"))
	assert(GameState.state_hash() == before)
	loaded.record.schema = -1
	assert(loaded.save("user://qa_replay_incompatible.ifr") == OK)
	assert(loaded.load_record("user://qa_replay_incompatible.ifr") == ERR_FILE_UNRECOGNIZED)
	print("test_replay_disk_roundtrip_and_divergence: PASS")
