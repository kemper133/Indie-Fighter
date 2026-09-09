extends SceneTree
## Expands an existing eight-row prototype atlas into the nine-row playtest
## contract: idle, walk, jump, crouch, block, hit, punch, kick, special.
## Existing non-attack rows are preserved; generated replacements are cropped,
## fitted, alpha-thresholded, and quantized with the complete atlas.

const FRAME_COUNT: int = 4
const FRAME_WIDTH: int = 64
const FRAME_HEIGHT: int = 96
const OLD_ANIMATION_COUNT: int = 8
const FAMILY_ANIMATION_COUNT: int = 9
const SIX_NORMAL_ANIMATION_COUNT: int = 13
const PALETTE_LIMIT: int = 15
const ALPHA_THRESHOLD: float = 0.5


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() == 5:
		_build_family_atlas(args)
	elif args.size() == 8:
		_build_six_normal_atlas(args)
	else:
		printerr("Usage: godot --headless --script res://tools/expand_attack_animation_atlas.gd -- EXISTING DEST PUNCH KICK SPECIAL")
		printerr("   or: godot --headless --script res://tools/expand_attack_animation_atlas.gd -- EXISTING DEST LP MP HP LK MK HK")
		printerr("Use KEEP_ATTACK or KEEP_SPECIAL to retain the matching row from EXISTING.")
		printerr("Use KEEP_PUNCH or KEEP_KICK when expanding a nine-row atlas to six normal rows.")
		quit(2)


func _build_family_atlas(args: PackedStringArray) -> void:

	var existing := Image.load_from_file(args[0])
	if existing.is_empty() or existing.get_size() != Vector2i(
		FRAME_WIDTH * FRAME_COUNT, FRAME_HEIGHT * OLD_ANIMATION_COUNT
	):
		printerr("Existing atlas must be exactly 256x768: %s" % args[0])
		quit(1)
		return
	existing.convert(Image.FORMAT_RGBA8)

	var atlas := Image.create(
		FRAME_WIDTH * FRAME_COUNT,
		FRAME_HEIGHT * FAMILY_ANIMATION_COUNT,
		false,
		Image.FORMAT_RGBA8
	)
	atlas.fill(Color(0, 0, 0, 0))
	# Preserve idle through hit reaction.
	atlas.blit_rect(
		existing,
		Rect2i(0, 0, existing.get_width(), FRAME_HEIGHT * 6),
		Vector2i.ZERO
	)

	if not _place_row(atlas, existing, args[2], 6, 6, "KEEP_ATTACK"):
		quit(1)
		return
	if not _place_row(atlas, existing, args[3], 7, 6, "KEEP_ATTACK"):
		quit(1)
		return
	if not _place_row(atlas, existing, args[4], 8, 7, "KEEP_SPECIAL"):
		quit(1)
		return

	_quantize(atlas)
	DirAccess.make_dir_recursive_absolute(args[1].get_base_dir())
	var error := atlas.save_png(args[1])
	if error != OK:
		printerr("Could not save expanded atlas: %s" % args[1])
		quit(1)
		return
	print("Prepared %s (%dx%d, shared <=%d-color palette)" % [
		args[1], atlas.get_width(), atlas.get_height(), PALETTE_LIMIT,
	])
	quit(0)


func _build_six_normal_atlas(args: PackedStringArray) -> void:
	var existing := Image.load_from_file(args[0])
	if existing.is_empty() or existing.get_size() != Vector2i(
		FRAME_WIDTH * FRAME_COUNT, FRAME_HEIGHT * FAMILY_ANIMATION_COUNT
	):
		printerr("Existing family atlas must be exactly 256x864: %s" % args[0])
		quit(1)
		return
	existing.convert(Image.FORMAT_RGBA8)
	var atlas := Image.create(
		FRAME_WIDTH * FRAME_COUNT,
		FRAME_HEIGHT * SIX_NORMAL_ANIMATION_COUNT,
		false,
		Image.FORMAT_RGBA8
	)
	atlas.fill(Color(0, 0, 0, 0))
	atlas.blit_rect(
		existing,
		Rect2i(0, 0, existing.get_width(), FRAME_HEIGHT * 6),
		Vector2i.ZERO
	)
	for normal_index in 6:
		var source_path := args[normal_index + 2]
		var keep_row := -1
		if source_path == "KEEP_PUNCH":
			keep_row = 6
		elif source_path == "KEEP_KICK":
			keep_row = 7
		if keep_row >= 0:
			atlas.blit_rect(
				existing,
				Rect2i(0, keep_row * FRAME_HEIGHT, existing.get_width(), FRAME_HEIGHT),
				Vector2i(0, (normal_index + 6) * FRAME_HEIGHT)
			)
		else:
			var source := Image.load_from_file(source_path)
			if source.is_empty():
				printerr("Could not load normal source: %s" % source_path)
				quit(1)
				return
			source.convert(Image.FORMAT_RGBA8)
			var strip := _prepare_strip(source)
			atlas.blit_rect(
				strip,
				Rect2i(Vector2i.ZERO, strip.get_size()),
				Vector2i(0, (normal_index + 6) * FRAME_HEIGHT)
			)
	# The family atlas's special row becomes the last row in the expanded sheet.
	atlas.blit_rect(
		existing,
		Rect2i(0, 8 * FRAME_HEIGHT, existing.get_width(), FRAME_HEIGHT),
		Vector2i(0, 12 * FRAME_HEIGHT)
	)
	_quantize(atlas)
	DirAccess.make_dir_recursive_absolute(args[1].get_base_dir())
	var error := atlas.save_png(args[1])
	if error != OK:
		printerr("Could not save six-normal atlas: %s" % args[1])
		quit(1)
		return
	print("Prepared %s (%dx%d, six distinct normals, shared <=%d-color palette)" % [
		args[1], atlas.get_width(), atlas.get_height(), PALETTE_LIMIT,
	])
	quit(0)


