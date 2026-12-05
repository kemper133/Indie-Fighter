class_name PairedSpriteGeometry
extends RefCounted
## Presentation-only silhouette geometry. Padding must not determine where a
## rotated victim lands: use actual opaque pixels, at the authored 1:1 scale.
const Library = preload("res://scripts/rendering/character_sprite_library.gd")
static var _bottom_cache: Dictionary = {}
static var _opaque_points: Dictionary = {}

static func prepare_character(character_id: int) -> void:
	if _opaque_points.has(character_id):
		return
	# Read back textures before drawing, not from a CanvasItem _draw callback.
	var image := Library.texture_for(character_id).get_image()
	var size := Library.frame_size(character_id)
	var origin := Vector2(-size.x / 2.0, -size.y + Library.FRAME_HEIGHT / 2.0)
	var frames: Array = []
	for sprite_frame in 4:
		var cel := image.get_region(Rect2i(Library.animation_region(character_id, Library.ANIM_HIT, sprite_frame)))
		var points := PackedVector2Array()
		for y in cel.get_height():
			for x in cel.get_width():
				if cel.get_pixel(x, y).a >= 0.5:
					points.append(origin + Vector2(x,y))
		frames.append(points)
	_opaque_points[character_id] = frames

static func bottom_offset(character_id: int, sprite_frame: int, rotation: float, scale: Vector2) -> float:
	var key := [character_id, sprite_frame, rotation, scale]
	if _bottom_cache.has(key):
		return _bottom_cache[key]
	prepare_character(character_id)
	var x_y := Vector2(scale.x, 0).rotated(rotation).y
	var y_y := Vector2(0, scale.y).rotated(rotation).y
	# Furthest downward corner of a transformed opaque pixel square.
	var corner_extent := maxf(0, x_y) + maxf(0, y_y)
	var bottom := -INF
	for point: Vector2 in _opaque_points[character_id][sprite_frame]:
		bottom = maxf(bottom, point.x*x_y + point.y*y_y + corner_extent)
	_bottom_cache[key] = bottom
	return bottom
