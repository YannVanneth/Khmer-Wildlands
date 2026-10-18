class_name World
extends Node2D
## Builds the district map from MapData and places every object in it.
## The scene only displays and interacts with state kept in the autoloads.

const T := MapData.T
const GroundLayer := preload("res://scripts/world/ground_layer.gd")
const GroundDetail := preload("res://scripts/world/ground_detail.gd")
const WetGround := preload("res://scripts/world/wet_ground.gd")
const FarmLayer := preload("res://scripts/world/farm_layer.gd")
const Pests := preload("res://scripts/world/pests.gd")
const Decor := preload("res://scripts/objects/decor.gd")
const HintArrow := preload("res://scripts/world/hint_arrow.gd")

const CHUNK := 16   # the ground is drawn in 16x16-tile chunks so off-screen parts are culled

var L: Script = MapData.layout()   # the region's layout (village or province)
var tiles: PackedByteArray
var ground: Node2D
var farm_layer: Node2D
var entities: Node2D
var pests: Node2D
var alms: Node2D
var challenges: Node
var player: Player
var spots: Dictionary[StringName, BuildSpot] = {}
var npcs: Dictionary[StringName, Npc] = {}
var villagers: Array[Npc] = []          # ambient villagers going about their day
var dogs: Array[VillageDog] = []
var dog: FamilyDog
var atmosphere: Atmosphere
var wildlife: Wildlife
var fishing: Fishing
var festival: Festival
var jungle: Jungle
var wet_ground: Node2D
var chol_chhoung: CholChhoung
var peddler_goods: Node2D
var _barriers: Array[StaticBody2D] = []
var _terrain: StaticBody2D   # the solid tiles (rebuilt when the lake rises or falls)
var nav := AStarGrid2D.new()   # walking grid for villagers (they keep to the roads)
var _hint_cooldown := 0.0
var _cull_t := 0.0
var _snake_cooldown := 0.0


func _ready() -> void:
	tiles = MapData.paint()
	register_soil()
	ground = Node2D.new()
	add_child(ground)
	for animated in [false, true]:
		for cy in range(0, MapData.H, CHUNK):
			for cx in range(0, MapData.W, CHUNK):
				var layer := GroundLayer.new()
				layer.tiles = tiles
				layer.animated = animated
				layer.area = Rect2i(cx, cy, mini(CHUNK, MapData.W - cx), mini(CHUNK, MapData.H - cy))
				layer.material = Atmosphere.water_material() if animated else Atmosphere.season_material()
				ground.add_child(layer)
	for cy in range(0, MapData.H, CHUNK):   # grass clumps, flowers and pebbles over the tiles
		for cx in range(0, MapData.W, CHUNK):
			var detail := GroundDetail.new()
			detail.tiles = tiles
			detail.area = Rect2i(cx, cy, mini(CHUNK, MapData.W - cx), mini(CHUNK, MapData.H - cy))
			ground.add_child(detail)
	wet_ground = WetGround.new()   # puddles and footprints after rain, on the ground
	wet_ground.world = self
	ground.add_child(wet_ground)
	farm_layer = FarmLayer.new()
	add_child(farm_layer)
	wildlife = Wildlife.new()   # under the villagers in draw order (its flying things draw above)
	wildlife.world = self
	add_child(wildlife)
	_build_collision()
	entities = Node2D.new()
	entities.y_sort_enabled = true
	add_child(entities)
	_place_objects()
	jungle = Jungle.new()   # its plants join the entities placed above
	jungle.world = self
	add_child(jungle)
	_build_nav()
	festival = Festival.new()   # flags above the villagers (z), lanterns in the glow layer
	festival.world = self
	festival.z_index = 5
	add_child(festival)
	chol_chhoung = CholChhoung.new()
	chol_chhoung.world = self
	chol_chhoung.z_index = 6
	add_child(chol_chhoung)
	player = Player.new()
	player.position = Progress.player_pos if Progress.player_pos != Vector2.ZERO else home_position()
	entities.add_child(player)
	fishing = Fishing.new()
	fishing.world = self
	fishing.z_index = 5
	add_child(fishing)
	pests = Pests.new()
	pests.world = self
	add_child(pests)
	alms = preload("res://scripts/world/alms_round.gd").new()
	alms.world = self
	add_child(alms)
	challenges = preload("res://scripts/world/challenges.gd").new()
	challenges.world = self
	add_child(challenges)
	var hint := HintArrow.new()
	hint.world = self
	hint.z_index = 20
	add_child(hint)
	for at in L.BARRIERS:
		_build_barrier(at)
	atmosphere = Atmosphere.new()
	atmosphere.world = self
	add_child(atmosphere)
	Story.objectives_changed.connect(refresh_cast)
	Weather.changed.connect(_reflood)
	GameClock.hour_changed.connect(func(_h: int) -> void: refresh_cast())   # the peddler comes and goes
	GameClock.day_started.connect(func(_d: int) -> void: refresh_cast())
	refresh_cast()


