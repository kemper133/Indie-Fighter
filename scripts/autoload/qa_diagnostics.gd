extends Node
## Opt-in local diagnostic recorder. Never advances or changes gameplay state.
## Two bounded 300-frame chunks retain up to ten seconds of resolved input.
const Replay = preload("res://scripts/diagnostics/replay_record.gd")
const CHUNK_FRAMES := 300
var enabled := false
var current: Replay
var previous: Replay
var saving := false
var last_capture_path := ""
var toast: Label
var toast_seconds := 0.0

func _ready() -> void:
	enabled = "--record-qa" in OS.get_cmdline_user_args()
	set_process_unhandled_key_input(enabled)
	set_process(enabled)
	if enabled and DisplayServer.get_name() != "headless":
		var layer := CanvasLayer.new()
		layer.layer = 1000
		add_child(layer)
		toast = Label.new()
		toast.position = Vector2(24, 60)
		toast.add_theme_font_size_override("font_size", 24)
		toast.add_theme_color_override("font_outline_color", Color.BLACK)
		toast.add_theme_constant_override("outline_size", 6)
		toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
		toast.visible = false
		layer.add_child(toast)

func _process(delta: float) -> void:
	toast_seconds = maxf(0.0, toast_seconds - delta)
	if toast != null:
		toast.visible = toast_seconds > 0.0

func before_tick() -> void:
	if not enabled:
		return
	var new_chunk := current == null
	if current != null and not current.record.frames.is_empty():
		new_chunk = current.record.frames.size() >= CHUNK_FRAMES \
			or current.record.frames[-1].hash != GameState.state_hash()
	if new_chunk:
		previous = current
		current = Replay.new()
		current.begin("live_capture")

func after_tick(inputs: Array[InputFrame]) -> void:
	if enabled and current != null:
		current.capture_tick(inputs)

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F12:
		get_viewport().set_input_as_handled()
		save_capture()

func save_capture() -> void:
	if saving or current == null:
		return
	saving = true
	var folder := "user://qa-captures/%d-%d" % [int(Time.get_unix_time_from_system()), Time.get_ticks_usec()]
	var error := DirAccess.make_dir_recursive_absolute(folder)
	if error != OK:
		push_error("QA capture directory failed: %s" % error)
		saving = false
		return
	var errors: Array[String] = []
	# Serialize immediately, before yielding to the next rendered frame.
	if current.save(folder + "/current.ifr") != OK:
		errors.append("Current replay save failed")
	if previous != null and previous.save(folder + "/previous.ifr") != OK:
		errors.append("Previous replay save failed")
	var metadata := {"version": SessionSettings.PLAYTEST_VERSION,
		"engine": Engine.get_version_info().string, "schema": GameState.STATE_SCHEMA_VERSION,
		"frame": GameState.frame, "state_hash": str(GameState.state_hash()),
		"state": GameState.snapshot(), "errors": errors,
		"note": "Replay files use exact integers. Screenshot is the next rendered frame, not a lockstep capture."}
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		if get_viewport().get_texture().get_image().save_png(folder + "/screen.png") != OK:
			errors.append("Screenshot save failed")
	var file := FileAccess.open(folder + "/details.json", FileAccess.WRITE)
	if file == null:
		errors.append("Metadata save failed")
	else:
		file.store_string(JSON.stringify(metadata, "\t"))
	last_capture_path = ProjectSettings.globalize_path(folder)
	print("QA CAPTURE: ", last_capture_path, " errors=", errors.size())
	if toast != null:
		toast.text = "QA capture saved: " + folder.get_file() if errors.is_empty() else "QA capture incomplete - see game log"
		toast_seconds = 5.0
	saving = false
