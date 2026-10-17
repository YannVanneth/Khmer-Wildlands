class_name Jungle
extends Node2D
## The deep jungle across the river: forest giants on buttress roots, ferns, wild ginger and
## taro, mossy fallen logs and leaf litter, scattered the same way in every game (from a
## hash of the tile). Under the canopy the floor lies in dappled shade with flecks of sun
## that sway in the wind; by day slanting shafts of sunlight with motes drifting in them
## fall through the gaps, and now and then a great hornbill whooshes over.
## The plants go into `world.entities` (y-sorted with everyone else); the floor clutter
## and the shade draw on the ground, the light shafts and the hornbill above it all.

const T := MapData.T
const Decor := preload("res://scripts/objects/decor.gd")
const FLOOR_FRAMES := 6
const HORNBILL_EVERY := Vector2(35.0, 80.0)   # seconds between hornbills over the jungle

var world: World
var area := Rect2i()                 # the tiles the jungle covers (empty: no jungle here)
var shafts: Array[Dictionary] = []   # {pos, len, width, phase}
var hornbill := {}                   # {pos, vel, t} while one is flying over
var _floor: Node2D
var _shade: Node2D
var _air: Node2D
var _floor_items: Array[Vector3] = []   # x, y, frame
var _hornbill_t := 12.0
var _t := 0.0


func _ready() -> void:
	var cells := _cells()
	if cells.is_empty():
		set_process(false)
		return
	_plant(cells)
	_floor = Node2D.new()   # on the ground, under everything that stands
	_floor.draw.connect(_draw_floor)
	world.ground.add_child(_floor)
	_shade = Node2D.new()
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/jungle_shade.gdshader")
	m.set_shader_parameter("noise", Atmosphere._noise(0.02, 33))
	m.set_shader_parameter("mask", _canopy_mask())
	m.set_shader_parameter("map_size", Vector2(MapData.W, MapData.H) * MapData.TILE)
	_shade.material = m
	var rect := Rect2(Vector2(area.position * MapData.TILE), Vector2(area.size * MapData.TILE)).grow(MapData.TILE)
	_shade.draw.connect(func() -> void: _shade.draw_rect(rect, Color.WHITE))
	world.ground.add_child(_shade)
	z_index = 4   # the shafts: above the villagers and the trees
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = add
	_air = Node2D.new()
	_air.z_index = 2   # (on top of the shafts: z 6 in all)
	_air.draw.connect(_draw_air)
	add_child(_air)


## Jungle tiles, and the rectangle around them.
func _cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var lo := Vector2i(MapData.W, MapData.H)
	var hi := Vector2i(-1, -1)
	for y in MapData.H:
		for x in MapData.W:
			if world.tile_at(Vector2i(x, y)) == T.JUNGLE:
				out.append(Vector2i(x, y))
				lo = Vector2i(mini(lo.x, x), mini(lo.y, y))
				hi = Vector2i(maxi(hi.x, x), maxi(hi.y, y))
	if not out.is_empty():
		area = Rect2i(lo, hi - lo + Vector2i.ONE)
	return out


static func _hash(x: int, y: int, salt: int) -> int:
	return posmod((x * 73856093) ^ (y * 19349663) ^ (salt * 83492791), 1000)


## Scatters the plants on free jungle tiles: never on anything already placed (resource
## nodes, pages, props, people) and the big trees and logs well clear of the trails.
func _plant(cells: Array[Vector2i]) -> void:
	var busy := {}
	for n in world.entities.get_children():
		if n is Node2D:
			busy[Vector2i((n.position / MapData.TILE).floor()) - Vector2i(0, 1)] = true
			busy[Vector2i((n.position / MapData.TILE).floor())] = true
	var trees: Array[Vector2i] = []
	for c in cells:
		var h := _hash(c.x, c.y, 1)
		if h < 210 and _clear(c, busy, Rect2i(-1, -3, 3, 4)) and _open(c, 0) and not _trail_under_crown(c):
			var far := true
			for t in trees:
				if absi(t.x - c.x) < 3 and absi(t.y - c.y) < 3:
					far = false
					break
			if far:
				trees.append(c)
				_add(&"jungle_tree", c, Vector2(0.5, 0.85), _hash(c.x, c.y, 11) % 2)
				busy[c] = true
				var front := c + Vector2i(0, 1)   # (reached from the foot of the tree)
				if _hash(c.x, c.y, 13) < 300 and world.tile_at(front) in [T.JUNGLE, T.TALL_GRASS] and not busy.has(front):
					_add_node(&"honey", c)   # wild bees have built a comb in this one
					busy[front] = true
				continue
		if h >= 210 and h < 225 and _clear(c, busy, Rect2i(-1, -1, 3, 3)) and _open(c, 1):
			_add(&"fallen_log", c, Vector2(0.5, 0.8))
			busy[c] = true
			continue
		if h >= 225 and h < 340 and not busy.has(c):
			var k := _hash(c.x, c.y, 12)   # mostly ferns and taro; the red ginger flowers are rarer
			var v := 0 if k < 500 else (2 if k < 820 else 1)
			_add(&"fern", c, Vector2(0.3 + _hash(c.x, c.y, 2) % 40 / 100.0, 0.5 + _hash(c.x, c.y, 3) % 40 / 100.0), v)
			continue
		if h >= 620 and h < 665 and not busy.has(c):   # where mushrooms come up after rain
			_add_node(&"mushroom", c)
			continue
		if h >= 340 and h < 620:
			var off := Vector2(_hash(c.x, c.y, 4) % 12 + 2, _hash(c.x, c.y, 5) % 10 + 4)
			_floor_items.append(Vector3(c.x * MapData.TILE + off.x, c.y * MapData.TILE + off.y, _hash(c.x, c.y, 6) % FLOOR_FRAMES))
		if h >= 930 and _hash(c.x, c.y, 7) < 500:   # a gap in the canopy: sunlight falls in
			shafts.append({"pos": Vector2(c * MapData.TILE) + Vector2(8, 8), "len": 70.0 + _hash(c.x, c.y, 8) % 50,
				"width": 9.0 + _hash(c.x, c.y, 9) % 8, "phase": _hash(c.x, c.y, 10) / 100.0})


