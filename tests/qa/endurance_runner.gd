extends Node
const Roster = preload("res://scripts/simulation/combat/character_roster.gd")
const Stages = preload("res://scripts/rendering/stage_library.gd")
const Recorder = preload("res://scripts/autoload/qa_diagnostics.gd")
const OUTPUT := "res://outputs/endurance-qa"
var recorder: Recorder
var failures: Array[String] = []
var cases: Array = []
var memory_samples: Array[int] = []
var total_frames := 0
var replay_frames := 0

func _ready() -> void:
	GameState.simulation_enabled = false
	recorder = Recorder.new()
	recorder.enabled = true
	DirAccess.make_dir_recursive_absolute(OUTPUT)
	call_deferred("run")

func run() -> void:
	var started := Time.get_ticks_msec()
	for index in 128:
		var p1: int = Roster.PLAYTEST_IDS[(index / 4) % 4]
		var p2: int = Roster.PLAYTEST_IDS[index % 4]
		GameState.start_match([p1, p2], 85000 + index * 113, Stages.ALL_IDS[index % 4],
			GameState.MatchMode.DEMO, (index / 16) % 3)
		GameState.simulation_enabled = false
		for tick in 12000:
			recorder.before_tick()
			GameState.frame += 1
			var inputs := SimulationStep.run()
			recorder.after_tick(inputs)
			total_frames += 1
			if tick % 300 == 0:
				for player in GameState.players:
					if player.pos_y > 0 or player.health < 0:
						failures.append("Invalid position/health in match %d" % index)
				if recorder.current.record.frames.size() > Recorder.CHUNK_FRAMES:
					failures.append("Recorder exceeded bound")
			if GameState.round_phase == GameState.RoundPhase.MATCH_OVER:
				break
		var complete := GameState.round_phase == GameState.RoundPhase.MATCH_OVER
		if not complete:
			failures.append("Match %d (%d/%d) did not finish within 12000 frames" % [index, p1, p2])
		for chunk in [recorder.previous, recorder.current]:
			if chunk != null:
				var result: Dictionary = chunk.verify()
				replay_frames += result.frames
				if not result.ok:
					failures.append("Match %d replay failed: %s" % [index, JSON.stringify(result)])
					chunk.save(OUTPUT + "/failed_match_%d.ifr" % index)
		cases.append({"index": index, "fighters": [p1, p2], "frames": GameState.frame,
			"complete": complete, "winner": GameState.match_winner})
		# Sample the same empty-recorder lifecycle point, avoiding a misleading
		# sawtooth from the intentionally variable current-chunk length.
		recorder.current = null
		recorder.previous = null
		if index >= 16:
			memory_samples.append(int(Performance.get_monitor(Performance.MEMORY_STATIC)))
		if index % 16 == 15:
			write_report(started)
			print("ENDURANCE: %d/128 matches, %d frames, %d failures" % [index + 1, total_frames, failures.size()])
		await get_tree().process_frame
	var early: Array = memory_samples.slice(0, 8)
	var late: Array = memory_samples.slice(-8)
	early.sort()
	late.sort()
	if late[4] - early[4] > 8 * 1024 * 1024:
		failures.append("Post-warmup empty-recorder memory grew by more than 8 MiB")
	write_report(started)
	recorder.free()
	print("ENDURANCE COMPLETE: %d frames, %d replay frames, %d failures" % [total_frames, replay_frames, failures.size()])
	get_tree().quit(0 if failures.is_empty() else 1)

func write_report(started: int) -> void:
	var file := FileAccess.open(OUTPUT + "/simulation.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": SessionSettings.PLAYTEST_VERSION,
		"cases": cases, "frames": total_frames, "replay_frames": replay_frames,
		"memory_bytes_after_warmup": memory_samples, "failures": failures,
		"elapsed_ms": Time.get_ticks_msec() - started,
		"note": "Accelerated simulation + recorder endurance, not elapsed real-time GPU soak."}, "\t"))
