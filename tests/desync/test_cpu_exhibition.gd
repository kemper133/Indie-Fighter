extends RefCounted
## Headless coverage for deterministic single-player exhibition input.

const CharacterRoster = preload("res://scripts/simulation/combat/character_roster.gd")
const CpuControllerScript = preload("res://scripts/simulation/input/cpu_controller.gd")
const CharacterSelectView = preload("res://scripts/rendering/character_select_view.gd")
const CombatHud = preload("res://scripts/rendering/combat_hud.gd")
const CombatSession = preload("res://scripts/rendering/combat_session.gd")
const TitleMenuView = preload("res://scripts/rendering/title_menu.gd")


func run_all() -> void:
	test_difficulty_profiles_scale_behavior()
	test_exhibition_configuration_survives_snapshot_restore()
	test_cpu_decision_is_repeatable_and_does_not_advance_rng()
	test_cpu_approaches_from_long_range()
	test_hard_cpu_reacts_before_easy_cpu()
	test_cpu_qcf_uses_real_buffered_inputs()
	test_simulation_run_records_cpu_input()
	test_each_difficulty_engages_and_lands_an_attack()
	test_exhibition_character_select_needs_only_p1_ready()
	test_exhibition_labels_and_rematch_preserve_difficulty()
	test_demo_controls_both_fighters_and_replays()
	test_demo_automatically_rematches()
	test_demo_mirror_matches_finish()
	print("ALL CPU EXHIBITION TESTS PASSED")


func test_demo_controls_both_fighters_and_replays() -> void:
	GameState.reset(97, CharacterRoster.DEFAULT_MATCHUP, 0,
		GameState.MatchMode.DEMO, GameState.CpuDifficulty.HARD)
	var saved := GameState.snapshot()
	# Human attack buttons must not leak into either CPU's captured input.
	Input.action_press("p1_hp")
	Input.action_press("p2_hp")
	GameState.frame = 1
	SimulationStep.run()
	assert(GameState.input_buffers[0].get_frame(1).dir == 6)
	assert(GameState.input_buffers[1].get_frame(1).dir == 4)
	assert(GameState.input_buffers[0].get_frame(1).buttons == 0)
	assert(GameState.input_buffers[1].get_frame(1).buttons == 0)
	Input.action_release("p1_hp")
	Input.action_release("p2_hp")
	var attacks: Array[int] = [0, 0]
	for frame_number in range(2, 901):
		GameState.frame = frame_number
		SimulationStep.run()
		for i in 2:
			# Starting a new round replaces the input buffers after capture.
			var recorded := GameState.input_buffers[i].get_frame(frame_number)
			if recorded != null and recorded.buttons != 0:
				attacks[i] += 1
	assert(attacks[0] > 0 and attacks[1] > 0)
	var expected_hash := GameState.state_hash()
	GameState.restore(saved)
	assert(GameState.is_demo())
	assert(GameState.cpu_difficulty == GameState.CpuDifficulty.HARD)
	for frame_number in range(1, 901):
		GameState.frame = frame_number
		SimulationStep.run()
	assert(GameState.state_hash() == expected_hash)
	print("test_demo_controls_both_fighters_and_replays: PASS")


func test_demo_mirror_matches_finish() -> void:
	for character_id in CharacterRoster.PLAYTEST_IDS:
		for difficulty in 3:
			GameState.start_match([character_id, character_id], 51000 + difficulty,
				0, GameState.MatchMode.DEMO, difficulty)
			for tick in 12000:
				GameState.frame += 1
				SimulationStep.run()
				if GameState.round_phase == GameState.RoundPhase.MATCH_OVER:
					break
			assert(GameState.match_winner in [0, 1],
				"CPU mirror match remained locked in double KOs: %d difficulty %d" % [character_id, difficulty])
	print("test_demo_mirror_matches_finish: PASS")


func test_demo_automatically_rematches() -> void:
	assert(TitleMenuView.ITEMS.has("DEMO MODE"))
	GameState.start_match(CharacterRoster.DEFAULT_MATCHUP, 98, 0,
		GameState.MatchMode.DEMO, GameState.CpuDifficulty.HARD)
	var hud := CombatHud.new()
	assert(hud._competitor_name(0) == "CPU 1")
	assert(hud._competitor_name(1) == "CPU 2")
	hud.free()
	var session := CombatSession.new()
	GameState.round_phase = GameState.RoundPhase.MATCH_OVER
	session.advance_demo(3.0)
	assert(GameState.round_phase == GameState.RoundPhase.MATCH_OVER)
	session.advance_demo(1.0)
	assert(GameState.round_phase == GameState.RoundPhase.INTRO)
	assert(GameState.is_demo())
	assert(GameState.cpu_difficulty == GameState.CpuDifficulty.HARD)
	assert(session.demo_result_time == 0.0)
	session.free()
	print("test_demo_automatically_rematches: PASS")


