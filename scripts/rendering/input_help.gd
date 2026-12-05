class_name InputHelp
extends RefCounted
## Presentation-only controller prompt selection. InputBindings owns the real
## mappings; these labels mirror its Xbox/XInput button convention.


static func has_gamepad() -> bool:
	return not Input.get_connected_joypads().is_empty()


static func player_has_gamepad(player_index: int) -> bool:
	return Input.get_connected_joypads().has(player_index)


static func device_heading(player_index: int) -> String:
	if player_has_gamepad(player_index):
		return "XBOX CONTROLLER %d" % (player_index + 1)
	return "P%d KEYBOARD" % (player_index + 1)


static func movement_control(player_index: int) -> String:
	if player_has_gamepad(player_index):
		return "STICK / BINDS"
	var profile = InputBindings.profile
	if profile.bindings["p%d_up" % (player_index + 1)].key == KEY_UP \
			and profile.bindings["p%d_left" % (player_index + 1)].key == KEY_LEFT \
			and profile.bindings["p%d_down" % (player_index + 1)].key == KEY_DOWN \
			and profile.bindings["p%d_right" % (player_index + 1)].key == KEY_RIGHT:
		return "ARROWS"
	return "%s/%s/%s/%s" % [profile.label(player_index, "up", "key"), profile.label(player_index, "left", "key"),
		profile.label(player_index, "down", "key"), profile.label(player_index, "right", "key")]


static func pause_control(player_index: int) -> String:
	return "START" if player_has_gamepad(player_index) else "ESC"


static func attack_control(button: int, player_index: int) -> String:
	var action: String = {InputConfig.Btn.LP: "lp", InputConfig.Btn.MP: "mp", InputConfig.Btn.HP: "hp",
		InputConfig.Btn.LK: "lk", InputConfig.Btn.MK: "mk", InputConfig.Btn.HK: "hk", InputConfig.Btn.TAUNT: "taunt"}.get(button, "")
	if action.is_empty(): return "?"
	return InputBindings.profile.label(player_index, action, "pad" if player_has_gamepad(player_index) else "key")


static func command_list_navigation(has_multiple_pages: bool) -> String:
	var back := "B  BACK" if has_gamepad() else "ESC  BACK"
	if not has_multiple_pages:
		return back
	if has_gamepad():
		return "D-PAD / LEFT STICK  CHANGE FIGHTER        |        %s" % back
	return "LEFT / RIGHT  CHANGE FIGHTER        |        %s" % back


static func menu_navigation() -> String:
	if has_gamepad():
		return "D-PAD / LEFT STICK  MOVE        |        A  SELECT        |        B  BACK"
	return "ARROWS  MOVE        |        ENTER  SELECT        |        ESC  BACK"


static func title_navigation() -> String:
	if has_gamepad():
		return "D-PAD / LEFT STICK  MOVE          |          A  SELECT"
	return "ARROWS  MOVE          |          ENTER  SELECT"


static func pause_navigation() -> String:
	if has_gamepad():
		return "A  SELECT          |          START  RESUME"
	return "ENTER  SELECT          |          ESC  RESUME"


static func character_mode_control() -> String:
	return "RB  CHANGE" if player_has_gamepad(0) else "C  CHANGE"


static func character_selection(player_index: int) -> String:
	if player_has_gamepad(player_index):
		return "PAD %d  D-PAD/LS MOVE   |   X READY   |   A CANCEL" % (player_index + 1)
	if player_index == 0:
		return "ARROWS MOVE   |   Z READY   |   V CANCEL"
	return "WASD MOVE   |   U READY   |   J CANCEL"


static func exhibition_selection() -> String:
	if player_has_gamepad(0):
		return "L/R YOU   |   U/D CPU   |   RB LEVEL   |   X READY   |   B BACK"
	return "L/R YOU   |   U/D CPU   |   C LEVEL   |   Z READY   |   ESC BACK"


static func match_over() -> String:
	return "P1: %s REMATCH  |  %s SELECT  |  %s TITLE" % [attack_control(InputConfig.Btn.LP, 0), attack_control(InputConfig.Btn.LK, 0), attack_control(InputConfig.Btn.HP, 0)]


static func training_shortcuts(boxes_enabled: bool) -> String:
	var boxes := "ON" if boxes_enabled else "OFF"
	return "P1 %s+%s RESET | %s+%s BOXES %s | %s+%s EXIT" % [attack_control(InputConfig.Btn.LP, 0),
		attack_control(InputConfig.Btn.LK, 0), attack_control(InputConfig.Btn.MP, 0), attack_control(InputConfig.Btn.MK, 0), boxes,
		attack_control(InputConfig.Btn.HP, 0), attack_control(InputConfig.Btn.HK, 0)]
