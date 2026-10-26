extends Node
## Story flags, counters, built structures, depleted resource nodes, history notes.

signal changed

var flags: Dictionary[StringName, bool] = {}
var counters: Dictionary[StringName, int] = {}
var built: Dictionary[StringName, Dictionary] = {}   # spot id -> {"level": int, "durability": int}
var depleted: Dictionary[StringName, int] = {}       # node id -> day it grows back
var notes: Array[StringName] = []                    # unlocked history notes
var traps: Array[Dictionary] = []                    # fish traps set in the water: {x, y, day set}
var yard: Dictionary[int, StringName] = {}           # yard spot -> the decoration set out there
var reputation := 0
var player_pos := Vector2.ZERO
var player_name := PlayerName.DEFAULT                # what the player named the main character


func reset() -> void:
	flags.clear()
	counters.clear()
	built.clear()
	depleted.clear()
	notes.clear()
	traps.clear()
	yard.clear()
	reputation = 0
	player_pos = Vector2.ZERO
	set_player_name(PlayerName.DEFAULT)


func has_flag(f: StringName) -> bool:
	return flags.get(f, false)


func set_flag(f: StringName, on := true) -> void:
	if has_flag(f) == on:
		return
	flags[f] = on
	changed.emit()


func count(c: StringName) -> int:
	return counters.get(c, 0)


func add_count(c: StringName, n := 1) -> void:
	counters[c] = count(c) + n
	changed.emit()


## The family's good name in the village; listeners (goals, HUD) hear about it.
func add_reputation(n: int) -> void:
	reputation += n
	changed.emit()


func level(spot: StringName) -> int:
	return built.get(spot, {}).get("level", 0)


func set_level(spot: StringName, lvl: int, durability := 0) -> void:
	built[spot] = {"level": lvl, "durability": durability}
	changed.emit()


func durability(spot: StringName) -> int:
	return built.get(spot, {}).get("durability", 0)


func unlock_note(id: StringName) -> bool:
	if id in notes:
		return false
	notes.append(id)
	changed.emit()
	return true


## Names the main character; every line of story text uses the new name.
func set_player_name(n: String) -> void:
	player_name = PlayerName.clean(n)
	PlayerName.apply(player_name)


func to_save() -> Dictionary:
	return {"flags": flags, "counters": counters, "built": built, "depleted": depleted,
		"notes": notes, "reputation": reputation, "player": [player_pos.x, player_pos.y], "traps": traps,
		"yard": yard, "name": player_name}


func from_save(d: Dictionary) -> void:
	reset()
	for k in d.get("flags", {}):
		flags[StringName(k)] = bool(d["flags"][k])
	for k in d.get("counters", {}):
		counters[StringName(k)] = int(d["counters"][k])
	for k in d.get("built", {}):
		var b: Dictionary = d["built"][k]
		built[StringName(k)] = {"level": int(b.get("level", 0)), "durability": int(b.get("durability", 0))}
	for k in d.get("depleted", {}):
		depleted[StringName(k)] = int(d["depleted"][k])
	for n in d.get("notes", []):
		notes.append(StringName(n))
	for t in d.get("traps", []):
		traps.append({"x": int(t.x), "y": int(t.y), "day": int(t.day)})
	for k in d.get("yard", {}):
		yard[int(k)] = StringName(d.yard[k])
	reputation = int(d.get("reputation", 0))
	var p: Array = d.get("player", [0, 0])
	player_pos = Vector2(float(p[0]), float(p[1]))
	set_player_name(String(d.get("name", PlayerName.DEFAULT)))
