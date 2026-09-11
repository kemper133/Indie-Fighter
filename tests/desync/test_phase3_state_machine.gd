extends RefCounted
## Headless assertion tests for Phase 3's jump/gravity integration and
## CharacterData move-priority selection. Same status as
## Run through the shared scene-based harness:
##   godot --headless --path . --scene res://tests/desync/test_runner.tscn --quit-after 600

const CharacterRoster = preload("res://scripts/simulation/combat/character_roster.gd")
const CharacterSelectView = preload("res://scripts/rendering/character_select_view.gd")
const CharacterSpriteLibrary = preload("res://scripts/rendering/character_sprite_library.gd")
const StageView = preload("res://scripts/rendering/stage_view.gd")
const StageLibrary = preload("res://scripts/rendering/stage_library.gd")
const CombatView = preload("res://scripts/rendering/combat_view.gd")
const CombatSession = preload("res://scripts/rendering/combat_session.gd")
const TitleMenuView = preload("res://scripts/rendering/title_menu.gd")
const PauseOverlayView = preload("res://scripts/rendering/pause_overlay.gd")

func run_all() -> void:
	test_jump_returns_to_ground_and_ends_idle()
	test_jump_deterministic_across_runs()
	test_priority_picks_heaviest_button()
	test_held_attack_requires_release_before_retrigger()
	test_block_states_entered_and_exited_by_input()
	test_state_specific_collision_boxes()
	test_pushboxes_separate_grounded_players()
	test_pushbox_stage_edge_transfers_displacement()
	test_airborne_player_can_pass_over_grounded_player()
	test_airborne_hitstun_does_not_strand_player()
	test_roster_contains_twelve_valid_profiles()
	test_default_matchup_uses_distinct_archetypes()
	test_big_monster_and_luchador_have_distinct_stats()
	test_default_matchup_balance_contract()
	test_playtest_fighters_have_distinct_normal_kits()
	test_nathan_black_and_kemper_profiles()
	test_luchador_can_strike_without_suspending_jump()
	test_big_monster_cannot_use_luchador_air_offense()
	test_big_monster_startup_armor_absorbs_one_hit()
	test_startup_armor_survives_snapshot_restore()
	test_start_match_applies_selected_characters()
	test_offline_playtest_exposes_four_fighters()
	test_character_select_wraps_roster()
	test_character_select_toggles_training_mode()
	test_title_menu_wraps()
	test_menus_have_conventional_keyboard_bindings()
	test_xbox_face_buttons_map_to_distinct_normals()
	test_pause_overlay_stops_and_resumes_simulation()
	test_every_archetype_has_unique_signature_move()
	test_every_archetype_has_two_distinct_specials()
	test_cowardly_heel_weapon_special_activates()
	test_big_monster_charge_signature_activates()
	test_luchador_qcf_signature_activates()
	test_match_intro_freezes_fighters()
	test_ko_awards_round_and_resets_fighters()
	test_timeout_compares_health_proportion()
	test_second_round_win_ends_match()
	test_complete_offline_match_lifecycle_and_rematch()
	test_round_flow_survives_snapshot_restore()
	test_training_mode_serializes_and_pauses_clock()
	test_training_damage_cannot_ko()
	test_training_reset_combo_is_edge_triggered()
	test_low_health_feedback_threshold()
	test_sprite_library_covers_roster()
	test_vertical_slice_uses_state_animation_rows()
	test_normal_buttons_use_six_distinct_rows()
	test_playtest_attack_cels_have_complete_pose_coverage()
	test_stage_layers_match_render_contract()
	test_stage_selection_is_seeded_and_serialized()
	test_only_one_stage_is_wrestling_themed()
	print("ALL PHASE 3 GDSCRIPT TESTS PASSED")


func _simulate_jump(dx: int, max_frames: int = 300) -> Dictionary:
	var p := PlayerState.new()
	p.pos_x = Fx.from_int(120)
	p.vel_y = CharacterStateMachine.JUMP_IMPULSE_FX
	p.state_id = CharacterStateId.Id.JUMP
	var frames := 0
	var apex_y := 0
	var input := InputFrame.new(6 if dx > 0 else (4 if dx < 0 else 5), 0)
	var data := CharacterData.placeholder()
	while p.state_id == CharacterStateId.Id.JUMP and frames < max_frames:
		CharacterStateMachine._step_airborne(p, input, data)
		apex_y = mini(apex_y, p.pos_y)
		frames += 1
	return {"frames": frames, "apex_y": apex_y, "final_y": p.pos_y, "final_x": p.pos_x}


func test_jump_returns_to_ground_and_ends_idle() -> void:
	var result := _simulate_jump(0)
	assert(result["final_y"] == 0)
	assert(result["frames"] > 0)
	assert(result["apex_y"] < 0)
	print("test_jump_returns_to_ground_and_ends_idle: PASS (airtime=%df)" % result["frames"])


func test_jump_deterministic_across_runs() -> void:
	var a := _simulate_jump(1)
	var b := _simulate_jump(1)
	assert(a["frames"] == b["frames"] and a["final_x"] == b["final_x"])
	print("test_jump_deterministic_across_runs: PASS")


func test_priority_picks_heaviest_button() -> void:
	var data := CharacterData.placeholder()
	var mixed := InputFrame.new(5, InputConfig.Btn.LP | InputConfig.Btn.HP | InputConfig.Btn.LK)
	assert(data.pressed_move_button(mixed) == InputConfig.Btn.HP)
	var lp_only := InputFrame.new(5, InputConfig.Btn.LP)
	assert(data.pressed_move_button(lp_only) == InputConfig.Btn.LP)
	var none := InputFrame.new(5, 0)
	assert(data.pressed_move_button(none) == -1)
	print("test_priority_picks_heaviest_button: PASS")


