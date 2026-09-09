extends Node
## Presentation-only offline playtest preferences and menu handoff state.
## Nothing here may affect deterministic combat or enter GameState snapshots.

const SETTINGS_PATH := "user://offline_playtest.cfg"
const PLAYTEST_VERSION := "0.3.1"

var master_volume: int = 8  # integer 0..10; converted to dB only for audio output
var fullscreen: bool = false
var pending_match_mode: int = GameState.MatchMode.VERSUS


func _ready() -> void:
	load_settings()
	apply_settings()


func set_master_volume(value: int) -> void:
	master_volume = clampi(value, 0, 10)
	_apply_audio()
	save_settings()


func set_fullscreen(value: bool) -> void:
	fullscreen = value
	_apply_window()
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
	config.save(SETTINGS_PATH)


func load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return
	master_volume = clampi(int(config.get_value("presentation", "master_volume", 8)), 0, 10)
	fullscreen = bool(config.get_value("presentation", "fullscreen", false))
