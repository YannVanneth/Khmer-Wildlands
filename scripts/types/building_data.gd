class_name BuildingData
extends Resource
## A structure (or one upgrade stage of one) built on a fixed build spot.

@export var id: StringName
@export var name_key: String
@export var desc_key: String
@export var cost: Dictionary[StringName, int] = {}
@export var money_cost: int = 0
@export var defence: int = 0            # counts against night raids when sleeping
@export var durability: int = 0         # 0 = never wears out; fences lose 1 per raid
@export var unlocked_by_flag: StringName = &""
