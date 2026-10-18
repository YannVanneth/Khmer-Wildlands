class_name ItemData
extends Resource
## One item type (material, food, tool, seed). Balance numbers live here, not in code.

enum Kind { MATERIAL, FOOD, TOOL, SEED, CROP, FISH }

@export var id: StringName
@export var name_key: String            # translation key, e.g. "ITEM_RICE"
@export var kind: Kind = Kind.MATERIAL
@export var color: Color = Color.WHITE  # placeholder icon colour until real icons exist
@export var icon: Texture2D
@export var buy_price: int = 0          # 0 = trader does not sell it
@export var sell_price: int = 0         # 0 = trader does not buy it
@export var food_hunger: float = 0.0    # > 0 means edible
@export var food_energy: float = 0.0
@export var food_health: float = 0.0
@export var plants_crop: StringName = &""  # seeds only: CropData id
@export var buff: StringName = &""         # a good meal: &"strong" (work tires less) or &"swift" (walk faster)
@export var buff_minutes: int = 0


func is_edible() -> bool:
	return food_hunger > 0.0 or food_energy > 0.0 or food_health > 0.0


func is_equippable() -> bool:
	return kind == Kind.TOOL or kind == Kind.SEED