## The season turned: the lake rises over its banks, or draws back to the dry-season shore.
## Rebuilds what depends on where the water is.
func _reflood() -> void:
	var now := MapData.paint()
	if now == tiles:
		return
	tiles = now
	for layer in ground.get_children():
		if layer is GroundLayer:
			layer.tiles = tiles
			layer._rebuild()
	_build_collision()
	_build_nav()
	atmosphere.refresh_masks()
	for t in Progress.traps.duplicate():   # traps left high and dry on the mud: taken back up
		if tile_at(Vector2i(t.x, t.y)) != T.WATER:
			Progress.traps.erase(t)
			Inventory.add(&"fish_trap")
			for n in entities.get_children():
				if n is Prop and n.kind == &"fish_trap" and n.index == t.x + t.y * 1000:
					n.queue_free()
	var cell := Vector2i((player.global_position / MapData.TILE).floor())
	if tile_at(cell) in MapData.SOLID:   # never left standing in the water
		player.position = find_land(player.position)
		player.reset_physics_interpolation()


## The nearest walkable spot to `at` (searching outwards ring by ring).
func find_land(at: Vector2) -> Vector2:
	var c := Vector2i((at / MapData.TILE).floor())
	for r in range(1, 12):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var q := c + Vector2i(dx, dy)
				if maxi(absi(dx), absi(dy)) == r and not tile_at(q) in MapData.SOLID:
					return MapData.cell_bottom(q.x, q.y)
	return home_position()


func home_position() -> Vector2:
	return MapData.cell_bottom(L.HOME.x, L.HOME.y)


func tile_at(cell: Vector2i) -> int:
	if cell.x < 0 or cell.y < 0 or cell.x >= MapData.W or cell.y >= MapData.H:
		return T.FOREST
	return tiles[cell.y * MapData.W + cell.x]


## The kind of water at `cell` for fishing (&"pond", &"river", &"lake", &"paddy"), or &"".
func water_kind(cell: Vector2i) -> StringName:
	match tile_at(cell):
		T.WATER:
			for w in L.WATERS:
				if Rect2i(w[1], w[2], w[3], w[4]).has_point(cell):
					return w[0]
			return &"river"
		T.PADDY:
			return &"paddy" if Weather.is_wet() else &""
	return &""


## Farmable soil: the garden, the family paddy and any fields they have bought.
func register_soil() -> void:
	FarmState.soil.clear()
	for y in MapData.H:
		for x in MapData.W:
			var cell := Vector2i(x, y)
			match tiles[y * MapData.W + x]:
				T.GARDEN: FarmState.soil[cell] = FarmState.Soil.GARDEN
				T.PADDY:
					var f := MapData.field_at(cell)
					if f.is_empty() or Progress.has_flag(f[0]):
						FarmState.soil[cell] = FarmState.Soil.PADDY


## One static body; solid tiles merged into horizontal runs to keep shape count low.
func _build_collision() -> void:
	if _terrain:
		_terrain.queue_free()
	var body := StaticBody2D.new()
	body.collision_layer = Interactable.LAYER_SOLID
	add_child(body)
	_terrain = body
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


## An invisible bar at the west end of a bridge: children don't cross the river alone.
func _build_barrier(at: Vector2) -> void:
	var b := StaticBody2D.new()
	b.collision_layer = Interactable.LAYER_SOLID
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(4, 2 * MapData.TILE)
	cs.shape = r
	cs.position = at * MapData.TILE
	b.add_child(cs)
	add_child(b)
	_barriers.append(b)


