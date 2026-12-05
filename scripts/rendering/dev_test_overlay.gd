class_name DevTestOverlay
extends Node2D
## Hidden live sandbox entered only with the --dev-test command-line flag.
## This node is developer tooling, not a player-facing menu. It can replace
## session configuration while combat is running, but deterministic fighter
## state continues to live exclusively in GameState.

const CharacterRoster = preload("res://scripts/simulation/combat/character_roster.gd")
const StageLibrary = preload("res://scripts/rendering/stage_library.gd")
const MenuUi = preload("res://scripts/rendering/menu_ui.gd")
const InputHelp = preload("res://scripts/rendering/input_help.gd")

const TEXT := Color("edf2fb")
const MUTED := Color("a8b3c7")
const GOLD := Color("f5c85b")
const BLUE := Color("38a8ff")
const RED := Color("ff595f")

var panel_visible: bool = true
var commands_visible: bool = false
var command_player_index: int = 0


static func requested(arguments: Array = []) -> bool:
	var args := arguments
	if args.is_empty():
		args = OS.get_cmdline_args() + OS.get_cmdline_user_args()
	return args.has("--dev-test")


func _ready() -> void:
	visible = GameState.is_dev_test()
	set_process(visible)
	queue_redraw()


func _process(_delta: float) -> void:
	if not GameState.is_dev_test():
		visible = false
		return
	if Input.is_action_just_pressed("dev_toggle_panel"):
		panel_visible = not panel_visible
	if Input.is_action_just_pressed("dev_p1_previous"):
		_cycle_character(0, -1)
	if Input.is_action_just_pressed("dev_p1_next"):
		_cycle_character(0, 1)
	if Input.is_action_just_pressed("dev_p2_previous"):
		_cycle_character(1, -1)
	if Input.is_action_just_pressed("dev_p2_next"):
		_cycle_character(1, 1)
	if Input.is_action_just_pressed("dev_opponent_mode"):
		_cycle_opponent_mode()
	if Input.is_action_just_pressed("dev_stage_previous"):
		_cycle_stage(-1)
	if Input.is_action_just_pressed("dev_stage_next"):
		_cycle_stage(1)
	if Input.is_action_just_pressed("dev_commands"):
		commands_visible = not commands_visible
	if Input.is_action_just_pressed("dev_commands_page"):
		command_player_index = 1 - command_player_index
	queue_redraw()


func _cycle_character(player_index: int, direction: int) -> void:
	var current_id: int = GameState.players[player_index].character_id
	var current_index := CharacterRoster.PLAYTEST_IDS.find(current_id)
	var next_index := posmod(current_index + direction, CharacterRoster.PLAYTEST_IDS.size())
	GameState.replace_dev_character(player_index, CharacterRoster.PLAYTEST_IDS[next_index])


func _cycle_opponent_mode() -> void:
	var modes := [
		GameState.CpuDifficulty.STATIC,
		GameState.CpuDifficulty.EASY,
		GameState.CpuDifficulty.NORMAL,
		GameState.CpuDifficulty.HARD,
	]
	var current := modes.find(GameState.cpu_difficulty)
	GameState.cpu_difficulty = modes[posmod(current + 1, modes.size())]
	GameState.input_buffers[1] = InputBuffer.new()


func _cycle_stage(direction: int) -> void:
	var current := StageLibrary.ALL_IDS.find(GameState.stage_id)
	GameState.stage_id = StageLibrary.ALL_IDS[posmod(current + direction, StageLibrary.ALL_IDS.size())]


func _draw() -> void:
	if not GameState.is_dev_test():
		return
	if panel_visible:
		_draw_status_panel()
	if commands_visible:
		_draw_command_reference()


