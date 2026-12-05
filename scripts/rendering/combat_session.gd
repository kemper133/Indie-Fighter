extends Node2D
## Local session navigation for the combat scene. This handles only menu-style
## choices after a match; deterministic round results remain owned by GameState.

const CHARACTER_SELECT_SCENE := "res://scenes/menus/CharacterSelect.tscn"
const TITLE_SCENE := "res://scenes/menus/Title.tscn"
const StageLibrary = preload("res://scripts/rendering/stage_library.gd")
const MenuUi = preload("res://scripts/rendering/menu_ui.gd")
const TrainingTools = preload("res://scripts/simulation/input/training_tools.gd")

const DEMO_REMATCH_DELAY: float = 4.0
var demo_result_time: float = 0.0


func _ready() -> void:
	TrainingTools.reset_session()
	InputBindings.suppress_held_combat_buttons()
	# Combat uses a native 4x canvas for HUD/UI. WorldViewportContainer keeps
	# the actual stage and fighters rendered at the required 384x224.
	MenuUi.enable_high_resolution(get_window())


func _process(delta: float) -> void:
	_update_impact_offset()
	if GameState.is_demo():
		if Input.is_action_just_pressed("menu_back") \
				or Input.is_action_just_pressed("playtest_pause"):
			leave_for(TITLE_SCENE)
			return
		advance_demo(delta)
		return
	if GameState.is_training() and GameState.simulation_enabled \
			and InputBindings.combat_button_pressed("p1_hp") \
			and Input.is_action_just_pressed("p1_hk") \
			and InputBindings.combat_button_pressed("p1_hk"):
		GameState.simulation_enabled = false
		get_tree().change_scene_to_file(CHARACTER_SELECT_SCENE)
		return
	if GameState.round_phase != GameState.RoundPhase.MATCH_OVER:
		return
	if Input.is_action_just_pressed("p1_lp") or Input.is_action_just_pressed("p2_lp"):
		rematch()
	elif Input.is_action_just_pressed("p1_lk") or Input.is_action_just_pressed("p2_lk"):
		leave_for(CHARACTER_SELECT_SCENE)
	elif Input.is_action_just_pressed("p1_hp") or Input.is_action_just_pressed("p2_hp"):
		leave_for(TITLE_SCENE)


func advance_demo(delta: float) -> void:
	if GameState.round_phase != GameState.RoundPhase.MATCH_OVER:
		demo_result_time = 0.0
		return
	demo_result_time += delta
	if demo_result_time >= DEMO_REMATCH_DELAY:
		rematch()


func rematch(seed_value: int = -1) -> void:
	demo_result_time = 0.0
	InputBindings.suppress_held_combat_buttons()
	var character_ids := [
		GameState.players[0].character_id,
		GameState.players[1].character_id,
	]
	var match_seed := int(Time.get_ticks_usec()) if seed_value < 0 else seed_value
	GameState.start_match(
		character_ids,
		match_seed,
		StageLibrary.stage_for_seed(match_seed),
		GameState.match_mode,
		GameState.cpu_difficulty
	)


func leave_for(scene_path: String) -> void:
	GameState.simulation_enabled = false
	get_tree().change_scene_to_file(scene_path)


func _update_impact_offset() -> void:
	var world := get_node_or_null("WorldViewportContainer") as Control
	if world == null:
		return
	if GameState.hitstop <= 0:
		world.position = Vector2.ZERO
		return
	var strength := minf(3.0, 1.0 + float(GameState.hitstop) * 0.22)
	var x_sign := -1.0 if (GameState.frame + GameState.hitstop) % 2 == 0 else 1.0
	var y_sign := -1.0 if (GameState.frame / 2) % 2 == 0 else 1.0
	world.position = MenuUi.point(x_sign * strength, y_sign * strength * 0.55)
