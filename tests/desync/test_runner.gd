extends Node
## Scene-based headless test entry point. Running tests as the project's main
## scene (rather than using `godot -s` with a SceneTree replacement) ensures
## the real project autoloads are initialized before integration tests run.

const Phase2Tests = preload("res://tests/desync/test_phase2_combat.gd")
const Phase3Tests = preload("res://tests/desync/test_phase3_state_machine.gd")
const CpuExhibitionTests = preload("res://tests/desync/test_cpu_exhibition.gd")
const PresentationTests = preload("res://tests/desync/test_presentation_regressions.gd")
const AnimationReviewTests = preload("res://tests/desync/test_animation_review.gd")
const DevelopmentEdges = preload("res://tests/desync/test_development_edges.gd")
const InputSessionSafety = preload("res://tests/desync/test_input_session_safety.gd")
const AdvancedCombat = preload("res://tests/desync/test_advanced_combat.gd")
const ReplayViewer = preload("res://tests/desync/test_replay_viewer.gd")
const TrainingControls = preload("res://tests/desync/test_training_controls.gd")


func _ready() -> void:
	# Tests exercise published defaults without overwriting the user's file.
	var saved_profile = InputBindings.profile
	InputBindings.apply_profile(InputBindings.Profile.new(), false)
	Phase2Tests.new().run_all()
	Phase3Tests.new().run_all()
	CpuExhibitionTests.new().run_all()
	PresentationTests.new().run_all()
	AnimationReviewTests.new().run_all()
	DevelopmentEdges.new().run_all()
	InputSessionSafety.new().run_all()
	AdvancedCombat.new().run_all()
	ReplayViewer.new().run_all()
	TrainingControls.new().run_all()
	InputBindings.apply_profile(saved_profile, false)
	print("ALL HEADLESS TESTS PASSED")
	get_tree().quit(0)
