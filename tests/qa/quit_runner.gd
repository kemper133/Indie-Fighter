extends Node
func _ready() -> void:
	get_tree().current_scene = null
	call_deferred("run")

func run() -> void:
	get_tree().change_scene_to_file("res://scenes/menus/Title.tscn")
	await get_tree().scene_changed
	for tick in 10: await get_tree().process_frame
	var title := get_tree().current_scene as TitleMenu
	assert(title != null)
	title.selected_index = 6
	title.activate_selection()
	assert(SessionSettings.quitting and not GameState.simulation_enabled)
	print("TITLE QUIT QA PASSED")
