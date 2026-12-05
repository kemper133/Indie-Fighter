extends RefCounted
## Non-canonical development roster supplied during the Claude Cowork -> Codex
## handoff. Each entry starts from the shared six-button moveset and applies a
## deliberately broad stat profile. Names, numbers, and move concepts remain
## placeholders until character design and art direction are finalized.

enum Id {
	BIG_MONSTER,
	COWARDLY_HEEL,
	LUCHADOR,
	PURE_BABYFACE,
	FOREIGN_MENACE,
	WEALTHY_ARISTOCRAT,
	SUPERNATURAL_ENTITY,
	ANTI_HERO,
	TECHNICAL_PURIST,
	CULT_LEADER,
	NATHAN_BLACK,
	KEMPER,
}

const ALL_IDS := [
	Id.BIG_MONSTER, Id.COWARDLY_HEEL, Id.LUCHADOR, Id.PURE_BABYFACE,
	Id.FOREIGN_MENACE, Id.WEALTHY_ARISTOCRAT, Id.SUPERNATURAL_ENTITY,
	Id.ANTI_HERO, Id.TECHNICAL_PURIST, Id.CULT_LEADER,
	Id.NATHAN_BLACK, Id.KEMPER,
]
const DEFAULT_MATCHUP := [Id.BIG_MONSTER, Id.LUCHADOR]
# The four fighters with complete runtime animation atlases are selectable.
const PLAYTEST_IDS := [Id.BIG_MONSTER, Id.LUCHADOR, Id.NATHAN_BLACK, Id.KEMPER]


static func create(character_id: int) -> CharacterData:
	var data := CharacterData.placeholder()
	match character_id:
		Id.BIG_MONSTER:
			data = data.configure_profile(character_id, "Big Monster", "Armored-feeling powerhouse; manager-driven personality later.", 1250, Fx.from_int(2), -327680, 16384, 120, 2, Fx.from_int(3), 20, 82)
		Id.COWARDLY_HEEL:
			data = data.configure_profile(character_id, "Cowardly Heel", "Evasive rule-breaker; cheating systems belong to later match logic.", 900, Fx.from_int(4), -393216, 13107, 85, -1, 0, 13, 67)
		Id.LUCHADOR:
			data = data.configure_profile(character_id, "Luchador", "Fast masked aerial specialist; cultural details require deliberate art design.", 1000, Fx.from_int(4), -524288, 13107, 95, -1, Fx.from_int(2), 12, 64)
			data.enable_air_attacks()
		Id.PURE_BABYFACE:
			data = data.configure_profile(character_id, "Pure Babyface", "Reliable heroic all-rounder with comeback-oriented identity later.", 1100, Fx.from_int(3), -393216, 13107, 100, 0, 0)
		Id.FOREIGN_MENACE:
			data = data.configure_profile(character_id, "Foreign Menace", "Generic antagonist placeholder; avoid attaching real-world ethnic stereotypes.", 1150, Fx.from_int(3), -393216, 13107, 110, 1, Fx.from_int(1))
		Id.WEALTHY_ARISTOCRAT:
			data = data.configure_profile(character_id, "Wealthy Aristocrat", "Privileged showboat; bodyguards and bribery belong to later match systems.", 950, Fx.from_int(3), -360448, 13107, 90, 0, Fx.from_int(2))
		Id.SUPERNATURAL_ENTITY:
			data = data.configure_profile(character_id, "Supernatural Entity", "Slow horror presence with unusually floaty movement.", 1200, Fx.from_int(2), -393216, 10486, 115, 1, Fx.from_int(2), 15, 74)
		Id.ANTI_HERO:
			data = data.configure_profile(character_id, "Anti-Hero", "Aggressive pressure fighter unconcerned with authority.", 1050, Fx.from_int(4), -393216, 13107, 110, 0, Fx.from_int(1))
		Id.TECHNICAL_PURIST:
			data = data.configure_profile(character_id, "Technical Purist", "Precision striker built around disciplined footwork and counter-attacks.", 1000, Fx.from_int(3), -393216, 13107, 100, -1, 0)
		Id.CULT_LEADER:
			data = data.configure_profile(character_id, "Cult Leader", "Long-reach manipulator; follower mechanics belong to later match systems.", 1000, Fx.from_int(3), -360448, 13107, 95, 1, Fx.from_int(4))
		Id.NATHAN_BLACK:
			data = data.configure_profile(character_id, "Nathan Black", "Charismatic main-event striker whose signature finish is the Flatliner.", 1050, Fx.from_int(4), -393216, 13107, 105, 0, Fx.from_int(1), 14, 72)
			data.enable_taunt()
		Id.KEMPER:
			data = data.configure_profile(character_id, "Kemper", "Hard-hitting pressure brawler whose signature finish is the Chokeslam.", 1150, Fx.from_int(3), -393216, 13107, 112, 1, Fx.from_int(2), 15, 75)
		_:
			assert(false, "Unknown character roster id: %d" % character_id)
			return data
	_author_playtest_normals(data)
	return _add_character_specials(data)


