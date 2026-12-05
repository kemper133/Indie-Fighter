extends Node
const Library = preload("res://scripts/rendering/stage_library.gd")
const Stage = preload("res://scripts/rendering/stage_view.gd")
const Hud = preload("res://scripts/rendering/combat_hud.gd")
const OUTPUT := "res://outputs/development-qa"
var failures: Array[String] = []

func _ready() -> void:
	GameState.simulation_enabled = false
	if MusicManager.music_player != null:
		MusicManager.music_player.stop()
		MusicManager.music_player.stream = null
	call_deferred("run")

func run() -> void:
	DirAccess.make_dir_recursive_absolute(OUTPUT)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(384, 224)
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(viewport)
	var stage := Stage.new()
	viewport.add_child(stage)
	var captures := 0
	for id in Library.ALL_IDS:
		GameState.stage_id = id
		var sheet := Image.create(384 * 4, 224, false, Image.FORMAT_RGBA8)
		for cel in 4:
			GameState.frame = cel * Stage.MIDGROUND_FRAME_HOLD
			var before := GameState.state_hash()
			stage.queue_redraw()
			await RenderingServer.frame_post_draw
			var rendered := viewport.get_texture().get_image()
			var uncovered := 0
			for y in 224:
				for x in 384:
					if rendered.get_pixel(x, y).a < 1.0:
						uncovered += 1
			if uncovered > 0:
				failures.append("Stage %d cel %d: %d uncovered pixels" % [id, cel, uncovered])
			if GameState.state_hash() != before:
				failures.append("Stage drawing mutated simulation")
			sheet.blit_rect(rendered, Rect2i(0, 0, 384, 224), Vector2i(cel * 384, 0))
			captures += 1
		sheet.save_png(OUTPUT + "/stage_%d.png" % id)
	# Check changing numeric glyphs on their first requested frame, not only
	# already-warmed screenshots. A missing timer was seen in one live capture.
	var hud_viewport := SubViewport.new()
	hud_viewport.size = Vector2i(1536, 1152)
	hud_viewport.transparent_bg = true
	hud_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(hud_viewport)
	var hud := Hud.new()
	hud.scale = Vector2(1, 9.0 / 7.0)
	hud_viewport.add_child(hud)
	var timer_checks := 0
	for value in [99, 98, 97, 96, 95, 94, 93, 92, 91, 90, 10, 0]:
		GameState.round_timer = value * 60
		hud.queue_redraw()
		await RenderingServer.frame_post_draw
		var rendered := hud_viewport.get_texture().get_image()
		var bright := 0
		for y in range(65, 150):
			for x in range(705, 830):
				var color := rendered.get_pixel(x, y)
				if color.r > 0.8 and color.g > 0.8 and color.b > 0.8:
					bright += 1
		if bright < 100:
			failures.append("Timer %d: missing numeric glyphs (%d bright pixels)" % [value, bright])
			rendered.save_png(OUTPUT + "/timer_failure_%d.png" % value)
		timer_checks += 1
	var file := FileAccess.open(OUTPUT + "/stage_coverage.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({"captures": captures, "timer_checks": timer_checks, "failures": failures}, "\t"))
	file.close()
	print("STAGE COVERAGE COMPLETE: ", captures, " captures; ", JSON.stringify(failures))
	get_tree().quit(0 if failures.is_empty() else 1)
