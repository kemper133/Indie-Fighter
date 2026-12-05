extends RefCounted
const Model = preload("res://scripts/rendering/animation_review_model.gd")
const Roster = preload("res://scripts/simulation/combat/character_roster.gd")

func run_all() -> void:
	test_review_move_coverage_and_isolation()
	test_review_frame_controls()
	test_review_pair_selection()

func test_review_move_coverage_and_isolation() -> void:
	var before := GameState.state_hash()
	var model := Model.new()
	for id in Roster.PLAYTEST_IDS:
		model.select_fighter(id)
		assert(model.move_keys.size() == model.data.moves.size() + 1 + int(model.data.taunt_enabled))
		for index in model.move_keys.size():
			model.select_move(index)
			assert(model.frame == 0)
			for direction in [true, false]:
				model.facing_right = direction
				for frame in model.total_frames():
					model.seek(frame)
					var player := model.make_player()
					assert(player.character_id == id and player.facing_right == direction)
					assert(player.state_frame == frame)
					assert(not GameState.players.has(player))
					assert(not model.move_label(index).is_empty())
					assert(not model.phase().is_empty())
	assert(GameState.state_hash() == before)
	print("test_review_move_coverage_and_isolation: PASS")

func test_review_frame_controls() -> void:
	var model := Model.new()
	model.step(-1)
	assert(model.frame == 47 and not model.playing)
	model.step(1)
	assert(model.frame == 0)
	model.seek(10000)
	assert(model.frame == 47)
	model.seek(-1)
	assert(model.frame == 0)
	model.advance(1.0)
	assert(model.frame == 0)
	model.playing = true
	model.advance(1.0)
	assert(model.frame == 15)
	model.select_move(1)
	assert(model.frame == 0 and model.remainder == 0.0)
	var attack := model.attack()
	model.seek(attack.startup_frames - 1)
	assert(model.phase() == "STARTUP")
	model.step(1)
	assert(model.phase() == "ACTIVE")
	model.seek(attack.startup_frames + attack.active_frames)
	assert(model.phase() == "RECOVERY")
	print("test_review_frame_controls: PASS")

func test_review_pair_selection() -> void:
	var model := Model.new()
	for id in Roster.PLAYTEST_IDS:
		model.select_fighter(id)
		model.select_move(model.move_keys.find(model.data.signature_move_key))
		assert(model.can_pair() == (id in [Roster.Id.NATHAN_BLACK, Roster.Id.KEMPER]))
		for opponent_id in Roster.PLAYTEST_IDS:
			model.opponent = Roster.create(opponent_id)
			for direction in [true, false]:
				model.facing_right = direction
				var victim := model.make_player(true)
				assert(victim.character_id == opponent_id)
				assert(victim.facing_right != direction)
		model.select_move(model.move_keys.find(model.data.secondary_move_key))
		assert(not model.can_pair())
	print("test_review_pair_selection: PASS")
