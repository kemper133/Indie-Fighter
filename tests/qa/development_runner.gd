extends Node
const Roster = preload("res://scripts/simulation/combat/character_roster.gd")
const Replay = preload("res://scripts/diagnostics/replay_record.gd")
const OUTPUT := "res://outputs/development-qa"
var failures: Array[String] = []
var cases: Array = []
var replay_frames := 0
var current: Replay

func _ready() -> void:
	GameState.simulation_enabled = false
	DirAccess.make_dir_recursive_absolute(OUTPUT)
	call_deferred("run")

func require(condition: bool, message: String) -> void:
	if condition:
		return
	var label: String = current.record.label if current != null else "suite"
	var full := label + ": " + message
	if not failures.has(full):
		failures.append(full)
		push_error(full)
		if current != null:
			current.save(OUTPUT + "/failure_%s.ifr" % label)

static func command(data: CharacterData, key: int, facing: bool) -> Array[InputFrame]:
	var inputs: Array[InputFrame] = []
	if key >= CharacterData.AIR_NORMAL_KEY_BASE:
		inputs.append(InputFrame.new(8))
		inputs.append(InputFrame.new(5, key - CharacterData.AIR_NORMAL_KEY_BASE))
		return inputs
	for binding in data.special_bindings:
		if binding.move_key != key:
			continue
		if binding.motion in [MotionInput.Special.CHARGE_BACK_FORWARD, MotionInput.Special.CHARGE_DOWN_UP]:
			var hold := 4 if binding.motion == MotionInput.Special.CHARGE_BACK_FORWARD else 2
			var release := 6 if binding.motion == MotionInput.Special.CHARGE_BACK_FORWARD else 8
			for tick in MotionInput.DEFAULT_CHARGE_FRAMES:
				inputs.append(InputFrame.new(hold if facing else MotionInput._mirror(hold)))
			inputs.append(InputFrame.new(release if facing else MotionInput._mirror(release), binding.button))
			return inputs
		var pattern: Array = MotionInput._PATTERNS[binding.motion]
		for index in pattern.size():
			inputs.append(InputFrame.new(pattern[index] if facing else MotionInput._mirror(pattern[index]),
				binding.button if index == pattern.size() - 1 else 0))
		return inputs
	inputs.append(InputFrame.new(5, InputConfig.Btn.TAUNT if key == -2 else key))
	return inputs

func setup(ids: Array, facing: bool, distance: int = 34) -> void:
	GameState.reset(7321, ids)
	GameState.players[0].pos_x = Fx.from_int(160 if facing else 224)
	GameState.players[1].pos_x = GameState.players[0].pos_x + Fx.from_int(distance if facing else -distance)
	CharacterStateMachine.update_facing(GameState.players)