static func _author_playtest_normals(data: CharacterData) -> void:
	match data.character_id:
		Id.BIG_MONSTER:
			_add_big_monster_normals(data)
		Id.LUCHADOR:
			_add_luchador_normals(data)
		Id.NATHAN_BLACK:
			_add_nathan_black_normals(data)
		Id.KEMPER:
			_add_kemper_normals(data)


static func _add_big_monster_normals(data: CharacterData) -> void:
	data.moves[InputConfig.Btn.LP] = AttackData.new(
		6, 3, 9, FxAABB.new(Fx.from_int(14), Fx.from_int(-48), Fx.from_int(38), Fx.from_int(-18)),
		70, 12, 7, 4, Fx.from_int(5), AttackData.GuardType.MID, "Hammer Jab"
	)
	data.moves[InputConfig.Btn.MP] = AttackData.new(
		9, 4, 13, FxAABB.new(Fx.from_int(12), Fx.from_int(-45), Fx.from_int(48), Fx.from_int(-14)),
		110, 17, 10, 7, Fx.from_int(8), AttackData.GuardType.MID, "Boulder Hook"
	)
	data.moves[InputConfig.Btn.HP] = AttackData.new(
		14, 5, 21, FxAABB.new(Fx.from_int(10), Fx.from_int(-70), Fx.from_int(58), Fx.from_int(-18)),
		170, 24, 13, 11, Fx.from_int(13), AttackData.GuardType.OVERHEAD, "Colossus Hammer"
	).with_startup_armor()
	data.moves[InputConfig.Btn.LK] = AttackData.new(
		8, 4, 12, FxAABB.new(Fx.from_int(12), Fx.from_int(-24), Fx.from_int(42), Fx.from_int(-2)),
		80, 13, 8, 5, Fx.from_int(6), AttackData.GuardType.LOW, "Ankle Crusher"
	)
	data.moves[InputConfig.Btn.MK] = AttackData.new(
		11, 5, 16, FxAABB.new(Fx.from_int(12), Fx.from_int(-32), Fx.from_int(52), Fx.from_int(-4)),
		120, 19, 11, 8, Fx.from_int(10), AttackData.GuardType.LOW, "Iron Boot"
	)
	data.moves[InputConfig.Btn.HK] = AttackData.new(
		16, 6, 24, FxAABB.new(Fx.from_int(10), Fx.from_int(-38), Fx.from_int(62), Fx.from_int(-3)),
		180, 26, 14, 12, Fx.from_int(15), AttackData.GuardType.LOW, "Earthshaker Kick"
	).with_startup_armor()


