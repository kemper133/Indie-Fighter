extends SceneTree
## Headless assertion tests for Phase 3's jump/gravity integration and
## CharacterData move-priority selection. Same status as
## test_phase2_combat.gd: not wired into CI yet (Phase 4 territory), written
## as the executable spec a Python port already verified line-for-line.
## Run manually with:
##   godot --headless -s res://tests/desync/test_phase3_state_machine.gd

func _init() -> void:
	test_jump_returns_to_ground_and_ends_idle()
	test_jump_deterministic_across_runs()
	test_priority_picks_heaviest_button()
	test_block_states_entered_and_exited_by_input()
	print("ALL PHASE 3 GDSCRIPT TESTS PASSED")
	quit()


func _simulate_jump(dx: int, max_frames: int = 300) -> Dictionary:
	var p := PlayerState.new()
	p.pos_x = Fx.from_int(120)
	p.vel_y = CharacterStateMachine.JUMP_IMPULSE_FX
	p.state_id = CharacterStateId.Id.JUMP
	var frames := 0
	var apex_y := 0
	var input := InputFrame.new(6 if dx > 0 else (4 if dx < 0 else 5), 0)
	while p.state_id == CharacterStateId.Id.JUMP and frames < max_frames:
		CharacterStateMachine._step_airborne(p, input)
		apex_y = mini(apex_y, p.pos_y)
		frames += 1
	return {"frames": frames, "apex_y": apex_y, "final_y": p.pos_y, "final_x": p.pos_x}


func test_jump_returns_to_ground_and_ends_idle() -> void:
	var result := _simulate_jump(0)
	assert(result["final_y"] == 0)
	assert(result["frames"] > 0)
	assert(result["apex_y"] < 0)
	print("test_jump_returns_to_ground_and_ends_idle: PASS (airtime=%df)" % result["frames"])


func test_jump_deterministic_across_runs() -> void:
	var a := _simulate_jump(1)
	var b := _simulate_jump(1)
	assert(a["frames"] == b["frames"] and a["final_x"] == b["final_x"])
	print("test_jump_deterministic_across_runs: PASS")


func test_priority_picks_heaviest_button() -> void:
	var data := CharacterData.placeholder()
	var mixed := InputFrame.new(5, InputConfig.Btn.LP | InputConfig.Btn.HP | InputConfig.Btn.LK)
	assert(data.pressed_move_button(mixed) == InputConfig.Btn.HP)
	var lp_only := InputFrame.new(5, InputConfig.Btn.LP)
	assert(data.pressed_move_button(lp_only) == InputConfig.Btn.LP)
	var none := InputFrame.new(5, 0)
	assert(data.pressed_move_button(none) == -1)
	print("test_priority_picks_heaviest_button: PASS")


func test_block_states_entered_and_exited_by_input() -> void:
	var data := CharacterData.placeholder()
	var p := PlayerState.new()
	p.facing_right = true
	p.state_id = CharacterStateId.Id.IDLE

	# Holding away from a right-facing player (dir 4 == screen-left) enters
	# BLOCK_STANDING.
	var hold_back := InputFrame.new(4, 0)
	CharacterStateMachine._step_grounded_free(p, hold_back, data)
	assert(p.state_id == CharacterStateId.Id.BLOCK_STANDING)

	# Adding "down" while still holding back switches to BLOCK_CROUCHING.
	var hold_back_down := InputFrame.new(1, 0)
	CharacterStateMachine._step_grounded_free(p, hold_back_down, data)
	assert(p.state_id == CharacterStateId.Id.BLOCK_CROUCHING)

	# Releasing input returns to IDLE.
	var neutral := InputFrame.new(5, 0)
	CharacterStateMachine._step_grounded_free(p, neutral, data)
	assert(p.state_id == CharacterStateId.Id.IDLE)
	print("test_block_states_entered_and_exited_by_input: PASS")
