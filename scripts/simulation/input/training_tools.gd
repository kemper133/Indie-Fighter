extends RefCounted
## Local input source, like hardware/CPU selection. Only resolved InputFrames
## enter simulation and replays; this configuration is never read by advance().
enum Dummy { HUMAN, IDLE, STAND_GUARD, LOW_GUARD, CROUCH, JUMP, CPU_EASY, CPU_NORMAL, CPU_HARD }
const DUMMY_NAMES := ["P2 HUMAN", "STAND STILL", "STAND GUARD", "LOW GUARD", "CROUCH", "JUMP", "CPU EASY", "CPU NORMAL", "CPU HARD"]
const POSITION_NAMES := ["CENTRE", "CLOSE", "LEFT CORNER", "RIGHT CORNER", "SWAP SIDES"]
const RESET_DIRECTIONS := [5, 2, 4, 6, 8]
static var dummy := Dummy.HUMAN
static var position_index := 0
static var reset_pending := 0
static var pending_direction := 5

static func reset_session() -> void:
	dummy = Dummy.HUMAN
	position_index = 0
	reset_pending = 0

static func request_reset() -> void:
	pending_direction = RESET_DIRECTIONS[position_index]
	# A release tick guarantees a fresh edge even if LP+LK is already held.
	reset_pending = 2

static func capture(player_index: int) -> InputFrame:
	if player_index == 0:
		if reset_pending > 0:
			reset_pending -= 1
			return InputFrame.new() if reset_pending == 1 else InputFrame.new(pending_direction, InputConfig.Btn.LP | InputConfig.Btn.LK)
		return InputConfig.capture(0)
	var away := 4 if GameState.players[1].facing_right else 6
	match dummy:
		Dummy.IDLE: return InputFrame.new()
		Dummy.STAND_GUARD: return InputFrame.new(away)
		Dummy.LOW_GUARD: return InputFrame.new(1 if away == 4 else 3)
		Dummy.CROUCH: return InputFrame.new(2)
		Dummy.JUMP: return InputFrame.new(8)
		Dummy.CPU_EASY, Dummy.CPU_NORMAL, Dummy.CPU_HARD:
			return CpuController.generate_input(1, dummy - Dummy.CPU_EASY)
	return InputConfig.capture(1)

static func cycle_dummy(direction: int) -> void:
	dummy = posmod(dummy + direction, DUMMY_NAMES.size())

static func cycle_position(direction: int) -> void:
	position_index = posmod(position_index + direction, POSITION_NAMES.size())
