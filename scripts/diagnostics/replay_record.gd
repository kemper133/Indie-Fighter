extends RefCounted
## Developer QA replay: explicit resolved input history + state, never hardware.
## Binary Variant storage preserves signed 64-bit hashes (JSON numbers do not).
const FORMAT := 1
const Roster = preload("res://scripts/simulation/combat/character_roster.gd")
var record: Dictionary

func begin(label: String) -> void:
	record = {"format": FORMAT, "schema": GameState.STATE_SCHEMA_VERSION,
		"version": SessionSettings.PLAYTEST_VERSION, "label": label,
		"initial": GameState.snapshot(), "history": capture_history(), "frames": []}

static func capture_history() -> Array:
	var history: Array = [[], []]
	for player in 2:
		for frame in range(maxi(0, GameState.frame - InputBuffer.CAPACITY + 1), GameState.frame + 1):
			var input := GameState.input_buffers[player].get_frame(frame)
			if input != null:
				history[player].append([frame, input.dir, input.buttons])
	return history

static func restore_history(history: Array) -> void:
	GameState.input_buffers = [InputBuffer.new(), InputBuffer.new()]
	for player in 2:
		for entry in history[player]:
			GameState.input_buffers[player].set_frame(entry[0], InputFrame.new(entry[1], entry[2]))

static func advance(inputs: Array[InputFrame]) -> void:
	GameState.frame += 1
	for player in 2:
		GameState.input_buffers[player].set_frame(GameState.frame, inputs[player])
	SimulationStep.advance(inputs)

func tick(inputs: Array[InputFrame]) -> void:
	advance(inputs)
	capture_tick(inputs)

func capture_tick(inputs: Array[InputFrame]) -> void:
	record.frames.append({"inputs": [[inputs[0].dir, inputs[0].buttons],
		[inputs[1].dir, inputs[1].buttons]], "hash": GameState.state_hash(),
		"state": GameState.snapshot()})

func verify() -> Dictionary:
	# QA replay is non-destructive to the caller, including input history.
	var original := GameState.snapshot()
	var history := capture_history()
	GameState.restore(record.initial)
	restore_history(record.history)
	var result := {"ok": true, "frames": 0}
	for entry in record.frames:
		var inputs: Array[InputFrame] = [InputFrame.new(entry.inputs[0][0], entry.inputs[0][1]),
			InputFrame.new(entry.inputs[1][0], entry.inputs[1][1])]
		advance(inputs)
		result.frames += 1
		# Stored snapshots are what the visual viewer displays. A matching hash
		# alone cannot prove those snapshots agree with the replayed inputs.
		var delta := differences(entry.state, GameState.snapshot())
		if GameState.state_hash() != entry.hash or not delta.is_empty():
			result = {"ok": false, "frames": result.frames, "frame": GameState.frame,
				"expected_hash": str(entry.hash), "actual_hash": str(GameState.state_hash()),
				"differences": delta}
			break
	GameState.restore(original)
	restore_history(history)
	return result

static func differences(expected: Dictionary, actual: Dictionary) -> Dictionary:
	var result := {}
	for key in expected:
		if key == "players":
			for player in 2:
				for field in expected.players[player]:
					if expected.players[player][field] != actual.players[player][field]:
						result["p%d.%s" % [player + 1, field]] = [expected.players[player][field], actual.players[player][field]]
		elif expected[key] != actual.get(key):
			result[key] = [expected[key], actual.get(key)]
	return result

func save(path: String) -> Error:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_var(record, false)
	return file.get_error()

func load_record(path: String, allow_other_version: bool = false) -> Error:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return FileAccess.get_open_error()
	if file.get_length() > 64000000:
		return ERR_FILE_CORRUPT
	var value: Variant = file.get_var(false)
	if not value is Dictionary or value.get("format") != FORMAT \
			or value.get("schema") != GameState.STATE_SCHEMA_VERSION \
			or not value.get("version") is String \
			or (not allow_other_version and value.version != SessionSettings.PLAYTEST_VERSION):
		return ERR_FILE_UNRECOGNIZED
	if not value.get("initial") is Dictionary or not value.get("history") is Array \
			or not value.get("frames") is Array or value.history.size() != 2 \
			or value.frames.size() > 24000:
		return ERR_FILE_CORRUPT
	# Only accept the shape emitted by this build; do not deserialize objects.
	if not valid_state(value.initial):
		return ERR_FILE_CORRUPT
	for player in 2:
		if not value.history[player] is Array or value.history[player].size() > InputBuffer.CAPACITY:
			return ERR_FILE_CORRUPT
		for entry in value.history[player]:
			if not entry is Array or entry.size() != 3 or not entry[0] is int or entry[0] < 0 \
					or not valid_input([entry[1], entry[2]]):
				return ERR_FILE_CORRUPT
	for entry in value.frames:
		if not entry is Dictionary or not entry.get("inputs") is Array \
				or entry.inputs.size() != 2 or not entry.get("hash") is int \
				or not entry.get("state") is Dictionary:
			return ERR_FILE_CORRUPT
		if not valid_input(entry.inputs[0]) or not valid_input(entry.inputs[1]) \
				or not valid_state(entry.state):
			return ERR_FILE_CORRUPT
	record = value
	return OK

static func valid_state(state: Dictionary) -> bool:
	if not differences_shape(state, GameState.snapshot()):
		return false
	if state.schema_version != GameState.STATE_SCHEMA_VERSION or state.frame < 0 \
			or state.round_phase not in GameState.RoundPhase.values() \
			or state.match_mode not in GameState.MatchMode.values():
		return false
	for player in state.players:
		if player.character_id not in Roster.ALL_IDS or player.state_id not in CharacterStateId.Id.values() \
				or player.state_frame < 0:
			return false
		if player.active_attack_key != -1 and Roster.create(player.character_id).get_move(player.active_attack_key) == null:
			return false
	return true

static func valid_input(value: Variant) -> bool:
	return value is Array and value.size() == 2 and value[0] is int and value[1] is int \
		and value[0] >= 1 and value[0] <= 9 and value[1] >= 0 and value[1] <= 127

static func differences_shape(value: Dictionary, reference: Dictionary) -> bool:
	if value.size() != reference.size():
		return false
	for key in reference:
		if not value.has(key) or typeof(value[key]) != typeof(reference[key]):
			return false
		if key == "players":
			if value.players.size() != 2:
				return false
			for player in 2:
				if not value.players[player] is Dictionary \
						or not differences_shape(value.players[player], reference.players[player]):
					return false
		elif key == "round_wins":
			if value[key].size() != 2 or not value[key][0] is int or not value[key][1] is int:
				return false
	return true
