class_name Interactable
extends Area2D
## Anything the player can use: tree, NPC, build spot, granary…
## The player never needs to know what it touched — it calls interact(player).

const LAYER_SOLID := 1
const LAYER_INTERACT := 2

var _time := 0.0
var animated := false   # redraw every frame (fire, chickens)


func _init() -> void:
	collision_layer = LAYER_INTERACT
	collision_mask = 0
	monitoring = false


func _process(delta: float) -> void:
	if animated:
		_time += delta
		queue_redraw()


## Clickable/reachable area, in local coordinates (origin = bottom centre).
func add_hitbox(size: Vector2, offset := Vector2.ZERO) -> void:
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	cs.shape = shape
	cs.position = offset + Vector2(0, -size.y / 2.0)
	add_child(cs)


## A solid footprint the player walks around.
func add_solid(size: Vector2, offset := Vector2.ZERO) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = LAYER_SOLID
	body.collision_mask = 0
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	cs.shape = shape
	cs.position = offset + Vector2(0, -size.y / 2.0)
	body.add_child(cs)
	add_child(body)
	return body


func prompt() -> String:
	return ""


func interact(_player: Node) -> void:
	pass


func shake() -> void:
	var t := create_tween()
	t.tween_property(self, "rotation", 0.08, 0.05)
	t.tween_property(self, "rotation", -0.08, 0.08)
	t.tween_property(self, "rotation", 0.0, 0.05)