func run_move(id: int, key: int, facing: bool, outcome: String, opponent_id: int = Roster.Id.NATHAN_BLACK) -> void:
	setup([id, opponent_id], facing, 180 if outcome == "whiff" else 34)
	# Keep both fixtures within the actual stage for the long-range case.
	if outcome == "whiff":
		GameState.players[0].pos_x = Fx.from_int(80 if facing else 304)
		GameState.players[1].pos_x = Fx.from_int(304 if facing else 80)
	var data := SimulationStep.character_data(0)
	var attack := data.get_move(key)
	var initial_health := GameState.players[1].health
	current = Replay.new()
	current.begin("move_%d_%d_%d_%s_v%d" % [id, key, int(facing), outcome, opponent_id])
	var defender_dir := 5
	if outcome == "block":
		defender_dir = 6 if facing else 4
		if attack.guard_type == AttackData.GuardType.LOW:
			defender_dir = 3 if facing else 1
	for input in command(data, key, facing):
		current.tick([input, InputFrame.new(defender_dir)])
	var player: PlayerState = GameState.players[0]
	require(player.state_id == (CharacterStateId.Id.TAUNT if key == -2 else CharacterStateId.Id.ATTACK), "command did not start expected state")
	if key != -2:
		require(player.active_attack_key == key, "command selected wrong move")
	var hit_events := 0
	var block_frames := 0
	var old_health := GameState.players[1].health
	var duration := CharacterStateMachine.TAUNT_FRAMES if key == -2 else attack.total_frames()
	for tick in duration + 90:
		current.tick([InputFrame.new(), InputFrame.new(defender_dir)])
		if GameState.players[1].health < old_health:
			hit_events += 1
		old_health = GameState.players[1].health
		if GameState.players[1].state_id == CharacterStateId.Id.BLOCKSTUN:
			block_frames += 1
		require(GameState.players[0].pos_y <= 0, "fighter below floor")
	if key == -2 or outcome in ["whiff", "block"]:
		require(GameState.players[1].health == initial_health, "unexpected damage")
	else:
		require(hit_events == 1, "expected exactly one damage event, got %d" % hit_events)
		require(GameState.players[1].health == initial_health - attack.damage, "damage differs from move data")
	if outcome == "block":
		require(block_frames > 0, "guard case never made contact")
	require(player.state_id == CharacterStateId.Id.IDLE and player.pos_y == 0, "did not recover and land")
	var replay_result := current.verify()
	replay_frames += replay_result.frames
	require(replay_result.ok, "replay mismatch: " + JSON.stringify(replay_result))
	cases.append({"label": current.record.label, "frames": current.record.frames.size(), "hits": hit_events, "block_frames": block_frames})
	# Keep representative disk-reloadable examples, not hundreds of duplicate files.
	if key == data.signature_move_key and facing and outcome == "hit":
		require(current.save(OUTPUT + "/sample_%d.ifr" % id) == OK, "could not save replay")
		var loaded := Replay.new()
		require(loaded.load_record(OUTPUT + "/sample_%d.ifr" % id) == OK, "could not reload replay")
		require(loaded.verify().ok, "disk replay mismatch")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if "--replay" in args:
		var index := args.find("--replay") + 1
		if index >= args.size():
			push_error("--replay requires a path")
			get_tree().quit(1)
			return
		current = Replay.new()
		var error := current.load_record(args[index])
		if error != OK:
			push_error("Invalid/incompatible QA replay: %s" % error)
			get_tree().quit(1)
			return
		var result := current.verify()
		print("REPLAY RESULT: ", JSON.stringify(result))
		get_tree().quit(0 if result.ok else 1)
		return
	for id in Roster.PLAYTEST_IDS:
		var data := Roster.create(id)
		for key: int in data.moves:
			for facing in [true, false]:
				for outcome in ["hit", "block", "whiff"]:
					# Air attacks can legitimately fly above a stationary hurtbox.
					# Their guaranteed contract is command, recovery, landing and replay.
					if key >= CharacterData.AIR_NORMAL_KEY_BASE and outcome != "whiff":
						continue
					run_move(id, key, facing, outcome)
		if data.taunt_enabled:
			for facing in [true, false]:
				run_move(id, -2, facing, "whiff")
		write_report()
		print("INPUT MATRIX fighter %d: %d cases, %d failures" % [id, cases.size(), failures.size()])
		await get_tree().process_frame
	for id in [Roster.Id.NATHAN_BLACK, Roster.Id.KEMPER]:
		for opponent in Roster.PLAYTEST_IDS:
			for facing in [true, false]:
				for outcome in ["hit", "block", "whiff"]:
					run_move(id, Roster.create(id).signature_move_key, facing, outcome, opponent)
				run_interruption(id, opponent, facing)
	write_report()
	print("DEVELOPMENT QA COMPLETE: %d cases, %d replay frames, %d failures" % [cases.size(), replay_frames, failures.size()])
	get_tree().quit(0 if failures.is_empty() else 1)

func run_interruption(id: int, opponent: int, facing: bool) -> void:
	setup([id, opponent], facing)
	var data := SimulationStep.character_data(0)
	current = Replay.new()
	current.begin("interrupt_%d_%d_%d" % [id, opponent, int(facing)])
	# Start the jab during the motion so even the slowest opponent LP lands
	# before the signature's first active frame, without posing either fighter.
	var inputs := command(data, data.signature_move_key, facing)
	for index in inputs.size():
		current.tick([inputs[index], InputFrame.new(5, InputConfig.Btn.LP if index == 0 else 0)])
	var interrupted := false
	for tick in 100:
		current.tick([InputFrame.new(), InputFrame.new()])
		interrupted = interrupted or GameState.players[0].state_id == CharacterStateId.Id.HITSTUN
	require(interrupted, "signature was not interrupted during startup")
	require(GameState.players[1].health == SimulationStep.character_data(1).max_health, "interrupted signature still dealt damage")
	var result := current.verify()
	require(result.ok, "interruption replay failed")
	replay_frames += result.frames
	cases.append({"label": current.record.label, "frames": current.record.frames.size(), "interrupted": interrupted})

func write_report() -> void:
	var file := FileAccess.open(OUTPUT + "/input_matrix.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({"cases": cases, "replay_frames": replay_frames,
		"failures": failures, "version": SessionSettings.PLAYTEST_VERSION}, "\t"))
