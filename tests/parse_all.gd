extends Node
## Loads every script so parse errors show up. Run:
##   godot --headless res://tests/parse_all.tscn


func _ready() -> void:
	var bad := 0
	for dir in ["res://autoload", "res://scripts", "res://scripts/types", "res://scripts/world",
			"res://scripts/objects", "res://scripts/player", "res://scripts/ui", "res://scripts/systems"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".gd"):
				var s: GDScript = load(dir.path_join(f))
				if s == null or not s.can_instantiate():
					print("FAILED: ", dir.path_join(f))
					bad += 1
	print("parse check done, failures: ", bad)
	get_tree().quit(1 if bad > 0 else 0)