func test_held_attack_requires_release_before_retrigger() -> void:
	var data := CharacterData.placeholder()
	var p := PlayerState.new()
	var held_lp := InputFrame.new(5, InputConfig.Btn.LP)
	var neutral := InputFrame.new()
	CharacterStateMachine.step(p, held_lp, data)
	assert(p.state_id == CharacterStateId.Id.ATTACK)

	var lp := data.get_move(InputConfig.Btn.LP)
	for _frame in lp.total_frames():
		CharacterStateMachine.step(p, held_lp, data)
	assert(p.state_id == CharacterStateId.Id.IDLE)
	CharacterStateMachine.step(p, held_lp, data)
	assert(p.state_id == CharacterStateId.Id.IDLE)

	CharacterStateMachine.step(p, neutral, data)
	CharacterStateMachine.step(p, held_lp, data)
	assert(p.state_id == CharacterStateId.Id.ATTACK)
	print("test_held_attack_requires_release_before_retrigger: PASS")


func test_block_states_entered_and_exited_by_input() -> void:
	var data := CharacterData.placeholder()
	var p := PlayerState.new()
	p.facing_right = true
	p.state_id = CharacterStateId.Id.IDLE

	# Holding away from a right-facing player (dir 4 == screen-left) enters
	# BLOCK_STANDING.
	var hold_back := InputFrame.new(4, 0)
	CharacterStateMachine._step_grounded_free(p, hold_back, data)
	assert(p.state_id == CharacterStateId.Id.BLOCK_STANDING)

	# Adding "down" while still holding back switches to BLOCK_CROUCHING.
	var hold_back_down := InputFrame.new(1, 0)
	CharacterStateMachine._step_grounded_free(p, hold_back_down, data)
	assert(p.state_id == CharacterStateId.Id.BLOCK_CROUCHING)

	# Releasing input returns to IDLE.
	var neutral := InputFrame.new(5, 0)
	CharacterStateMachine._step_grounded_free(p, neutral, data)
	assert(p.state_id == CharacterStateId.Id.IDLE)
	print("test_block_states_entered_and_exited_by_input: PASS")


func test_state_specific_collision_boxes() -> void:
	var data := CharacterData.placeholder()
	var p := PlayerState.new()
	var standing := data.hurtbox_for(p)
	p.state_id = CharacterStateId.Id.CROUCH
	var crouching := data.hurtbox_for(p)
	p.state_id = CharacterStateId.Id.JUMP
	p.pos_y = Fx.from_int(-10)
	var airborne := data.hurtbox_for(p)
	assert(crouching.min_y > standing.min_y)
	assert(airborne.max_y < 0)
	print("test_state_specific_collision_boxes: PASS")


func test_pushboxes_separate_grounded_players() -> void:
	GameState.reset(1)
	GameState.players[0].pos_x = Fx.from_int(100)
	GameState.players[1].pos_x = Fx.from_int(110)
	var boxes := SimulationStep._collect_pushboxes(GameState.players)
	CollisionSystem.resolve_pushboxes(GameState.players, boxes)
	var left := boxes[0].world_box(
		GameState.players[0].pos_x, GameState.players[0].pos_y,
		GameState.players[0].facing_right
	)
	var right := boxes[1].world_box(
		GameState.players[1].pos_x, GameState.players[1].pos_y,
		GameState.players[1].facing_right
	)
	assert(not left.intersects(right))
	assert(GameState.players[0].pos_x < GameState.players[1].pos_x)
	print("test_pushboxes_separate_grounded_players: PASS")


func test_pushbox_stage_edge_transfers_displacement() -> void:
	GameState.reset(1)
	var p1: PlayerState = GameState.players[0]
	var p2: PlayerState = GameState.players[1]
	p1.pos_x = CharacterStateMachine.STAGE_MIN_X_FX
	p2.pos_x = p1.pos_x + Fx.from_int(10)
	var boxes := SimulationStep._collect_pushboxes(GameState.players)
	CollisionSystem.resolve_pushboxes(GameState.players, boxes)
	assert(p1.pos_x == CharacterStateMachine.STAGE_MIN_X_FX)
	var resolved_p1 := boxes[0].world_box(p1.pos_x, p1.pos_y, p1.facing_right)
	var resolved_p2 := boxes[1].world_box(p2.pos_x, p2.pos_y, p2.facing_right)
	assert(not resolved_p1.intersects(resolved_p2))
	print("test_pushbox_stage_edge_transfers_displacement: PASS")


func test_airborne_player_can_pass_over_grounded_player() -> void:
	GameState.reset(1)
	var p1: PlayerState = GameState.players[0]
	var p2: PlayerState = GameState.players[1]
	p1.pos_x = Fx.from_int(120)
	p2.pos_x = Fx.from_int(120)
	p1.state_id = CharacterStateId.Id.JUMP
	p1.pos_y = Fx.from_int(-80)
	var before_p1 := p1.pos_x
	var before_p2 := p2.pos_x
	var boxes := SimulationStep._collect_pushboxes(GameState.players)
	CollisionSystem.resolve_pushboxes(GameState.players, boxes)
	assert(p1.pos_x == before_p1 and p2.pos_x == before_p2)
	print("test_airborne_player_can_pass_over_grounded_player: PASS")


