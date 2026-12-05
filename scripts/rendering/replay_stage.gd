extends "res://scripts/rendering/stage_view.gd"
const Model = preload("res://scripts/rendering/replay_viewer_model.gd")
var model: Model

func _view_stage_id() -> int:
	return model.snapshot.get("stage_id", 4)

func _view_frame() -> int:
	return model.snapshot.get("frame", 0)
