extends SceneTree
## Headless assertion tests for Phase 2's collision/motion-input/hit-
## resolution logic.
##
## Not yet wired into any CI runner — Phase 4 ("Networking") is where this
## project gets an actual desync test harness running headless Godot builds
## against each other. Until then this file exists as the executable
## specification of the behavior a Python port (used during development
## because no Godot binary was reachable from the environment that wrote
## this code) already verified line-for-line. Run manually with:
##   godot --headless -s res://tests/desync/test_phase2_combat.gd
##
## Every test is a plain assert() — a failure aborts with a stack trace
## pointing at the exact assertion, no test framework needed for this scale.

func _init() -> void:
	test_aabb_basic_overlap()
	test_world_box_mirroring()
	test_hitbox_reaches_adjacent_opponent()
	test_motion_qcf()
	test_motion_qcf_mirrored_when_facing_left()
	test_motion_dp_not_misreported_as_qcf()
	test_motion_window_excludes_old_input()
	test_full_hit_pipeline_unblocked()
	test_full_hit_pipeline_blocked()
	print("ALL PHASE 2 GDSCRIPT TESTS PASSED")
	quit()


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

	var event := {
		"hitbox": AttackData.test_jab().to_hitbox(0),
		"attacker_index": 0,
		"defender_index": 1,
	}
	var inputs: Array[InputFrame] = [InputFrame.new(), InputFrame.new()]
	SimulationStep._apply_hit(GameState.players, inputs, event)

	assert(p2.state_id == CharacterStateId.Id.HITSTUN)
	assert(p2.health == 1000 - 80)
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

	var event := {
		"hitbox": AttackData.test_jab().to_hitbox(0),
		"attacker_index": 0,
		"defender_index": 1,
	}
	var defender_holds_back := InputFrame.new(6, 0)  # dx()=1, matches "holding back" for facing_right=false
	var inputs: Array[InputFrame] = [InputFrame.new(), defender_holds_back]
	SimulationStep._apply_hit(GameState.players, inputs, event)

	assert(p2.state_id == CharacterStateId.Id.BLOCKSTUN)
	assert(p2.health == 1000)
	print("test_full_hit_pipeline_blocked: PASS")
