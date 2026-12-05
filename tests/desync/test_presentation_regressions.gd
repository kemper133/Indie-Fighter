extends RefCounted
const Roster = preload("res://scripts/simulation/combat/character_roster.gd")
const Geometry = preload("res://scripts/rendering/paired_sprite_geometry.gd")
const Flatliner = preload("res://scripts/rendering/nathan_flatliner_presentation.gd")
const Chokeslam = preload("res://scripts/rendering/kemper_chokeslam_presentation.gd")

func run_all() -> void:
	test_paired_victims_keep_full_scale()
	test_paired_floor_geometry_is_mirrored_and_read_only()

func test_paired_victims_keep_full_scale() -> void:
	for phase in 4:
		assert(Flatliner.victim_scale(phase) == 1.0)
		assert(Chokeslam.victim_scale(phase) == 1.0)
	assert(Flatliner.victim_sprite_frame(3) == 0)
	assert(Chokeslam.victim_sprite_frame(3) == 0)
	print("test_paired_victims_keep_full_scale: PASS")

func test_paired_floor_geometry_is_mirrored_and_read_only() -> void:
	var before := GameState.state_hash()
	for character_id in Roster.PLAYTEST_IDS:
		for presentation in [Flatliner, Chokeslam]:
			for phase in 4:
				var angle: float = presentation.victim_rotation(phase)
				var cel: int = presentation.victim_sprite_frame(phase)
				var facing := -1.0 if presentation == Chokeslam else 1.0
				var right := Geometry.bottom_offset(character_id, cel, angle, Vector2(facing,1))
				var left := Geometry.bottom_offset(character_id, cel, -angle, Vector2(-facing,1))
				assert(is_finite(right) and is_finite(left))
				assert(is_equal_approx(right,left))
	assert(GameState.state_hash() == before)
	print("test_paired_floor_geometry_is_mirrored_and_read_only: PASS")
