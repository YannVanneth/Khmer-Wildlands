extends Node
## Every farm tile: tilled, watered, crop, days grown. Survives scene changes.
## The flooded paddy counts as watered every day; garden beds need the bucket.

signal tile_changed(cell: Vector2i)

enum Soil { NONE, GARDEN, PADDY }

var soil: Dictionary[Vector2i, int] = {}     # set by the world map, not saved
var plots: Dictionary[Vector2i, Dictionary] = {}  # cell -> {tilled, watered, crop, days}


func _ready() -> void:
	GameClock.day_started.connect(_on_new_day)


func reset() -> void:
	plots.clear()


func soil_at(cell: Vector2i) -> int:
	return soil.get(cell, Soil.NONE)


## The paddy is flooded (watered by itself) only in the wet season.
func is_flooded(cell: Vector2i) -> bool:
	return soil_at(cell) == Soil.PADDY and Weather.is_wet()


func plot(cell: Vector2i) -> Dictionary:
	return plots.get(cell, {})


func can_till(cell: Vector2i) -> bool:
	return soil_at(cell) != Soil.NONE and not plot(cell).get("tilled", false)


func till(cell: Vector2i) -> bool:
	if not can_till(cell):
		return false
	plots[cell] = {"tilled": true, "watered": is_flooded(cell), "crop": "", "days": 0}
	tile_changed.emit(cell)
	return true


## Returns "" on success, otherwise a translation key explaining why not.
func plant_error(cell: Vector2i, seed_id: StringName) -> String:
	var p := plot(cell)
	if not p.get("tilled", false):
		return "MSG_NEEDS_TILLING"
	if p.crop != "":
		return "MSG_ALREADY_PLANTED"
	var crop := Db.crop(Db.item(seed_id).plants_crop)
	if crop.needs_paddy != (soil_at(cell) == Soil.PADDY):
		return "MSG_RICE_NEEDS_PADDY" if crop.needs_paddy else "MSG_PADDY_ONLY_RICE"
	if crop.needs_paddy and not Weather.is_wet():
		return "MSG_RICE_WET_SEASON"
	if not Inventory.has(seed_id):
		return "MSG_NO_SEEDS"
	return ""


func plant(cell: Vector2i, seed_id: StringName) -> bool:
	if plant_error(cell, seed_id) != "":
		return false
	Inventory.remove(seed_id)
	plots[cell].crop = String(Db.item(seed_id).plants_crop)
	plots[cell].days = 0
	tile_changed.emit(cell)
	return true


## Puts a crop straight into the ground (story set-up, e.g. Father's rice).
func force_plant(cell: Vector2i, crop_id: StringName, days: int) -> void:
	plots[cell] = {"tilled": true, "watered": is_flooded(cell), "crop": String(crop_id), "days": days}
	tile_changed.emit(cell)


func needs_water(cell: Vector2i) -> bool:
	var p := plot(cell)
	return p.get("tilled", false) and not p.watered


func water(cell: Vector2i) -> bool:
	if not needs_water(cell):
		return false
	plots[cell].watered = true
	tile_changed.emit(cell)
	return true


func crop_at(cell: Vector2i) -> CropData:
	var p := plot(cell)
	if p.is_empty() or p.crop == "":
		return null
	return Db.crop(StringName(p.crop))


func stage_at(cell: Vector2i) -> int:
	var c := crop_at(cell)
	return c.stage_for_days(plots[cell].days) if c else -1


func is_ripe(cell: Vector2i) -> bool:
	return stage_at(cell) == CropData.RIPE_STAGE


func harvest(cell: Vector2i) -> CropData:
	if not is_ripe(cell):
		return null
	var c := crop_at(cell)
	Inventory.add(c.harvest_item, c.harvest_amount)
	if c.seed_return > 0:
		Inventory.add(c.seed_item, c.seed_return)
	if c.regrow_days > 0:   # the plant stays and bears again
		plots[cell].days = maxi(c.growth_days - c.regrow_days, 0)
	else:
		plots[cell].crop = ""
		plots[cell].days = 0
	tile_changed.emit(cell)
	return c


## A pest ate part of the crop: it falls back one growth stage (or dies if just planted).
func set_back(cell: Vector2i) -> void:
	var c := crop_at(cell)
	if c == null:
		return
	var days: int = plots[cell].days - c.days_per_stage()
	if days < 0:
		plots[cell].crop = ""
		days = 0
	plots[cell].days = days
	tile_changed.emit(cell)


func crop_cells(min_stage := 0) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for cell in plots:
		if stage_at(cell) >= min_stage:
			out.append(cell)
	return out


func _on_new_day(_day: int) -> void:
	for cell in plots:
		var p: Dictionary = plots[cell]
		if p.crop != "" and p.watered:
			p.days += 1
		p.watered = is_flooded(cell)
		tile_changed.emit(cell)


## A rainy day waters every tilled plot.
func rain() -> void:
	for cell in plots:
		if plots[cell].tilled:
			plots[cell].watered = true
			tile_changed.emit(cell)


func to_save() -> Dictionary:
	var out := {}
	for cell in plots:
		out["%d,%d" % [cell.x, cell.y]] = plots[cell]
	return out


func from_save(d: Dictionary) -> void:
	plots.clear()
	for key: String in d:
		var xy := key.split(",")
		var p: Dictionary = d[key]
		plots[Vector2i(int(xy[0]), int(xy[1]))] = {"tilled": bool(p.get("tilled", false)),
			"watered": bool(p.get("watered", false)), "crop": String(p.get("crop", "")),
			"days": int(p.get("days", 0))}
