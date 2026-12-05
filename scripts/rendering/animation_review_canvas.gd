extends "res://scripts/rendering/combat_view.gd"
const Model = preload("res://scripts/rendering/animation_review_model.gd")
var model: Model
var show_boxes := false

func _process(_delta: float) -> void:
	queue_redraw()

func _animation_frame(player: PlayerState, data: CharacterData) -> int:
	if player.state_id == CharacterStateId.Id.IDLE:
		return model.frame / IDLE_FRAME_HOLD
	return super._animation_frame(player, data)

func _draw() -> void:
	draw_rect(Rect2(0, 0, 384, 224), Color("151e30"))
	for x in range(0, 384, 16):
		draw_line(Vector2(x, 0), Vector2(x, 224), Color("202c40"))
	for y in range(0, 224, 16):
		draw_line(Vector2(0, y), Vector2(384, y), Color("202c40"))
	draw_line(Vector2(0, 192), Vector2(384, 192), Color("77acbc"))
	if model == null:
		return
	var player := model.make_player()
	var origin := Vector2(Fx.to_float(player.pos_x), 192 + Fx.to_float(player.pos_y))
	if model.connected and model.can_pair():
		var victim := model.make_player(true)
		if model.data.character_id == CharacterRoster.Id.KEMPER:
			_draw_chokeslam_victim(player, victim, model.opponent, model.attack())
		else:
			_draw_flatliner_victim(player, victim, model.opponent, model.attack())
	_draw_character_sprite(player, model.data, origin, Color.WHITE)
	_draw_attack_prop(player, model.data, origin)
	_draw_taunt_bubble(player, origin)
	if show_boxes:
		var body := model.data.hurtbox_for(player)
		var facing := 1 if model.facing_right else -1
		var min_x := body.min_x if facing == 1 else -body.max_x
		draw_rect(Rect2(origin + Vector2(Fx.to_float(min_x), Fx.to_float(body.min_y)),
			Vector2(Fx.to_float(body.max_x - body.min_x), Fx.to_float(body.max_y - body.min_y))),
			Color("8fd4ff"), false)
		var attack := model.attack()
		if attack != null and attack.is_active_on(model.frame):
			var box := attack.to_hitbox(0).world_box(player.pos_x, player.pos_y, player.facing_right)
			draw_rect(Rect2(Vector2(Fx.to_float(box.min_x), 192 + Fx.to_float(box.min_y)),
				Vector2(Fx.to_float(box.max_x - box.min_x), Fx.to_float(box.max_y - box.min_y))),
				Color(1.0, 0.8, 0.2, 0.45))
