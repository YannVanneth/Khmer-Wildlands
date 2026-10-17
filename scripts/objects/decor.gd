extends Node2D
## Scenery that only blocks movement: sugar palms, neighbours' houses, the
## village pagoda, the market stall, an ox cart, clay jars.

## kind -> [sprite path, solid footprint size]
const KINDS := {
	&"palm": ["objects/palm", Vector2(5, 4)],
	&"palm_ladder": ["objects/palm_ladder", Vector2(5, 4)],
	&"house": ["objects/house_gable", Vector2(56, 10)],
	&"house_gable": ["objects/house_gable", Vector2(56, 10)],
	&"house_hipped": ["objects/house_hipped", Vector2(56, 10)],
	&"pagoda": ["objects/pagoda", Vector2(84, 14)],
	&"stall": ["objects/stall", Vector2(36, 8)],
	&"ox_cart": ["objects/ox_cart", Vector2(40, 6)],
	&"clay_jars": ["objects/clay_jars", Vector2(22, 5)],
}

var kind: StringName


func setup(k: StringName, at: Vector2) -> void:
	kind = k
	position = at
	var body := StaticBody2D.new()
	body.collision_layer = Interactable.LAYER_SOLID
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = KINDS[k][1]
	cs.shape = shape
	cs.position = Vector2(0, -shape.size.y / 2.0)
	body.add_child(cs)
	add_child(body)


func _draw() -> void:
	Px.sprite(self, KINDS[kind][0])
