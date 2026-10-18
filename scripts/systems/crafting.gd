class_name Crafting
## Recipe checks and crafting. Recipes live in data/recipes/*.tres.


static func is_known(r: RecipeData) -> bool:
	return r.unlocked_by_flag == &"" or Progress.has_flag(r.unlocked_by_flag)


static func has_station(r: RecipeData) -> bool:
	if r.station == &"":
		return true
	var game := Game.current
	var spot: BuildSpot = game.world.spots.get(r.station)
	return spot != null and spot.is_built() and spot.global_position.distance_to(game.world.player.global_position) < 48.0


static func can_craft(r: RecipeData) -> bool:
	return is_known(r) and has_station(r) and Inventory.has_all(r.inputs)


static func craft(r: RecipeData) -> bool:
	if not can_craft(r):
		return false
	Inventory.remove_all(r.inputs)
	Inventory.add(r.result, r.result_amount)
	Progress.set_flag(StringName("crafted_" + String(r.result)))
	Progress.add_count(StringName("made_" + String(r.result)), r.result_amount)
	return true
