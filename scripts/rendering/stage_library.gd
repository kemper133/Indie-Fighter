class_name StageLibrary
extends RefCounted
## Presentation lookup for the local stage roster. IDs are stored in GameState,
## while textures and display metadata stay on the rendering side.

enum Id {
	WAREHOUSE_RING,
	NEON_BACKSTREET,
	CLIFFSIDE_RUINS,
	FREIGHT_HARBOR,
	PPW_PURSUIT_PRO_WRESTLING,
}

const ALL_IDS: Array[int] = [
	Id.PPW_PURSUIT_PRO_WRESTLING,
	Id.NEON_BACKSTREET,
	Id.CLIFFSIDE_RUINS,
	Id.FREIGHT_HARBOR,
]

const STAGES := {
	Id.WAREHOUSE_RING: {
		"name": "Warehouse Ring",
		"wrestling": true,
		"sky": preload("res://assets/stages/warehouse_ring/sky.png"),
		"midground": preload("res://assets/stages/warehouse_ring/midground.png"),
		"floor": preload("res://assets/stages/warehouse_ring/floor.png"),
	},
	Id.NEON_BACKSTREET: {
		"name": "Neon Backstreet",
		"wrestling": false,
		"sky": preload("res://assets/stages/neon_backstreet/sky.png"),
		"midground": preload("res://assets/stages/neon_backstreet/midground.png"),
		"floor": preload("res://assets/stages/neon_backstreet/floor.png"),
	},
	Id.CLIFFSIDE_RUINS: {
		"name": "Azure Ruins",
		"wrestling": false,
		"sky": preload("res://assets/stages/cliffside_ruins/sky.png"),
		"midground": preload("res://assets/stages/cliffside_ruins/midground.png"),
		"floor": preload("res://assets/stages/cliffside_ruins/floor.png"),
	},
	Id.FREIGHT_HARBOR: {
		"name": "Sunlit Harbor",
		"wrestling": false,
		"sky": preload("res://assets/stages/freight_harbor/sky.png"),
		"midground": preload("res://assets/stages/freight_harbor/midground.png"),
		"floor": preload("res://assets/stages/freight_harbor/floor.png"),
	},
	Id.PPW_PURSUIT_PRO_WRESTLING: {
		"name": "PPW Pursuit Pro Wrestling",
		"wrestling": true,
		"sky": preload("res://assets/stages/ppw_pursuit_pro_wrestling/sky.png"),
		"midground": preload("res://assets/stages/ppw_pursuit_pro_wrestling/midground.png"),
		"floor": preload("res://assets/stages/ppw_pursuit_pro_wrestling/floor.png"),
	},
}


static func data_for(stage_id: int) -> Dictionary:
	return STAGES.get(stage_id, STAGES[Id.PPW_PURSUIT_PRO_WRESTLING])


static func name_for(stage_id: int) -> String:
	return data_for(stage_id)["name"]


static func stage_for_seed(seed_value: int) -> int:
	return ALL_IDS[posmod(seed_value, ALL_IDS.size())]
