class_name CommandListOverlay
extends Node2D
## Shared, presentation-only command list used by the title and pause menus.
## It reads character data and the active input device but never mutates the
## deterministic match state.

const MenuUi = preload("res://scripts/rendering/menu_ui.gd")
const InputHelp = preload("res://scripts/rendering/input_help.gd")
const CharacterRoster = preload("res://scripts/simulation/combat/character_roster.gd")

var fighter_ids: Array = []
var player_indices: Array = []
var page_index: int = 0
var context_name: String = "FIGHTER"


func configure(ids: Array, players: Array, label: String) -> void:
	fighter_ids = ids.duplicate()
	player_indices = players.duplicate()
	context_name = label
	page_index = clampi(page_index, 0, maxi(0, fighter_ids.size() - 1))
	visible = not fighter_ids.is_empty()
	queue_redraw()


func change_page(direction: int) -> void:
	if fighter_ids.size() <= 1:
		return
	page_index = posmod(page_index + direction, fighter_ids.size())
	queue_redraw()


func _draw() -> void:
	if fighter_ids.is_empty():
		return
	var player_index: int = int(player_indices[page_index]) if page_index < player_indices.size() else 0
	var fighter: CharacterData = CharacterRoster.create(int(fighter_ids[page_index]))

	MenuUi.background(self)
	MenuUi.header(self, "FIGHTER GUIDE", "Command list", "Movement, attacks and character techniques.")
	MenuUi.panel(self, Rect2(20, 55, 344, 17), MenuUi.SURFACE_RAISED, 3)
	MenuUi.text(self, Vector2(28, 66), fighter.display_name, 10, MenuUi.TEXT, 172, HORIZONTAL_ALIGNMENT_LEFT, 600)
	MenuUi.text(self, Vector2(199, 65.5), "%s   ·   %d / %d" % [InputHelp.device_heading(player_index), page_index + 1, fighter_ids.size()], 6, MenuUi.MUTED, 157, HORIZONTAL_ALIGNMENT_RIGHT)

	_draw_panel(20, 78, 168, 77, "MOVEMENT / DEFENCE")
	_draw_command_row(28, 100, 152, "Move", InputHelp.movement_control(player_index))
	_draw_command_row(28, 109, 152, "Jump", "UP")
	_draw_command_row(28, 118, 152, "Crouch", "DOWN")
	_draw_command_row(28, 127, 152, "Block", "HOLD AWAY")
	_draw_command_row(28, 136, 152, "Pause", InputHelp.pause_control(player_index))
	_draw_command_row(28, 145, 152, "Taunt", InputHelp.attack_control(InputConfig.Btn.TAUNT, player_index))

	_draw_panel(196, 78, 168, 77, "ATTACK BUTTONS")
	var attacks := [
		[InputConfig.Btn.LP, "Light punch"], [InputConfig.Btn.MP, "Medium punch"],
		[InputConfig.Btn.HP, "Heavy punch"], [InputConfig.Btn.LK, "Light kick"],
		[InputConfig.Btn.MK, "Medium kick"], [InputConfig.Btn.HK, "Heavy kick"],
	]
	for row_index in attacks.size():
		var row: Array = attacks[row_index]
		_draw_command_row(204, 100 + row_index * 9, 152, row[1], InputHelp.attack_control(row[0], player_index))

	_draw_panel(20, 161, 344, 39, "SPECIAL MOVES")
	MenuUi.text(self, Vector2(153, 172), "COMMANDS FACE THE OPPONENT", 5.5, MenuUi.MUTED, 203, HORIZONTAL_ALIGNMENT_RIGHT)
	for special_index in mini(2, fighter.special_bindings.size()):
		var binding: Dictionary = fighter.special_bindings[special_index]
		var attack: AttackData = fighter.get_move(binding["move_key"])
		var command := "%s  +  %s" % [
			_motion_label(binding["motion"]),
			InputHelp.attack_control(binding["button"], player_index),
		]
		var baseline := 182 + special_index * 10
		MenuUi.text(self, Vector2(28, baseline), attack.move_name, 6.5, MenuUi.TEXT, 143)
		MenuUi.text(self, Vector2(166, baseline), command, 6, MenuUi.P2, 190, HORIZONTAL_ALIGNMENT_RIGHT, 600)
	MenuUi.footer(self, InputHelp.command_list_navigation(fighter_ids.size() > 1))


func _motion_label(motion: int) -> String:
	match motion:
		MotionInput.Special.QCF: return "DOWN > DOWN-FORWARD > FORWARD"
		MotionInput.Special.QCB: return "DOWN > DOWN-BACK > BACK"
		MotionInput.Special.DP: return "FORWARD > DOWN > DOWN-FORWARD"
		MotionInput.Special.RDP: return "BACK > DOWN > DOWN-BACK"
		MotionInput.Special.CHARGE_BACK_FORWARD: return "HOLD BACK > FORWARD"
		MotionInput.Special.CHARGE_DOWN_UP: return "HOLD DOWN > UP"
		_: return "NONE"


func _draw_panel(x: float, y: float, width: float, height: float, heading: String) -> void:
	MenuUi.panel(self, Rect2(x, y, width, height), MenuUi.SURFACE, 4, MenuUi.BORDER)
	MenuUi.text(self, Vector2(x + 8, y + 11), heading, 6, MenuUi.MUTED, width - 16, HORIZONTAL_ALIGNMENT_LEFT, 600)


func _draw_command_row(x: float, baseline: float, width: float, label: String, command: String) -> void:
	MenuUi.text(self, Vector2(x, baseline), label, 7, MenuUi.TEXT, width * 0.6)
	MenuUi.text(self, Vector2(x + width * 0.55, baseline), command, 6.5, MenuUi.P2, width * 0.45, HORIZONTAL_ALIGNMENT_RIGHT, 600)