func test_airborne_hitstun_does_not_strand_player() -> void:
	var data := CharacterData.placeholder()
	var p := PlayerState.new()
	p.pos_y = Fx.from_int(-30)
	p.vel_y = 0
	p.state_id = CharacterStateId.Id.HITSTUN
	p.hitstun = 2
	var neutral := InputFrame.new()
	CharacterStateMachine.step(p, neutral, data)
	CharacterStateMachine.step(p, neutral, data)
	assert(p.state_id == CharacterStateId.Id.JUMP)

	var safety := 0
	while p.state_id == CharacterStateId.Id.JUMP and safety < 180:
		CharacterStateMachine.step(p, neutral, data)
		safety += 1
	assert(p.state_id == CharacterStateId.Id.IDLE and p.pos_y == 0)
	print("test_airborne_hitstun_does_not_strand_player: PASS")


func test_roster_contains_twelve_valid_profiles() -> void:
	assert(CharacterRoster.ALL_IDS.size() == 12)
	var names: Dictionary = {}
	for character_id in CharacterRoster.ALL_IDS:
		var data := CharacterRoster.create(character_id)
		assert(data.character_id == character_id)
		assert(not data.display_name.is_empty())
		var expected_move_count := 14 if character_id == CharacterRoster.Id.LUCHADOR else 8
		assert(data.moves.size() == expected_move_count)
		assert(data.max_health > 0)
		names[data.display_name] = true
	assert(names.size() == 12)
	print("test_roster_contains_twelve_valid_profiles: PASS")


func test_default_matchup_uses_distinct_archetypes() -> void:
	GameState.reset(1)
	assert(GameState.players[0].character_id == CharacterRoster.Id.BIG_MONSTER)
	assert(GameState.players[1].character_id == CharacterRoster.Id.LUCHADOR)
	assert(GameState.players[0].health != GameState.players[1].health)
	print("test_default_matchup_uses_distinct_archetypes: PASS")


func test_big_monster_and_luchador_have_distinct_stats() -> void:
	var monster := CharacterRoster.create(CharacterRoster.Id.BIG_MONSTER)
	var luchador := CharacterRoster.create(CharacterRoster.Id.LUCHADOR)
	assert(monster.max_health > luchador.max_health)
	assert(monster.walk_speed_fx < luchador.walk_speed_fx)
	assert(monster.jump_impulse_fx > luchador.jump_impulse_fx)
	assert(monster.standing_hurtbox.min_x < luchador.standing_hurtbox.min_x)
	assert(
		monster.get_move(InputConfig.Btn.HP).damage
		> luchador.get_move(InputConfig.Btn.HP).damage
	)
	print("test_big_monster_and_luchador_have_distinct_stats: PASS")


func test_default_matchup_balance_contract() -> void:
	var monster := CharacterRoster.create(CharacterRoster.Id.BIG_MONSTER)
	var luchador := CharacterRoster.create(CharacterRoster.Id.LUCHADOR)
	# Monster keeps a meaningful durability/power edge without the old stacked
	# 1400-vs-950 health and 135%-vs-90% damage disparity.
	assert(monster.max_health * 100 / luchador.max_health == 125)
	assert(
		monster.get_move(InputConfig.Btn.MP).damage * 100
		/ luchador.get_move(InputConfig.Btn.MP).damage <= 145
	)
	assert(monster.walk_speed_fx * 2 == luchador.walk_speed_fx)
	assert(
		monster.get_move(InputConfig.Btn.LP).startup_frames
		> luchador.get_move(InputConfig.Btn.LP).startup_frames
	)
	assert(not monster.air_attacks_enabled and luchador.air_attacks_enabled)
	print("test_default_matchup_balance_contract: PASS")


func test_playtest_fighters_have_distinct_normal_kits() -> void:
	var all_names: Dictionary = {}
	for character_id in CharacterRoster.PLAYTEST_IDS:
		var data := CharacterRoster.create(character_id)
		var fighter_names: Dictionary = {}
		for button in CharacterData.PRIORITY:
			var move_name: String = data.get_move(button).move_name
			fighter_names[move_name] = true
			assert(not all_names.has(move_name))
			all_names[move_name] = true
		assert(fighter_names.size() == 6)
	var luchador := CharacterRoster.create(CharacterRoster.Id.LUCHADOR)
	assert(luchador.air_normal_keys.size() == 6)
	print("test_playtest_fighters_have_distinct_normal_kits: PASS")


func test_nathan_black_and_kemper_profiles() -> void:
	var nathan := CharacterRoster.create(CharacterRoster.Id.NATHAN_BLACK)
	var kemper := CharacterRoster.create(CharacterRoster.Id.KEMPER)
	assert(nathan.display_name == "Nathan Black")
	assert(kemper.display_name == "Kemper")
	assert(nathan.get_move(nathan.signature_move_key).move_name == "Mic Drop")
	assert(kemper.get_move(kemper.signature_move_key).move_name == "Chain Reaction")
	assert(kemper.max_health > nathan.max_health)
	assert(kemper.walk_speed_fx < nathan.walk_speed_fx)
	print("test_nathan_black_and_kemper_profiles: PASS")