static func _add_luchador_normals(data: CharacterData) -> void:
	data.moves[InputConfig.Btn.LP] = AttackData.new(
		3, 2, 6, FxAABB.new(Fx.from_int(8), Fx.from_int(-40), Fx.from_int(29), Fx.from_int(-16)),
		50, 9, 5, 3, Fx.from_int(3), AttackData.GuardType.MID, "Flash Palm"
	)
	data.moves[InputConfig.Btn.MP] = AttackData.new(
		5, 3, 8, FxAABB.new(Fx.from_int(8), Fx.from_int(-48), Fx.from_int(36), Fx.from_int(-15)),
		80, 13, 7, 4, Fx.from_int(5), AttackData.GuardType.MID, "Masked Elbow"
	)
	data.moves[InputConfig.Btn.HP] = AttackData.new(
		8, 4, 12, FxAABB.new(Fx.from_int(7), Fx.from_int(-64), Fx.from_int(45), Fx.from_int(-17)),
		120, 17, 9, 6, Fx.from_int(8), AttackData.GuardType.OVERHEAD, "Skyward Chop"
	)
	data.moves[InputConfig.Btn.LK] = AttackData.new(
		4, 3, 7, FxAABB.new(Fx.from_int(8), Fx.from_int(-22), Fx.from_int(32), Fx.from_int(-2)),
		55, 9, 5, 3, Fx.from_int(3), AttackData.GuardType.LOW, "Toe Tap"
	)
	data.moves[InputConfig.Btn.MK] = AttackData.new(
		6, 4, 10, FxAABB.new(Fx.from_int(7), Fx.from_int(-30), Fx.from_int(43), Fx.from_int(-3)),
		90, 14, 8, 5, Fx.from_int(6), AttackData.GuardType.LOW, "Spinning Kick"
	)
	data.moves[InputConfig.Btn.HK] = AttackData.new(
		9, 5, 14, FxAABB.new(Fx.from_int(7), Fx.from_int(-57), Fx.from_int(52), Fx.from_int(-12)),
		135, 18, 10, 7, Fx.from_int(9), AttackData.GuardType.OVERHEAD, "Enzuigiri"
	)

	data.add_air_normal(InputConfig.Btn.LP, AttackData.new(
		4, 4, 7, FxAABB.new(Fx.from_int(6), Fx.from_int(-38), Fx.from_int(31), Fx.from_int(-13)),
		50, 10, 5, 3, Fx.from_int(4), AttackData.GuardType.MID, "Flying Palm"
	))
	data.add_air_normal(InputConfig.Btn.MP, AttackData.new(
		6, 5, 9, FxAABB.new(Fx.from_int(5), Fx.from_int(-42), Fx.from_int(39), Fx.from_int(-8)),
		80, 14, 7, 5, Fx.from_int(6), AttackData.GuardType.OVERHEAD, "Diving Elbow"
	))
	data.add_air_normal(InputConfig.Btn.HP, AttackData.new(
		9, 5, 14, FxAABB.new(Fx.from_int(4), Fx.from_int(-54), Fx.from_int(48), Fx.from_int(-5)),
		120, 18, 9, 7, Fx.from_int(9), AttackData.GuardType.OVERHEAD, "Meteor Chop"
	))
	data.add_air_normal(InputConfig.Btn.LK, AttackData.new(
		4, 3, 7, FxAABB.new(Fx.from_int(7), Fx.from_int(-27), Fx.from_int(33), Fx.from_int(-3)),
		55, 10, 5, 3, Fx.from_int(4), AttackData.GuardType.MID, "Quick Knee"
	))
	data.add_air_normal(InputConfig.Btn.MK, AttackData.new(
		6, 5, 10, FxAABB.new(Fx.from_int(5), Fx.from_int(-34), Fx.from_int(45), Fx.from_int(-2)),
		90, 15, 8, 5, Fx.from_int(7), AttackData.GuardType.OVERHEAD, "Crossbody Kick"
	))
	data.add_air_normal(InputConfig.Btn.HK, AttackData.new(
		9, 6, 15, FxAABB.new(Fx.from_int(4), Fx.from_int(-49), Fx.from_int(55), Fx.from_int(-2)),
		135, 19, 10, 7, Fx.from_int(10), AttackData.GuardType.OVERHEAD, "Skywheel Kick"
	))


static func _add_nathan_black_normals(data: CharacterData) -> void:
	data.moves[InputConfig.Btn.LP] = AttackData.new(4, 2, 7, FxAABB.new(Fx.from_int(9), Fx.from_int(-46), Fx.from_int(34), Fx.from_int(-17)), 55, 10, 6, 3, Fx.from_int(4), AttackData.GuardType.MID, "Spotlight Jab")
	data.moves[InputConfig.Btn.MP] = AttackData.new(6, 3, 10, FxAABB.new(Fx.from_int(9), Fx.from_int(-51), Fx.from_int(42), Fx.from_int(-15)), 90, 15, 8, 5, Fx.from_int(7), AttackData.GuardType.MID, "Showstopper Cross")
	data.moves[InputConfig.Btn.HP] = AttackData.new(9, 4, 15, FxAABB.new(Fx.from_int(8), Fx.from_int(-69), Fx.from_int(48), Fx.from_int(-18)), 135, 20, 10, 7, Fx.from_int(10), AttackData.GuardType.OVERHEAD, "Main Event Uppercut")
	data.moves[InputConfig.Btn.LK] = AttackData.new(5, 3, 8, FxAABB.new(Fx.from_int(8), Fx.from_int(-23), Fx.from_int(36), Fx.from_int(-2)), 60, 10, 6, 3, Fx.from_int(5), AttackData.GuardType.LOW, "Stage Kick")
	data.moves[InputConfig.Btn.MK] = AttackData.new(7, 4, 11, FxAABB.new(Fx.from_int(8), Fx.from_int(-38), Fx.from_int(49), Fx.from_int(-5)), 95, 15, 8, 5, Fx.from_int(8), AttackData.GuardType.MID, "Headliner Roundhouse")
	data.moves[InputConfig.Btn.HK] = AttackData.new(11, 5, 17, FxAABB.new(Fx.from_int(7), Fx.from_int(-55), Fx.from_int(58), Fx.from_int(-8)), 145, 21, 11, 8, Fx.from_int(12), AttackData.GuardType.OVERHEAD, "Blackout Boot")