func _place_row(
	atlas: Image,
	existing: Image,
	source_path: String,
	destination_row: int,
	existing_row: int,
	keep_token: String
) -> bool:
	var destination := Vector2i(0, destination_row * FRAME_HEIGHT)
	if source_path == keep_token:
		atlas.blit_rect(
			existing,
			Rect2i(0, existing_row * FRAME_HEIGHT, existing.get_width(), FRAME_HEIGHT),
			destination
		)
		return true
	var source := Image.load_from_file(source_path)
	if source.is_empty():
		printerr("Could not load animation source: %s" % source_path)
		return false
	source.convert(Image.FORMAT_RGBA8)
	var strip := _prepare_strip(source)
	atlas.blit_rect(strip, Rect2i(Vector2i.ZERO, strip.get_size()), destination)
	return true


func _prepare_strip(source: Image) -> Image:
	var strip := Image.create(FRAME_WIDTH * FRAME_COUNT, FRAME_HEIGHT, false, Image.FORMAT_RGBA8)
	strip.fill(Color(0, 0, 0, 0))
	var separators := _find_frame_separators(source)
	for frame_index in FRAME_COUNT:
		var start_x: int = 0 if frame_index == 0 else separators[frame_index - 1]
		var end_x: int = source.get_width() if frame_index == FRAME_COUNT - 1 else separators[frame_index]
		var width := end_x - start_x
		var frame := source.get_region(Rect2i(start_x, 0, width, source.get_height()))
		_threshold_alpha(frame)
		var used := _pose_rect(frame)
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


## Image generation spaces poses visually rather than on exact mathematical
## quarters. Locate the widest truly transparent gutter near each expected
## boundary so an extended fist, torso, or leg is never sliced between cels.
func _find_frame_separators(source: Image) -> Array[int]:
	var separators: Array[int] = []
	var search_radius := source.get_width() / (FRAME_COUNT * 2)
	for separator_index in range(1, FRAME_COUNT):
		var ideal := source.get_width() * separator_index / FRAME_COUNT
		var search_start := maxi(1, ideal - search_radius)
		var search_end := mini(source.get_width() - 1, ideal + search_radius)
		var best_start := ideal
		var best_length := 0
		var run_start := -1
		for x in range(search_start, search_end):
			if _column_is_transparent(source, x):
				if run_start < 0:
					run_start = x
			elif run_start >= 0:
				var run_length := x - run_start
				if run_length > best_length:
					best_start = run_start
					best_length = run_length
				run_start = -1
		if run_start >= 0 and search_end - run_start > best_length:
			best_start = run_start
			best_length = search_end - run_start
		separators.append(best_start + best_length / 2 if best_length > 0 else ideal)
	return separators


func _column_is_transparent(image: Image, x: int) -> bool:
	for y in image.get_height():
		if image.get_pixel(x, y).a >= ALPHA_THRESHOLD:
			return false
	return true


## Ignore one-pixel generation speckles when determining the pose bounds. The
## pixels remain transparent padding after the main connected artwork is fit.
func _pose_rect(image: Image) -> Rect2i:
	var min_x := image.get_width()
	var max_x := -1
	var min_y := image.get_height()
	var max_y := -1
	for x in image.get_width():
		var opaque_count := 0
		for y in image.get_height():
			opaque_count += int(image.get_pixel(x, y).a >= ALPHA_THRESHOLD)
		if opaque_count >= 2:
			min_x = mini(min_x, x)
			max_x = maxi(max_x, x)
	for y in image.get_height():
		var opaque_count := 0
		for x in image.get_width():
			opaque_count += int(image.get_pixel(x, y).a >= ALPHA_THRESHOLD)
		if opaque_count >= 2:
			min_y = mini(min_y, y)
			max_y = maxi(max_y, y)
	if max_x < min_x or max_y < min_y:
		return Rect2i()
	return Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)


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
