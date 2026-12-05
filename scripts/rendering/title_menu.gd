class_name TitleMenu
extends Node2D
## Offline playtest front door. Variable-rate menu input is intentionally
## outside the deterministic simulation and resets GameState before combat.

const CHARACTER_SELECT_SCENE := "res://scenes/menus/CharacterSelect.tscn"
const COMBAT_SCENE := "res://scenes/Main.tscn"
const OPTIONS_SCENE := "res://scenes/menus/Options.tscn"
const ANIMATION_REVIEW_SCENE := "res://scenes/menus/AnimationReview.tscn"
const REPLAY_VIEWER_SCENE := "res://scenes/menus/ReplayViewer.tscn"
const CONTROLS_SCENE := "res://scenes/menus/Controls.tscn"
static var controls_launch_consumed := false
static var replay_launch_consumed := false
static var review_launch_consumed := false
const ITEMS := [
	"1P EXHIBITION", "LOCAL VERSUS", "TRAINING",
	"DEMO MODE", "COMMAND LIST", "OPTIONS", "QUIT",
]
const MenuUi = preload("res://scripts/rendering/menu_ui.gd")
const InputHelp = preload("res://scripts/rendering/input_help.gd")
const CommandListOverlay = preload("res://scripts/rendering/command_list_overlay.gd")
const CharacterRoster = preload("res://scripts/simulation/combat/character_roster.gd")
const StageLibrary = preload("res://scripts/rendering/stage_library.gd")
const DevTestOverlay = preload("res://scripts/rendering/dev_test_overlay.gd")

const DESCRIPTIONS := [
	"Choose your wrestler and opponent for a single-player match.",
	"Go head to head with a second player on this device.",
	"Practice moves, set the dummy and reset your position.",
	"Watch a CPU-controlled match from ringside.",
	"View movement, attacks and each wrestler's special moves.",
	"Adjust sound, display and combat bindings.",
	"Exit Indie Fighter.",
]
var selection_emphasis := 0.0

var selected_index: int = 0
var transitioning: bool = false
var command_list_open: bool = false
var command_list: CommandListOverlay


func _ready() -> void:
	MenuUi.enable_high_resolution(get_window())
	GameState.simulation_enabled = false
	if not controls_launch_consumed and "--controls" in OS.get_cmdline_user_args():
		controls_launch_consumed = true
		transitioning = true
		get_tree().call_deferred("change_scene_to_file", CONTROLS_SCENE)
		return
	if not replay_launch_consumed and "--replay-viewer" in OS.get_cmdline_user_args():
		replay_launch_consumed = true
		transitioning = true
		get_tree().call_deferred("change_scene_to_file", REPLAY_VIEWER_SCENE)
		return
	if not review_launch_consumed and "--animation-review" in OS.get_cmdline_user_args():
		review_launch_consumed = true
		transitioning = true
		get_tree().call_deferred("change_scene_to_file", ANIMATION_REVIEW_SCENE)
		return
	if DevTestOverlay.requested():
		transitioning = true
		var match_seed := int(Time.get_ticks_usec())
		GameState.start_match(
			CharacterRoster.DEFAULT_MATCHUP,
			match_seed,
			StageLibrary.ALL_IDS[0],
			GameState.MatchMode.DEV_TEST,
			GameState.CpuDifficulty.STATIC
		)
		get_tree().call_deferred("change_scene_to_file", COMBAT_SCENE)
		return
	command_list = CommandListOverlay.new()
	command_list.visible = false
	command_list.z_index = 100
	add_child(command_list)
	queue_redraw()


func _process(_delta: float) -> void:
	selection_emphasis = move_toward(selection_emphasis, 0.0, _delta * 6.0)
	if transitioning:
		return
	if command_list_open:
		if Input.is_action_just_pressed("menu_left"):
			command_list.change_page(-1)
		if Input.is_action_just_pressed("menu_right"):
			command_list.change_page(1)
		if Input.is_action_just_pressed("menu_back"):
			close_command_list()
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
	selection_emphasis = 1.0