func test_luchador_can_strike_without_suspending_jump() -> void:
	var data := CharacterRoster.create(CharacterRoster.Id.LUCHADOR)
	var player := PlayerState.new()
	player.character_id = CharacterRoster.Id.LUCHADOR
	player.pos_x = Fx.from_int(120)
	player.pos_y = Fx.from_int(-40)
	player.vel_x = data.walk_speed_fx
	player.vel_y = Fx.from_int(-2)
	player.state_id = CharacterStateId.Id.JUMP
	var before_x := player.pos_x
	var before_y := player.pos_y
	CharacterStateMachine.step(player, InputFrame.new(6, InputConfig.Btn.LP), data)
	assert(player.state_id == CharacterStateId.Id.ATTACK)
	assert(player.active_attack_key == CharacterData.AIR_NORMAL_KEY_BASE + InputConfig.Btn.LP)
	assert(data.get_move(player.active_attack_key).move_name == "Flying Palm")
	assert(player.pos_x > before_x and player.pos_y != before_y)
	var safety := 0
	while player.state_id == CharacterStateId.Id.ATTACK and safety < 120:
		CharacterStateMachine.step(player, InputFrame.new(), data)
		safety += 1
	assert(safety < 120)
	assert(player.state_id in [CharacterStateId.Id.JUMP, CharacterStateId.Id.IDLE])
	print("test_luchador_can_strike_without_suspending_jump: PASS")


func test_big_monster_cannot_use_luchador_air_offense() -> void:
	var data := CharacterRoster.create(CharacterRoster.Id.BIG_MONSTER)
	var player := PlayerState.new()
	player.character_id = CharacterRoster.Id.BIG_MONSTER
	player.pos_y = Fx.from_int(-30)
	player.vel_y = Fx.from_int(-1)
	player.state_id = CharacterStateId.Id.JUMP
	CharacterStateMachine.step(player, InputFrame.new(6, InputConfig.Btn.HP), data)
	assert(player.state_id == CharacterStateId.Id.JUMP)
	assert(player.active_attack_key == -1)
	print("test_big_monster_cannot_use_luchador_air_offense: PASS")


func test_big_monster_startup_armor_absorbs_one_hit() -> void:
	GameState.reset(18, CharacterRoster.DEFAULT_MATCHUP)
	var monster: PlayerState = GameState.players[0]
	var monster_data := CharacterRoster.create(CharacterRoster.Id.BIG_MONSTER)
	monster.state_id = CharacterStateId.Id.ATTACK
	monster.active_attack_key = InputConfig.Btn.HP
	monster.state_frame = 1
	monster.armor_hits_remaining = monster_data.get_move(InputConfig.Btn.HP).startup_armor_hits
	var event := {
		"hitbox": AttackData.test_jab().to_hitbox(1),
		"attacker_index": 1,
		"defender_index": 0,
	}
	var inputs: Array[InputFrame] = [InputFrame.new(), InputFrame.new()]
	var health_before := monster.health
	SimulationStep._apply_hit(GameState.players, inputs, event)
	assert(monster.health < health_before)
	assert(monster.state_id == CharacterStateId.Id.ATTACK)
	assert(monster.armor_hits_remaining == 0)
	SimulationStep._apply_hit(GameState.players, inputs, event)
	assert(monster.state_id == CharacterStateId.Id.HITSTUN)
	print("test_big_monster_startup_armor_absorbs_one_hit: PASS")


func test_startup_armor_survives_snapshot_restore() -> void:
	GameState.reset(19, CharacterRoster.DEFAULT_MATCHUP)
	GameState.players[0].armor_hits_remaining = 1
	var saved := GameState.snapshot()
	var expected_hash := GameState.state_hash()
	GameState.players[0].armor_hits_remaining = 0
	assert(GameState.state_hash() != expected_hash)
	GameState.restore(saved)
	assert(GameState.players[0].armor_hits_remaining == 1)
	assert(GameState.state_hash() == expected_hash)
	print("test_startup_armor_survives_snapshot_restore: PASS")


func test_start_match_applies_selected_characters() -> void:
	var selections := [CharacterRoster.Id.ANTI_HERO, CharacterRoster.Id.CULT_LEADER]
	GameState.simulation_enabled = false
	GameState.start_match(selections, 77)
	assert(GameState.simulation_enabled)
	assert(GameState.frame == 0)
	assert(GameState.players[0].character_id == CharacterRoster.Id.ANTI_HERO)
	assert(GameState.players[1].character_id == CharacterRoster.Id.CULT_LEADER)
	assert(
		GameState.players[0].health
		== CharacterRoster.create(CharacterRoster.Id.ANTI_HERO).max_health
	)
	print("test_start_match_applies_selected_characters: PASS")


func test_character_select_wraps_roster() -> void:
	var select_view := CharacterSelectView.new()
	select_view.selected_ids.assign([
		CharacterRoster.PLAYTEST_IDS[0],
		CharacterRoster.PLAYTEST_IDS[CharacterRoster.PLAYTEST_IDS.size() - 1],
	])
	select_view._move_selection(0, -1)
	select_view._move_selection(1, 1)
	assert(select_view.selected_ids[0] == CharacterRoster.PLAYTEST_IDS[-1])
	assert(select_view.selected_ids[1] == CharacterRoster.PLAYTEST_IDS[0])
	select_view._move_selection(0, 2)
	select_view._move_selection(1, -2)
	assert(select_view.selected_ids[0] == CharacterRoster.PLAYTEST_IDS[1])
	assert(select_view.selected_ids[1] == CharacterRoster.PLAYTEST_IDS[2])
	select_view.free()
	print("test_character_select_wraps_roster: PASS")


func test_offline_playtest_exposes_four_fighters() -> void:
	assert(CharacterRoster.PLAYTEST_IDS == [
		CharacterRoster.Id.BIG_MONSTER,
		CharacterRoster.Id.LUCHADOR,
		CharacterRoster.Id.NATHAN_BLACK,
		CharacterRoster.Id.KEMPER,
	])
	assert(CharacterRoster.DEFAULT_MATCHUP == CharacterRoster.PLAYTEST_IDS.slice(0, 2))
	print("test_offline_playtest_exposes_four_fighters: PASS")