func test_difficulty_profiles_scale_behavior() -> void:
	var easy := CpuControllerScript.difficulty_profile(GameState.CpuDifficulty.EASY)
	var normal := CpuControllerScript.difficulty_profile(GameState.CpuDifficulty.NORMAL)
	var hard := CpuControllerScript.difficulty_profile(GameState.CpuDifficulty.HARD)
	assert(easy["reaction_frames"] > normal["reaction_frames"])
	assert(normal["reaction_frames"] > hard["reaction_frames"])
	assert(easy["attack_delay"] > normal["attack_delay"])
	assert(normal["attack_delay"] > hard["attack_delay"])
	assert(easy["guard_chance"] < normal["guard_chance"])
	assert(normal["guard_chance"] < hard["guard_chance"])
	assert(easy["special_chance"] < normal["special_chance"])
	assert(normal["special_chance"] < hard["special_chance"])
	print("test_difficulty_profiles_scale_behavior: PASS")


func test_exhibition_configuration_survives_snapshot_restore() -> void:
	GameState.reset(
		71,
		CharacterRoster.DEFAULT_MATCHUP,
		2,
		GameState.MatchMode.EXHIBITION,
		GameState.CpuDifficulty.HARD
	)
	assert(GameState.is_exhibition())
	var saved := GameState.snapshot()
	var expected_hash := GameState.state_hash()
	GameState.cpu_difficulty = GameState.CpuDifficulty.EASY
	assert(GameState.state_hash() != expected_hash)
	GameState.restore(saved)
	assert(GameState.cpu_difficulty == GameState.CpuDifficulty.HARD)
	assert(GameState.state_hash() == expected_hash)
	GameState.reset(
		72,
		CharacterRoster.DEFAULT_MATCHUP,
		0,
		GameState.MatchMode.VERSUS,
		GameState.CpuDifficulty.HARD
	)
	assert(GameState.cpu_difficulty == GameState.CpuDifficulty.NORMAL)
	print("test_exhibition_configuration_survives_snapshot_restore: PASS")


func test_cpu_decision_is_repeatable_and_does_not_advance_rng() -> void:
	GameState.reset(
		72,
		CharacterRoster.DEFAULT_MATCHUP,
		0,
		GameState.MatchMode.EXHIBITION,
		GameState.CpuDifficulty.NORMAL
	)
	GameState.frame = 20
	var rng_before := GameState.rng.state
	var first := CpuControllerScript.generate_input()
	var second := CpuControllerScript.generate_input()
	assert(first.is_equal(second))
	assert(GameState.rng.state == rng_before)
	print("test_cpu_decision_is_repeatable_and_does_not_advance_rng: PASS")


func test_cpu_approaches_from_long_range() -> void:
	GameState.reset(
		73,
		CharacterRoster.DEFAULT_MATCHUP,
		0,
		GameState.MatchMode.EXHIBITION,
		GameState.CpuDifficulty.EASY
	)
	GameState.frame = 1
	var input := CpuControllerScript.generate_input()
	assert(not GameState.players[1].facing_right)
	assert(input.dir == 4 and input.buttons == 0)
	print("test_cpu_approaches_from_long_range: PASS")


func test_hard_cpu_reacts_before_easy_cpu() -> void:
	var chosen_seed := -1
	for seed in range(1, 100):
		_prepare_overhead_threat(seed, GameState.CpuDifficulty.HARD)
		if CpuControllerScript.generate_input().dir == 6:
			chosen_seed = seed
			break
	assert(chosen_seed >= 0)

	_prepare_overhead_threat(chosen_seed, GameState.CpuDifficulty.HARD)
	var hard_input := CpuControllerScript.generate_input()
	_prepare_overhead_threat(chosen_seed, GameState.CpuDifficulty.EASY)
	var easy_input := CpuControllerScript.generate_input()
	assert(hard_input.dir == 6)
	assert(easy_input.dir != 6)
	print("test_hard_cpu_reacts_before_easy_cpu: PASS")


func _prepare_overhead_threat(seed: int, difficulty: int) -> void:
	GameState.reset(
		seed,
		CharacterRoster.DEFAULT_MATCHUP,
		0,
		GameState.MatchMode.EXHIBITION,
		difficulty
	)
	GameState.frame = 103
	GameState.players[0].pos_x = Fx.from_int(150)
	GameState.players[1].pos_x = Fx.from_int(190)
	GameState.players[0].state_id = CharacterStateId.Id.ATTACK
	GameState.players[0].state_frame = 3
	GameState.players[0].active_attack_key = InputConfig.Btn.HP


