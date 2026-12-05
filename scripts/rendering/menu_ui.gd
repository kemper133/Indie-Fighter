class_name MenuUi
extends RefCounted
## UI uses a native 4x presentation canvas so fonts and vector decoration are
## crisp at modern output sizes. The 384x224 authored image is displayed at the
## intended 4:3 ratio using CPS-style non-square output pixels.

const LOGICAL_SIZE := Vector2i(384, 224)
const RENDER_SCALE := 4
const VIEWPORT_SIZE := Vector2i(1536, 1152)
const OUTPUT_STRETCH := Vector2(1.0, 9.0 / 7.0)


static func enable_high_resolution(window: Window) -> void:
	window.content_scale_size = VIEWPORT_SIZE


static func point(x: float, y: float) -> Vector2:
	return Vector2(x, y) * RENDER_SCALE


static func size(width: float, height: float) -> Vector2:
	return Vector2(width, height) * RENDER_SCALE


static func rect(x: float, y: float, width: float, height: float) -> Rect2:
	return Rect2(point(x, y), size(width, height))


static func px(value: float) -> float:
	return value * RENDER_SCALE


static func font_size(value: int) -> int:
	return value * RENDER_SCALE


# Menu presentation is deliberately independent of the pixel-art world. Keep
# the legacy coordinate helpers above unchanged for HUD and gameplay callers.
const BG := Color("080d12")
const SURFACE := Color("101923ed")
const SURFACE_RAISED := Color("23313ded")
const BORDER := Color("536570")
const TEXT := Color("f9f4e8")
const MUTED := Color("bcc7cb")
const ACCENT := Color("ef3e31")
const P1 := Color("62cce9")
const P2 := Color("ff6454")
const KEY_ART: Texture2D = preload("res://assets/ui/main_event_key_art_v3.png")
static var _fonts: Dictionary = {}


static func font(weight: int = 400) -> Font:
	if not _fonts.has(weight):
		var resource := SystemFont.new()
		resource.font_names = PackedStringArray(["Impact", "Bahnschrift", "Noto Sans"]) if weight >= 800 else PackedStringArray(["Bahnschrift", "Arial", "Noto Sans"])
		resource.font_weight = weight
		if weight >= 800:
			resource.multichannel_signed_distance_field = true
			resource.msdf_size = 96
		_fonts[weight] = resource
	return _fonts[weight]


static func text(canvas: CanvasItem, position: Vector2, value: String, logical_size: float = 8.0, color: Color = TEXT, width: float = -1.0, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, weight: int = 400) -> void:
	var typeface := font(weight)
	var pixels := roundi(logical_size * RENDER_SCALE)
	# Fit long device names and remapped input hints without running into adjacent
	# content. Typography keeps square pixels despite the legacy scene stretch.
	if width > 0.0:
		var measured := typeface.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x
		if measured > px(width):
			pixels = maxi(1, floori(pixels * px(width) / measured))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 1.0 / OUTPUT_STRETCH.y))
	canvas.draw_string(typeface, point(position.x, position.y * OUTPUT_STRETCH.y), value,
		alignment, px(width) if width > 0.0 else -1.0, pixels, color)
	canvas.draw_set_transform(Vector2.ZERO)


static func panel(canvas: CanvasItem, bounds: Rect2, fill: Color = SURFACE, radius: float = 4.0, border: Color = Color.TRANSPARENT) -> void:
	# Clipped edges belong to the event's graphic identity; never app-like cards.
	var cut := minf(radius * 1.5, bounds.size.y * 0.3)
	var x := bounds.position.x
	var y := bounds.position.y
	var w := bounds.size.x
	var h := bounds.size.y
	var corners := PackedVector2Array([point(x, y), point(x + w, y), point(x + w - cut, y + h), point(x, y + h)])
	canvas.draw_colored_polygon(corners, fill)
	if border.a > 0:
		corners.append(corners[0])
		canvas.draw_polyline(corners, border, 2.0, true)


static func background(canvas: CanvasItem, with_art: bool = true) -> void:
	canvas.draw_rect(rect(0, 0, 384, 224), BG)
	if with_art:
		art(canvas, 0.28)
	# Directional event graphics, kept behind all readable content.
	canvas.draw_colored_polygon(PackedVector2Array([point(307, 0), point(346, 0), point(251, 224), point(221, 224)]), Color("b7242224"))
	canvas.draw_line(point(348, 0), point(253, 224), Color("ef3e3150"), 3.0, true)
	canvas.draw_line(point(360, 0), point(265, 224), Color("ef3e3128"), 1.5, true)


static func art(canvas: CanvasItem, opacity: float = 1.0) -> void:
	canvas.draw_texture_rect(KEY_ART, rect(0, 0, 384, 224), false, Color(1, 1, 1, opacity))