func test_character_select_toggles_training_mode() -> void:
	var select_view := CharacterSelectView.new()
	assert(select_view.selected_mode == GameState.MatchMode.VERSUS)
	select_view._toggle_mode()
	assert(select_view.selected_mode == GameState.MatchMode.TRAINING)
	select_view._toggle_mode()
	assert(select_view.selected_mode == GameState.MatchMode.VERSUS)
	select_view.free()
	print("test_character_select_toggles_training_mode: PASS")


func test_title_menu_wraps() -> void:
	var title := TitleMenuView.new()
	title.move_selection(-1)
	assert(title.selected_index == TitleMenuView.ITEMS.size() - 1)
	title.move_selection(1)
	assert(title.selected_index == 0)
	title.free()
	print("test_title_menu_wraps: PASS")


func test_menus_have_conventional_keyboard_bindings() -> void:
	for action in ["menu_up", "menu_down", "menu_left", "menu_right", "menu_accept", "menu_back"]:
		assert(InputMap.has_action(action))
	assert(_action_has_physical_key("menu_up", KEY_UP))
	assert(_action_has_physical_key("menu_up", KEY_W))
	assert(_action_has_physical_key("menu_accept", KEY_ENTER))
	assert(_action_has_physical_key("menu_accept", KEY_SPACE))
	assert(_action_has_physical_key("menu_back", KEY_ESCAPE))
	print("test_menus_have_conventional_keyboard_bindings: PASS")


func _action_has_physical_key(action: String, key: Key) -> bool:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey and event.physical_keycode == key:
			return true
	return false


func test_xbox_face_buttons_map_to_distinct_normals() -> void:
	var expected := {
		"p1_lp": JOY_BUTTON_X,
		"p1_mp": JOY_BUTTON_Y,
		"p1_lk": JOY_BUTTON_A,
		"p1_mk": JOY_BUTTON_B,
	}
	for action in expected:
		assert(_action_has_joy_button(action, expected[action], 0))
	var luchador := CharacterRoster.create(CharacterRoster.Id.LUCHADOR)
	var move_names: Dictionary = {}
	for button in [InputConfig.Btn.LP, InputConfig.Btn.MP, InputConfig.Btn.LK, InputConfig.Btn.MK]:
		move_names[luchador.get_move(button).move_name] = true
	assert(move_names.size() == 4)
	print("test_xbox_face_buttons_map_to_distinct_normals: PASS")


func _action_has_joy_button(action: String, button: JoyButton, device: int) -> bool:
	for event in InputMap.action_get_events(action):
		if (
			event is InputEventJoypadButton
			and event.button_index == button
			and event.device == device
		):
			return true
	return false


func test_pause_overlay_stops_and_resumes_simulation() -> void:
	var pause := PauseOverlayView.new()
	GameState.simulation_enabled = true
	pause.open_pause()
	assert(pause.is_open and not GameState.simulation_enabled)
	pause.close_pause()
	assert(not pause.is_open and GameState.simulation_enabled)
	pause.free()
	print("test_pause_overlay_stops_and_resumes_simulation: PASS")


func test_every_archetype_has_unique_signature_move() -> void:
	var signature_names: Dictionary = {}
	for character_id in CharacterRoster.ALL_IDS:
		var data := CharacterRoster.create(character_id)
		assert(data.signature_move_key >= CharacterData.SIGNATURE_KEY_BASE)
		assert(data.signature_motion != MotionInput.Special.NONE)
		assert(data.signature_button != 0)
		var signature := data.get_move(data.signature_move_key)
		assert(signature != null and not signature.move_name.is_empty())
		signature_names[signature.move_name] = true
	assert(signature_names.size() == CharacterRoster.ALL_IDS.size())
	print("test_every_archetype_has_unique_signature_move: PASS")


func test_every_archetype_has_two_distinct_specials() -> void:
	var secondary_names: Dictionary = {}
	var weapon_specials := 0
	for character_id in CharacterRoster.ALL_IDS:
		var data := CharacterRoster.create(character_id)
		assert(data.special_bindings.size() == 2)
		assert(data.secondary_move_key >= CharacterData.SECONDARY_KEY_BASE)
		assert(data.secondary_move_key != data.signature_move_key)
		var secondary := data.get_move(data.secondary_move_key)
		assert(secondary != null and not secondary.move_name.is_empty())
		secondary_names[secondary.move_name] = true
		for binding in data.special_bindings:
			var attack := data.get_move(binding["move_key"])
			weapon_specials += int(attack.prop_type != AttackData.PropType.NONE)
	assert(secondary_names.size() == CharacterRoster.ALL_IDS.size())
	assert(weapon_specials >= 6)
	print("test_every_archetype_has_two_distinct_specials: PASS")


func test_cowardly_heel_weapon_special_activates() -> void:
	var data := CharacterRoster.create(CharacterRoster.Id.COWARDLY_HEEL)
	var buffer := InputBuffer.new()
	buffer.set_frame(0, InputFrame.new(2, 0))
	buffer.set_frame(1, InputFrame.new(3, 0))
	var input := InputFrame.new(6, InputConfig.Btn.MP)
	buffer.set_frame(2, input)
	var player := PlayerState.new()
	player.facing_right = true
	CharacterStateMachine.step(player, input, data, buffer, 2)
	assert(player.active_attack_key == data.secondary_move_key)
	var attack := data.get_move(player.active_attack_key)
	assert(attack.move_name == "Loaded Glove")
	assert(attack.prop_type == AttackData.PropType.LOADED_GLOVE)
	print("test_cowardly_heel_weapon_special_activates: PASS")


