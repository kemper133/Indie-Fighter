extends RefCounted
## Presentation fixtures only: never owns or advances the live GameState.
const Roster = preload("res://scripts/simulation/combat/character_roster.gd")
const IDLE := -1
const TAUNT := -2
var data: CharacterData
var opponent: CharacterData
var move_keys: Array[int] = []
var move_index := 0
var frame := 0
var facing_right := true
var connected := true
var playing := false
var speed := 0.25
var remainder := 0.0

func _init() -> void:
	select_fighter(Roster.PLAYTEST_IDS[0])
	opponent = Roster.create(Roster.PLAYTEST_IDS[1])

func select_fighter(character_id: int) -> void:
	assert(character_id in Roster.PLAYTEST_IDS)
	data = Roster.create(character_id)
	move_keys.assign([IDLE])
	var keys: Array = data.moves.keys()
	keys.sort()
	for key: int in keys:
		move_keys.append(key)
	if data.taunt_enabled:
		move_keys.append(TAUNT)
	select_move(0)

func select_move(index: int) -> void:
	move_index = clampi(index, 0, move_keys.size() - 1)
	seek(0)

func move_key() -> int:
	return move_keys[move_index]

func attack() -> AttackData:
	return data.get_move(move_key())

func move_label(index: int) -> String:
	var key := move_keys[index]
	if key == IDLE:
		return "Idle"
	if key == TAUNT:
		return "SIIIIZE taunt"
	return ("Air: " if key >= CharacterData.AIR_NORMAL_KEY_BASE else "") + data.get_move(key).move_name

func total_frames() -> int:
	if move_key() == IDLE:
		return 48
	if move_key() == TAUNT:
		return CharacterStateMachine.TAUNT_FRAMES
	return attack().total_frames()

func seek(value: int) -> void:
	frame = clampi(value, 0, total_frames() - 1)
	remainder = 0.0

func step(direction: int) -> void:
	playing = false
	seek(posmod(frame + direction, total_frames()))

func advance(delta: float) -> void:
	if not playing:
		return
	remainder += maxf(0.0, delta) * 60.0 * speed
	var whole := int(remainder)
	remainder -= whole
	frame = posmod(frame + whole, total_frames())

func can_pair() -> bool:
	return data.character_id in [Roster.Id.NATHAN_BLACK, Roster.Id.KEMPER] \
		and move_key() == data.signature_move_key

func phase() -> String:
	var move := attack()
	if move == null:
		return "POSE"
	if frame < move.startup_frames:
		return "STARTUP"
	return "ACTIVE" if move.is_active_on(frame) else "RECOVERY"

func make_player(victim: bool = false) -> PlayerState:
	var player := PlayerState.new()
	player.character_id = opponent.character_id if victim else data.character_id
	player.facing_right = not facing_right if victim else facing_right
	player.pos_x = Fx.from_int(192)
	if connected and can_pair():
		player.pos_x = Fx.from_int(160 if facing_right else 224)
	player.state_frame = frame
	player.state_id = CharacterStateId.Id.HITSTUN if victim else CharacterStateId.Id.IDLE
	if not victim:
		player.active_attack_key = move_key()
		if move_key() == TAUNT:
			player.state_id = CharacterStateId.Id.TAUNT
		elif attack() != null:
			player.state_id = CharacterStateId.Id.ATTACK
			# Fixed suspended pose, deliberately not simulated jump motion.
			if move_key() >= CharacterData.AIR_NORMAL_KEY_BASE:
				player.pos_y = Fx.from_int(-36)
	return player
