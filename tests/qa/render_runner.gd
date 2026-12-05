extends Node
## Run with an actual graphics renderer, not --headless (dummy renderer).
const Roster = preload("res://scripts/simulation/combat/character_roster.gd")
const Library = preload("res://scripts/rendering/character_sprite_library.gd")
const Fixture = preload("res://tests/qa/render_fixture.gd")
const OUTPUT := "res://outputs/overnight-qa/render"
var viewport: SubViewport
var fixture: Node2D
var failures: Array[String] = []
var captures := 0
var mirrored_checks := 0
var state_readonly_checks := 0
var floor_checks := 0
var taunt_overlay_checks := 0

func _ready() -> void:
	GameState.simulation_enabled = false
	# This is a render test, not an audio test. Stop streaming before synthetic
	# accelerated capture/teardown to avoid retaining the MP3 playback resource.
	if MusicManager.music_player != null:
		MusicManager.music_player.stop()
		MusicManager.music_player.stream = null
	viewport = SubViewport.new()
	viewport.size = Vector2i(384, 224)
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(viewport)
	fixture = Fixture.new()
	fixture.show_training_boxes = false
	viewport.add_child(fixture)
	DirAccess.make_dir_recursive_absolute(OUTPUT)
	call_deferred("run")

func capture() -> Image:
	var before := GameState.state_hash()
	fixture.queue_redraw()
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	captures += 1
	state_readonly_checks += 1
	if GameState.state_hash() != before:
		failures.append("Rendering mutated deterministic state")
	return image

func run() -> void:
	for character in Roster.PLAYTEST_IDS:
		GameState.reset(1, [character, character])
		var data := SimulationStep.character_data(0)
		var keys: Array = [InputConfig.Btn.LP, InputConfig.Btn.MP, InputConfig.Btn.HP,
			InputConfig.Btn.LK, InputConfig.Btn.MK, InputConfig.Btn.HK,
			data.signature_move_key, data.secondary_move_key]
		if data.taunt_enabled:
			keys.append(-2)
		var sheet := Image.create(384 * 4, 224 * keys.size() * 2, false, Image.FORMAT_RGBA8)
		for move_index in keys.size():
			var key: int = keys[move_index]
			var player: PlayerState = GameState.players[0]
			player.state_id = CharacterStateId.Id.TAUNT if key == -2 else CharacterStateId.Id.ATTACK
			player.active_attack_key = key
			var total: int = CharacterStateMachine.TAUNT_FRAMES if key == -2 else data.get_move(key).total_frames()
			for frame_index in 4:
				# Use the renderer's actual timing lookup, not an assumed uniform
				# division (Kemper's Chokeslam deliberately has custom phases).
				for state_frame in total:
					player.state_frame = state_frame
					if fixture._animation_frame(player, data) == frame_index:
						break
				player.facing_right = true
				var right: Image = await capture()
				player.facing_right = false
				var left: Image = await capture()
				var expected := right.duplicate() as Image
				expected.flip_x()
				if expected.get_data() != left.get_data():
					failures.append("Mirror mismatch %d key%d cel%d" % [character,key,frame_index])
				mirrored_checks += 1
				if right.get_used_rect().size.x < 12 or right.get_used_rect().size.y < 18:
					failures.append("Empty/truncated render %d key%d cel%d" % [character,key,frame_index])
				sheet.blit_rect(right, Rect2i(0,0,384,224), Vector2i(frame_index*384,move_index*448))
				sheet.blit_rect(left, Rect2i(0,0,384,224), Vector2i(frame_index*384,move_index*448+224))
			sheet.save_png(OUTPUT + "/fighter_%d.png" % character)
		print("RENDER solo %d complete" % character)
	GameState.reset(1,[Roster.Id.NATHAN_BLACK,Roster.Id.KEMPER])
	fixture.show_taunt = true
	var taunt_sheet := Image.create(384*4,224*2,false,Image.FORMAT_RGBA8)
	for facing_index in 2:
		for phase in 4:
			var player: PlayerState = GameState.players[0]
			player.state_id = CharacterStateId.Id.TAUNT
			player.state_frame = [0,18,36,71][phase]
			player.facing_right = facing_index == 0
			var image: Image = await capture()
			# Exclude the last eight rows: a raised arm/head can legitimately
			# overlap the speech bubble's transparent tail area when it is off.
			var bubble_region := image.get_region(Rect2i(144,60,96,24))
			var should_show := phase in [1,2]
			if bubble_region.is_invisible() == should_show:
				failures.append("Incorrect taunt bubble visibility at phase %d" % phase)
			taunt_overlay_checks += 1
			taunt_sheet.blit_rect(image,Rect2i(0,0,384,224),Vector2i(phase*384,facing_index*224))
	taunt_sheet.save_png(OUTPUT + "/taunt_overlay.png")
	fixture.show_taunt = false
	fixture.paired = true
	for attacker_id in [Roster.Id.NATHAN_BLACK, Roster.Id.KEMPER]:
		for victim_id in Roster.PLAYTEST_IDS:
			var sheet := Image.create(384*4,224*2,false,Image.FORMAT_RGBA8)
			for facing_index in 2:
				GameState.reset(1,[attacker_id,victim_id])
				var attacker: PlayerState = GameState.players[0]
				var victim: PlayerState = GameState.players[1]
				var data := SimulationStep.character_data(0)
				attacker.state_id = CharacterStateId.Id.ATTACK
				attacker.active_attack_key = data.signature_move_key
				attacker.attack_active_hit_landed = true
				attacker.pos_x = Fx.from_int(160 if facing_index == 0 else 224)
				attacker.facing_right = facing_index == 0
				victim.state_id = CharacterStateId.Id.HITSTUN
				victim.facing_right = not attacker.facing_right
				victim.hitstun = 40
				for frame_index in 4:
					for state_frame in data.get_move(attacker.active_attack_key).total_frames():
						attacker.state_frame = state_frame
						if fixture._animation_frame(attacker,data) == frame_index:
							break
					var image: Image = await capture()
					sheet.blit_rect(image,Rect2i(0,0,384,224),Vector2i(frame_index*384,facing_index*224))
					fixture.victim_only = true
					var victim_image: Image = await capture()
					fixture.victim_only = false
					var used := victim_image.get_used_rect()
					floor_checks += 1
					if used.size.x < 12 or used.size.y < 12 or used.end.y > 193:
						failures.append("Victim invisible/below floor %d/%d phase%d facing%d bounds%s" % [attacker_id,victim_id,frame_index,facing_index,used])
					if frame_index == 3 and used.end.y < 191:
						failures.append("Impact victim floats above mat %d/%d facing%d" % [attacker_id,victim_id,facing_index])
			sheet.save_png(OUTPUT + "/pair_%d_%d.png" % [attacker_id,victim_id])
			print("RENDER pair %d/%d complete" % [attacker_id,victim_id])
	var output := FileAccess.open(OUTPUT + "/results.json",FileAccess.WRITE)
	output.store_string(JSON.stringify({"captures":captures,"mirror_checks":mirrored_checks,
		"readonly_checks":state_readonly_checks,"floor_checks":floor_checks,
		"taunt_overlay_checks":taunt_overlay_checks,"failures":failures},"\t"))
	print("RENDER COMPLETE: %d captures, %d mirror checks, %d failures" % [captures,mirrored_checks,failures.size()])
	call_deferred("finish")

func finish() -> void:
	viewport.queue_free()
	await get_tree().process_frame
	get_tree().quit(0 if failures.is_empty() else 1)
