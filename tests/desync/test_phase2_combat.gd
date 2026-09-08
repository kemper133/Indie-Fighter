extends RefCounted
## Headless assertion tests for Phase 2's collision/motion-input/hit-
## resolution logic.
##
## Run through the scene-based test harness so project autoloads such as
## GameState exist exactly as they do in the game:
##   godot --headless --path . --scene res://tests/desync/test_runner.tscn --quit-after 600
##
## Every test is a plain assert() — a failure aborts with a stack trace
## pointing at the exact assertion, no test framework needed for this scale.

func run_all() -> void:
	test_aabb_basic_overlap()
	test_world_box_mirroring()
	test_hitbox_reaches_adjacent_opponent()
	test_motion_qcf()
	test_motion_qcf_mirrored_when_facing_left()
	test_motion_dp_not_misreported_as_qcf()
	test_motion_window_excludes_old_input()
	test_charge_back_forward_and_mirroring()
	test_charge_down_up()
	test_charge_rejects_short_hold()
	test_full_hit_pipeline_unblocked()
	test_full_hit_pipeline_blocked()
	test_low_requires_crouching_guard()
	test_overhead_requires_standing_guard()
	test_attacking_player_cannot_guard()
	test_snapshot_restore_replay_is_deterministic()
	print("ALL PHASE 2 GDSCRIPT TESTS PASSED")


func test_aabb_basic_overlap() -> void:
	var a := FxAABB.new(Fx.from_int(0), Fx.from_int(0), Fx.from_int(10), Fx.from_int(10))
	var b := FxAABB.new(Fx.from_int(5), Fx.from_int(5), Fx.from_int(15), Fx.from_int(15))
	assert(a.intersects(b) and b.intersects(a))

	var c := FxAABB.new(Fx.from_int(10), Fx.from_int(0), Fx.from_int(20), Fx.from_int(10))
	assert(not a.intersects(c))  # edge-touching must not count
	print("test_aabb_basic_overlap: PASS")


func test_world_box_mirroring() -> void:
	var local := FxAABB.new(Fx.from_int(10), Fx.from_int(-40), Fx.from_int(34), Fx.from_int(-16))
	var hb := Hitbox.new(0, local, 0, 0, 0, 0, 0)
	var pos_x := Fx.from_int(100)
	var pos_y := 0

	var right := hb.world_box(pos_x, pos_y, true)
	assert(right.min_x == pos_x + Fx.from_int(10) and right.max_x == pos_x + Fx.from_int(34))

	var left := hb.world_box(pos_x, pos_y, false)
	assert(left.min_x == pos_x - Fx.from_int(34) and left.max_x == pos_x - Fx.from_int(10))
	print("test_world_box_mirroring: PASS")


func test_hitbox_reaches_adjacent_opponent() -> void:
	var attack := AttackData.test_jab()
	var hurt_local := FxAABB.new(Fx.from_int(-14), Fx.from_int(-70), Fx.from_int(14), Fx.from_int(0))
	var hurtbox := Hurtbox.new(1, hurt_local)

	var hitbox := attack.to_hitbox(0)
	var hb := hitbox.world_box(Fx.from_int(120), 0, true)

	var hu_near := hurtbox.world_box(Fx.from_int(145), 0, false)
	assert(hb.intersects(hu_near))

	var hu_far := hurtbox.world_box(Fx.from_int(200), 0, false)
	assert(not hb.intersects(hu_far))
	print("test_hitbox_reaches_adjacent_opponent: PASS")


func test_motion_qcf() -> void:
	var buf := InputBuffer.new()
	buf.set_frame(0, InputFrame.new(5, 0))
	buf.set_frame(1, InputFrame.new(2, 0))
	buf.set_frame(2, InputFrame.new(2, 0))
	buf.set_frame(3, InputFrame.new(3, 0))
	buf.set_frame(4, InputFrame.new(6, 0))
	assert(MotionInput.check(buf, 4, true) == MotionInput.Special.QCF)
	print("test_motion_qcf: PASS")


func test_motion_qcf_mirrored_when_facing_left() -> void:
	var buf := InputBuffer.new()
	buf.set_frame(0, InputFrame.new(5, 0))
	buf.set_frame(1, InputFrame.new(2, 0))
	buf.set_frame(2, InputFrame.new(1, 0))
	buf.set_frame(3, InputFrame.new(4, 0))
	assert(MotionInput.check(buf, 3, false) == MotionInput.Special.QCF)
	print("test_motion_qcf_mirrored_when_facing_left: PASS")


