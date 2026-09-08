extends SceneTree
## Builds one 8-row, shared-palette character atlas from an existing idle strip
## and seven generated four-cel sources. Quantizing the completed atlas once
## enforces the 15-color budget across every runtime animation for a fighter.

const FRAME_COUNT: int = 4
const FRAME_WIDTH: int = 64
const FRAME_HEIGHT: int = 96
const ANIMATION_COUNT: int = 8
const PALETTE_LIMIT: int = 15
const ALPHA_THRESHOLD: float = 0.5


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 9:
		printerr("Usage: godot --headless --script res://tools/prepare_character_animation_atlas.gd -- IDLE DEST WALK JUMP CROUCH BLOCK HIT ATTACK SPECIAL")
		quit(2)
		return

	var atlas := Image.create(
		FRAME_WIDTH * FRAME_COUNT,
		FRAME_HEIGHT * ANIMATION_COUNT,
		false,
		Image.FORMAT_RGBA8
	)
	atlas.fill(Color(0, 0, 0, 0))
	var idle := Image.load_from_file(args[0])
	if idle.is_empty():
		printerr("Could not load idle strip: %s" % args[0])
		quit(1)
		return
	idle.convert(Image.FORMAT_RGBA8)
	idle.resize(FRAME_WIDTH * FRAME_COUNT, FRAME_HEIGHT, Image.INTERPOLATE_NEAREST)
	_threshold_alpha(idle)
	atlas.blit_rect(idle, Rect2i(Vector2i.ZERO, idle.get_size()), Vector2i.ZERO)

	for animation_index in range(1, ANIMATION_COUNT):
		var source := Image.load_from_file(args[animation_index + 1])
		if source.is_empty():
			printerr("Could not load animation source: %s" % args[animation_index + 1])
			quit(1)
			return
		source.convert(Image.FORMAT_RGBA8)
		var strip := _prepare_strip(source)
		atlas.blit_rect(
			strip,
			Rect2i(Vector2i.ZERO, strip.get_size()),
			Vector2i(0, animation_index * FRAME_HEIGHT)
		)

	_quantize(atlas)
	DirAccess.make_dir_recursive_absolute(args[1].get_base_dir())
	var error := atlas.save_png(args[1])
	if error != OK:
		printerr("Could not save animation atlas: %s" % args[1])
		quit(1)
		return
	print("Prepared %s (%dx%d, shared <=%d-color palette)" % [
		args[1], atlas.get_width(), atlas.get_height(), PALETTE_LIMIT,
	])
	quit(0)


func _prepare_strip(source: Image) -> Image:
	var strip := Image.create(FRAME_WIDTH * FRAME_COUNT, FRAME_HEIGHT, false, Image.FORMAT_RGBA8)
	strip.fill(Color(0, 0, 0, 0))
	var source_frame_width := source.get_width() / FRAME_COUNT
	for frame_index in FRAME_COUNT:
		var start_x := frame_index * source_frame_width
		var width := source_frame_width if frame_index < FRAME_COUNT - 1 else source.get_width() - start_x
		var frame := source.get_region(Rect2i(start_x, 0, width, source.get_height()))
		_threshold_alpha(frame)
		var used := frame.get_used_rect()
		if used.size.x == 0 or used.size.y == 0:
			continue
		frame = frame.get_region(used)
		var scale_numerator := mini(
			FRAME_WIDTH * 1000 / frame.get_width(),
			FRAME_HEIGHT * 1000 / frame.get_height()
		)
		var target_width := maxi(1, frame.get_width() * scale_numerator / 1000)
		var target_height := maxi(1, frame.get_height() * scale_numerator / 1000)
		frame.resize(target_width, target_height, Image.INTERPOLATE_NEAREST)
		var destination := Vector2i(
			frame_index * FRAME_WIDTH + (FRAME_WIDTH - target_width) / 2,
			FRAME_HEIGHT - target_height
		)
		strip.blit_rect(frame, Rect2i(Vector2i.ZERO, frame.get_size()), destination)
	return strip


func _threshold_alpha(image: Image) -> void:
	for y in image.get_height():
		for x in image.get_width():
			var color := image.get_pixel(x, y)
			if color.a < ALPHA_THRESHOLD:
				image.set_pixel(x, y, Color(0, 0, 0, 0))
			else:
				color.a = 1.0
				image.set_pixel(x, y, color)


func _quantize(image: Image) -> void:
	var histogram: Dictionary = {}
	for y in image.get_height():
		for x in image.get_width():
			var color := image.get_pixel(x, y)
			if color.a == 0.0:
				continue
			var key := _bucket_key(color)
			histogram[key] = histogram.get(key, 0) + 1

	var palette: Array[int] = []
	while palette.size() < PALETTE_LIMIT and palette.size() < histogram.size():
		var best_key := -1
		var best_score := -1
		for variant_key in histogram:
			var key: int = variant_key
			if key in palette:
				continue
			var score: int = histogram[key]
			if not palette.is_empty():
				var nearest := 3 * 31 * 31
				for chosen in palette:
					nearest = mini(nearest, _bucket_distance_squared(key, chosen))
				score = nearest * mini(score, 256)
			if score > best_score:
				best_score = score
				best_key = key
		palette.append(best_key)

	for y in image.get_height():
		for x in image.get_width():
			var color := image.get_pixel(x, y)
			if color.a == 0.0:
				continue
			var source_key := _bucket_key(color)
			var nearest_key := palette[0]
			var nearest_distance := _bucket_distance_squared(source_key, nearest_key)
			for key in palette:
				var distance := _bucket_distance_squared(source_key, key)
				if distance < nearest_distance:
					nearest_distance = distance
					nearest_key = key
			image.set_pixel(x, y, _key_to_color(nearest_key))


func _bucket_key(color: Color) -> int:
	var r := int(color.r * 255.0) >> 3
	var g := int(color.g * 255.0) >> 3
	var b := int(color.b * 255.0) >> 3
	return (r << 10) | (g << 5) | b


func _bucket_distance_squared(a: int, b: int) -> int:
	var dr := ((a >> 10) & 31) - ((b >> 10) & 31)
	var dg := ((a >> 5) & 31) - ((b >> 5) & 31)
	var db := (a & 31) - (b & 31)
	return dr * dr + dg * dg + db * db


func _key_to_color(key: int) -> Color:
	var r := (((key >> 10) & 31) << 3) + 4
	var g := (((key >> 5) & 31) << 3) + 4
	var b := ((key & 31) << 3) + 4
	return Color8(r, g, b, 255)