func test_big_monster_charge_signature_activates() -> void:
	var data := CharacterRoster.create(CharacterRoster.Id.BIG_MONSTER)
	var buffer := InputBuffer.new()
	for frame in MotionInput.DEFAULT_CHARGE_FRAMES:
		buffer.set_frame(frame, InputFrame.new(4, 0))
	var completion := MotionInput.DEFAULT_CHARGE_FRAMES
	var input := InputFrame.new(6, InputConfig.Btn.HP)
	buffer.set_frame(completion, input)
	var player := PlayerState.new()
	player.facing_right = true
	CharacterStateMachine.step(player, input, data, buffer, completion)
	assert(player.state_id == CharacterStateId.Id.ATTACK)
	assert(player.active_attack_key == data.signature_move_key)
	assert(data.get_move(player.active_attack_key).move_name == "Avalanche Lariat")
	print("test_big_monster_charge_signature_activates: PASS")


func test_luchador_qcf_signature_activates() -> void:
	var data := CharacterRoster.create(CharacterRoster.Id.LUCHADOR)
	var buffer := InputBuffer.new()
	buffer.set_frame(0, InputFrame.new(2, 0))
	buffer.set_frame(1, InputFrame.new(3, 0))
	var input := InputFrame.new(6, InputConfig.Btn.HK)
	buffer.set_frame(2, input)
	var player := PlayerState.new()
	player.facing_right = true
	CharacterStateMachine.step(player, input, data, buffer, 2)
	assert(player.state_id == CharacterStateId.Id.ATTACK)
	assert(player.active_attack_key == data.signature_move_key)
	assert(data.get_move(player.active_attack_key).move_name == "Cometa Rana")
	print("test_luchador_qcf_signature_activates: PASS")


func test_match_intro_freezes_fighters() -> void:
	GameState.start_match(CharacterRoster.DEFAULT_MATCHUP, 10)
	var starting_positions := [GameState.players[0].pos_x, GameState.players[1].pos_x]
	var neutral: Array[InputFrame] = [InputFrame.new(), InputFrame.new()]
	for _frame in GameState.INTRO_FRAMES:
		SimulationStep.advance(neutral)
	assert(GameState.round_phase == GameState.RoundPhase.FIGHT)
	assert(GameState.round_timer == GameState.ROUND_TIME_FRAMES)
	assert(GameState.players[0].pos_x == starting_positions[0])
	assert(GameState.players[1].pos_x == starting_positions[1])
	print("test_match_intro_freezes_fighters: PASS")


func test_ko_awards_round_and_resets_fighters() -> void:
	GameState.reset(11)
	GameState.players[1].health = 0
	GameState.evaluate_round_end()
	assert(GameState.round_phase == GameState.RoundPhase.ROUND_OVER)
	assert(GameState.round_winner == 0 and GameState.round_wins == [1, 0])
	var neutral: Array[InputFrame] = [InputFrame.new(), InputFrame.new()]
	for _frame in GameState.ROUND_OVER_FRAMES:
		SimulationStep.advance(neutral)
	assert(GameState.round_phase == GameState.RoundPhase.INTRO)
	assert(GameState.round_number == 2)
	assert(
		GameState.players[1].health
		== CharacterRoster.create(GameState.players[1].character_id).max_health
	)
	print("test_ko_awards_round_and_resets_fighters: PASS")


func test_timeout_compares_health_proportion() -> void:
	GameState.reset(12)
	GameState.players[0].health = 700  # 56% of Big Monster's 1250 health.
	GameState.players[1].health = 600  # More than 50% of Luchador's 950 health.
	GameState.round_timer = 1
	var neutral: Array[InputFrame] = [InputFrame.new(), InputFrame.new()]
	SimulationStep.advance(neutral)
	assert(GameState.round_phase == GameState.RoundPhase.ROUND_OVER)
	assert(GameState.round_winner == 1 and GameState.round_wins == [0, 1])
	print("test_timeout_compares_health_proportion: PASS")


func test_second_round_win_ends_match() -> void:
	GameState.reset(13)
	GameState.round_wins[0] = 1
	GameState.players[1].health = 0
	GameState.evaluate_round_end()
	assert(GameState.round_phase == GameState.RoundPhase.MATCH_OVER)
	assert(GameState.match_winner == 0 and GameState.round_wins == [2, 0])
	print("test_second_round_win_ends_match: PASS")


func test_complete_offline_match_lifecycle_and_rematch() -> void:
	GameState.start_match(CharacterRoster.DEFAULT_MATCHUP, 200, 2)
	var neutral: Array[InputFrame] = [InputFrame.new(), InputFrame.new()]
	for _frame in GameState.INTRO_FRAMES:
		SimulationStep.advance(neutral)
	assert(GameState.round_phase == GameState.RoundPhase.FIGHT)
	GameState.players[1].health = 0
	GameState.evaluate_round_end()
	assert(GameState.round_phase == GameState.RoundPhase.ROUND_OVER)
	for _frame in GameState.ROUND_OVER_FRAMES:
		SimulationStep.advance(neutral)
	for _frame in GameState.INTRO_FRAMES:
		SimulationStep.advance(neutral)
	assert(GameState.round_number == 2 and GameState.round_phase == GameState.RoundPhase.FIGHT)
	GameState.players[1].health = 0
	GameState.evaluate_round_end()
	assert(GameState.round_phase == GameState.RoundPhase.MATCH_OVER)
	assert(GameState.match_winner == 0 and GameState.round_wins == [2, 0])
	var session := CombatSession.new()
	session.rematch(201)
	assert(GameState.round_phase == GameState.RoundPhase.INTRO)
	assert(GameState.round_number == 1 and GameState.round_wins == [0, 0])
	assert(GameState.players[0].health == 1250 and GameState.players[1].health == 1000)
	session.free()
	print("test_complete_offline_match_lifecycle_and_rematch: PASS")