func test_motion_dp_not_misreported_as_qcf() -> void:
	var buf := InputBuffer.new()
	buf.set_frame(0, InputFrame.new(6, 0))
	buf.set_frame(1, InputFrame.new(2, 0))
	buf.set_frame(2, InputFrame.new(3, 0))
	assert(MotionInput.check(buf, 2, true) == MotionInput.Special.DP)
	print("test_motion_dp_not_misreported_as_qcf: PASS")


func test_motion_window_excludes_old_input() -> void:
	var buf := InputBuffer.new()
	buf.set_frame(0, InputFrame.new(2, 0))
	buf.set_frame(1, InputFrame.new(3, 0))
	buf.set_frame(2, InputFrame.new(6, 0))
	assert(MotionInput.check(buf, 20, true, 15) == MotionInput.Special.NONE)
	print("test_motion_window_excludes_old_input: PASS")


func test_charge_back_forward_and_mirroring() -> void:
	var right_facing := InputBuffer.new()
	var left_facing := InputBuffer.new()
	for frame in MotionInput.DEFAULT_CHARGE_FRAMES:
		right_facing.set_frame(frame, InputFrame.new(4, 0))
		left_facing.set_frame(frame, InputFrame.new(6, 0))
	var completion := MotionInput.DEFAULT_CHARGE_FRAMES
	right_facing.set_frame(completion, InputFrame.new(6, 0))
	left_facing.set_frame(completion, InputFrame.new(4, 0))
	assert(
		MotionInput.check(right_facing, completion, true) == MotionInput.Special.CHARGE_BACK_FORWARD
	)
	assert(
		MotionInput.check(left_facing, completion, false) == MotionInput.Special.CHARGE_BACK_FORWARD
	)
	print("test_charge_back_forward_and_mirroring: PASS")


func test_charge_down_up() -> void:
	var buf := InputBuffer.new()
	for frame in MotionInput.DEFAULT_CHARGE_FRAMES:
		buf.set_frame(frame, InputFrame.new(2, 0))
	var completion := MotionInput.DEFAULT_CHARGE_FRAMES
	buf.set_frame(completion, InputFrame.new(8, 0))
	assert(MotionInput.check(buf, completion, true) == MotionInput.Special.CHARGE_DOWN_UP)
	print("test_charge_down_up: PASS")


func test_charge_rejects_short_hold() -> void:
	var buf := InputBuffer.new()
	for frame in MotionInput.DEFAULT_CHARGE_FRAMES - 1:
		buf.set_frame(frame, InputFrame.new(4, 0))
	var completion := MotionInput.DEFAULT_CHARGE_FRAMES - 1
	buf.set_frame(completion, InputFrame.new(6, 0))
	assert(MotionInput.check(buf, completion, true) != MotionInput.Special.CHARGE_BACK_FORWARD)
	print("test_charge_rejects_short_hold: PASS")


func test_full_hit_pipeline_unblocked() -> void:
	GameState.reset(1)
	var p1: PlayerState = GameState.players[0]
	var p2: PlayerState = GameState.players[1]
	p1.pos_x = Fx.from_int(120)
	p2.pos_x = Fx.from_int(145)
	p1.facing_right = true
	p2.facing_right = false
	p1.state_id = CharacterStateId.Id.ATTACK
	p1.state_frame = 4  # first active frame of test_jab (startup=4)
	var starting_health := p2.health

	var event := {
		"hitbox": AttackData.test_jab().to_hitbox(0),
		"attacker_index": 0,
		"defender_index": 1,
	}
	var inputs: Array[InputFrame] = [InputFrame.new(), InputFrame.new()]
	SimulationStep._apply_hit(GameState.players, inputs, event)

	assert(p2.state_id == CharacterStateId.Id.HITSTUN)
	assert(p2.health == starting_health - 80)
	assert(GameState.hitstop == 4)
	print("test_full_hit_pipeline_unblocked: PASS")


func test_full_hit_pipeline_blocked() -> void:
	GameState.reset(1)
	var p1: PlayerState = GameState.players[0]
	var p2: PlayerState = GameState.players[1]
	p1.pos_x = Fx.from_int(120)
	p2.pos_x = Fx.from_int(145)
	p1.facing_right = true
	p2.facing_right = false  # p2 faces left, so holding "left" (dx=-1) is back... wait,
	# facing_right=false means forward is -1 (left); holding back means dx == +1 (right).
	p2.state_id = CharacterStateId.Id.BLOCK_STANDING
	var starting_health := p2.health

	var event := {
		"hitbox": AttackData.test_jab().to_hitbox(0),
		"attacker_index": 0,
		"defender_index": 1,
	}
	var defender_holds_back := InputFrame.new(6, 0)  # dx()=1, matches "holding back" for facing_right=false
	var inputs: Array[InputFrame] = [InputFrame.new(), defender_holds_back]
	SimulationStep._apply_hit(GameState.players, inputs, event)

	assert(p2.state_id == CharacterStateId.Id.BLOCKSTUN)
	assert(p2.health == starting_health)
	print("test_full_hit_pipeline_blocked: PASS")


