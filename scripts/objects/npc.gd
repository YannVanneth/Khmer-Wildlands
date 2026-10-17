class_name Npc
extends Interactable
## A villager. What they say is decided by Dialogue.lines_for() from the story state.

var npc_id: StringName
var facing := Vector2.DOWN
var height := 26.0
var _bob := 0.0


func setup(id: StringName, at: Vector2, h := 26.0) -> void:
	npc_id = id
	position = at
	height = h
	add_hitbox(Vector2(14, h))
	add_solid(Vector2(10, 5))


func prompt() -> String:
	return tr("PROMPT_TALK") % tr("NPC_" + String(npc_id).to_upper())


func interact(player: Node) -> void:
	facing = (player.global_position - global_position).normalized()
	queue_redraw()
	Game.current.talk(npc_id)


func _draw() -> void:
	Px.person(self, npc_id, facing, 0, height)
