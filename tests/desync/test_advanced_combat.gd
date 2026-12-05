extends RefCounted
const Roster = preload("res://scripts/simulation/combat/character_roster.gd")
const Replay = preload("res://scripts/diagnostics/replay_record.gd")

func run_all() -> void:
	test_air_contact_guard_and_replay_matrix()
	test_crossup_updates_free_facing_but_locks_attack_facing()
	test_held_recovery_input_requires_new_press()
	test_replay_crosses_round_and_input_buffer_reset()

func setup(opponent: int, facing: bool) -> void:
	GameState.reset(305, [Roster.Id.LUCHADOR, opponent])
	GameState.players[0].pos_x = Fx.from_int(160 if facing else 224)
	GameState.players[1].pos_x = GameState.players[0].pos_x + Fx.from_int(34 if facing else -34)
	CharacterStateMachine.update_facing(GameState.players)

func test_air_contact_guard_and_replay_matrix() -> void:
	var data := Roster.create(Roster.Id.LUCHADOR)
	var cases := 0
	var contacts := 0
	for opponent in Roster.PLAYTEST_IDS:
		for facing in [true, false]:
			for key: int in data.air_normal_keys.values():
				var landed := false
				for delay in [1, 4, 24, 60]:
					for guard in [false, true]:
						setup(opponent, facing)
						var replay := Replay.new()
						replay.begin("air_contact")
						var away := (6 if facing else 4) if guard else 5
						var health := GameState.players[1].health
						replay.tick([InputFrame.new(8), InputFrame.new(away)])
						for tick in delay - 1:
							replay.tick([InputFrame.new(), InputFrame.new(away)])
						replay.tick([InputFrame.new(5, key - CharacterData.AIR_NORMAL_KEY_BASE), InputFrame.new(away)])
						assert(GameState.players[0].active_attack_key == key)
						var hit_count := 0
						var old_health := health
						for tick in 120:
							replay.tick([InputFrame.new(), InputFrame.new(away)])
							if GameState.players[1].health < old_health:
								hit_count += 1
							old_health = GameState.players[1].health
						assert(hit_count <= 1)
						assert(old_health == health or old_health == health - data.get_move(key).damage)
						if guard:
							assert(old_health == health, "Correct standing guard failed against an air mid/overhead")
						else:
							landed = landed or hit_count == 1
							contacts += hit_count
						assert(GameState.players[0].pos_y == 0 and GameState.players[0].state_id == CharacterStateId.Id.IDLE)
						assert(replay.verify().ok)
						cases += 1
				assert(landed, "Air normal never made contact at tested timings")
	print("test_air_contact_guard_and_replay_matrix: PASS (%d cases, %d unblocked contacts)" % [cases, contacts])

func test_crossup_updates_free_facing_but_locks_attack_facing() -> void:
	for facing in [true, false]:
		setup(Roster.Id.NATHAN_BLACK, facing)
		GameState.players[1].pos_x = GameState.players[0].pos_x + Fx.from_int(100 if facing else -100)
		Replay.advance([InputFrame.new(9 if facing else 7), InputFrame.new()])
		var crossed := false
		for tick in 80:
			Replay.advance([InputFrame.new(6 if facing else 4), InputFrame.new()])
			var player: PlayerState = GameState.players[0]
			# Equal X deliberately makes both face right; it is not yet a cross-up.
			var past := player.pos_x > GameState.players[1].pos_x if facing else player.pos_x < GameState.players[1].pos_x
			if past and player.facing_right != facing:
				crossed = true
				assert(player.pos_y < 0)
				assert(GameState.players[1].facing_right == facing)
				Replay.advance([InputFrame.new(5, InputConfig.Btn.LP), InputFrame.new()])
				assert(player.state_id == CharacterStateId.Id.ATTACK)
				var locked := player.facing_right
				for frame in 8:
					Replay.advance([InputFrame.new(4 if locked else 6), InputFrame.new()])
					assert(player.facing_right == locked)
				break
		assert(crossed, "Forward jump did not cross opponent")
	print("test_crossup_updates_free_facing_but_locks_attack_facing: PASS")

func test_held_recovery_input_requires_new_press() -> void:
	for id in Roster.PLAYTEST_IDS:
		GameState.reset(1, [id, id])
		Replay.advance([InputFrame.new(5, InputConfig.Btn.HP), InputFrame.new()])
		for tick in 70:
			Replay.advance([InputFrame.new(5, InputConfig.Btn.LP), InputFrame.new()])
		assert(GameState.players[0].state_id == CharacterStateId.Id.IDLE)
		Replay.advance([InputFrame.new(), InputFrame.new()])
		Replay.advance([InputFrame.new(5, InputConfig.Btn.LP), InputFrame.new()])
		assert(GameState.players[0].active_attack_key == InputConfig.Btn.LP)
	print("test_held_recovery_input_requires_new_press: PASS")

func test_replay_crosses_round_and_input_buffer_reset() -> void:
	GameState.reset(77, [10, 11])
	GameState.round_timer = 2
	GameState.players[1].health = 1
	var replay := Replay.new()
	replay.begin("round_boundary")
	for tick in GameState.ROUND_OVER_FRAMES + GameState.INTRO_FRAMES + 10:
		replay.tick([InputFrame.new(2 if tick % 2 == 0 else 6), InputFrame.new()])
	assert(GameState.round_number == 2 and GameState.round_phase == GameState.RoundPhase.FIGHT)
	assert(replay.verify().ok)
	print("test_replay_crosses_round_and_input_buffer_reset: PASS")
