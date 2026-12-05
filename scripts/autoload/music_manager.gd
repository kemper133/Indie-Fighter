extends Node
## Persistent background-music player. Keeping this as an autoload lets the
## current track continue cleanly while menus and matches change scenes.

var music_player: AudioStreamPlayer
var current_track: AudioStreamMP3 = preload("res://assets/audio/music/quarter_in_the_machine.mp3")


func _ready() -> void:
	add_to_group("session_audio")
	current_track.loop = true
	if DisplayServer.get_name() == "headless":
		return
	music_player = AudioStreamPlayer.new()
	music_player.name = "BackgroundMusic"
	music_player.stream = current_track
	add_child(music_player)
	music_player.play()

func stop_audio() -> void:
	if music_player != null:
		music_player.stop()
		music_player.stream = null
	current_track = null
