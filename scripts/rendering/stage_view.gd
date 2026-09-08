class_name StageView
extends Node2D
## Three-layer stage presentation. This is cosmetic-only: stage_id and frame
## are read from GameState but textures never feed anything back to simulation.

const StageLibrary = preload("res://scripts/rendering/stage_library.gd")

const MIDGROUND_FRAME_COUNT: int = 4
const MIDGROUND_FRAME_HOLD: int = 15
const MIDGROUND_Y: float = 96.0
const FLOOR_Y: float = 160.0


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var stage := StageLibrary.data_for(GameState.stage_id)
	draw_texture_rect(stage["sky"], Rect2(0, 0, 384, 128), false)

	# Layer 2: four-frame crowd/rope animation.
	var frame := posmod(GameState.frame / MIDGROUND_FRAME_HOLD, MIDGROUND_FRAME_COUNT)
	var source := Rect2(frame * 384, 0, 384, 72)
	draw_texture_rect_region(stage["midground"], Rect2(0, MIDGROUND_Y, 384, 72), source)

	# Layer 3: the location-specific fighting surface.
	draw_texture_rect(stage["floor"], Rect2(0, FLOOR_Y, 384, 64), false)
