extends Node
## Presentation-only offline playtest preferences and menu handoff state.
## Nothing here may affect deterministic combat or enter GameState snapshots.

const SETTINGS_PATH := "user://offline_playtest.cfg"
const PLAYTEST_VERSION := "0.8.5"

var master_volume: int = 8  # integer 0..10; converted to dB only for audio output
var fullscreen: bool = false
var pending_match_mode: int = GameState.MatchMode.VERSUS
var pending_cpu_difficulty: int = GameState.CpuDifficulty.NORMAL
var quitting := false


func _ready() -> void:
	get_tree().auto_accept_quit = false
	get_window().close_requested.connect(quit_cleanly)
	load_settings()
	apply_settings()

func quit_cleanly(exit_code: int = 0) -> void:
	if quitting: return
	quitting = true
	GameState.simulation_enabled = false
	get_tree().call_group("session_audio", "stop_audio")
	# Give the audio mixer time to release playback references before the tree
	# is destroyed. This is presentation shutdown, not a simulation timestep.
	get_tree().paused = true
	await get_tree().create_timer(0.1, true).timeout
	get_tree().quit(exit_code)


func set_master_volume(value: int) -> void:
	master_volume = clampi(value, 0, 10)
	_apply_audio()
	save_settings()


func set_fullscreen(value: bool) -> void:
	fullscreen = value
	_apply_window()
	save_settings()


func set_cpu_difficulty(value: int) -> void:
	pending_cpu_difficulty = clampi(
		value, GameState.CpuDifficulty.EASY, GameState.CpuDifficulty.HARD
	)
	save_settings()


func apply_settings() -> void:
	_apply_audio()
	_apply_window()


func _apply_audio() -> void:
	var bus := AudioServer.get_bus_index("Master")
	if bus < 0:
		return
	AudioServer.set_bus_mute(bus, master_volume == 0)
	if master_volume > 0:
		AudioServer.set_bus_volume_db(bus, linear_to_db(float(master_volume) / 10.0))


func _apply_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN
		if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	)


func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("presentation", "master_volume", master_volume)
	config.set_value("presentation", "fullscreen", fullscreen)
	config.set_value("gameplay", "cpu_difficulty", pending_cpu_difficulty)
	config.save(SETTINGS_PATH)


func load_settings(path: String = SETTINGS_PATH) -> void:
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return
	var volume: Variant = config.get_value("presentation", "master_volume", 8)
	var screen: Variant = config.get_value("presentation", "fullscreen", false)
	var difficulty: Variant = config.get_value("gameplay", "cpu_difficulty", GameState.CpuDifficulty.NORMAL)
	master_volume = clampi(volume, 0, 10) if volume is int else 8
	fullscreen = screen if screen is bool else false
	pending_cpu_difficulty = clampi(
		difficulty if difficulty is int else GameState.CpuDifficulty.NORMAL,
		GameState.CpuDifficulty.EASY,
		GameState.CpuDifficulty.HARD
	)
