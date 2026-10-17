class_name World
extends Node2D
## Builds the village map from MapData and places every object in it.
## The scene only displays and interacts with state kept in the autoloads.

const T := MapData.T
const GroundLayer := preload("res://scripts/world/ground_layer.gd")
const FarmLayer := preload("res://scripts/world/farm_layer.gd")
const Pests := preload("res://scripts/world/pests.gd")
const Decor := preload("res://scripts/objects/decor.gd")
const HintArrow := preload("res://scripts/world/hint_arrow.gd")

## Where NPCs stand: id -> tile (x, y) of their feet.
const NPC_SPOTS := {
	&"grandma": Vector2(7, 11), &"mother": Vector2(17, 11), &"father": Vector2(9, 11),
	&"trader": Vector2(28, 24), &"mekhum": Vector2(26, 16), &"vannak": Vector2(35, 23),
}
const FENCE_LINE_Y := 31

var tiles: PackedByteArray
var ground: Node2D
var farm_layer: Node2D
var entities: Node2D
var pests: Node2D
var player: Player
var spots: Dictionary[StringName, BuildSpot] = {}
var npcs: Dictionary[StringName, Npc] = {}
var dog: Node2D
var night_tint: CanvasModulate
var _barrier: StaticBody2D
var _hint_cooldown := 0.0
var _snake_cooldown := 0.0


func _ready() -> void:
	tiles = MapData.paint()
	_register_soil()
	ground = GroundLayer.new()
	ground.tiles = tiles
	add_child(ground)
	var water := GroundLayer.new()
	water.tiles = tiles
	water.animated = true
	add_child(water)
	farm_layer = FarmLayer.new()
	add_child(farm_layer)
	_build_collision()
	entities = Node2D.new()
	entities.y_sort_enabled = true
	add_child(entities)
	_place_objects()
	player = Player.new()
	player.position = Progress.player_pos if Progress.player_pos != Vector2.ZERO else home_position()
	entities.add_child(player)
	pests = Pests.new()
	pests.world = self
	add_child(pests)
	var hint := HintArrow.new()
	hint.world = self
	hint.z_index = 20
	add_child(hint)
	night_tint = CanvasModulate.new()
	add_child(night_tint)
	_build_barrier()
	var rain_layer := CanvasLayer.new()
	rain_layer.layer = 5
	rain_layer.add_child(preload("res://scripts/world/rain.gd").new())
	add_child(rain_layer)
	Story.objectives_changed.connect(refresh_cast)
	refresh_cast()
	_update_tint()


func home_position() -> Vector2:
	return MapData.cell_bottom(11, 11)


func tile_at(cell: Vector2i) -> int:
	if cell.x < 0 or cell.y < 0 or cell.x >= MapData.W or cell.y >= MapData.H:
		return T.FOREST
	return tiles[cell.y * MapData.W + cell.x]


func _register_soil() -> void:
	FarmState.soil.clear()
	for y in MapData.H:
		for x in MapData.W:
			match tiles[y * MapData.W + x]:
				T.GARDEN: FarmState.soil[Vector2i(x, y)] = FarmState.Soil.GARDEN
				T.PADDY: FarmState.soil[Vector2i(x, y)] = FarmState.Soil.PADDY


## One static body; solid tiles merged into horizontal runs to keep shape count low.
func _build_collision() -> void:
	var body := StaticBody2D.new()
	body.collision_layer = Interactable.LAYER_SOLID
	add_child(body)
	var s := MapData.TILE
	for y in MapData.H:
		var x := 0
		while x < MapData.W:
			if tiles[y * MapData.W + x] in MapData.SOLID:
				var start := x
				while x < MapData.W and tiles[y * MapData.W + x] in MapData.SOLID:
					x += 1
				var cs := CollisionShape2D.new()
				var r := RectangleShape2D.new()
				r.size = Vector2((x - start) * s, s)
				cs.shape = r
				cs.position = Vector2(start * s + r.size.x / 2.0, y * s + s / 2.0)
				body.add_child(cs)
			else:
				x += 1


