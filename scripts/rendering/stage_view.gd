class_name StageView
extends Node2D
## Three-layer Warehouse Ring presentation. This is cosmetic-only: the animated
## midground reads GameState.frame but never feeds anything back to simulation.

const SKY: Texture2D = preload("res://assets/stages/warehouse_ring/sky.png")
const MIDGROUND: Texture2D = preload("res://assets/stages/warehouse_ring/midground.png")
const FLOOR: Texture2D = preload("res://assets/stages/warehouse_ring/floor.png")

const MIDGROUND_FRAME_COUNT: int = 4
const MIDGROUND_FRAME_HOLD: int = 15
const MIDGROUND_Y: float = 96.0
const FLOOR_Y: float = 160.0


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	# Layer 1: static, visibly banded sky/warehouse shell.
	draw_texture_rect(SKY, Rect2(0, 0, 384, 128), false)

	# Layer 2: four-frame crowd/rope animation.
	var frame := posmod(GameState.frame / MIDGROUND_FRAME_HOLD, MIDGROUND_FRAME_COUNT)
	var source := Rect2(frame * 384, 0, 384, 72)
	draw_texture_rect_region(MIDGROUND, Rect2(0, MIDGROUND_Y, 384, 72), source)

	# Layer 3: foreground ring canvas and apron.
	draw_texture_rect(FLOOR, Rect2(0, FLOOR_Y, 384, 64), false)