func _draw_status_panel() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(MenuUi.rect(3, 48, 378, 33), Color(0.015, 0.025, 0.055, 0.82), true)
	draw_rect(MenuUi.rect(3, 48, 378, 33), Color("60769a"), false, MenuUi.px(0.75))
	_draw_text(font, MenuUi.point(8, 59), "DEV TEST", HORIZONTAL_ALIGNMENT_LEFT, 55, 7, GOLD)
	_draw_text(
		font,
		MenuUi.point(62, 59),
		"F1 PANEL  F2/F3 P1  F4/F5 OPP  F6 CPU  F7/F8 STAGE  F9 COMMANDS  F10 PAGE",
		HORIZONTAL_ALIGNMENT_LEFT,
		314,
		5,
		MUTED
	)
	var p1_name := CharacterRoster.create(GameState.players[0].character_id).display_name.to_upper()
	var p2_name := CharacterRoster.create(GameState.players[1].character_id).display_name.to_upper()
	var status := "P1 %s   OPP %s / %s   STAGE %s" % [
		p1_name,
		p2_name,
		GameState.cpu_difficulty_name(GameState.cpu_difficulty),
		StageLibrary.name_for(GameState.stage_id).to_upper(),
	]
	_draw_text(font, MenuUi.point(8, 75), status, HORIZONTAL_ALIGNMENT_LEFT, 368, 7, TEXT)


func _draw_command_reference() -> void:
	var player_index := command_player_index
	var fighter := CharacterRoster.create(GameState.players[player_index].character_id)
	var font := ThemeDB.fallback_font
	draw_rect(MenuUi.rect(3, 84, 378, 63), Color(0.015, 0.025, 0.055, 0.78), true)
	draw_rect(MenuUi.rect(3, 84, 378, 63), BLUE if player_index == 0 else RED, false, MenuUi.px(0.75))
	_draw_text(
		font,
		MenuUi.point(9, 96),
		"P%d %s  /  HOLD AWAY BLOCK  /  F10 OTHER FIGHTER" % [player_index + 1, fighter.display_name.to_upper()],
		HORIZONTAL_ALIGNMENT_LEFT,
		366,
		7,
		GOLD
	)
	var buttons := "LP %s  MP %s  HP %s  LK %s  MK %s  HK %s" % [
		InputHelp.attack_control(InputConfig.Btn.LP, player_index),
		InputHelp.attack_control(InputConfig.Btn.MP, player_index),
		InputHelp.attack_control(InputConfig.Btn.HP, player_index),
		InputHelp.attack_control(InputConfig.Btn.LK, player_index),
		InputHelp.attack_control(InputConfig.Btn.MK, player_index),
		InputHelp.attack_control(InputConfig.Btn.HK, player_index),
	]
	_draw_text(font, MenuUi.point(9, 109), buttons, HORIZONTAL_ALIGNMENT_LEFT, 366, 6, TEXT)
	for special_index in mini(2, fighter.special_bindings.size()):
		var binding: Dictionary = fighter.special_bindings[special_index]
		var attack: AttackData = fighter.get_move(binding["move_key"])
		var command := "%s + %s" % [
			_motion_label(binding["motion"]),
			InputHelp.attack_control(binding["button"], player_index),
		]
		_draw_text(
			font,
			MenuUi.point(9, 123 + special_index * 11),
			"%s  /  %s" % [attack.move_name.to_upper(), command],
			HORIZONTAL_ALIGNMENT_LEFT,
			366,
			6,
			TEXT
		)


func _motion_label(motion: int) -> String:
	match motion:
		MotionInput.Special.QCF: return "QCF"
		MotionInput.Special.QCB: return "QCB"
		MotionInput.Special.DP: return "DP"
		MotionInput.Special.RDP: return "RDP"
		MotionInput.Special.CHARGE_BACK_FORWARD: return "CHARGE BACK > FORWARD"
		MotionInput.Special.CHARGE_DOWN_UP: return "CHARGE DOWN > UP"
		_: return "NONE"


func _draw_text(
	font: Font,
	position: Vector2,
	value: String,
	alignment: HorizontalAlignment,
	width: float,
	logical_size: int,
	color: Color
) -> void:
	draw_string(
		font,
		position + Vector2(2, 2),
		value,
		alignment,
		MenuUi.px(width),
		MenuUi.font_size(logical_size),
		Color(0, 0, 0, 0.82)
	)
	draw_string(
		font,
		position,
		value,
		alignment,
		MenuUi.px(width),
		MenuUi.font_size(logical_size),
		color
	)