func _place_objects() -> void:
	for n in L.NODES:
		var r := ResourceNode.new()
		r.setup(StringName(n[0]), Vector2i(n[1], n[2]))
		entities.add_child(r)
	for d in L.DECOR:
		var o := Decor.new()
		o.setup(StringName(d[0]), MapData.cell_bottom(d[1], d[2]))
		entities.add_child(o)
	var stall := Decor.new()
	stall.setup(&"stall", MapData.cell_bottom(L.STALL.x, L.STALL.y))
	entities.add_child(stall)
	stall.visible = L.STALL.x >= 0
	for f in L.FENCES:   # bamboo fences, one sprite per cell
		if f[0] == "h":
			for x in range(f[1], f[2] + 1):
				_add_decor(&"fence_h", MapData.cell_bottom(x, f[3]))
		else:
			for y in range(f[2], f[3] + 1):
				_add_decor(&"fence_v", MapData.cell_bottom(f[1], y))
	for s in L.SPOTS:
		var chain: Array[StringName] = []
		chain.assign(s[1])
		_add_spot(s[0], chain, MapData.cell_bottom(s[2], s[3]), s[4], s[5])
	for id in L.NPC_SPOTS:
		var npc := Npc.new()
		npc.setup(id, MapData.cell_bottom(L.NPC_SPOTS[id].x, L.NPC_SPOTS[id].y), 26.0)
		npcs[id] = npc
		entities.add_child(npc)
	if L.NPC_SPOTS.has(&"heng"):   # the peddler's baskets beside him
		peddler_goods = Decor.new()
		peddler_goods.setup(&"peddler_goods", MapData.cell_bottom(L.NPC_SPOTS[&"heng"].x + 1.6, L.NPC_SPOTS[&"heng"].y))
		entities.add_child(peddler_goods)
	for p in L.PROPS:
		_add_prop(StringName(p[0]), MapData.cell_bottom(p[1], p[2]))
	for t in Progress.traps:
		add_trap(Vector2i(t.x, t.y))
	for pg in L.PAGES:
		if not Progress.has_flag(StringName("page_%d" % pg[0])):
			var page := Prop.new()
			page.index = pg[0]
			page.setup(&"lost_page", MapData.cell_bottom(pg[1], pg[2]))
			entities.add_child(page)
	for i in L.YARD.size():
		var spot := Prop.new()
		spot.index = i
		spot.setup(&"yard_spot", MapData.cell_bottom(L.YARD[i].x, L.YARD[i].y))
		entities.add_child(spot)
	for c in L.CART_STOPS:
		var cart := Prop.new()
		cart.field = [c[0]]
		cart.setup(&"cart_stop", MapData.cell_bottom(c[1], c[2]))
		entities.add_child(cart)
	for f in L.FIELDS:
		var sign := Prop.new()
		sign.field = f
		sign.setup(&"land_sign", MapData.cell_bottom(f[6], f[7]))
		entities.add_child(sign)
	for v in L.VILLAGERS:
		var npc := Npc.new()
		npc.setup(StringName(v[0]), MapData.cell_bottom(v[1], v[2]), 26.0)
		npc.ambient = true
		npc.set_wander(v[3])
		npc.routine = L.ROUTINES.get(npc.npc_id, [])
		villagers.append(npc)
		entities.add_child(npc)
	for d in L.DOGS:
		var vd := VillageDog.new()
		vd.setup(d[0], MapData.cell_bottom(d[1], d[2]))
		dogs.append(vd)
		entities.add_child(vd)
	for i in L.CHICKENS.size():
		var c: Array = L.CHICKENS[i]
		var ch := preload("res://scripts/objects/chicken.gd").new()
		ch.setup(MapData.cell_bottom(c[0], c[1]), i % 3 != 0)
		entities.add_child(ch)
	dog = FamilyDog.new()
	dog.world = self
	dog.position = MapData.cell_bottom(L.HOME.x + 2, L.HOME.y + 2)
	entities.add_child(dog)