func test_low_requires_crouching_guard() -> void:
	var low := CharacterData.placeholder().get_move(InputConfig.Btn.LK).to_hitbox(0)
	var stand_back := InputFrame.new(6, 0)
	var crouch_back := InputFrame.new(3, 0)
	var event := {"hitbox": low, "attacker_index": 0, "defender_index": 1}

	GameState.reset(1)
	GameState.players[1].facing_right = false
	GameState.players[1].state_id = CharacterStateId.Id.BLOCK_STANDING
	var standing_start_health := GameState.players[1].health
	var standing_inputs: Array[InputFrame] = [InputFrame.new(), stand_back]
	SimulationStep._apply_hit(GameState.players, standing_inputs, event)
	assert(GameState.players[1].health < standing_start_health)

	GameState.reset(1)
	GameState.players[1].facing_right = false
	GameState.players[1].state_id = CharacterStateId.Id.BLOCK_CROUCHING
	var crouching_start_health := GameState.players[1].health
	var crouching_inputs: Array[InputFrame] = [InputFrame.new(), crouch_back]
	SimulationStep._apply_hit(GameState.players, crouching_inputs, event)
	assert(GameState.players[1].health == crouching_start_health)
	print("test_low_requires_crouching_guard: PASS")


func test_overhead_requires_standing_guard() -> void:
	var overhead := CharacterData.placeholder().get_move(InputConfig.Btn.HP).to_hitbox(0)
	var stand_back := InputFrame.new(6, 0)
	var crouch_back := InputFrame.new(3, 0)
	var event := {"hitbox": overhead, "attacker_index": 0, "defender_index": 1}

	GameState.reset(1)
	GameState.players[1].facing_right = false
	GameState.players[1].state_id = CharacterStateId.Id.BLOCK_CROUCHING
	var crouching_start_health := GameState.players[1].health
	var crouching_inputs: Array[InputFrame] = [InputFrame.new(), crouch_back]
	SimulationStep._apply_hit(GameState.players, crouching_inputs, event)
	assert(GameState.players[1].health < crouching_start_health)

	GameState.reset(1)
	GameState.players[1].facing_right = false
	GameState.players[1].state_id = CharacterStateId.Id.BLOCK_STANDING
	var standing_start_health := GameState.players[1].health
	var standing_inputs: Array[InputFrame] = [InputFrame.new(), stand_back]
	SimulationStep._apply_hit(GameState.players, standing_inputs, event)
	assert(GameState.players[1].health == standing_start_health)
	print("test_overhead_requires_standing_guard: PASS")


func test_attacking_player_cannot_guard() -> void:
	GameState.reset(1)
	var defender := GameState.players[1]
	defender.facing_right = false
	defender.state_id = CharacterStateId.Id.ATTACK
	var event := {
		"hitbox": AttackData.test_jab().to_hitbox(0),
		"attacker_index": 0,
		"defender_index": 1,
	}
	var inputs: Array[InputFrame] = [InputFrame.new(), InputFrame.new(6, InputConfig.Btn.LP)]
	SimulationStep._apply_hit(GameState.players, inputs, event)
	assert(defender.state_id == CharacterStateId.Id.HITSTUN and defender.health < 1000)
	print("test_attacking_player_cannot_guard: PASS")


func test_snapshot_restore_replay_is_deterministic() -> void:
	GameState.reset(8675309)
	for frame in range(1, 11):
		GameState.frame = frame
		var inputs: Array[InputFrame] = [InputFrame.new(6, 0), InputFrame.new(4, 0)]
		SimulationStep.advance(inputs)

	var saved := GameState.snapshot()
	var future_inputs: Array = []
	for offset in range(1, 31):
		var p1_buttons := InputConfig.Btn.HP if offset == 12 else 0
		var pair: Array[InputFrame] = [
			InputFrame.new(6, p1_buttons),
			InputFrame.new(4, 0),
		]
		future_inputs.append(pair)

	for pair: Array[InputFrame] in future_inputs:
		GameState.frame += 1
		SimulationStep.advance(pair)
	var first_hash := GameState.state_hash()

	GameState.restore(saved)
	for pair: Array[InputFrame] in future_inputs:
		GameState.frame += 1
		SimulationStep.advance(pair)
	var replay_hash := GameState.state_hash()

	assert(first_hash == replay_hash)
	print("test_snapshot_restore_replay_is_deterministic: PASS")
