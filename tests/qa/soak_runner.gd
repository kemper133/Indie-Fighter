extends Node
## Bounded offline soak. No wall-clock timing or human inputs drive gameplay.
const Roster = preload("res://scripts/simulation/combat/character_roster.gd")
const MAX_FRAMES := 24000
const OUTPUT := "res://outputs/overnight-qa/soak_results.json"
var failures: Array[String] = []
var cases: Array[Dictionary] = []
var total_frames := 0

func _ready() -> void:
	GameState.simulation_enabled = false
	call_deferred("run")

func require(condition: bool, message: String) -> void:
	if not condition and not failures.has(message):
		failures.append(message)
		push_error(message)

func run() -> void:
	var started := Time.get_ticks_msec()
	for p1 in Roster.PLAYTEST_IDS:
		for p2 in Roster.PLAYTEST_IDS:
			for difficulty in 3:
				for seed_index in 2:
					var seed_value: int = 51000 + p1 * 1000 + p2 * 100 + difficulty * 10 + seed_index
					var label := "%d/%d/d%d/s%d" % [p1, p2, difficulty, seed_value]
					GameState.start_match([p1, p2], seed_value, (p1 + p2 + seed_index) % 4, GameState.MatchMode.DEMO, difficulty)
					GameState.simulation_enabled = false
					var attacks := [0, 0]
					var damage_events := [0, 0]
					var checkpoint: Dictionary = {}
					var checkpoint_buffers: Array = []
					var checkpoint_frame := 0
					var replay_hashes: Array[int] = []
					for tick in range(1, MAX_FRAMES + 1):
						var old_health := [GameState.players[0].health, GameState.players[1].health]
						GameState.frame += 1
						SimulationStep.run()
						total_frames += 1
						for i in 2:
							var player: PlayerState = GameState.players[i]
							var data := SimulationStep.character_data(i)
							require(player.health >= 0 and player.health <= data.max_health, label + " health out of range")
							require(player.pos_y <= 0, label + " below floor")
							require(player.pos_x >= CharacterStateMachine.STAGE_MIN_X_FX and player.pos_x <= CharacterStateMachine.STAGE_MAX_X_FX, label + " outside stage")
							if player.state_id == CharacterStateId.Id.ATTACK:
								var move := data.get_move(player.active_attack_key)
								require(move != null, label + " invalid attack")
								if move != null:
									require(player.state_frame < move.total_frames(), label + " attack stuck")
								if player.state_frame == 0:
									attacks[i] += 1
							if player.health < old_health[i]:
								damage_events[i] += 1
						# Replay a segment in the middle of live combat, preserving
						# the external input log separately from rollback state.
						if tick == 1200:
							checkpoint = GameState.snapshot()
							checkpoint_frame = GameState.frame
							for buffer in GameState.input_buffers:
								var history: Array = []
								for number in range(GameState.frame - InputBuffer.CAPACITY + 1, GameState.frame + 1):
									var input: InputFrame = buffer.get_frame(number)
									if input != null:
										history.append([number, input])
								checkpoint_buffers.append(history)
						elif tick > 1200 and tick <= 1440:
							replay_hashes.append(GameState.state_hash())
						if tick == 1440:
							GameState.restore(checkpoint)
							for i in 2:
								GameState.input_buffers[i] = InputBuffer.new()
								for entry in checkpoint_buffers[i]:
									GameState.input_buffers[i].set_frame(entry[0], entry[1])
							for replay_tick in 240:
								GameState.frame = checkpoint_frame + replay_tick + 1
								SimulationStep.run()
								require(GameState.state_hash() == replay_hashes[replay_tick], label + " rollback mismatch at %d" % replay_tick)
						if GameState.round_phase == GameState.RoundPhase.MATCH_OVER:
							break
					var complete: bool = GameState.round_phase == GameState.RoundPhase.MATCH_OVER
					require(complete, label + " no match result within 24000 frames")
					require(attacks[0] > 0 and attacks[1] > 0, label + " inactive CPU")
					require(damage_events[0] + damage_events[1] > 0, label + " no damage")
					cases.append({"label": label, "frames": GameState.frame, "winner": GameState.match_winner,
						"rounds": GameState.round_number, "attacks": attacks, "damage_events": damage_events,
						"complete": complete, "replay_frames": replay_hashes.size()})
					print("SOAK %d/96 %s frames=%d complete=%s" % [cases.size(), label, GameState.frame, complete])
					_write_report(started)
					await get_tree().process_frame
	_write_report(started)
	print("SOAK COMPLETE: %d cases, %d frames, %d failures" % [cases.size(), total_frames, failures.size()])
	get_tree().quit(0 if failures.is_empty() else 1)

func _write_report(started: int) -> void:
	DirAccess.make_dir_recursive_absolute("res://outputs/overnight-qa")
	var file := FileAccess.open(OUTPUT, FileAccess.WRITE)
	file.store_string(JSON.stringify({"cases": cases, "total_frames": total_frames, "failures": failures,
		"elapsed_ms": Time.get_ticks_msec() - started}, "\t"))
