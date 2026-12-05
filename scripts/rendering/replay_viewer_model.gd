extends RefCounted
## Cosmetic timeline of verified snapshots. Only load_path invokes resimulation;
## Replay.verify saves/restores the caller. Playback/seek never touch GameState.
const Replay = preload("res://scripts/diagnostics/replay_record.gd")
const Roster = preload("res://scripts/simulation/combat/character_roster.gd")
var replay: Replay
var snapshot: Dictionary = {}
var players: Array[PlayerState] = [PlayerState.new(), PlayerState.new()]
var data: Array[CharacterData] = []
var index := 0
var playing := false
var speed := 0.25
var accumulator := 0.0
var source_path := ""

func load_path(path: String) -> Dictionary:
	playing = false
	var candidate := Replay.new()
	# Older versions are accepted only after schema AND full resimulation pass.
	var error := candidate.load_record(path, true)
	if error != OK:
		return {"ok": false, "message": "Could not read this replay (%s)." % error_string(error)}
	var check := candidate.verify()
	if not check.ok:
		return {"ok": false, "message": "Verification failed at game frame %d. Capture not opened." % check.frame}
	replay = candidate
	source_path = path
	seek(0)
	return {"ok": true, "frames": check.frames, "message": "Verified %d frames against this build." % check.frames}

func frame_count() -> int:
	return 0 if replay == null else replay.record.frames.size()

func seek(value: int) -> void:
	if replay == null:
		return
	index = clampi(value, 0, frame_count())
	accumulator = 0.0
	snapshot = replay.record.initial if index == 0 else replay.record.frames[index - 1].state
	for player in 2:
		players[player].from_dict(snapshot.players[player])
		if data.size() <= player:
			data.append(Roster.create(players[player].character_id))
		elif data[player].character_id != players[player].character_id:
			data[player] = Roster.create(players[player].character_id)

func step(amount: int) -> void:
	playing = false
	seek(index + amount)

func toggle_play() -> void:
	if replay == null or frame_count() == 0:
		return
	if not playing and index == frame_count():
		seek(0)
	playing = not playing

func advance(delta: float) -> void:
	if not playing:
		return
	accumulator += maxf(delta, 0.0) * 60.0 * speed
	var frames := int(accumulator)
	if frames > 0:
		var remainder := accumulator - frames
		seek(index + frames)
		accumulator = remainder
		if index == frame_count():
			playing = false

func inputs_at(value: int) -> String:
	if replay == null or value <= 0 or value > frame_count():
		return "Initial snapshot (no input frame)"
	var inputs: Array = replay.record.frames[value - 1].inputs
	return "P1 %s   |   P2 %s" % [_input_label(inputs[0]), _input_label(inputs[1])]

static func _input_label(input: Array) -> String:
	var buttons: Array[String] = []
	var names := ["LP", "MP", "HP", "LK", "MK", "HK", "T"]
	for bit in 7:
		if input[1] & (1 << bit):
			buttons.append(names[bit])
	return "%d %s" % [input[0], "+".join(buttons) if not buttons.is_empty() else "--"]
