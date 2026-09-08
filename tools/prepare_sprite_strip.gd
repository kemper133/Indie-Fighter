extends SceneTree
## Converts a generated four-frame source strip into a game-ready 256x96 PNG.
## Each cel is independently cropped, nearest-neighbor scaled into a 64x96
## frame, alpha-thresholded, and reduced to at most 15 opaque colors. Keeping
## this deterministic preparation step in-repo makes the palette rule auditable.

const FRAME_COUNT: int = 4
const FRAME_WIDTH: int = 64
const FRAME_HEIGHT: int = 96
const PALETTE_LIMIT: int = 15
const ALPHA_THRESHOLD: float = 0.5


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2:
		printerr("Usage: godot --headless --script res://tools/prepare_sprite_strip.gd -- SOURCE DEST")
		quit(2)
		return

	var source_path: String = args[0]
	var destination_path: String = args[1]
	var source := Image.load_from_file(source_path)
	if source.is_empty():
		printerr("Could not load source image: %s" % source_path)
		quit(1)
		return
	source.convert(Image.FORMAT_RGBA8)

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
		var scale_numerator := mini(FRAME_WIDTH * 1000 / frame.get_width(), FRAME_HEIGHT * 1000 / frame.get_height())
		var target_width := maxi(1, frame.get_width() * scale_numerator / 1000)
		var target_height := maxi(1, frame.get_height() * scale_numerator / 1000)
		frame.resize(target_width, target_height, Image.INTERPOLATE_NEAREST)
		var destination := Vector2i(
			frame_index * FRAME_WIDTH + (FRAME_WIDTH - target_width) / 2,
			FRAME_HEIGHT - target_height
		)
		strip.blit_rect(frame, Rect2i(Vector2i.ZERO, frame.get_size()), destination)

	_quantize(strip)
	var destination_dir := destination_path.get_base_dir()
	if not destination_dir.is_empty():
		DirAccess.make_dir_recursive_absolute(destination_dir)
	var error := strip.save_png(destination_path)
	if error != OK:
		printerr("Could not save sprite strip: %s" % destination_path)
		quit(1)
		return
	print("Prepared %s (%dx%d, <=%d opaque colors)" % [destination_path, strip.get_width(), strip.get_height(), PALETTE_LIMIT])
	quit(0)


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
	# Bucket centers never produce pure black, satisfying the outline rule.
	var r := (((key >> 10) & 31) << 3) + 4
	var g := (((key >> 5) & 31) << 3) + 4
	var b := ((key & 31) << 3) + 4
	return Color8(r, g, b, 255)
