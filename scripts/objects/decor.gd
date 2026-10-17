extends Node2D
## Scenery: sugar palms, neighbours' houses, the pagoda, stalls, fences, plants.
## Most block movement with a small footprint; flowers don't block at all.

## kind -> [sprite path, solid footprint size (zero = walk-through), frame, frames]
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
	&"fence_h": ["objects/fence_h", Vector2(16, 4)],
	&"fence_v": ["objects/fence_v", Vector2(4, 16)],
	&"banana": ["objects/banana", Vector2(5, 4)],
	&"mango_tree": ["objects/mango_tree", Vector2(8, 5)],
	&"flowers": ["objects/flowers", Vector2.ZERO],
	&"haystack": ["objects/haystack", Vector2(20, 6)],
	&"signpost": ["objects/signpost", Vector2(4, 3)],
	&"sala": ["objects/sala", Vector2(40, 4)],
	&"well": ["objects/well", Vector2(18, 8)],
	&"fish_stall": ["objects/fish_stall", Vector2(32, 6)],
	&"pottery_mat": ["objects/pottery_mat", Vector2(36, 8)],
	&"boat": ["objects/boat", Vector2.ZERO],
	&"house_keung": ["objects/house", Vector2(56, 10), 2, 4],
	&"house_tiled": ["objects/house_tiled", Vector2(56, 10)],
	&"house_hut": ["objects/house_hut", Vector2(40, 8)],
	&"laundry": ["objects/laundry", Vector2(4, 3)],
	&"buffalo_tied": ["objects/buffalo", Vector2(26, 6), 0, 2],
	&"granary_small": ["objects/granary", Vector2(22, 8), 0, 2],
	&"spirit_house": ["objects/spirit_house", Vector2(4, 3)],
	&"sugar_stove": ["objects/sugar_stove", Vector2(24, 6)],
	&"net_rack": ["objects/net_rack", Vector2(28, 4)],
	&"temple": ["objects/temple", Vector2(150, 30)],
	&"naga_head": ["objects/naga_head", Vector2(18, 6)],
	&"root_tree": ["objects/root_tree", Vector2(40, 8)],
	&"ruins_stone": ["objects/ruins_stone", Vector2(14, 6)],
	&"house_stilt": ["objects/house_stilt", Vector2(40, 6)],
	&"fish_rack": ["objects/fish_rack", Vector2(30, 4)],
	&"lotus": ["objects/lotus", Vector2.ZERO],
	&"shophouse": ["objects/shophouse", Vector2(50, 8), 0, 3],
	&"rice_mill": ["objects/rice_mill", Vector2(64, 10)],
}
const Smoke := preload("res://scripts/world/smoke.gd")

var kind: StringName
var variant := 0


func setup(k: StringName, at: Vector2) -> void:
	kind = k
	position = at
	variant = int(absf(at.x * 7 + at.y * 13)) % 3   # flowers come in three colours
	if String(k).begins_with("house"):   # a cooking fire under each house, smoking at mealtimes
		var smoke := Smoke.new()
		smoke.position = Vector2(-18, -6)
		add_child(smoke)
	if k == &"buffalo_tied":
		set_process(true)
	var size: Vector2 = KINDS[k][1]
	if size == Vector2.ZERO:
		return
	var body := StaticBody2D.new()
	body.collision_layer = Interactable.LAYER_SOLID
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	cs.shape = shape
	cs.position = Vector2(0, -shape.size.y / 2.0)
	body.add_child(cs)
	add_child(body)


var _t := 0.0


func _process(delta: float) -> void:
	if kind == &"buffalo_tied":   # slowly chewing and shifting its weight
		_t += delta
		queue_redraw()


func _draw() -> void:
	var cfg: Array = KINDS[kind]
	if kind == &"flowers" or kind == &"shophouse":
		Px.sprite(self, cfg[0], variant, 3)
	elif kind == &"buffalo_tied":
		Px.shadow(self, 26)
		Px.sprite(self, cfg[0], int(_t / 1.6) % 2, 2, variant == 1)
	elif cfg.size() > 2:
		Px.sprite(self, cfg[0], cfg[2], cfg[3])
	else:
		Px.sprite(self, cfg[0])
