class_name CombatAudio
extends Node
## Presentation-only synthesized arcade cues. `last_heard_frame` deliberately
## does not roll back with GameState: replaying an old simulation frame cannot
## emit a cue twice. A completed-match rematch is the explicit reset exception.

const MIX_RATE: float = 22050.0
const BUFFER_SECONDS: float = 0.6

var audio_player: AudioStreamPlayer
var playback: AudioStreamGeneratorPlayback
var last_heard_frame: int = -1
var previous_phase: int = -1
var previous_health: Array[int] = [0, 0]


func _ready() -> void:
	add_to_group("session_audio")
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	var generator := AudioStreamGenerator.new()
	generator.mix_rate = MIX_RATE
	generator.buffer_length = BUFFER_SECONDS
	audio_player = AudioStreamPlayer.new()
	audio_player.stream = generator
	add_child(audio_player)
	audio_player.play()
	playback = audio_player.get_stream_playback() as AudioStreamGeneratorPlayback
	previous_phase = GameState.round_phase
	previous_health = [GameState.players[0].health, GameState.players[1].health]
	if previous_phase == GameState.RoundPhase.INTRO:
		_play_sequence([392.0, 523.0], 55)


func _process(_delta: float) -> void:
	var current_frame := GameState.frame
	# Rematch resets frame to zero without reloading this scene.
	if previous_phase == GameState.RoundPhase.MATCH_OVER \
		and GameState.round_phase == GameState.RoundPhase.INTRO \
		and current_frame < last_heard_frame:
		last_heard_frame = -1
	if current_frame <= last_heard_frame:
		return

	var health: Array[int] = [GameState.players[0].health, GameState.players[1].health]
	if health[0] < previous_health[0] or health[1] < previous_health[1]:
		_play_sequence([120.0, 80.0], 35)

	if GameState.round_phase != previous_phase:
		match GameState.round_phase:
			GameState.RoundPhase.INTRO:
				_play_sequence([392.0, 523.0], 55)
			GameState.RoundPhase.FIGHT:
				_play_sequence([659.0, 880.0], 65)
			GameState.RoundPhase.ROUND_OVER:
				if GameState.players[0].health == 0 or GameState.players[1].health == 0:
					_play_sequence([147.0, 98.0], 100)
				else:
					_play_sequence([330.0, 220.0], 100)
			GameState.RoundPhase.MATCH_OVER:
				_play_sequence([523.0, 659.0, 784.0], 90)

	last_heard_frame = current_frame
	previous_phase = GameState.round_phase
	previous_health = health


func _exit_tree() -> void:
	stop_audio()

func stop_audio() -> void:
	if audio_player != null:
		audio_player.stop()
		audio_player.stream = null
	playback = null
	audio_player = null


func _play_sequence(frequencies: Array, tone_milliseconds: int) -> void:
	if playback == null:
		return
	for frequency in frequencies:
		_push_square_tone(float(frequency), tone_milliseconds)
		_push_square_tone(0.0, 12)


func _push_square_tone(frequency: float, milliseconds: int) -> void:
	var frame_count := int(MIX_RATE * float(milliseconds) / 1000.0)
	frame_count = mini(frame_count, playback.get_frames_available())
	for frame_index in frame_count:
		var sample := 0.0
		if frequency > 0.0:
			var cycle := fmod(float(frame_index) * frequency / MIX_RATE, 1.0)
			sample = 0.16 if cycle < 0.5 else -0.16
		playback.push_frame(Vector2(sample, sample))
