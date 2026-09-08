extends SceneTree
## Normalizes generated stage sources into exact 384px-wide runtime layers.
## Modes: sky (384x128 opaque), midground (four 384x72 cels), floor (384x64).

const VIEWPORT_WIDTH: int = 384
const ALPHA_THRESHOLD: float = 0.5


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 3:
		printerr("Usage: godot --headless --script res://tools/prepare_stage_layer.gd -- SOURCE DEST MODE")
		quit(2)
		return
	var image := Image.load_from_file(args[0])
	if image.is_empty():
		printerr("Could not load stage source: %s" % args[0])
		quit(1)
		return
	image.convert(Image.FORMAT_RGBA8)

	var prepared: Image
	match args[2]:
		"sky":
			prepared = image
			prepared.resize(VIEWPORT_WIDTH, 128, Image.INTERPOLATE_NEAREST)
		"midground":
			prepared = _prepare_strip(image, 72)
		"floor":
			_remove_floor_padding(image)
			var used := image.get_used_rect()
			prepared = image.get_region(used)
			prepared.resize(VIEWPORT_WIDTH, 64, Image.INTERPOLATE_NEAREST)
		_:
			printerr("Unknown stage-layer mode: %s" % args[2])
			quit(2)
			return

	_threshold_alpha(prepared)
	DirAccess.make_dir_recursive_absolute(args[1].get_base_dir())
	var error := prepared.save_png(args[1])
	if error != OK:
		printerr("Could not save stage layer: %s" % args[1])
		quit(1)
		return
	print("Prepared %s (%dx%d)" % [args[1], prepared.get_width(), prepared.get_height()])
	quit(0)


func _prepare_strip(source: Image, frame_height: int) -> Image:
	var frame_count := 4
	var strip := Image.create(VIEWPORT_WIDTH * frame_count, frame_height, false, Image.FORMAT_RGBA8)
	strip.fill(Color(0, 0, 0, 0))
	var source_width := source.get_width() / frame_count
	for frame_index in frame_count:
		var start_x := frame_index * source_width
		var width := source_width if frame_index < frame_count - 1 else source.get_width() - start_x
		var frame := source.get_region(Rect2i(start_x, 0, width, source.get_height()))
		_threshold_alpha(frame)
		var used := frame.get_used_rect()
		if used.size.x == 0 or used.size.y == 0:
			continue
		frame = frame.get_region(used)
		frame.resize(VIEWPORT_WIDTH, frame_height, Image.INTERPOLATE_NEAREST)
		strip.blit_rect(
			frame,
			Rect2i(Vector2i.ZERO, frame.get_size()),
			Vector2i(frame_index * VIEWPORT_WIDTH, 0)
		)
	return strip


func _remove_floor_padding(image: Image) -> void:
	for y in image.get_height():
		for x in image.get_width():
			var color := image.get_pixel(x, y)
			if color.r < 0.04 and color.g < 0.04 and color.b < 0.04:
				image.set_pixel(x, y, Color(0, 0, 0, 0))


func _threshold_alpha(image: Image) -> void:
	for y in image.get_height():
		for x in image.get_width():
			var color := image.get_pixel(x, y)
			if color.a < ALPHA_THRESHOLD:
				image.set_pixel(x, y, Color(0, 0, 0, 0))
			else:
				color.a = 1.0
				image.set_pixel(x, y, color)
