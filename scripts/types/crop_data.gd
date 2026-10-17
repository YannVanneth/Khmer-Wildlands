class_name CropData
extends Resource
## One crop. Growth stages: 0 seed → 1 sprout → 2 growing → 3 ripe.

const RIPE_STAGE := 3

@export var id: StringName
@export var name_key: String
@export var seed_item: StringName
@export var harvest_item: StringName
@export var harvest_amount: int = 3
@export var seed_return: int = 0            # seeds given back on harvest
@export var growth_days: int = 3            # watered days from planting to ripe
@export var needs_paddy: bool = false       # rice only grows in the flooded paddy
@export var regrow_days: int = 0            # > 0: keeps bearing — ripe again this many days after a harvest
@export var leaf_color: Color = Color(0.3, 0.6, 0.25)
@export var ripe_color: Color = Color(0.9, 0.8, 0.3)


func stage_for_days(days: int) -> int:
	if days >= growth_days:
		return RIPE_STAGE
	return clampi(int(float(days) * RIPE_STAGE / growth_days), 0, RIPE_STAGE - 1)


## Days of growth needed to step back one stage (used when pests eat a crop).
func days_per_stage() -> int:
	return maxi(1, ceili(float(growth_days) / RIPE_STAGE))
