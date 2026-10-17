extends Node2D
## Scenery: sugar palms, neighbours' houses, the pagoda, stalls, fences, plants.
## Most block movement with a small footprint; flowers don't block at all.
## Plants sway in the wind and cast a soft shadow; at night the houses' oil lamps
## light their windows (the building's *_lit overlay, drawn by NightGlow) and the
## ground in front of them.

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
	&"peddler_goods": ["objects/peddler_goods", Vector2.ZERO],
	&"jungle_tree": ["objects/jungle_tree", Vector2(10, 6)],
	&"fern": ["objects/fern", Vector2.ZERO],
	&"fallen_log": ["objects/fallen_log", Vector2(30, 6)],
	&"street_lamp": ["objects/street_lamp", Vector2(4, 3)],
}
## Kinds whose sheet holds variants, picked by where they stand: kind -> frames.
const VARIANTS := {&"flowers": 3, &"shophouse": 3, &"jungle_tree": 2, &"fern": 3}
## Tall things that turn see-through while Dara walks behind them.
const SEE_THROUGH: Array[StringName] = [&"jungle_tree", &"pagoda", &"temple", &"root_tree", &"mango_tree",
	&"house", &"house_gable", &"house_hipped", &"house_keung", &"house_tiled", &"house_stilt", &"shophouse",
	&"rice_mill", &"sala", &"palm", &"palm_ladder", &"fern", &"banana"]
const FADED := 0.45
## Plants that sway in the wind.
const PLANTS: Array[StringName] = [&"palm", &"palm_ladder", &"banana", &"mango_tree", &"flowers", &"jungle_tree", &"fern"]
## Ground shadows for things the sprite has none for: kind -> [width, x offset].
const SHADES := {&"palm": [12, 2], &"palm_ladder": [12, 2], &"banana": [14, 2], &"mango_tree": [26, 3],
	&"haystack": [22, 2], &"root_tree": [34, 3], &"well": [18, 1], &"spirit_house": [8, 1],
	&"jungle_tree": [44, 3], &"fallen_log": [32, 0], &"fern": [14, 0], &"street_lamp": [6, 3]}
const Smoke := preload("res://scripts/world/smoke.gd")

var kind: StringName
var variant := 0
var _lit := ""   # the night overlay ("objects/house_lit"), if the building has lit windows
var _fade := 0.0   # 1 = see-through (Dara is behind it)
var _behind := Rect2()   # where Dara counts as behind it, relative to the ground point


func setup(k: StringName, at: Vector2) -> void:
	kind = k
	position = at
	variant = int(absf(at.x * 7 + at.y * 13)) % 3   # flowers come in three colours
	if String(k).begins_with("house"):   # a cooking fire under each house, smoking at mealtimes
		var smoke := Smoke.new()
		smoke.position = Vector2(-18, -6)
		add_child(smoke)
	if k == &"rice_mill":   # the mill's steam engine smokes all day
		var stack := Smoke.new()
		stack.chimney = true
		stack.position = Vector2(23, -54)
		add_child(stack)
	if k in SEE_THROUGH:
		var t := Px.tex(KINDS[k][0])
		var w := float(t.get_width()) / float(_frame()[1])
		var foot: float = KINDS[k][1].y
		_behind = Rect2(-w / 2.0 + 4.0, -t.get_height() + 6.0, w - 8.0, t.get_height() - 6.0 - foot)
	if k in PLANTS:
		material = Atmosphere.sway_material()
	if k in [&"mango_tree", &"root_tree", &"jungle_tree"]:
		add_to_group(&"leafy")
	if Px.has(String(KINDS[k][0]) + "_lit"):
		_lit = String(KINDS[k][0]) + "_lit"
		add_to_group(&"night_lights")
		var lamp := PointLight2D.new()   # lamplight spilling onto the yard
		lamp.texture = Atmosphere.light_texture()
		lamp.texture_scale = clampf(KINDS[k][1].x / 48.0, 0.8, 1.6)
		lamp.color = Color(1.0, 0.7, 0.4)
		lamp.position = Vector2(0, -10)
		lamp.enabled = false
		lamp.set_meta(&"base", 0.55)
		lamp.add_to_group(&"lamp_lights")
		add_child(lamp)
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