func test_round_flow_survives_snapshot_restore() -> void:
	GameState.reset(14)
	GameState.round_phase = GameState.RoundPhase.ROUND_OVER
	GameState.phase_timer = 37
	GameState.round_timer = 1234
	GameState.round_number = 2
	GameState.round_wins = [1, 0]
	GameState.round_winner = 0
	var saved := GameState.snapshot()
	var expected_hash := GameState.state_hash()
	GameState.round_phase = GameState.RoundPhase.MATCH_OVER
	GameState.phase_timer = 0
	GameState.round_wins = [2, 0]
	GameState.restore(saved)
	assert(GameState.state_hash() == expected_hash)
	assert(GameState.round_phase == GameState.RoundPhase.ROUND_OVER)
	assert(GameState.phase_timer == 37 and GameState.round_wins == [1, 0])
	print("test_round_flow_survives_snapshot_restore: PASS")


func test_training_mode_serializes_and_pauses_clock() -> void:
	GameState.reset(15, CharacterRoster.DEFAULT_MATCHUP, 2, GameState.MatchMode.TRAINING)
	var timer_before := GameState.round_timer
	var saved := GameState.snapshot()
	var expected_hash := GameState.state_hash()
	var neutral: Array[InputFrame] = [InputFrame.new(), InputFrame.new()]
	for _frame in 120:
		SimulationStep.advance(neutral)
	assert(GameState.round_timer == timer_before)
	assert(GameState.round_phase == GameState.RoundPhase.FIGHT)
	GameState.match_mode = GameState.MatchMode.VERSUS
	assert(GameState.state_hash() != expected_hash)
	GameState.restore(saved)
	assert(GameState.is_training() and GameState.state_hash() == expected_hash)
	print("test_training_mode_serializes_and_pauses_clock: PASS")


func test_training_damage_cannot_ko() -> void:
	GameState.reset(16, CharacterRoster.DEFAULT_MATCHUP, 0, GameState.MatchMode.TRAINING)
	GameState.players[1].health = 10
	var event := {
		"hitbox": AttackData.test_jab().to_hitbox(0),
		"attacker_index": 0,
		"defender_index": 1,
	}
	SimulationStep._apply_hit(
		GameState.players,
		[InputFrame.new(), InputFrame.new()],
		event
	)
	assert(GameState.players[1].health == 1)
	GameState.evaluate_round_end()
	assert(GameState.round_phase == GameState.RoundPhase.FIGHT)
	print("test_training_damage_cannot_ko: PASS")


func test_training_reset_combo_is_edge_triggered() -> void:
	GameState.reset(17, CharacterRoster.DEFAULT_MATCHUP, 0, GameState.MatchMode.TRAINING)
	GameState.players[0].pos_x = Fx.from_int(40)
	GameState.players[1].health = 200
	var combo := InputConfig.Btn.LP | InputConfig.Btn.LK
	var inputs: Array[InputFrame] = [InputFrame.new(5, combo), InputFrame.new()]
	SimulationStep.advance(inputs)
	assert(GameState.players[0].pos_x == Fx.from_int(120))
	assert(
		GameState.players[1].health
		== CharacterRoster.create(GameState.players[1].character_id).max_health
	)
	GameState.players[1].health = 200
	SimulationStep.advance(inputs)
	assert(GameState.players[1].health == 200)
	print("test_training_reset_combo_is_edge_triggered: PASS")


func test_low_health_feedback_threshold() -> void:
	var view := CombatView.new()
	var data := CharacterRoster.create(CharacterRoster.Id.BIG_MONSTER)
	var player := PlayerState.new()
	player.health = data.max_health / 4 + 1
	assert(not view._health_is_low(player, data))
	player.health = data.max_health / 4
	assert(view._health_is_low(player, data))
	view.free()
	print("test_low_health_feedback_threshold: PASS")


func test_sprite_library_covers_roster() -> void:
	for character_id in CharacterRoster.ALL_IDS:
		var texture: Texture2D = CharacterSpriteLibrary.texture_for(character_id)
		assert(texture != null)
		assert(texture.get_width() == CharacterSpriteLibrary.FRAME_WIDTH * CharacterSpriteLibrary.FRAME_COUNT)
		var expected_rows := (
			CharacterSpriteLibrary.ANIMATION_COUNT
			if CharacterSpriteLibrary.has_prototype_atlas(character_id) else 1
		)
		assert(texture.get_height() == CharacterSpriteLibrary.FRAME_HEIGHT * expected_rows)
	print("test_sprite_library_covers_roster: PASS")