## No busy tile in `around` (tiles relative to `c`).
func _clear(c: Vector2i, busy: Dictionary, around: Rect2i) -> bool:
	for dy in range(around.position.y, around.end.y):
		for dx in range(around.position.x, around.end.x):
			if busy.has(c + Vector2i(dx, dy)):
				return false
	return true


## A trail or bridge where this giant's crown would hang (keeps the trails open to the sky).
func _trail_under_crown(c: Vector2i) -> bool:
	for dy in range(-5, 0):
		for dx in range(-1, 2):
			if world.tile_at(c + Vector2i(dx, dy)) in [T.PATH, T.BRIDGE, T.PAVING]:
				return true
	return false


## Only jungle (no trail, water or ruin) within `r` tiles.
func _open(c: Vector2i, r: int) -> bool:
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if not world.tile_at(c + Vector2i(dx, dy)) in [T.JUNGLE, T.TALL_GRASS, T.FOREST]:
				return false
	return true


func _add(kind: StringName, c: Vector2i, at: Vector2, variant := -1) -> void:
	var o := Decor.new()
	o.setup(kind, (Vector2(c) + at) * MapData.TILE)
	if variant >= 0:
		o.variant = variant
	world.entities.add_child(o)


func _add_node(kind: StringName, c: Vector2i) -> void:
	var r := ResourceNode.new()
	r.setup(kind, c)
	world.entities.add_child(r)


## One texel per tile: how much the canopy closes over it.
func _canopy_mask() -> ImageTexture:
	var img := Image.create(MapData.W, MapData.H, false, Image.FORMAT_L8)
	for y in MapData.H:
		for x in MapData.W:
			var v := 0.0
			match world.tile_at(Vector2i(x, y)):
				T.JUNGLE, T.FOREST: v = 1.0
				T.TALL_GRASS: v = 0.6
				T.PATH: v = 0.5
			if not area.grow(1).has_point(Vector2i(x, y)):
				v = 0.0
			img.set_pixel(x, y, Color(v, v, v))
	var soft := img.duplicate() as Image   # the shade thins out over the open ground around
	for y in MapData.H:
		for x in MapData.W:
			if img.get_pixel(x, y).r > 0.0 or world.tile_at(Vector2i(x, y)) == T.WATER:
				continue
			var near := 0.0
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q := Vector2i(x, y) + d
				if q.x >= 0 and q.y >= 0 and q.x < MapData.W and q.y < MapData.H and world.tile_at(q) == T.JUNGLE:
					near = 0.45
			soft.set_pixel(x, y, Color(near, near, near))
	return ImageTexture.create_from_image(soft)


func _process(delta: float) -> void:
	_t += delta
	var dark := DayLight.darkness()
	var sun := (1.0 - dark) * (1.0 - Weather.cloud_cover() * 0.8) * (0.3 if Weather.raining() else 1.0)
	var m: ShaderMaterial = _shade.material
	m.set_shader_parameter("shade", 0.36 * (1.0 - dark * 0.6))
	m.set_shader_parameter("flecks", sun if Settings.effects else 0.0)
	m.set_shader_parameter("wind", Weather.wind())
	var view := Atmosphere.view_rect(self)
	var jungle_rect := Rect2(Vector2(area.position * MapData.TILE), Vector2(area.size * MapData.TILE)).grow(96)
	var here := view.intersects(jungle_rect)
	_shade.visible = here
	_floor.visible = here
	visible = here
	if here and Settings.effects:
		queue_redraw()
	_update_hornbill(delta, view, here and dark < 0.4 and not Weather.stormy())