## Plants Dara can walk through: they rustle and shed a leaf or two as he pushes past.
const RUSTLE: Array[StringName] = [&"fern", &"flowers", &"lotus"]
var _brushed := false


func _ready() -> void:
	set_process(wants_process())   # most scenery just stands there


## Whether this needs to process at all (World switches it off while out of view).
func wants_process() -> bool:
	if kind == &"buffalo_tied":
		return true
	if _behind.size == Vector2.ZERO and not kind in RUSTLE:
		return false
	return _fade > 0.0 or _near_player(160.0)   # fading or rustling only matters close to Dara


func _near_player(r: float) -> bool:
	var w: World = Game.current.world if Game.current else null
	return w != null and w.player != null and w.player.global_position.distance_squared_to(global_position) < r * r


func _process(delta: float) -> void:
	if kind == &"buffalo_tied":   # slowly chewing and shifting its weight
		_t += delta
		queue_redraw()
	if _behind.size != Vector2.ZERO:
		_see_through(delta)
	if kind in RUSTLE:
		_rustle()


func _rustle() -> void:
	var w: World = Game.current.world if Game.current else null
	if w == null or w.player == null:
		return
	var p := w.player.global_position - global_position
	var inside := absf(p.x) < 9.0 and p.y > -7.0 and p.y < 5.0
	if inside and not _brushed and w.player.velocity.length() > 1.0:
		var t := create_tween()
		var dir := signf(w.player.velocity.x) if absf(w.player.velocity.x) > 1.0 else 1.0
		t.tween_property(self, "rotation", 0.14 * dir, 0.07)
		t.tween_property(self, "rotation", -0.08 * dir, 0.12)
		t.tween_property(self, "rotation", 0.0, 0.18)
		var leaf := [Color("ee9ab0"), Color("f7f1e3")] if kind == &"flowers" else [Color("8dc06a"), Color("5f9a4e")]
		Fx.burst(get_parent(), global_position + Vector2(0, -6), leaf, 3, 18.0, 16.0, 0.45)
		Game.current.sfx(&"pick", -22.0)
	_brushed = inside


## Fades the picture while Dara is behind it, so he is never lost from sight.
func _see_through(delta: float) -> void:
	var w: World = Game.current.world if Game.current else null
	if w == null or w.player == null:
		return
	var p := w.player.global_position - global_position
	var behind := _behind.has_point(p) or _behind.has_point(p + Vector2(0, -20))
	var to := 1.0 if behind else 0.0
	if to != _fade:
		_fade = move_toward(_fade, to, delta * 4.0)
		queue_redraw()

## [frame, frames] of the sprite sheet this decoration shows.
func _frame() -> Array:
	var cfg: Array = KINDS[kind]
	if VARIANTS.has(kind):
		return [variant % int(VARIANTS[kind]), VARIANTS[kind]]
	if cfg.size() > 2:
		return [cfg[2], cfg[3]]
	return [0, 1]


func _draw() -> void:
	var cfg: Array = KINDS[kind]
	if SHADES.has(kind):
		Px.shadow(self, SHADES[kind][0], 4.0, SHADES[kind][1])
	if kind == &"buffalo_tied":
		Px.shadow(self, 26)
		Px.sprite(self, cfg[0], int(_t / 1.6) % 2, 2, variant == 1)
		return
	var f := _frame()
	Px.sprite(self, cfg[0], f[0], f[1], false, Vector2.ZERO, 1.0, Color(1, 1, 1, 1.0 - (1.0 - FADED) * _fade))


## Lit windows at night (called by NightGlow, above the darkness).
func draw_windows(ci: CanvasItem, lamps: float) -> void:
	var f := _frame()
	ci.draw_set_transform(global_position)
	Px.sprite(ci, _lit, f[0], f[1], false, Vector2.ZERO, 1.0, Color(1, 1, 1, lamps))


func draw_halos(ci: CanvasItem, lamps: float, _dark: float, halo: Texture2D) -> void:
	ci.draw_set_transform(global_position)
	for p in Px.lit_spots(_lit, _frame()[1]):
		ci.draw_texture_rect(halo, Rect2(p - Vector2(11, 9), Vector2(22, 18)), false, Color(1.0, 0.62, 0.3, 0.45 * lamps))
