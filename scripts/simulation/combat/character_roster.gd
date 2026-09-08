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
}

const ALL_IDS := [
	Id.BIG_MONSTER, Id.COWARDLY_HEEL, Id.LUCHADOR, Id.PURE_BABYFACE,
	Id.FOREIGN_MENACE, Id.WEALTHY_ARISTOCRAT, Id.SUPERNATURAL_ENTITY,
	Id.ANTI_HERO, Id.TECHNICAL_PURIST, Id.CULT_LEADER,
]
const DEFAULT_MATCHUP := [Id.BIG_MONSTER, Id.LUCHADOR]


static func create(character_id: int) -> CharacterData:
	var data := CharacterData.placeholder()
	match character_id:
		Id.BIG_MONSTER:
			return data.configure_profile(character_id, "Big Monster", "Armored-feeling powerhouse; manager-driven personality later.", 1400, Fx.from_int(2), -327680, 16384, 135, 2, Fx.from_int(3), 20, 82)
		Id.COWARDLY_HEEL:
			return data.configure_profile(character_id, "Cowardly Heel", "Evasive rule-breaker; cheating systems belong to later match logic.", 900, Fx.from_int(4), -393216, 13107, 85, -1, 0, 13, 67)
		Id.LUCHADOR:
			return data.configure_profile(character_id, "Luchador", "Fast masked aerial specialist; cultural details require deliberate art design.", 950, Fx.from_int(4), -524288, 13107, 90, -1, Fx.from_int(2), 12, 64)
		Id.PURE_BABYFACE:
			return data.configure_profile(character_id, "Pure Babyface", "Reliable heroic all-rounder with comeback-oriented identity later.", 1100, Fx.from_int(3), -393216, 13107, 100, 0, 0)
		Id.FOREIGN_MENACE:
			return data.configure_profile(character_id, "Foreign Menace", "Generic antagonist placeholder; avoid attaching real-world ethnic stereotypes.", 1150, Fx.from_int(3), -393216, 13107, 110, 1, Fx.from_int(1))
		Id.WEALTHY_ARISTOCRAT:
			return data.configure_profile(character_id, "Wealthy Aristocrat", "Privileged showboat; bodyguards and bribery belong to later match systems.", 950, Fx.from_int(3), -360448, 13107, 90, 0, Fx.from_int(2))
		Id.SUPERNATURAL_ENTITY:
			return data.configure_profile(character_id, "Supernatural Entity", "Slow horror presence with unusually floaty movement.", 1200, Fx.from_int(2), -393216, 10486, 115, 1, Fx.from_int(2), 15, 74)
		Id.ANTI_HERO:
			return data.configure_profile(character_id, "Anti-Hero", "Aggressive pressure fighter unconcerned with authority.", 1050, Fx.from_int(4), -393216, 13107, 110, 0, Fx.from_int(1))
		Id.TECHNICAL_PURIST:
			return data.configure_profile(character_id, "Technical Purist", "Precise grappling/submission specialist pending throw systems.", 1000, Fx.from_int(3), -393216, 13107, 100, -1, 0)
		Id.CULT_LEADER:
			return data.configure_profile(character_id, "Cult Leader", "Long-reach manipulator; follower mechanics belong to later match systems.", 1000, Fx.from_int(3), -360448, 13107, 95, 1, Fx.from_int(4))
		_:
			assert(false, "Unknown character roster id: %d" % character_id)
			return data
