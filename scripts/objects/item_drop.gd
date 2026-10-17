class_name ItemDrop
extends Interactable
## Something lying on the ground (e.g. food a monkey dropped). Pick it up with Act.

var item: StringName


func setup(id: StringName, at: Vector2) -> void:
	item = id
	position = at
	add_hitbox(Vector2(14, 14))
	animated = true


func prompt() -> String:
	return tr("PROMPT_PICK_UP") % Db.item_name(item)


func interact(_player: Node) -> void:
	Inventory.add(item)
	Game.current.gained(item, 1)
	queue_free()


func _draw() -> void:
	Px.shadow(self, 8)
	Px.item_icon(self, item, Vector2(0, -6 - sin(_time * 4.0)), 0.75)