## Slanting shafts of sunlight through the gaps in the canopy, with motes turning in them.
func _draw() -> void:
	if not Settings.effects:
		return
	var dark := DayLight.darkness()
	var sun := (1.0 - dark) * (1.0 - Weather.cloud_cover()) * (0.0 if Weather.raining() else 1.0)
	if sun < 0.05:
		return
	var view := Atmosphere.view_rect(self).grow(140)
	var slant := Vector2(Px.sun.x * 0.18 + 0.12, 1.0).normalized()   # follows the sun across the day
	var warm := Color(1.0, 0.86, 0.55) if DayLight.hours() < 8.5 or DayLight.hours() > 16.0 else Color(1.0, 0.95, 0.75)
	for s in shafts:
		var foot: Vector2 = s.pos
		if not view.has_point(foot):
			continue
		var top: Vector2 = foot - slant * float(s.len)
		var a := 0.16 * sun * (0.75 + 0.25 * sin(_t * 0.35 + float(s.phase) * 6.0))
		var w: float = s.width
		var side := Vector2(w / 2.0, 0)
		var mid_top := top + side * 0.4
		var mid_foot := foot + Vector2(0, 2)
		# a soft beam: bright down the middle, fading out to the sides and at the top
		_beam([top - side, mid_top, mid_foot, foot - side * 1.6], [Color(warm, 0.0), Color(warm, a * 0.3), Color(warm, a), Color(warm, 0.0)])
		_beam([mid_top, top + side, foot + side * 1.6, mid_foot], [Color(warm, a * 0.3), Color(warm, 0.0), Color(warm, 0.0), Color(warm, a)])
		draw_set_transform(foot + Vector2(0, 1), 0.0, Vector2(1.0, 0.4))   # where it lands
		draw_circle(Vector2.ZERO, w * 0.9, Color(warm, a * 0.6))
		draw_set_transform(Vector2.ZERO)
		for k in 5:   # motes drifting in the light
			var q := fmod(_t * 0.05 + k * 0.21 + float(s.phase), 1.0)
			var p := foot.lerp(top, q) + Vector2(sin(_t * 0.7 + k * 2.0 + float(s.phase)) * w * 0.3, 0)
			draw_rect(Rect2(p.round(), Vector2.ONE), Color(1.0, 0.95, 0.75, a * 2.2 * sin(q * PI)))


func _beam(pts: Array, cols: Array) -> void:
	draw_polygon(PackedVector2Array(pts), PackedColorArray(cols))


## Leaf litter, mushrooms, mossy stones, roots: drawn once, flat on the ground.
func _draw_floor() -> void:
	for it in _floor_items:
		Px.sprite(_floor, "objects/jungle_floor", int(it.z), FLOOR_FRAMES, false, Vector2(it.x, it.y + 6))


# --- the hornbill --------------------------------------------------------------------------

func _update_hornbill(delta: float, view: Rect2, can: bool) -> void:
	if hornbill.is_empty():
		_hornbill_t -= delta
		if _hornbill_t <= 0.0:
			_hornbill_t = randf_range(HORNBILL_EVERY.x, HORNBILL_EVERY.y)
			if can:
				var dir := 1.0 if randf() < 0.5 else -1.0
				var y := randf_range(view.position.y + 30.0, view.end.y - 50.0)
				hornbill = {"pos": Vector2(view.position.x - 40.0 if dir > 0.0 else view.end.x + 40.0, y),
					"vel": Vector2(dir * 46.0, randf_range(-6.0, 6.0)), "t": 0.0, "heard": false}
		return
	hornbill.t += delta
	hornbill.pos += hornbill.vel * delta
	var p: Vector2 = hornbill.pos
	if not hornbill.heard and view.grow(-30).has_point(p):
		hornbill.heard = true
		Game.current.sfx(&"wings", -8.0)
	if not view.grow(80).has_point(p) and hornbill.t > 2.0:
		hornbill = {}
	_air.queue_redraw()


func _draw_air() -> void:
	if hornbill.is_empty():
		return
	var p: Vector2 = hornbill.pos.round()
	var flip: bool = hornbill.vel.x < 0.0
	_air.draw_set_transform(p + Vector2(18, 64), 0.0, Vector2(1.0, 0.5))   # its shadow far below
	_air.draw_circle(Vector2.ZERO, 7.0, Color(0.1, 0.12, 0.08, 0.18))
	_air.draw_set_transform(Vector2.ZERO)
	var frame := int(hornbill.t * 3.2) % 2   # slow, heavy wingbeats
	Px.sprite(_air, "objects/hornbill", frame, 2, flip, p + Vector2(0, 10))
