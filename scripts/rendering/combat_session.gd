extends Node2D
## Local session navigation for the combat scene. This handles only menu-style
## choices after a match; deterministic round results remain owned by GameState.

const CHARACTER_SELECT_SCENE := "res://scenes/menus/CharacterSelect.tscn"
const StageLibrary = preload("res://scripts/rendering/stage_library.gd")


func _process(_delta: float) -> void:
	if GameState.is_training() \
			and Input.is_action_pressed("p1_hp") \
			and Input.is_action_just_pressed("p1_hk"):
		GameState.simulation_enabled = false
		get_tree().change_scene_to_file(CHARACTER_SELECT_SCENE)
		return
	if GameState.round_phase != GameState.RoundPhase.MATCH_OVER:
		return
	if Input.is_action_just_pressed("p1_lp") or Input.is_action_just_pressed("p2_lp"):
		var character_ids := [
			GameState.players[0].character_id,
			GameState.players[1].character_id,
		]
		var match_seed := int(Time.get_ticks_usec())
		GameState.start_match(
			character_ids,
			match_seed,
			StageLibrary.stage_for_seed(match_seed),
			GameState.match_mode
		)
	elif Input.is_action_just_pressed("p1_lk") or Input.is_action_just_pressed("p2_lk"):
		GameState.simulation_enabled = false
		get_tree().change_scene_to_file(CHARACTER_SELECT_SCENE)
