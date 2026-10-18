extends Node
## Loads every data Resource once and looks them up by id.

var items: Dictionary[StringName, ItemData] = {}
var crops: Dictionary[StringName, CropData] = {}
var recipes: Array[RecipeData] = []
var buildings: Dictionary[StringName, BuildingData] = {}
var fish: Dictionary[StringName, FishData] = {}
var villagers: Dictionary[StringName, VillagerData] = {}


func _ready() -> void:
	for r in _load_dir("res://data/items"):
		items[r.id] = r
	for r in _load_dir("res://data/crops"):
		crops[r.id] = r
	for r in _load_dir("res://data/recipes"):
		recipes.append(r)
	for r in _load_dir("res://data/buildings"):
		buildings[r.id] = r
	for r in _load_dir("res://data/fish"):
		fish[r.id] = r
	for r in _load_dir("res://data/villagers"):
		villagers[r.id] = r


func item(id: StringName) -> ItemData:
	return items.get(id)


func crop(id: StringName) -> CropData:
	return crops.get(id)


func building(id: StringName) -> BuildingData:
	return buildings.get(id)


func item_name(id: StringName) -> String:
	var it := item(id)
	return tr(it.name_key) if it else String(id)


func _load_dir(path: String) -> Array[Resource]:
	var out: Array[Resource] = []
	# list_directory() also works in exported builds, where .tres files are remapped.
	for file in ResourceLoader.list_directory(path):
		if file.ends_with(".tres") or file.ends_with(".res"):
			var res := load(path.path_join(file))
			if res:
				out.append(res)
	return out