func _unhandled_key_input(event: InputEvent) -> void:
	if not transitioning and not command_list_open and event is InputEventKey \
			and event.pressed and not event.echo and event.keycode in [KEY_F10, KEY_F11]:
		transitioning = true
		get_viewport().set_input_as_handled()
		get_tree().change_scene_to_file(REPLAY_VIEWER_SCENE if event.keycode == KEY_F10 else ANIMATION_REVIEW_SCENE)


func activate_selection() -> void:
	match selected_index:
		0, 1, 2:
			SessionSettings.pending_match_mode = (
				GameState.MatchMode.EXHIBITION
				if selected_index == 0
				else (
					GameState.MatchMode.TRAINING
					if selected_index == 2 else GameState.MatchMode.VERSUS
				)
			)
			transitioning = true
			get_tree().change_scene_to_file(CHARACTER_SELECT_SCENE)
		3:
			transitioning = true
			var match_seed := int(Time.get_ticks_usec())
			GameState.start_match(
				CharacterRoster.DEFAULT_MATCHUP, match_seed,
				StageLibrary.stage_for_seed(match_seed), GameState.MatchMode.DEMO,
				SessionSettings.pending_cpu_difficulty
			)
			get_tree().change_scene_to_file(COMBAT_SCENE)
		4:
			open_command_list()
		5:
			transitioning = true
			get_tree().change_scene_to_file(OPTIONS_SCENE)
		6:
			transitioning = true
			SessionSettings.quit_cleanly()


func open_command_list() -> void:
	command_list_open = true
	command_list.configure(CharacterRoster.PLAYTEST_IDS, [0, 0, 0, 0], "PLAYTEST ROSTER")


func close_command_list() -> void:
	command_list_open = false
	command_list.visible = false
	queue_redraw()


func _draw() -> void:
	MenuUi.art(self)
	# Original key art carries the screen; navigation stays compact and direct.
	MenuUi.text(self, Vector2(23, 11), "INDEPENDENT WRESTLING", 5.5, MenuUi.TEXT, 158, HORIZONTAL_ALIGNMENT_LEFT, 600)
	MenuUi.headline(self, Vector2(19, 34), "INDIE", 32, 159)
	MenuUi.headline(self, Vector2(18, 60), "FIGHTER", 39, 173)
	MenuUi.panel(self, Rect2(22, 65, 86, 2), MenuUi.ACCENT, 1)
	MenuUi.text(self, Vector2(22, 76), "MAIN MENU", 6, MenuUi.MUTED, 150, HORIZONTAL_ALIGNMENT_LEFT, 600)
	for item_index in ITEMS.size():
		var y := 82.0 + item_index * 15.0
		var selected := item_index == selected_index
		if selected:
			MenuUi.panel(self, Rect2(10, y, 175 + selection_emphasis * 4, 14), MenuUi.ACCENT, 6)
			draw_line(MenuUi.point(10, y), MenuUi.point(181, y), Color("ff9b80"), 2.0, true)
		MenuUi.headline(self, Vector2(23 + (2 * selection_emphasis if selected else 0), y + 10.5), ITEMS[item_index], 11.5, 153, MenuUi.TEXT if selected else Color("e0e3df"))
		if selected:
			MenuUi.text(self, Vector2(164, y + 10), "//", 8, MenuUi.TEXT, 13, HORIZONTAL_ALIGNMENT_RIGHT, 800)
	MenuUi.text(self, Vector2(248, 187), "NATHAN BLACK  /  KEMPER", 5.2, Color("efded2"), 118, HORIZONTAL_ALIGNMENT_RIGHT, 600)
	draw_rect(MenuUi.rect(0, 192, 384, 15), Color("080d12e8"))
	MenuUi.text(self, Vector2(22, 202), DESCRIPTIONS[selected_index], 6.7, MenuUi.TEXT, 343)
	MenuUi.footer(self, InputHelp.title_navigation(), "v%s" % SessionSettings.PLAYTEST_VERSION)
	MenuUi.text(self, Vector2(209, 217.5), "F10 REPLAY  /  F11 POSES", 5.5, MenuUi.MUTED, 105)
