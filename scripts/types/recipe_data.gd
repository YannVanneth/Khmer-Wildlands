class_name RecipeData
extends Resource

@export var id: StringName
@export var result: StringName
@export var result_amount: int = 1
@export var inputs: Dictionary[StringName, int] = {}
@export var station: StringName = &""          # "campfire" = must stand near the cooking fire
@export var unlocked_by_flag: StringName = &""  # empty = known from the start