static func headline(canvas: CanvasItem, position: Vector2, value: String, logical_size: float, width: float, color: Color = TEXT) -> void:
	var typeface := font(800)
	var pixels := roundi(px(logical_size))
	var measured := typeface.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x
	if measured > px(width):
		pixels = maxi(1, floori(pixels * px(width) / measured))
	# Forward lean with square-pixel letterforms, independent of world scaling.
	canvas.draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(-0.14, 1.0 / OUTPUT_STRETCH.y), point(position.x, position.y)))
	canvas.draw_string(typeface, Vector2.ZERO, value.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, px(width), pixels, color)
	canvas.draw_set_transform(Vector2.ZERO)


static func add_control_backdrop(parent: Control) -> void:
	var background_image := TextureRect.new()
	background_image.texture = KEY_ART
	background_image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	background_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background_image.size = Vector2(VIEWPORT_SIZE)
	background_image.modulate = Color(0.19, 0.22, 0.26, 1)
	background_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(background_image)


static func circle(canvas: CanvasItem, position: Vector2, radius: float, color: Color) -> void:
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 1.0 / OUTPUT_STRETCH.y))
	canvas.draw_circle(point(position.x, position.y * OUTPUT_STRETCH.y), px(radius), color, true, -1.0, true)
	canvas.draw_set_transform(Vector2.ZERO)


static func rule(canvas: CanvasItem, x: float, y: float, width: float, color: Color = BORDER) -> void:
	canvas.draw_line(point(x, y), point(x + width, y), color, 2.0, true)


static func header(canvas: CanvasItem, kicker: String, title: String, subtitle: String = "") -> void:
	panel(canvas, Rect2(0, 7, 151, 11), ACCENT, 4)
	text(canvas, Vector2(20, 14.8), "INDIE FIGHTER  /  " + kicker.to_upper(), 5.7, TEXT, 120, HORIZONTAL_ALIGNMENT_LEFT, 600)
	headline(canvas, Vector2(19, 37), title, 26, 340)
	if not subtitle.is_empty():
		text(canvas, Vector2(20, 49), subtitle, 7.0, MUTED, 344)


static func footer(canvas: CanvasItem, hint: String, trailing: String = "") -> void:
	canvas.draw_rect(rect(0, 207, 384, 17), Color("060b10"))
	rule(canvas, 0, 207, 384, ACCENT)
	text(canvas, Vector2(20, 217.5), hint, 6.4, MUTED, 344 if trailing.is_empty() else 280)
	if not trailing.is_empty():
		text(canvas, Vector2(306, 217.5), trailing, 6.0, MUTED, 58, HORIZONTAL_ALIGNMENT_RIGHT)


static func control_box(fill: Color, border: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(0)
	style.border_color = border
	style.set_border_width_all(2 if border.a > 0.0 else 0)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style


static func create_theme() -> Theme:
	var result := Theme.new()
	result.default_font = font()
	result.default_font_size = 24
	result.set_color("font_color", "Label", TEXT)
	for type_name in ["Button", "OptionButton"]:
		result.set_stylebox("normal", type_name, control_box(SURFACE_RAISED, BORDER))
		result.set_stylebox("hover", type_name, control_box(Color("853129"), ACCENT))
		result.set_stylebox("pressed", type_name, control_box(ACCENT, TEXT))
		result.set_stylebox("disabled", type_name, control_box(SURFACE))
		result.set_stylebox("focus", type_name, control_box(Color.TRANSPARENT, ACCENT))
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			result.set_color(state, type_name, TEXT)
		result.set_color("font_disabled_color", type_name, MUTED.darkened(0.25))
	result.set_stylebox("panel", "Panel", control_box(SURFACE, BORDER))
	result.set_stylebox("panel", "PanelContainer", control_box(SURFACE, BORDER))
	result.set_stylebox("panel", "PopupMenu", control_box(SURFACE, BORDER))
	result.set_stylebox("hover", "PopupMenu", control_box(SURFACE_RAISED))
	result.set_color("font_color", "PopupMenu", TEXT)
	result.set_color("font_hover_color", "PopupMenu", ACCENT)
	result.set_color("font_color", "CheckButton", TEXT)
	result.set_color("font_hover_color", "CheckButton", ACCENT)
	result.set_stylebox("focus", "CheckButton", control_box(Color.TRANSPARENT, ACCENT))
	result.set_stylebox("slider", "HSlider", control_box(BORDER))
	result.set_stylebox("grabber_area", "HSlider", control_box(ACCENT))
	result.set_stylebox("grabber_area_highlight", "HSlider", control_box(ACCENT.lightened(0.15)))
	result.set_color("font_color", "Window", TEXT)
	return result
