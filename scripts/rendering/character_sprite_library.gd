class_name CharacterSpriteLibrary
extends RefCounted
## Presentation-only lookup for generated prototype animation atlases. The
## remaining roster falls back to idle strips until its full atlas is authored.
## Simulation never references these textures.

const CharacterRoster = preload("res://scripts/simulation/combat/character_roster.gd")
const FRAME_WIDTH: int = 64
const FRAME_HEIGHT: int = 96
const REFERENCE_FRAME_WIDTH: int = 160
const REFERENCE_FRAME_HEIGHT: int = 112
const STRIKE_FRAME_WIDTH: int = 192
const STRIKE_FRAME_HEIGHT: int = 144
const FRAME_COUNT: int = 4

const ANIM_IDLE: int = 0
const ANIM_WALK: int = 1
const ANIM_JUMP: int = 2
const ANIM_CROUCH: int = 3
const ANIM_BLOCK: int = 4
const ANIM_HIT: int = 5
const ANIM_LP: int = 6
const ANIM_MP: int = 7
const ANIM_HP: int = 8
const ANIM_LK: int = 9
const ANIM_MK: int = 10
const ANIM_HK: int = 11
const ANIM_SPECIAL: int = 12
const ANIM_SECONDARY_SPECIAL: int = 13
const ANIM_TAUNT: int = 14
const ANIMATION_COUNT: int = 13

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

const PROTOTYPE_ATLASES := {
	CharacterRoster.Id.BIG_MONSTER: preload("res://assets/characters/big_monster_stable_atlas.png"),
	CharacterRoster.Id.LUCHADOR: preload("res://assets/characters/luchador_stable_atlas.png"),
	CharacterRoster.Id.NATHAN_BLACK: preload("res://assets/characters/nathan_black_runtime_atlas.png"),
	CharacterRoster.Id.KEMPER: preload("res://assets/characters/kemper_runtime_atlas.png"),
}


static func texture_for(character_id: int) -> Texture2D:
	return PROTOTYPE_ATLASES.get(character_id, IDLE_STRIPS.get(character_id))


static func has_prototype_atlas(character_id: int) -> bool:
	return PROTOTYPE_ATLASES.has(character_id)


static func animation_count(character_id: int) -> int:
	return (
		15 if character_id == CharacterRoster.Id.NATHAN_BLACK
		else (14 if character_id == CharacterRoster.Id.KEMPER else ANIMATION_COUNT)
	)


static func frame_size(character_id: int) -> Vector2i:
	if character_id in [CharacterRoster.Id.BIG_MONSTER, CharacterRoster.Id.LUCHADOR]:
		return Vector2i(STRIKE_FRAME_WIDTH, STRIKE_FRAME_HEIGHT)
	if character_id in [CharacterRoster.Id.NATHAN_BLACK, CharacterRoster.Id.KEMPER]:
		return Vector2i(REFERENCE_FRAME_WIDTH, REFERENCE_FRAME_HEIGHT)
	return Vector2i(FRAME_WIDTH, FRAME_HEIGHT)


static func frame_region(character_id: int, frame_index: int) -> Rect2:
	var size := frame_size(character_id)
	return Rect2(
		posmod(frame_index, FRAME_COUNT) * size.x,
		0,
		size.x,
		size.y
	)


static func animation_region(character_id: int, animation_id: int, frame_index: int) -> Rect2:
	var row := animation_id if has_prototype_atlas(character_id) else ANIM_IDLE
	var size := frame_size(character_id)
	return Rect2(
		posmod(frame_index, FRAME_COUNT) * size.x,
		row * size.y,
		size.x,
		size.y
	)