func test_cpu_qcf_uses_real_buffered_inputs() -> void:
	var chosen_seed := -1
	for seed in range(1, 300):
		_prepare_special_opportunity(seed)
		if CpuControllerScript.generate_input().dir == 2:
			chosen_seed = seed
			break
	assert(chosen_seed >= 0)
	_prepare_special_opportunity(chosen_seed)

	var produced_dirs: Array[int] = []
	for step_index in 3:
		var cpu_input := CpuControllerScript.generate_input()
		produced_dirs.append(cpu_input.dir)
		GameState.input_buffers[0].set_frame(GameState.frame, InputFrame.new())
		GameState.input_buffers[1].set_frame(GameState.frame, cpu_input)
		var inputs: Array[InputFrame] = [InputFrame.new(), cpu_input]
		SimulationStep.advance(inputs)
		if step_index < 2:
			GameState.frame += 1

	assert(produced_dirs == [2, 1, 4])
	assert(GameState.players[1].state_id == CharacterStateId.Id.ATTACK)
	assert(
		GameState.players[1].active_attack_key
		== CharacterRoster.create(CharacterRoster.Id.NATHAN_BLACK).signature_move_key
	)
	print("test_cpu_qcf_uses_real_buffered_inputs: PASS")


func _prepare_special_opportunity(seed: int) -> void:
	GameState.reset(
		seed,
		[CharacterRoster.Id.BIG_MONSTER, CharacterRoster.Id.NATHAN_BLACK],
		0,
		GameState.MatchMode.EXHIBITION,
		GameState.CpuDifficulty.HARD
	)
	GameState.frame = 100
	GameState.players[0].pos_x = Fx.from_int(150)
	GameState.players[1].pos_x = Fx.from_int(190)
	GameState.players[1].state_frame = 10


func test_simulation_run_records_cpu_input() -> void:
	GameState.reset(
		74,
		CharacterRoster.DEFAULT_MATCHUP,
		0,
		GameState.MatchMode.EXHIBITION,
		GameState.CpuDifficulty.EASY
	)
	GameState.frame = 1
	SimulationStep.run()
	var cpu_input := GameState.input_buffers[1].get_frame(1)
	assert(cpu_input != null and cpu_input.dir == 4)
	print("test_simulation_run_records_cpu_input: PASS")


func test_each_difficulty_engages_and_lands_an_attack() -> void:
	for difficulty in [
		GameState.CpuDifficulty.EASY,
		GameState.CpuDifficulty.NORMAL,
		GameState.CpuDifficulty.HARD,
	]:
		GameState.reset(
			800 + difficulty,
			CharacterRoster.DEFAULT_MATCHUP,
			0,
			GameState.MatchMode.EXHIBITION,
			difficulty
		)
		var starting_health := GameState.players[0].health
		var attack_entries := 0
		var was_attacking := false
		for frame_number in range(1, 721):
			GameState.frame = frame_number
			var p1_input := InputFrame.new()
			var cpu_input := CpuControllerScript.generate_input()
			GameState.input_buffers[0].set_frame(frame_number, p1_input)
			GameState.input_buffers[1].set_frame(frame_number, cpu_input)
			var inputs: Array[InputFrame] = [p1_input, cpu_input]
			SimulationStep.advance(inputs)
			var is_attacking := (
				GameState.players[1].state_id == CharacterStateId.Id.ATTACK
			)
			if is_attacking and not was_attacking:
				attack_entries += 1
			was_attacking = is_attacking
			if GameState.players[0].health < starting_health:
				break
		assert(attack_entries > 0)
		assert(GameState.players[0].health < starting_health)
	print("test_each_difficulty_engages_and_lands_an_attack: PASS")


func test_exhibition_character_select_needs_only_p1_ready() -> void:
	var select_view := CharacterSelectView.new()
	select_view.selected_mode = GameState.MatchMode.EXHIBITION
	select_view.confirmed = [true, false]
	assert(select_view._selection_complete())
	select_view.selected_mode = GameState.MatchMode.VERSUS
	assert(not select_view._selection_complete())
	select_view.free()
	print("test_exhibition_character_select_needs_only_p1_ready: PASS")


func test_exhibition_labels_and_rematch_preserve_difficulty() -> void:
	assert(TitleMenuView.ITEMS.has("1P EXHIBITION"))
	GameState.start_match(
		CharacterRoster.DEFAULT_MATCHUP,
		75,
		0,
		GameState.MatchMode.EXHIBITION,
		GameState.CpuDifficulty.HARD
	)
	var hud := CombatHud.new()
	assert(hud._competitor_name(1) == "CPU")
	hud.free()
	var session := CombatSession.new()
	session.rematch(76)
	assert(GameState.is_exhibition())
	assert(GameState.cpu_difficulty == GameState.CpuDifficulty.HARD)
	session.free()
	print("test_exhibition_labels_and_rematch_preserve_difficulty: PASS")