func _build_barrier() -> void:
	_barrier = StaticBody2D.new()
	_barrier.collision_layer = Interactable.LAYER_SOLID
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(4, 2 * MapData.TILE)
	cs.shape = r
	cs.position = Vector2(40 * MapData.TILE, 19 * MapData.TILE)
	_barrier.add_child(cs)
	add_child(_barrier)


func _place_objects() -> void:
	for n in MapData.NODES:
		var r := ResourceNode.new()
		r.setup(StringName(n[0]), Vector2i(n[1], n[2]))
		entities.add_child(r)
	for d in MapData.DECOR:
		var o := Decor.new()
		o.setup(StringName(d[0]), MapData.cell_bottom(d[1], d[2]))
		entities.add_child(o)
	var stall := Decor.new()
	stall.setup(&"stall", MapData.cell_bottom(31, 23))
	entities.add_child(stall)
	_add_spot(&"house", [&"house_1", &"house_2", &"house_3"], MapData.cell_bottom(9.5, 9), Vector2(64, 56), Vector2(60, 12))
	_add_spot(&"granary", [&"granary"], MapData.cell_bottom(14, 9), Vector2(26, 30), Vector2(22, 8))
	_add_spot(&"campfire", [&"campfire"], MapData.cell_bottom(13, 11), Vector2(16, 12))
	_add_spot(&"field_hut", [&"field_hut"], MapData.cell_bottom(18.5, 24), Vector2(28, 28), Vector2(22, 6))
	_add_spot(&"scarecrow", [&"scarecrow"], MapData.cell_bottom(10, 20), Vector2(16, 24))
	for i in 3:
		_add_spot(StringName("fence_%d" % i), [&"fence"], MapData.cell_bottom(5 + i * 4, FENCE_LINE_Y), Vector2(46, 12))
	for id in NPC_SPOTS:
		var npc := Npc.new()
		npc.setup(id, MapData.cell_bottom(NPC_SPOTS[id].x, NPC_SPOTS[id].y), 26.0)
		npcs[id] = npc
		entities.add_child(npc)
	_add_prop(&"coop", MapData.cell_bottom(4, 13))
	_add_prop(&"water_jar", MapData.cell_bottom(6.5, 10))
	_add_prop(&"tax_table", MapData.cell_bottom(24, 15))
	dog = Node2D.new()
	dog.position = MapData.cell_bottom(13, 13)
	dog.draw.connect(func() -> void: Px.dog(dog, 0))
	entities.add_child(dog)


func _add_spot(id: StringName, chain: Array[StringName], at: Vector2, size: Vector2, solid := Vector2.ZERO) -> void:
	var s := BuildSpot.new()
	s.setup(id, chain, at, size, solid)
	spots[id] = s
	entities.add_child(s)


func _add_prop(kind: StringName, at: Vector2) -> void:
	var p := Prop.new()
	p.setup(kind, at)
	entities.add_child(p)


## Who is in the village depends on the chapter.
func refresh_cast() -> void:
	var c := Story.chapter
	_set_present(&"father", c != Story.Chapter.LONG_ROAD)
	_set_present(&"mekhum", Story.is_tax_day() or Progress.has_flag(&"mekhum_here"))
	_set_present(&"vannak", c >= Story.Chapter.LONG_ROAD and not Progress.has_flag(&"vannak_left"))
	if c == Story.Chapter.PROLOGUE:
		npcs[&"father"].position = MapData.cell_bottom(12, 20)
	else:
		npcs[&"father"].position = MapData.cell_bottom(NPC_SPOTS[&"father"].x, NPC_SPOTS[&"father"].y)
	if Progress.has_flag(&"mekhum_here"):
		npcs[&"mekhum"].position = MapData.cell_bottom(13, 12)
	else:
		npcs[&"mekhum"].position = MapData.cell_bottom(NPC_SPOTS[&"mekhum"].x, NPC_SPOTS[&"mekhum"].y)
	dog.visible = Progress.has_flag(&"has_dog")
	_barrier.process_mode = Node.PROCESS_MODE_INHERIT if Story.is_child() else Node.PROCESS_MODE_DISABLED


