extends Node
## Scene-based headless test entry point. Running tests as the project's main
## scene (rather than using `godot -s` with a SceneTree replacement) ensures
## the real project autoloads are initialized before integration tests run.

const Phase2Tests = preload("res://tests/desync/test_phase2_combat.gd")
const Phase3Tests = preload("res://tests/desync/test_phase3_state_machine.gd")


func _ready() -> void:
	Phase2Tests.new().run_all()
	Phase3Tests.new().run_all()
	print("ALL HEADLESS TESTS PASSED")
	get_tree().quit(0)