func test_vertical_slice_uses_state_animation_rows() -> void:
	assert(CharacterSpriteLibrary.has_prototype_atlas(CharacterRoster.Id.BIG_MONSTER))
	assert(CharacterSpriteLibrary.has_prototype_atlas(CharacterRoster.Id.LUCHADOR))
	assert(CharacterSpriteLibrary.has_prototype_atlas(CharacterRoster.Id.NATHAN_BLACK))
	assert(CharacterSpriteLibrary.has_prototype_atlas(CharacterRoster.Id.KEMPER))
	assert(not CharacterSpriteLibrary.has_prototype_atlas(CharacterRoster.Id.CULT_LEADER))
	var view := CombatView.new()
	var player := PlayerState.new()
	player.state_id = CharacterStateId.Id.WALK_FORWARD
	assert(view._animation_id(player) == CharacterSpriteLibrary.ANIM_WALK)
	player.state_id = CharacterStateId.Id.HITSTUN
	assert(view._animation_id(player) == CharacterSpriteLibrary.ANIM_HIT)
	player.state_id = CharacterStateId.Id.ATTACK
	player.active_attack_key = CharacterData.SIGNATURE_KEY_BASE
	assert(view._animation_id(player) == CharacterSpriteLibrary.ANIM_SPECIAL)
	var special_region := CharacterSpriteLibrary.animation_region(
		CharacterRoster.Id.LUCHADOR, CharacterSpriteLibrary.ANIM_SPECIAL, 2
	)
	assert(special_region.position == Vector2(128, 12 * CharacterSpriteLibrary.FRAME_HEIGHT))
	view.free()
	print("test_vertical_slice_uses_state_animation_rows: PASS")


func test_normal_buttons_use_six_distinct_rows() -> void:
	var view := CombatView.new()
	var player := PlayerState.new()
	player.state_id = CharacterStateId.Id.ATTACK
	var expected := {
		InputConfig.Btn.LP: CharacterSpriteLibrary.ANIM_LP,
		InputConfig.Btn.MP: CharacterSpriteLibrary.ANIM_MP,
		InputConfig.Btn.HP: CharacterSpriteLibrary.ANIM_HP,
		InputConfig.Btn.LK: CharacterSpriteLibrary.ANIM_LK,
		InputConfig.Btn.MK: CharacterSpriteLibrary.ANIM_MK,
		InputConfig.Btn.HK: CharacterSpriteLibrary.ANIM_HK,
	}
	var distinct_rows: Dictionary = {}
	for button in expected:
		player.active_attack_key = button
		assert(view._animation_id(player) == expected[button])
		distinct_rows[expected[button]] = true
	player.active_attack_key = CharacterData.AIR_NORMAL_KEY_BASE + InputConfig.Btn.LP
	assert(view._animation_id(player) == CharacterSpriteLibrary.ANIM_LP)
	player.active_attack_key = CharacterData.AIR_NORMAL_KEY_BASE + InputConfig.Btn.MK
	assert(view._animation_id(player) == CharacterSpriteLibrary.ANIM_MK)
	view.free()
	assert(distinct_rows.size() == 6)
	print("test_normal_buttons_use_six_distinct_rows: PASS")


func test_playtest_attack_cels_have_complete_pose_coverage() -> void:
	for character_id in CharacterRoster.PLAYTEST_IDS:
		var image := CharacterSpriteLibrary.texture_for(character_id).get_image()
		for animation_id in [
			CharacterSpriteLibrary.ANIM_LP,
			CharacterSpriteLibrary.ANIM_MP,
			CharacterSpriteLibrary.ANIM_HP,
			CharacterSpriteLibrary.ANIM_LK,
			CharacterSpriteLibrary.ANIM_MK,
			CharacterSpriteLibrary.ANIM_HK,
			CharacterSpriteLibrary.ANIM_SPECIAL,
		]:
			for frame_index in CharacterSpriteLibrary.FRAME_COUNT:
				var region := CharacterSpriteLibrary.animation_region(
					character_id, animation_id, frame_index
				)
				var cel := image.get_region(Rect2i(region))
				var used := cel.get_used_rect()
				assert(used.size.x >= 12 and used.size.y >= 18)
				var opaque_pixels := 0
				for y in cel.get_height():
					for x in cel.get_width():
						opaque_pixels += int(cel.get_pixel(x, y).a >= 0.5)
				assert(opaque_pixels >= 80)
	print("test_playtest_attack_cels_have_complete_pose_coverage: PASS")


func test_stage_layers_match_render_contract() -> void:
	assert(StageLibrary.ALL_IDS.size() == 4)
	for stage_id in StageLibrary.ALL_IDS:
		var stage := StageLibrary.data_for(stage_id)
		assert(stage["sky"].get_size() == Vector2(384, 128))
		assert(stage["midground"].get_size() == Vector2(384 * StageView.MIDGROUND_FRAME_COUNT, 72))
		assert(stage["floor"].get_size() == Vector2(384, 64))
	print("test_stage_layers_match_render_contract: PASS")


func test_stage_selection_is_seeded_and_serialized() -> void:
	var selected := StageLibrary.stage_for_seed(77)
	assert(selected == StageLibrary.stage_for_seed(77))
	GameState.reset(77, CharacterRoster.DEFAULT_MATCHUP, selected)
	var saved := GameState.snapshot()
	var expected_hash := GameState.state_hash()
	GameState.stage_id = StageLibrary.stage_for_seed(78)
	assert(GameState.state_hash() != expected_hash)
	GameState.restore(saved)
	assert(GameState.stage_id == selected)
	assert(GameState.state_hash() == expected_hash)
	print("test_stage_selection_is_seeded_and_serialized: PASS")


func test_only_one_stage_is_wrestling_themed() -> void:
	assert(StageLibrary.Id.PPW_PURSUIT_PRO_WRESTLING in StageLibrary.ALL_IDS)
	assert(StageLibrary.Id.WAREHOUSE_RING not in StageLibrary.ALL_IDS)
	var wrestling_count := 0
	for stage_id in StageLibrary.ALL_IDS:
		wrestling_count += int(StageLibrary.data_for(stage_id)["wrestling"])
	assert(wrestling_count == 1)
	print("test_only_one_stage_is_wrestling_themed: PASS")
