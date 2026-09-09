class_name OptionsView
extends Node2D
## Small presentation-settings screen for the offline playtest. Combat input
## remains fixed and is displayed here so two local testers can start unaided.

const TITLE_SCENE := "res://scenes/menus/Title.tscn"
const ITEMS := ["MASTER VOLUME", "FULLSCREEN", "BACK"]

var selected_index: int = 0
var transitioning: bool = false


func _ready() -> void:
	GameState.simulation_enabled = false
	queue_redraw()


func _process(_delta: float) -> void:
	if transitioning:
		return
	if Input.is_action_just_pressed("p1_up"):
		selected_index = posmod(selected_index - 1, ITEMS.size())
	if Input.is_action_just_pressed("p1_down"):
		selected_index = posmod(selected_index + 1, ITEMS.size())
	if Input.is_action_just_pressed("p1_left"):
		adjust_selected(-1)
	if Input.is_action_just_pressed("p1_right"):
		adjust_selected(1)
	if Input.is_action_just_pressed("p1_lp"):
		activate_selected()
	if Input.is_action_just_pressed("p1_lk") or Input.is_action_just_pressed("playtest_pause"):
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
	elif selected_index == 2:
		return_to_title()


func return_to_title() -> void:
	transitioning = true
	get_tree().change_scene_to_file(TITLE_SCENE)


func _draw() -> void:
	draw_rect(Rect2(0, 0, 384, 224), Color("111724"), true)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(0, 23), "OPTIONS & CONTROLS", HORIZONTAL_ALIGNMENT_CENTER, 384, 18, Color("fff0b0"))
	for item_index in ITEMS.size():
		var y := 50.0 + item_index * 18.0
		var selected := item_index == selected_index
		if selected:
			draw_rect(Rect2(72, y - 11, 240, 16), Color("713b55"), true)
		var value := ""
		if item_index == 0:
			value = "%d / 10" % SessionSettings.master_volume
		elif item_index == 1:
			value = "ON" if SessionSettings.fullscreen else "OFF"
		draw_string(font, Vector2(84, y), ITEMS[item_index], HORIZONTAL_ALIGNMENT_LEFT, 140, 10, Color.WHITE)
		draw_string(font, Vector2(224, y), value, HORIZONTAL_ALIGNMENT_RIGHT, 74, 10, Color("fff0b0"))

	draw_string(font, Vector2(18, 118), "KEYBOARD", HORIZONTAL_ALIGNMENT_LEFT, 348, 10, Color("f2b84b"))
	draw_string(font, Vector2(18, 132), "P1  ARROWS  Z/X/C punches  V/B/N kicks", HORIZONTAL_ALIGNMENT_LEFT, 348, 8, Color.WHITE)
	draw_string(font, Vector2(18, 144), "P2  W/A/S/D U/I/O punches  J/K/L kicks", HORIZONTAL_ALIGNMENT_LEFT, 348, 8, Color.WHITE)
	draw_string(font, Vector2(18, 163), "GAMEPAD / FIGHTSTICK", HORIZONTAL_ALIGNMENT_LEFT, 348, 10, Color("f2b84b"))
	draw_string(font, Vector2(18, 177), "D-PAD/STICK  X/Y/RB punches  A/B/LB kicks", HORIZONTAL_ALIGNMENT_LEFT, 348, 8, Color.WHITE)
	draw_string(font, Vector2(18, 191), "ESC or START pauses during a fight", HORIZONTAL_ALIGNMENT_LEFT, 348, 8, Color("c5cad5"))
	draw_string(font, Vector2(0, 215), "LEFT/RIGHT CHANGE   LP SELECT   LK BACK", HORIZONTAL_ALIGNMENT_CENTER, 384, 8, Color("8f99ad"))
