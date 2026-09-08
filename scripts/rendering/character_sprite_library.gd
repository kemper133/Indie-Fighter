class_name CharacterSpriteLibrary
extends RefCounted
## Presentation-only lookup for generated placeholder idle strips. Simulation
## never references these textures; both combat and menus may read them.

const CharacterRoster = preload("res://scripts/simulation/combat/character_roster.gd")
const FRAME_WIDTH: int = 64
const FRAME_HEIGHT: int = 96
const FRAME_COUNT: int = 4

const IDLE_STRIPS := {
	CharacterRoster.Id.BIG_MONSTER: preload("res://assets/characters/big_monster_idle.png"),
	CharacterRoster.Id.COWARDLY_HEEL: preload("res://assets/characters/cowardly_heel_idle.png"),
	CharacterRoster.Id.LUCHADOR: preload("res://assets/characters/luchador_idle.png"),
	CharacterRoster.Id.PURE_BABYFACE: preload("res://assets/characters/pure_babyface_idle.png"),
	CharacterRoster.Id.FOREIGN_MENACE: preload("res://assets/characters/foreign_menace_idle.png"),
	CharacterRoster.Id.WEALTHY_ARISTOCRAT: preload("res://assets/characters/wealthy_aristocrat_idle.png"),
	CharacterRoster.Id.SUPERNATURAL_ENTITY: preload("res://assets/characters/supernatural_entity_idle.png"),
	CharacterRoster.Id.ANTI_HERO: preload("res://assets/characters/anti_hero_idle.png"),
	CharacterRoster.Id.TECHNICAL_PURIST: preload("res://assets/characters/technical_purist_idle.png"),
	CharacterRoster.Id.CULT_LEADER: preload("res://assets/characters/cult_leader_idle.png"),
}


static func texture_for(character_id: int) -> Texture2D:
	return IDLE_STRIPS.get(character_id)


static func frame_region(frame_index: int) -> Rect2:
	return Rect2(
		posmod(frame_index, FRAME_COUNT) * FRAME_WIDTH,
		0,
		FRAME_WIDTH,
		FRAME_HEIGHT
	)