static func _add_kemper_normals(data: CharacterData) -> void:
	data.moves[InputConfig.Btn.LP] = AttackData.new(5, 3, 8, FxAABB.new(Fx.from_int(10), Fx.from_int(-45), Fx.from_int(36), Fx.from_int(-17)), 65, 11, 6, 4, Fx.from_int(5), AttackData.GuardType.MID, "Tattooed Jab")
	data.moves[InputConfig.Btn.MP] = AttackData.new(8, 4, 12, FxAABB.new(Fx.from_int(10), Fx.from_int(-48), Fx.from_int(46), Fx.from_int(-14)), 105, 17, 9, 6, Fx.from_int(8), AttackData.GuardType.MID, "Rib Breaker")
	data.moves[InputConfig.Btn.HP] = AttackData.new(12, 5, 18, FxAABB.new(Fx.from_int(9), Fx.from_int(-66), Fx.from_int(55), Fx.from_int(-16)), 160, 23, 12, 9, Fx.from_int(12), AttackData.GuardType.OVERHEAD, "Kemper Hammer")
	data.moves[InputConfig.Btn.LK] = AttackData.new(7, 3, 10, FxAABB.new(Fx.from_int(9), Fx.from_int(-22), Fx.from_int(40), Fx.from_int(-2)), 75, 12, 7, 4, Fx.from_int(6), AttackData.GuardType.LOW, "Shin Rake")
	data.moves[InputConfig.Btn.MK] = AttackData.new(10, 4, 14, FxAABB.new(Fx.from_int(9), Fx.from_int(-34), Fx.from_int(52), Fx.from_int(-4)), 115, 18, 10, 7, Fx.from_int(9), AttackData.GuardType.LOW, "Redline Boot")
	data.moves[InputConfig.Btn.HK] = AttackData.new(14, 5, 21, FxAABB.new(Fx.from_int(8), Fx.from_int(-50), Fx.from_int(62), Fx.from_int(-7)), 175, 25, 13, 10, Fx.from_int(14), AttackData.GuardType.OVERHEAD, "Reckoning Kick")


