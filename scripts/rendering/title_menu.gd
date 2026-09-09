class_name TitleMenu
extends Node2D
## Offline playtest front door. Variable-rate menu input is intentionally
## outside the deterministic simulation and resets GameState before combat.

const CHARACTER_SELECT_SCENE := "res://scenes/menus/CharacterSelect.tscn"
const OPTIONS_SCENE := "res://scenes/menus/Options.tscn"
const ITEMS := ["LOCAL VERSUS", "TRAINING", "OPTIONS", "QUIT"]

var selected_index: int = 0
var transitioning: bool = false


func _ready() -> void:
	GameState.simulation_enabled = false
	queue_redraw()


func _process(_delta: float) -> void:
	if transitioning:
		return
	if Input.is_action_just_pressed("menu_up"):
		move_selection(-1)
	if Input.is_action_just_pressed("menu_down"):
		move_selection(1)
	if Input.is_action_just_pressed("menu_accept"):
		activate_selection()
	queue_redraw()


func move_selection(direction: int) -> void:
	selected_index = posmod(selected_index + direction, ITEMS.size())


func activate_selection() -> void:
	match selected_index:
		0, 1:
			SessionSettings.pending_match_mode = (
				GameState.MatchMode.TRAINING
				if selected_index == 1 else GameState.MatchMode.VERSUS
			)
			transitioning = true
			get_tree().change_scene_to_file(CHARACTER_SELECT_SCENE)
		2:
			transitioning = true
			get_tree().change_scene_to_file(OPTIONS_SCENE)
		3:
			get_tree().quit()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 384, 224), Color("111724"), true)
	# Simple CPS-style sunrise bands keep the shell readable without depending
	# on external menu art during the prototype playtest.
	for band in 6:
		draw_rect(Rect2(0, band * 18, 384, 18), Color.from_hsv(0.60 - band * 0.018, 0.55, 0.22 + band * 0.055), true)
	draw_circle(Vector2(192, 78), 42, Color("f2b84b"))
	draw_rect(Rect2(0, 104, 384, 120), Color("171722"), true)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(0, 52), "INDIE FIGHTER", HORIZONTAL_ALIGNMENT_CENTER, 384, 28, Color("fff0b0"))
	draw_string(font, Vector2(0, 68), "TWO-FIGHTER OFFLINE PLAYTEST", HORIZONTAL_ALIGNMENT_CENTER, 384, 9, Color.WHITE)
	for item_index in ITEMS.size():
		var y := 126.0 + item_index * 20.0
		var selected := item_index == selected_index
		if selected:
			draw_rect(Rect2(111, y - 12, 162, 17), Color("713b55"), true)
		var prefix := "> " if selected else "  "
		draw_string(font, Vector2(0, y), prefix + ITEMS[item_index], HORIZONTAL_ALIGNMENT_CENTER, 384, 11, Color("fff0b0") if selected else Color("c5cad5"))
	draw_string(font, Vector2(0, 216), "ARROWS/WASD MOVE   ENTER/SPACE SELECT", HORIZONTAL_ALIGNMENT_CENTER, 384, 8, Color("8f99ad"))
	draw_string(font, Vector2(338, 216), "v%s" % SessionSettings.PLAYTEST_VERSION, HORIZONTAL_ALIGNMENT_RIGHT, 38, 7, Color("687286"))
