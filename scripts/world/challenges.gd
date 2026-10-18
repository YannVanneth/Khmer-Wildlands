class_name Challenges
extends Node
## Everyday troubles that get in the way of Dara's tasks, the way village life does:
## hens escaping the coop, jungle monkeys snatching food, a stray buffalo blocking
## the road, muddy roads in the rain, the dry-season midday heat, and leeches in
## the flooded paddy. All gentle — nothing here can end the game.

const HEN_CHANCE := 0.25
const BUFFALO_CHANCE := 0.2
const MONKEY_EVERY := Vector2(35.0, 80.0)   # real seconds between monkey attempts in the jungle

static var enabled := true   # the smoke test turns random troubles off

var world: Node
var _monkey_t := 30.0
var _mud_day := -1
var _leech_t := 0.0
var _heat_day := -1


func _ready() -> void:
	GameClock.day_started.connect(_on_day_started)
	GameClock.hour_changed.connect(_on_hour)
	_respawn_loose_hens.call_deferred()


func _on_day_started(day: int) -> void:
	if day > 1 and Weather.roll(day - 1)[1]:   # last night's storm brought branches down everywhere
		for id in Progress.depleted.keys():
			if String(id).begins_with("branch"):
				Progress.depleted.erase(id)
		for n in world.entities.get_children():
			if n is ResourceNode:
				n.refresh.call_deferred()
		Story.message.emit(tr("MSG_STORM_BRANCHES"))
	if not enabled:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = day * 131 + 7
	if Story.chapter >= Story.Chapter.LONG_ROAD and day >= 3 and Progress.count(&"hens_loose") == 0 \
			and rng.randf() < HEN_CHANCE:
		Progress.counters[&"hens_loose"] = 2
		Story.message.emit(tr("MSG_HENS_ESCAPED"))
	for hen in get_tree().get_nodes_in_group(&"loose_hens"):   # overnight they wander back near the yard
		hen.setup_position(MapData.layout().HEN_SPOTS.pick_random())
	_respawn_loose_hens.call_deferred()
	if Story.chapter >= Story.Chapter.LONG_ROAD and rng.randf() < BUFFALO_CHANCE \
			and get_tree().get_nodes_in_group(&"stray_buffalo").is_empty():
		var b := StrayBuffalo.new()
		var road: Array = MapData.layout().BUFFALO_ROAD
		b.setup(MapData.cell_bottom(rng.randi_range(road[0], road[1]), road[2]))
		b.add_to_group(&"stray_buffalo")
		world.entities.add_child.call_deferred(b)


func _on_hour(h: int) -> void:
	if enabled and h == 11 and not Weather.is_wet() and not Weather.raining() and _heat_day != GameClock.day:
		_heat_day = GameClock.day
		Game.current.toast(tr("MSG_MIDDAY_HEAT"))


## Extra energy drain while working in the dry-season midday sun (called each game minute).
static func heat_drain() -> float:
	var h := GameClock.hour()
	return 0.03 if enabled and not Weather.is_wet() and not Weather.raining() and h >= 11 and h < 15 else 0.0


func _respawn_loose_hens() -> void:
	var have := get_tree().get_nodes_in_group(&"loose_hens").size()
	var spots: Array = MapData.layout().HEN_SPOTS
	for i in range(have, Progress.count(&"hens_loose")):
		var hen := LooseHen.new()
		hen.setup(MapData.cell_bottom(spots[i % spots.size()].x, spots[i % spots.size()].y))
		hen.add_to_group(&"loose_hens")
		world.entities.add_child(hen)


func hen_caught(hen: Node) -> void:
	Progress.counters[&"hens_loose"] = maxi(Progress.count(&"hens_loose") - 1, 0)
	Progress.add_count(&"hens_caught")
	hen.remove_from_group(&"loose_hens")
	Fx.burst(world.entities, hen.global_position, [Color("f1e7d2"), Color("d9ccb1")], 6, 30.0, 20.0, 0.5)
	hen.queue_free()
	Game.current.sfx(&"cluck")
	Game.current.toast(tr("MSG_HEN_CAUGHT") if Progress.count(&"hens_loose") > 0 else tr("MSG_HENS_ALL_BACK"))


func buffalo_cleared() -> void:
	if Progress.count(&"buffalo_help_day") != GameClock.day:
		Progress.counters[&"buffalo_help_day"] = GameClock.day
		Progress.add_reputation(1)
	for v in world.villagers:
		if v.npc_id == &"sok" and v.visible:
			v.bubble(tr("BUBBLE_THANKS"))


func _process(delta: float) -> void:
	if not enabled or world == null or Game.current == null or Game.current.is_busy():
		return
	var player: Node2D = world.player
	var cell := Vector2i(player.global_position / MapData.TILE)
	var tile: int = world.tile_at(cell)
	var moving: bool = player.velocity.length() > 1.0
	# monkeys in the jungle
	if tile == MapData.T.JUNGLE:
		_monkey_t -= delta
		if _monkey_t <= 0.0:
			_monkey_t = randf_range(MONKEY_EVERY.x, MONKEY_EVERY.y)
			if _carries_food() and get_tree().get_nodes_in_group(&"monkeys").is_empty() and randf() < 0.6:
				var m := Monkey.new()
				var side := Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized()
				m.setup(player.global_position + side * 90.0)
				m.add_to_group(&"monkeys")
				world.entities.add_child(m)
	# mud: rainy roads are slow and slippery
	if Weather.raining() and tile in [MapData.T.PATH, MapData.T.SAND, MapData.T.GARDEN] and moving:
		if _mud_day != GameClock.day:
			_mud_day = GameClock.day
			Game.current.toast(tr("MSG_MUDDY"))
	# leeches in the flooded paddy
	if tile == MapData.T.PADDY and Weather.is_wet() and moving:
		_leech_t -= delta
		if _leech_t <= 0.0:
			_leech_t = 1.0
			if randf() < 0.05:
				Survival.damage(4.0, false)
				Game.current.toast(tr("MSG_LEECH"))
				Game.current.sfx(&"hurt", -6.0)


## How much the ground slows Dara right now (1 = normal).
func ground_speed() -> float:
	if not enabled or world == null:
		return 1.0
	var tile: int = world.tile_at(Vector2i(world.player.global_position / MapData.TILE))
	if Weather.raining() and tile in [MapData.T.PATH, MapData.T.SAND, MapData.T.GARDEN]:
		return 0.75
	if tile == MapData.T.PADDY:
		return 0.8   # wading through the paddy
	return 1.0


func _carries_food() -> bool:
	for id: StringName in Inventory.items:
		var it := Db.item(id)
		if it and it.is_edible():
			return true
	return false
