extends "res://scripts/rendering/combat_view.gd"
const Model = preload("res://scripts/rendering/replay_viewer_model.gd")
var model: Model
var show_boxes := false

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if model != null and not model.snapshot.is_empty():
		super._draw()

func _view_players() -> Array[PlayerState]:
	return model.players

func _view_data(index: int) -> CharacterData:
	return model.data[index]

func _view_frame() -> int:
	return model.snapshot.get("frame", 0)

func _view_hitstop() -> int:
	return model.snapshot.get("hitstop", 0)

func _view_training() -> bool:
	return show_boxes
