class_name StageView
extends Node2D
## Three-layer stage presentation. This is cosmetic-only: stage_id and frame
## are read from GameState but textures never feed anything back to simulation.

const StageLibrary = preload("res://scripts/rendering/stage_library.gd")

const MIDGROUND_FRAME_COUNT: int = 4
const MIDGROUND_FRAME_HOLD: int = 15
const MIDGROUND_Y: float = 96.0
const FLOOR_Y: float = 160.0

func _view_stage_id() -> int:
	return GameState.stage_id

func _view_frame() -> int:
	return GameState.frame

func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var stage := StageLibrary.data_for(_view_stage_id())
	# The upper layer is the opaque backing for the entire viewport. Authored
	# midground/floor layers contain transparent cutouts below y=128; limiting
	# the backing to its source height exposed the viewport's black clear color.
	# Keep foreground positions and all source assets unchanged.
	draw_texture_rect(stage["sky"], Rect2(0, 0, 384, 224), false)

	# Layer 2: four-frame crowd/rope animation.
	var frame := posmod(_view_frame() / MIDGROUND_FRAME_HOLD, MIDGROUND_FRAME_COUNT)
	var source := Rect2(frame * 384, 0, 384, 72)
	draw_texture_rect_region(stage["midground"], Rect2(0, MIDGROUND_Y, 384, 72), source)

	# Layer 3: the location-specific fighting surface.
	draw_texture_rect(stage["floor"], Rect2(0, FLOOR_Y, 384, 64), false)
