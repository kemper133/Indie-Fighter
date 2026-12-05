extends "res://scripts/rendering/combat_view.gd"
## Calls the real draw paths, but freezes fixtures instead of live simulation.
var paired := false
var victim_only := false
var show_taunt := false

func _process(_delta: float) -> void:
	pass

func _draw() -> void:
	if paired:
		if victim_only:
			if GameState.players[0].character_id == CharacterRoster.Id.KEMPER:
				_draw_chokeslam_victim(GameState.players[0], GameState.players[1], SimulationStep.character_data(1))
			else:
				_draw_flatliner_victim(GameState.players[0], GameState.players[1], SimulationStep.character_data(1))
		else:
			super._draw()
	else:
		_draw_character_sprite(GameState.players[0], SimulationStep.character_data(0), Vector2(192, 192), Color.WHITE)
		if show_taunt:
			_draw_taunt_bubble(GameState.players[0], Vector2(192,192))