## Tiles villagers can walk on: not water/forest, not under a house, stall, tree or fence.
## Roads and yards are cheaper, so people follow the paths like real villagers do.
func _build_nav() -> void:
	nav.region = Rect2i(0, 0, MapData.W, MapData.H)
	nav.cell_size = Vector2(MapData.TILE, MapData.TILE)
	nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	nav.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	nav.update()
	for y in MapData.H:
		for x in MapData.W:
			var t := tile_at(Vector2i(x, y))
			if t in MapData.SOLID:
				nav.set_point_solid(Vector2i(x, y))
			elif not t in [T.PATH, T.SAND, T.BRIDGE, T.PAVING]:
				nav.set_point_weight_scale(Vector2i(x, y), 2.5)
	for n in entities.get_children():
		if n is Npc or n is BuildSpot:   # people move; build spots change when built
			continue
		for body in n.get_children():
			if not body is StaticBody2D:
				continue
			for cs in body.get_children():
				if cs is CollisionShape2D and cs.shape is RectangleShape2D:
					var size: Vector2 = cs.shape.size
					var r := Rect2(cs.global_position - size / 2.0, size)
					var a := Vector2i((r.position / MapData.TILE).floor())
					var b := Vector2i(((r.end - Vector2.ONE) / MapData.TILE).floor())
					for cy in range(a.y, b.y + 1):
						for cx in range(a.x, b.x + 1):
							if nav.is_in_boundsv(Vector2i(cx, cy)):
								nav.set_point_solid(Vector2i(cx, cy))


## The nearest walkable cell to `c` (for goals that sit on a stall or a house step).
func free_cell(c: Vector2i) -> Vector2i:
	c = c.clamp(Vector2i.ZERO, Vector2i(MapData.W - 1, MapData.H - 1))
	if not nav.is_point_solid(c):
		return c
	for r in range(1, 6):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var n := c + Vector2i(dx, dy)
				if maxi(absi(dx), absi(dy)) == r and nav.is_in_boundsv(n) and not nav.is_point_solid(n):
					return n
	return c


## Feet positions along the roads from `from` to `to`.
func find_path(from: Vector2, to: Vector2) -> PackedVector2Array:
	var a := free_cell(Vector2i((from / MapData.TILE).floor()))
	var b := free_cell(Vector2i((to / MapData.TILE).floor()))
	var pts := PackedVector2Array()
	for c in nav.get_id_path(a, b, true):
		pts.append(MapData.cell_center(c) + Vector2(0, 4))
	if not pts.is_empty():
		pts.remove_at(0)   # already standing there
	return pts


## Where a villager stands for a routine entry at tile (x, y).
func spot_for(x: float, y: float) -> Vector2:
	var c := free_cell(Vector2i(floori(x), floori(y)))
	return MapData.cell_center(c) + Vector2(0, 4)


## A fish trap (lop) in the water at `cell` (its entry lives in Progress.traps).
func add_trap(cell: Vector2i) -> Prop:
	var p := Prop.new()
	p.index = cell.x + cell.y * 1000
	p.setup(&"fish_trap", MapData.cell_bottom(cell.x, cell.y))
	entities.add_child(p)
	return p


func _add_decor(kind: StringName, at: Vector2) -> void:
	var o := Decor.new()
	o.setup(kind, at)
	entities.add_child(o)


func _add_spot(id: StringName, chain: Array[StringName], at: Vector2, size: Vector2, solid := Vector2.ZERO) -> void:
	var s := BuildSpot.new()
	s.setup(id, chain, at, size, solid)
	spots[id] = s
	entities.add_child(s)


func _add_prop(kind: StringName, at: Vector2) -> void:
	var p := Prop.new()
	p.setup(kind, at)
	entities.add_child(p)


## Today's routines for the villagers: their usual day, or the festival's.
func apply_routines() -> void:
	for i in villagers.size():
		var v := villagers[i]
		var normal: Array = L.ROUTINES.get(v.npc_id, [])
		var fest: Array = festival.routine_for(i, normal) if festival else []
		v.routine = fest if not fest.is_empty() else normal
		v.restart_routine()


## Who is in the village depends on the chapter.
func refresh_cast() -> void:
	var c := Story.chapter
	_set_present(&"father", c != Story.Chapter.LONG_ROAD)
	_set_present(&"mekhum", Story.is_tax_day() or Progress.has_flag(&"mekhum_here"))
	_set_present(&"vannak", c >= Story.Chapter.LONG_ROAD and not Progress.has_flag(&"vannak_left"))
	_set_present(&"heng", Village.peddler_here())
	for n in entities.get_children():
		if n is Prop and n.kind == &"family_buffalo":
			n.visible = n.buffalo_home()
			n.set_deferred("monitorable", n.visible)
	if peddler_goods:
		peddler_goods.visible = Village.peddler_here()
	if c == Story.Chapter.PROLOGUE and not MapData.in_province():
		_move_npc(&"father", MapData.cell_bottom(12, 20))
	else:
		_move_npc(&"father", _spot(&"father"))
	if Progress.has_flag(&"mekhum_here") and not MapData.in_province():
		_move_npc(&"mekhum", MapData.cell_bottom(13, 12))
	elif npcs.has(&"mekhum"):
		_move_npc(&"mekhum", _spot(&"mekhum"))
	dog.visible = Progress.has_flag(&"has_dog")
	for b in _barriers:
		b.process_mode = Node.PROCESS_MODE_INHERIT if Story.is_child() else Node.PROCESS_MODE_DISABLED


