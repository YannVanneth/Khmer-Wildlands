extends Node
## Writes every autoload's state to one JSON file; autosaves each morning and
## whenever Android pauses the app (it may be killed afterwards).

signal saved

const VERSION := 1
const SLOTS := 3
const LEGACY_PATH := "user://save.json"

var slot := 1
var path := "user://save_1.json"   # tests point this elsewhere

var in_game := false   # only save while a game is actually running
var fresh := false     # a new game was just started: play the intro


func _ready() -> void:
	# Deferred: save after everyone has set up the new morning (Dara home, eggs, threat).
	GameClock.day_started.connect(func(_d: int) -> void: save.call_deferred())
	# Saves from before save slots existed become slot 1.
	if FileAccess.file_exists(LEGACY_PATH) and not FileAccess.file_exists(slot_path(1)):
		DirAccess.rename_absolute(ProjectSettings.globalize_path(LEGACY_PATH), ProjectSettings.globalize_path(slot_path(1)))


func slot_path(n: int) -> String:
	return "user://save_%d.json" % n


func set_slot(n: int) -> void:
	slot = n
	path = slot_path(n)


## Summary for the slot picker: {exists, day, chapter, year, saved_at, name}.
func slot_info(n: int) -> Dictionary:
	var p := slot_path(n)
	if not FileAccess.file_exists(p):
		return {"exists": false}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
	if typeof(data) != TYPE_DICTIONARY:
		return {"exists": true, "damaged": true}
	var meta: Dictionary = data.get("meta", {})
	return {"exists": true, "day": int(meta.get("day", data.get("clock", {}).get("day", 1))),
		"chapter": int(meta.get("chapter", data.get("story", {}).get("chapter", 0))),
		"year": int(meta.get("year", 1922)), "saved_at": String(meta.get("saved_at", "")),
		"name": String(meta.get("name", data.get("progress", {}).get("name", PlayerName.DEFAULT)))}


## The slot saved most recently, or 0 if there are no saves.
func latest_slot() -> int:
	var best := 0
	var best_at := ""
	for n in range(1, SLOTS + 1):
		var info := slot_info(n)
		if info.exists and not info.get("damaged", false) and String(info.get("saved_at", "")) >= best_at:
			best = n
			best_at = info.get("saved_at", "")
	return best


func delete_slot(n: int) -> void:
	if FileAccess.file_exists(slot_path(n)):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(slot_path(n)))


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		save()


func has_save() -> bool:
	return FileAccess.file_exists(path)


func new_game() -> void:
	GameClock.reset()
	Progress.reset()
	Story.reset()
	Inventory.reset()
	Survival.reset()
	FarmState.reset()
	Weather.reset()
	Village.reset()
	Store.reset()
	Progress.set_level(&"granary", 1)   # the family granary already stands


func save() -> bool:
	if not in_game:
		return false
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player and not player.locked:   # not mid-race out on the water
		Progress.player_pos = player.global_position
	var data := {
		"version": VERSION,
		"meta": {"day": GameClock.day, "chapter": Story.chapter, "year": Story.year(), "name": Progress.player_name,
			"saved_at": Time.get_datetime_string_from_system(false, true)},
		"clock": GameClock.to_save(),
		"inventory": Inventory.to_save(),
		"survival": Survival.to_save(),
		"farm": FarmState.to_save(),
		"progress": Progress.to_save(),
		"story": Story.to_save(),
		"weather": Weather.to_save(),
		"village": Village.to_save(),
		"store": Store.to_save(),
	}
	# Write-then-rename: a crash mid-write never leaves a half-written save.
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("Cannot write save: %s" % FileAccess.get_open_error())
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path))
	if err != OK:
		push_error("Cannot finalise save: %s" % err)
		return false
	saved.emit()
	return true


func load_game() -> bool:
	if not has_save():
		return false
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(data) != TYPE_DICTIONARY or not data.has("version"):
		push_error("Save file is damaged; ignoring it.")
		return false
	data = _migrate(data)
	new_game()
	# Story first: it sets Dara's age (max energy) that Survival relies on.
	Progress.from_save(data.get("progress", {}))
	Story.from_save(data.get("story", {}))
	GameClock.from_save(data.get("clock", {}))
	Inventory.from_save(data.get("inventory", {}))
	Survival.from_save(data.get("survival", {}))
	FarmState.from_save(data.get("farm", {}))
	Weather.from_save(data.get("weather", {}))
	Village.from_save(data.get("village", {}))
	Store.from_save(data.get("store", {}))
	return true


func _migrate(data: Dictionary) -> Dictionary:
	# Version 1 is the first format. Convert older versions here when it changes.
	return data


func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
