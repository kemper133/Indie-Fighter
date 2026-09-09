extends Node2D
## Local session navigation for the combat scene. This handles only menu-style
## choices after a match; deterministic round results remain owned by GameState.

const CHARACTER_SELECT_SCENE := "res://scenes/menus/CharacterSelect.tscn"
const TITLE_SCENE := "res://scenes/menus/Title.tscn"
const StageLibrary = preload("res://scripts/rendering/stage_library.gd")


func _process(_delta: float) -> void:
	_update_impact_offset()
	if GameState.is_training() \
			and Input.is_action_pressed("p1_hp") \
			and Input.is_action_just_pressed("p1_hk"):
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


func rematch(seed_value: int = -1) -> void:
	var character_ids := [
		GameState.players[0].character_id,
		GameState.players[1].character_id,
	]
	var match_seed := int(Time.get_ticks_usec()) if seed_value < 0 else seed_value
	GameState.start_match(
		character_ids,
		match_seed,
		StageLibrary.stage_for_seed(match_seed),
		GameState.match_mode
	)


func leave_for(scene_path: String) -> void:
	GameState.simulation_enabled = false
	get_tree().change_scene_to_file(scene_path)


func _update_impact_offset() -> void:
	if GameState.hitstop <= 0:
		position = Vector2.ZERO
		return
	var strength := minf(3.0, 1.0 + float(GameState.hitstop) * 0.22)
	var x_sign := -1.0 if (GameState.frame + GameState.hitstop) % 2 == 0 else 1.0
	var y_sign := -1.0 if (GameState.frame / 2) % 2 == 0 else 1.0
	position = Vector2(x_sign * strength, y_sign * strength * 0.55)