func _spot(id: StringName) -> Vector2:
	return MapData.cell_bottom(L.NPC_SPOTS[id].x, L.NPC_SPOTS[id].y)


## Moves a villager only when their story spot changes, so wandering isn't reset.
func _move_npc(id: StringName, at: Vector2) -> void:
	if npcs.has(id) and npcs[id].home != at:
		npcs[id].place(at)


func _set_present(id: StringName, on: bool) -> void:
	if not npcs.has(id):   # this NPC lives in the other region
		return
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
	var line_y := (int(L.FENCE_LINE_Y) + 1) * MapData.TILE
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
		Story.message.emit(tr("MSG_FENCE_BROKEN"))


func wear_fences() -> void:
	for id in spots:
		if String(id).begins_with("fence") and spots[id].is_built():
			damage_fence(spots[id])


func dog_chase(to: Vector2) -> void:
	var home := dog.position
	dog.chasing = true
	var t := create_tween()
	t.tween_property(dog, "position", to, 0.6)
	t.tween_property(dog, "position", home, 1.2)
	t.tween_callback(func() -> void: dog.chasing = false)


func _process(delta: float) -> void:
	_cull_t -= delta
	if _cull_t <= 0.0:
		_cull_t = 0.25
		_cull_processing()
	_update_cursor()
	_hint_cooldown -= delta
	_snake_cooldown -= delta
	var cell := Vector2i(player.global_position / MapData.TILE)
	Music.set_wild(jungle.area.has_point(cell))
	if tile_at(cell) == T.JUNGLE and not Progress.has_flag(&"entered_jungle"):
		Progress.set_flag(&"entered_jungle")
		Game.current.toast(tr("MSG_ENTERED_JUNGLE"))
	_discover(cell)
	if Story.is_child() and _hint_cooldown <= 0.0:
		for at in L.BARRIERS:
			if player.global_position.distance_to(at * MapData.TILE) < 24:
				_hint_cooldown = 4.0
				Game.current.toast(tr("MSG_JUNGLE_TOO_YOUNG"))
	# Snakes hide in tall grass: walking through it is a small risk.
	if tile_at(cell) == T.TALL_GRASS and player.velocity != Vector2.ZERO and _snake_cooldown <= 0.0:
		_snake_cooldown = 1.0
		if randf() < 0.04:
			Survival.damage(15.0, false)
			Game.current.toast(tr("MSG_SNAKE"))
			Game.current.sfx(&"hurt")


## Scenery that only animates or fades processes while it is near the camera: hundreds of
## trees, ferns and props would otherwise each run every frame (it adds up on a phone).
func _cull_processing() -> void:
	var view := Atmosphere.view_rect(self).grow(64)
	for n in entities.get_children():
		if n.has_method(&"wants_process"):
			var on: bool = n.wants_process() and view.has_point(n.position)
			if n.is_processing() != on:
				n.set_process(on)


## The first visit to a named place shows its name.
func _discover(cell: Vector2i) -> void:
	for a in L.AREAS:
		if Rect2i(a[1], a[2], a[3], a[4]).has_point(cell):
			var flag := StringName("seen_" + String(a[0]))
			if not Progress.has_flag(flag):
				Progress.set_flag(flag)
				if not a[0] in [&"village", &"farm", &"jungle"]:   # (the jungle has its own message)
					Game.current.toast(tr("MSG_DISCOVERED") % tr("AREA_" + String(a[0]).to_upper()))
			return


func _update_cursor() -> void:
	var cell := player.target_cell()
	var show := FarmState.soil_at(cell) != FarmState.Soil.NONE and player.closest_interactable() == null
	farm_layer.set_cursor(cell if show else Vector2i(-1, -1), show and Game.current.tile_action_key(cell) != "")
