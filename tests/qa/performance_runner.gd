extends Node
const Roster = preload("res://scripts/simulation/combat/character_roster.gd")
const OUTPUT := "res://outputs/development-qa/cpu_measurements.json"
var cases: Array = []
var failures: Array[String] = []
var timings: Array[int] = []
var total_frames := 0

func _ready() -> void:
	GameState.simulation_enabled = false
	call_deferred("run")

func run() -> void:
	for p1 in Roster.PLAYTEST_IDS:
		for p2 in Roster.PLAYTEST_IDS:
			for difficulty in 3:
				GameState.start_match([p1, p2], 63000 + p1 * 100 + p2 * 3 + difficulty,
					(p1 + p2) % 4, GameState.MatchMode.DEMO, difficulty)
				GameState.simulation_enabled = false
				var attacks := [0, 0]
				var specials := [0, 0]
				var damage_events := [0, 0]
				for tick in 12000:
					var old := [GameState.players[0].to_dict(), GameState.players[1].to_dict()]
					var started := Time.get_ticks_usec()
					GameState.frame += 1
					SimulationStep.run()
					if tick % 16 == 0:
						timings.append(Time.get_ticks_usec() - started)
					total_frames += 1
					for player in 2:
						var state: PlayerState = GameState.players[player]
						if state.health < old[player].health:
							damage_events[player] += 1
						if state.state_id == CharacterStateId.Id.ATTACK and state.state_frame == 0 \
								and (old[player].state_id != CharacterStateId.Id.ATTACK or old[player].state_frame != 0):
							attacks[player] += 1
							if state.active_attack_key >= CharacterData.SIGNATURE_KEY_BASE \
									and state.active_attack_key < CharacterData.AIR_NORMAL_KEY_BASE:
								specials[player] += 1
					if GameState.round_phase == GameState.RoundPhase.MATCH_OVER:
						break
				var complete := GameState.round_phase == GameState.RoundPhase.MATCH_OVER
				if not complete:
					failures.append("No result in bounded match %d/%d/d%d" % [p1, p2, difficulty])
				cases.append({"fighters": [p1, p2], "difficulty": difficulty,
					"winner_index": GameState.match_winner, "frames": GameState.frame,
					"rounds": GameState.round_number, "attacks": attacks, "specials": specials,
					"damage_events_received": damage_events, "complete": complete})
				await get_tree().process_frame
		print("CPU MEASUREMENTS: %d/48 matches" % cases.size())
	timings.sort()
	var report := {"version": SessionSettings.PLAYTEST_VERSION, "cpu": OS.get_processor_name(),
		"engine": Engine.get_version_info().string, "cases": cases, "failures": failures,
		"total_frames": total_frames, "sampled_steps": timings.size(),
		"step_us_median": timings[timings.size() / 2], "step_us_p95": timings[timings.size() * 95 / 100],
		"step_us_max": timings[-1], "note": "One seed per ordered pairing/difficulty, CPU policy measurements only. Not player balance evidence; no rebalancing applied."}
	DirAccess.make_dir_recursive_absolute("res://outputs/development-qa")
	var file := FileAccess.open(OUTPUT, FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "\t"))
	file.close()
	print("CPU MEASUREMENTS COMPLETE: ", cases.size(), " matches; ", total_frames, " frames; ", failures.size(), " failures")
	get_tree().quit(0 if failures.is_empty() else 1)
