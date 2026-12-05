class_name OptionsView
extends Node2D
## Presentation settings and entry to the draft/save combat binding editor.

const TITLE_SCENE := "res://scenes/menus/Title.tscn"
const ITEMS := ["Master volume", "Fullscreen", "Combat controls", "Back to main menu"]
const MenuUi = preload("res://scripts/rendering/menu_ui.gd")
const InputHelp = preload("res://scripts/rendering/input_help.gd")

var selected_index: int = 0
var transitioning: bool = false


func _ready() -> void:
	MenuUi.enable_high_resolution(get_window())
	GameState.simulation_enabled = false
	queue_redraw()


func _process(_delta: float) -> void:
	if transitioning:
		return
	if Input.is_action_just_pressed("menu_up"):
		selected_index = posmod(selected_index - 1, ITEMS.size())
	if Input.is_action_just_pressed("menu_down"):
		selected_index = posmod(selected_index + 1, ITEMS.size())
	if Input.is_action_just_pressed("menu_left"):
		adjust_selected(-1)
	if Input.is_action_just_pressed("menu_right"):
		adjust_selected(1)
	if Input.is_action_just_pressed("menu_accept"):
		activate_selected()
	if Input.is_action_just_pressed("menu_back"):
		return_to_title()
	queue_redraw()


func adjust_selected(direction: int) -> void:
	match selected_index:
		0:
			SessionSettings.set_master_volume(SessionSettings.master_volume + direction)
		1:
			SessionSettings.set_fullscreen(not SessionSettings.fullscreen)


func activate_selected() -> void:
	if selected_index == 1:
		SessionSettings.set_fullscreen(not SessionSettings.fullscreen)
	elif selected_index == 3:
		return_to_title()
	elif selected_index == 2:
		transitioning = true
		get_tree().change_scene_to_file("res://scenes/menus/Controls.tscn")


func return_to_title() -> void:
	transitioning = true
	get_tree().change_scene_to_file(TITLE_SCENE)


func _draw() -> void:
	MenuUi.background(self)
	MenuUi.header(self, "SYSTEM", "Options", "Audio / display / combat controls")
	MenuUi.panel(self, Rect2(18, 59, 210, 138), Color("080f18e8"), 0)
	var labels := ["MASTER VOLUME", "FULLSCREEN", "COMBAT CONTROLS", "RETURN"]
	for item_index in ITEMS.size():
		var y := 64.0 + item_index * 31.0
		var selected := item_index == selected_index
		if selected:
			MenuUi.panel(self, Rect2(14, y, 218, 27), MenuUi.ACCENT, 7)
		else:
			MenuUi.rule(self, 28, y + 27, 184, Color("53657065"))
		MenuUi.headline(self, Vector2(28, y + 12), labels[item_index], 11, 144)
		match item_index:
			0:
				MenuUi.text(self, Vector2(176, y + 12), "%d / 10" % SessionSettings.master_volume, 8, MenuUi.TEXT, 38, HORIZONTAL_ALIGNMENT_RIGHT, 600)
				for segment in 10:
					MenuUi.panel(self, Rect2(30 + segment * 16.5, y + 18, 14, 3.5), MenuUi.TEXT if segment < SessionSettings.master_volume else Color("00000066"), 1.5)
			1:
				MenuUi.text(self, Vector2(28, y + 22), "Display mode", 6, MenuUi.TEXT if selected else MenuUi.MUTED)
				MenuUi.text(self, Vector2(169, y + 16), "<  ON  >" if SessionSettings.fullscreen else "<  OFF  >", 8, MenuUi.TEXT, 46, HORIZONTAL_ALIGNMENT_RIGHT, 600)
			2:
				MenuUi.text(self, Vector2(28, y + 22), "Remap keyboard and controller", 6, MenuUi.TEXT if selected else MenuUi.MUTED)
				MenuUi.headline(self, Vector2(204, y + 17), ">", 12, 10)
			3:
				MenuUi.text(self, Vector2(28, y + 22), "Back to the main menu", 6, MenuUi.TEXT if selected else MenuUi.MUTED)
	for player in 2:
		_draw_control_panel(player, 59 + player * 71)
	MenuUi.footer(self, InputHelp.menu_navigation())


func _draw_control_panel(player: int, y: float) -> void:
	MenuUi.panel(self, Rect2(240, y, 124, 65), Color("080f18e8"), 0)
	var color := MenuUi.P1 if player == 0 else MenuUi.P2
	MenuUi.rule(self, 240, y, 124, color)
	MenuUi.text(self, Vector2(250, y + 11), InputHelp.device_heading(player), 7, color, 104, HORIZONTAL_ALIGNMENT_LEFT, 600)
	var entries := [[InputConfig.Btn.LP, "Light punch"], [InputConfig.Btn.MP, "Medium punch"],
		[InputConfig.Btn.HP, "Heavy punch"], [InputConfig.Btn.LK, "Light kick"],
		[InputConfig.Btn.MK, "Medium kick"], [InputConfig.Btn.HK, "Heavy kick"]]
	for entry_index in entries.size():
		var baseline := y + 22 + entry_index * 7.25
		MenuUi.text(self, Vector2(250, baseline), entries[entry_index][1], 6.5, MenuUi.MUTED, 74)
		MenuUi.text(self, Vector2(324, baseline), InputHelp.attack_control(entries[entry_index][0], player), 6.5, MenuUi.TEXT, 30, HORIZONTAL_ALIGNMENT_RIGHT, 600)