static func _add_character_specials(data: CharacterData) -> CharacterData:
	match data.character_id:
		Id.BIG_MONSTER:
			data.add_signature_move("Avalanche Lariat", MotionInput.Special.CHARGE_BACK_FORWARD, InputConfig.Btn.HP, AttackData.new(12, 6, 22, FxAABB.new(Fx.from_int(12), Fx.from_int(-66), Fx.from_int(72), Fx.from_int(-12)), 210, 28, 15, 12, Fx.from_int(16)).with_startup_armor())
		Id.COWARDLY_HEEL:
			data.add_signature_move("Getaway Cheap Shot", MotionInput.Special.QCB, InputConfig.Btn.LK, AttackData.new(3, 2, 7, FxAABB.new(Fx.from_int(8), Fx.from_int(-22), Fx.from_int(38), Fx.from_int(-2)), 65, 9, 5, 2, Fx.from_int(12), AttackData.GuardType.LOW))
		Id.LUCHADOR:
			data.add_signature_move("Cometa Rana", MotionInput.Special.QCF, InputConfig.Btn.HK, AttackData.new(5, 7, 12, FxAABB.new(Fx.from_int(8), Fx.from_int(-62), Fx.from_int(62), Fx.from_int(-12)), 140, 18, 10, 6, Fx.from_int(10), AttackData.GuardType.OVERHEAD))
		Id.PURE_BABYFACE:
			data.add_signature_move("Crowd-Riser Uppercut", MotionInput.Special.DP, InputConfig.Btn.HP, AttackData.new(5, 5, 17, FxAABB.new(Fx.from_int(6), Fx.from_int(-78), Fx.from_int(38), Fx.from_int(-20)), 155, 22, 11, 8, Fx.from_int(11), AttackData.GuardType.OVERHEAD))
		Id.FOREIGN_MENACE:
			data.add_signature_move("Hostile Takeover", MotionInput.Special.CHARGE_DOWN_UP, InputConfig.Btn.HP, AttackData.new(8, 6, 18, FxAABB.new(Fx.from_int(8), Fx.from_int(-82), Fx.from_int(44), Fx.from_int(-16)), 190, 24, 13, 10, Fx.from_int(13)))
		Id.WEALTHY_ARISTOCRAT:
			data.add_signature_move("Golden Cane", MotionInput.Special.QCB, InputConfig.Btn.HP, AttackData.new(7, 4, 15, FxAABB.new(Fx.from_int(16), Fx.from_int(-60), Fx.from_int(82), Fx.from_int(-18)), 135, 17, 10, 7, Fx.from_int(9), AttackData.GuardType.OVERHEAD), AttackData.PropType.CANE)
		Id.SUPERNATURAL_ENTITY:
			data.add_signature_move("Grave Mist", MotionInput.Special.QCF, InputConfig.Btn.HP, AttackData.new(13, 10, 23, FxAABB.new(Fx.from_int(10), Fx.from_int(-68), Fx.from_int(92), Fx.from_int(-8)), 175, 26, 16, 11, Fx.from_int(8)))
		Id.ANTI_HERO:
			data.add_signature_move("Rebel Driver", MotionInput.Special.DP, InputConfig.Btn.HK, AttackData.new(6, 5, 15, FxAABB.new(Fx.from_int(8), Fx.from_int(-70), Fx.from_int(52), Fx.from_int(-10)), 180, 23, 11, 9, Fx.from_int(14), AttackData.GuardType.OVERHEAD))
		Id.TECHNICAL_PURIST:
			data.add_signature_move("Shoot Sweep", MotionInput.Special.QCF, InputConfig.Btn.LP, AttackData.new(4, 4, 13, FxAABB.new(Fx.from_int(6), Fx.from_int(-24), Fx.from_int(54), Fx.from_int(-2)), 105, 28, 14, 5, Fx.from_int(6), AttackData.GuardType.LOW))
		Id.CULT_LEADER:
			data.add_signature_move("Mesmerizing Reach", MotionInput.Special.QCB, InputConfig.Btn.MP, AttackData.new(10, 8, 20, FxAABB.new(Fx.from_int(14), Fx.from_int(-64), Fx.from_int(104), Fx.from_int(-10)), 145, 24, 15, 9, Fx.from_int(7)))
		Id.NATHAN_BLACK:
			data.add_signature_move("Flatliner", MotionInput.Special.QCF, InputConfig.Btn.MP, AttackData.new(6, 5, 14, FxAABB.new(Fx.from_int(12), Fx.from_int(-60), Fx.from_int(68), Fx.from_int(-14)), 150, 21, 11, 8, Fx.from_int(11), AttackData.GuardType.OVERHEAD))
		Id.KEMPER:
			data.add_signature_move("Chokeslam", MotionInput.Special.QCF, InputConfig.Btn.HP, AttackData.new(11, 7, 21, FxAABB.new(Fx.from_int(14), Fx.from_int(-64), Fx.from_int(104), Fx.from_int(-10)), 195, 27, 14, 10, Fx.from_int(13), AttackData.GuardType.MID))

	match data.character_id:
		Id.BIG_MONSTER:
			return data.add_secondary_move("Chain-Line Smash", MotionInput.Special.QCF, InputConfig.Btn.MP, AttackData.new(9, 5, 18, FxAABB.new(Fx.from_int(12), Fx.from_int(-58), Fx.from_int(86), Fx.from_int(-12)), 160, 23, 12, 9, Fx.from_int(13)), AttackData.PropType.CHAIN)
		Id.COWARDLY_HEEL:
			return data.add_secondary_move("Loaded Glove", MotionInput.Special.QCF, InputConfig.Btn.MP, AttackData.new(4, 3, 11, FxAABB.new(Fx.from_int(10), Fx.from_int(-48), Fx.from_int(48), Fx.from_int(-18)), 115, 18, 9, 6, Fx.from_int(11)), AttackData.PropType.LOADED_GLOVE)
		Id.LUCHADOR:
			return data.add_secondary_move("Sol Dropkick", MotionInput.Special.DP, InputConfig.Btn.MK, AttackData.new(6, 6, 13, FxAABB.new(Fx.from_int(10), Fx.from_int(-54), Fx.from_int(68), Fx.from_int(-8)), 130, 19, 9, 6, Fx.from_int(12), AttackData.GuardType.OVERHEAD))
		Id.PURE_BABYFACE:
			return data.add_secondary_move("Justice Rush", MotionInput.Special.QCF, InputConfig.Btn.MP, AttackData.new(5, 5, 13, FxAABB.new(Fx.from_int(8), Fx.from_int(-52), Fx.from_int(58), Fx.from_int(-14)), 125, 20, 10, 7, Fx.from_int(10)))
		Id.FOREIGN_MENACE:
			return data.add_secondary_move("Iron Standard", MotionInput.Special.QCB, InputConfig.Btn.MP, AttackData.new(8, 5, 16, FxAABB.new(Fx.from_int(14), Fx.from_int(-62), Fx.from_int(78), Fx.from_int(-12)), 145, 21, 11, 8, Fx.from_int(11)), AttackData.PropType.STAFF)
		Id.WEALTHY_ARISTOCRAT:
			return data.add_secondary_move("Dividend Sweep", MotionInput.Special.QCF, InputConfig.Btn.MK, AttackData.new(6, 4, 14, FxAABB.new(Fx.from_int(10), Fx.from_int(-24), Fx.from_int(62), Fx.from_int(-2)), 110, 18, 9, 6, Fx.from_int(10), AttackData.GuardType.LOW))
		Id.SUPERNATURAL_ENTITY:
			return data.add_secondary_move("Grave Lantern", MotionInput.Special.QCB, InputConfig.Btn.MP, AttackData.new(11, 9, 20, FxAABB.new(Fx.from_int(12), Fx.from_int(-70), Fx.from_int(80), Fx.from_int(-12)), 155, 25, 14, 9, Fx.from_int(8)), AttackData.PropType.LANTERN)
		Id.ANTI_HERO:
			return data.add_secondary_move("Steel Chair", MotionInput.Special.QCF, InputConfig.Btn.HP, AttackData.new(10, 5, 20, FxAABB.new(Fx.from_int(14), Fx.from_int(-68), Fx.from_int(76), Fx.from_int(-12)), 205, 25, 13, 11, Fx.from_int(15), AttackData.GuardType.OVERHEAD), AttackData.PropType.CHAIR)
		Id.TECHNICAL_PURIST:
			return data.add_secondary_move("Counter Elbow", MotionInput.Special.DP, InputConfig.Btn.MP, AttackData.new(4, 4, 12, FxAABB.new(Fx.from_int(8), Fx.from_int(-58), Fx.from_int(42), Fx.from_int(-18)), 120, 22, 10, 6, Fx.from_int(7)))
		Id.CULT_LEADER:
			return data.add_secondary_move("Ceremonial Staff", MotionInput.Special.QCF, InputConfig.Btn.HP, AttackData.new(12, 7, 21, FxAABB.new(Fx.from_int(16), Fx.from_int(-72), Fx.from_int(112), Fx.from_int(-10)), 185, 27, 15, 10, Fx.from_int(9)), AttackData.PropType.STAFF)
		Id.NATHAN_BLACK:
			return data.add_secondary_move("Mic Check", MotionInput.Special.QCB, InputConfig.Btn.MP, AttackData.new(7, 5, 17, FxAABB.new(Fx.from_int(12), Fx.from_int(-58), Fx.from_int(72), Fx.from_int(-14)), 145, 20, 11, 8, Fx.from_int(10), AttackData.GuardType.MID), AttackData.PropType.MICROPHONE)
		Id.KEMPER:
			return data.add_secondary_move("Black Chain Lash", MotionInput.Special.QCB, InputConfig.Btn.MP, AttackData.new(8, 6, 20, FxAABB.new(Fx.from_int(14), Fx.from_int(-62), Fx.from_int(108), Fx.from_int(-10)), 170, 23, 12, 9, Fx.from_int(12), AttackData.GuardType.MID), AttackData.PropType.CHAIN)
		_:
			return data