func _set_present(id: StringName, on: bool) -> void:
	var n: Npc = npcs[id]
	n.visible = on
	n.set_deferred("monitorable", on)
	n.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


func defence_score() -> int:
	var d := 0
	for id in spots:
		d += spots[id].defence()
	if Progress.has_flag(&"has_dog"):
		d += 2
	return d


## A built fence the boar at `pos` is about to cross, or null.
func fence_at(pos: Vector2) -> BuildSpot:
	var line_y := (FENCE_LINE_Y + 1) * MapData.TILE
	if pos.y < line_y or pos.y > line_y + 6:
		return null
	for id in spots:
		var s := spots[id]
		if String(id).begins_with("fence") and s.is_built() and absf(s.position.x - pos.x) < s.size.x / 2.0 + 4:
			return s
	return null


func damage_fence(s: BuildSpot) -> void:
	var dur := Progress.durability(s.spot_id) - 1
	Progress.set_level(s.spot_id, 1 if dur > 0 else 0, maxi(dur, 0))
	if dur <= 0:
		Game.current.toast(tr("MSG_FENCE_BROKEN"))


func wear_fences() -> void:
	for id in spots:
		if String(id).begins_with("fence") and spots[id].is_built():
			damage_fence(spots[id])


func dog_chase(to: Vector2) -> void:
	var home := dog.position
	var t := create_tween()
	t.tween_property(dog, "position", to, 0.6)
	t.tween_property(dog, "position", home, 1.2)


func _process(delta: float) -> void:
	_update_tint()
	_update_cursor()
	_hint_cooldown -= delta
	_snake_cooldown -= delta
	var cell := Vector2i(player.global_position / MapData.TILE)
	if cell.x >= MapData.JUNGLE_X and not Progress.has_flag(&"entered_jungle"):
		Progress.set_flag(&"entered_jungle")
		Game.current.toast(tr("MSG_ENTERED_JUNGLE"))
	if Story.is_child() and _hint_cooldown <= 0.0 and player.global_position.distance_to(Vector2(40 * MapData.TILE, 19 * MapData.TILE)) < 24:
		_hint_cooldown = 4.0
		Game.current.toast(tr("MSG_JUNGLE_TOO_YOUNG"))
	# Snakes hide in tall grass: walking through it is a small risk.
	if tile_at(cell) == T.TALL_GRASS and player.velocity != Vector2.ZERO and _snake_cooldown <= 0.0:
		_snake_cooldown = 1.0
		if randf() < 0.04:
			Survival.damage(15.0)
			Game.current.toast(tr("MSG_SNAKE"))
			Game.current.sfx(&"hurt")


func _update_cursor() -> void:
	var cell := player.target_cell()
	var show := FarmState.soil_at(cell) != FarmState.Soil.NONE and player.closest_interactable() == null
	farm_layer.set_cursor(cell if show else Vector2i(-1, -1), show and Game.current.tile_action_key(cell) != "")


## Day/night colour: dawn → day → dusk → night.
func _update_tint() -> void:
	var h := GameClock.minutes / 60.0
	var keys := [[5.0, Color(0.55, 0.5, 0.7)], [7.0, Color(1, 0.95, 0.9)], [9.0, Color.WHITE],
		[16.5, Color.WHITE], [18.5, Color(1, 0.8, 0.65)], [20.0, Color(0.38, 0.42, 0.62)], [26.0, Color(0.3, 0.33, 0.52)]]
	var c: Color = keys[0][1]
	for i in keys.size() - 1:
		if h >= keys[i][0] and h < keys[i + 1][0]:
			c = keys[i][1].lerp(keys[i + 1][1], (h - keys[i][0]) / (keys[i + 1][0] - keys[i][0]))
	if h >= 26.0:
		c = keys[-1][1]
	if Weather.raining():
		c *= Color(0.78, 0.82, 0.92)
	night_tint.color = c
	player.lantern.energy = clampf((h - 18.5) / 1.5, 0.0, 1.0) * 0.9
