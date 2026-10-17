class_name Wildlife
extends Node2D
## Life that makes the land feel lived in, kept only around the camera so it costs
## little: egrets wading in the paddy, butterflies over gardens and grass, dragonflies
## darting over the water, flocks of birds crossing the sky (their shadows glide over
## the ground), fish jumping in ponds and the lake, and leaves blown off the trees in
## strong wind. Ground parts (shadows, rings) draw here, under the villagers; flying
## things draw on the `air` child above everything.

const T := MapData.T
const BUTTERFLY_COLORS := [Color("f7f1e3"), Color("f4d265"), Color("ee9a52"), Color("b08ad1")]
const DRAGONFLY_COLORS := [Color("4f6fa0"), Color("d0584f"), Color("5f9a6a")]
const LEAF_COLORS := [Color("8dc06a"), Color("5f9a4e"), Color("e6bd6a")]
const MAX_EGRETS := 4

var world: World
var air: Node2D
var _butterflies: Array[Dictionary] = []
var _dragonflies: Array[Dictionary] = []
var _flock: Array[Vector2] = []
var _flock_vel := Vector2.ZERO
var _flock_t := 12.0
var _jumps: Array[Dictionary] = []
var _jump_t := 2.0
var _leaves: Array[Dictionary] = []
var _egret_t := 0.0
var _filled := false   # the first fill may place things inside the view
var _t := 0.0


func _ready() -> void:
	air = Node2D.new()
	air.z_index = 6
	air.draw.connect(_draw_air)
	add_child(air)


func _process(delta: float) -> void:
	_t += delta
	var view := Atmosphere.view_rect(self)
	var h := DayLight.hours()
	var day := h >= 6.5 and h < 18.0
	var calm := not Weather.raining()
	var rich := Settings.effects
	_update_butterflies(delta, view, day and calm, 7 if rich else 2)
	_update_dragonflies(delta, view, day and calm, (6 if Weather.is_wet() else 3) if rich else 1)
	_update_flock(delta, view, day and not Weather.stormy())
	_update_jumps(delta, view, h >= 5.5 and h < 20.5)
	_update_leaves(delta, view, rich and Weather.wind() >= 0.8)
	_update_egrets(delta, view, h >= 6.0 and h < 17.5 and not Weather.stormy())
	_filled = true
	queue_redraw()
	air.queue_redraw()


## A random spot whose tile is one of `kinds`: around the edge of the view (so things
## are already there when the camera arrives), or anywhere in it on the first fill.
func _spot(view: Rect2, kinds: Array, tries := 8) -> Vector2:
	var area := view.grow(56)
	for i in tries:
		var p := Vector2(randf_range(area.position.x, area.end.x), randf_range(area.position.y, area.end.y)).floor()
		if _filled and view.has_point(p):
			continue
		if world.tile_at(Vector2i((p / MapData.TILE).floor())) in kinds:
			return p
	return Vector2.INF


# --- butterflies ---------------------------------------------------------------------

func _update_butterflies(delta: float, view: Rect2, active: bool, want: int) -> void:
	for i in range(_butterflies.size() - 1, -1, -1):
		var b: Dictionary = _butterflies[i]
		if active:
			b.home += Vector2(sin(_t * 0.4 + b.phase), cos(_t * 0.31 + b.phase)) * 9.0 * delta
		else:
			b.home += Vector2(4.0, -22.0) * delta   # off to shelter
		b.pos = b.home + Vector2(sin(_t * 1.7 + b.phase) * 7.0, sin(_t * 2.3 + b.phase * 2.0) * 4.0)
		b.alt = 7.0 + sin(_t * 3.1 + b.phase) * 3.0
		if not view.grow(90).has_point(b.pos):
			_butterflies.remove_at(i)
	for k in (want if not _filled else 1):
		if not active or _butterflies.size() >= want:
			break
		var p := _spot(view, [T.GARDEN, T.GRASS, T.TALL_GRASS])
		if p != Vector2.INF:
			_butterflies.append({"home": p, "pos": p, "alt": 7.0, "phase": randf() * TAU,
				"color": BUTTERFLY_COLORS.pick_random()})


# --- dragonflies ---------------------------------------------------------------------

func _update_dragonflies(delta: float, view: Rect2, active: bool, want: int) -> void:
	for i in range(_dragonflies.size() - 1, -1, -1):
		var d: Dictionary = _dragonflies[i]
		if d.wait > 0.0:
			d.wait -= delta
			if d.wait <= 0.0:   # dart somewhere new over the water
				var to: Vector2 = d.pos + Vector2.from_angle(randf() * TAU) * randf_range(12.0, 40.0)
				var t := world.tile_at(Vector2i((to / MapData.TILE).floor()))
				d.target = to if t in [T.WATER, T.PADDY, T.TALL_GRASS] or not active else d.pos - (to - d.pos)
				if not active:
					d.target = d.pos + Vector2(0, -400)
		else:
			var step: Vector2 = d.target - d.pos
			if step.length() < 2.0:
				d.wait = randf_range(0.4, 1.8)
			else:
				d.pos += step.limit_length(110.0 * delta)
				d.flip = step.x < 0.0
		if not view.grow(90).has_point(d.pos):
			_dragonflies.remove_at(i)
	for k in (want if not _filled else 1):
		if not active or _dragonflies.size() >= want:
			break
		var p := _spot(view, [T.WATER, T.PADDY])
		if p != Vector2.INF:
			_dragonflies.append({"pos": p, "target": p, "wait": randf(), "flip": false,
				"color": DRAGONFLY_COLORS.pick_random()})


# --- a flock crossing the sky --------------------------------------------------------

func _update_flock(delta: float, view: Rect2, active: bool) -> void:
	if _flock.is_empty():
		_flock_t -= delta
		if _flock_t <= 0.0 and active:
			_flock_t = randf_range(28.0, 70.0)
			var left := randf() < 0.5
			var start := Vector2(view.position.x - 40.0 if left else view.end.x + 40.0,
				randf_range(view.position.y, view.end.y - 60.0))
			_flock_vel = Vector2(1.0 if left else -1.0, randf_range(-0.25, 0.25)) * randf_range(46.0, 58.0)
			var n := randi_range(5, 9)
			for k in n:   # a loose V
				var row := (k + 1) / 2
				var side := 1.0 if k % 2 else -1.0
				_flock.append(start + Vector2(-_flock_vel.normalized().x * row * 7.0, side * row * 5.0) + Vector2(randf(), randf()) * 2.0)
		return
	for k in _flock.size():
		_flock[k] += _flock_vel * delta
	if not view.grow(140).has_point(_flock[0]):
		_flock.clear()


# --- fish jumping --------------------------------------------------------------------

func _update_jumps(delta: float, view: Rect2, active: bool) -> void:
	for i in range(_jumps.size() - 1, -1, -1):
		_jumps[i].t += delta
		if _jumps[i].t > 0.9:
			_jumps.remove_at(i)
	_jump_t -= delta
	if _jump_t > 0.0 or not active:
		return
	_jump_t = randf_range(1.5, 5.0)
	for i in 10:
		var p := Vector2(randf_range(view.position.x, view.end.x), randf_range(view.position.y, view.end.y)).floor()
		var c := Vector2i((p / MapData.TILE).floor())
		if world.tile_at(c) == T.WATER and world.tile_at(c + Vector2i.UP) == T.WATER:   # not under a pier
			_jumps.append({"pos": p, "t": 0.0, "dir": -1.0 if randf() < 0.5 else 1.0})
			if world.player.global_position.distance_to(p) < 110.0 and Game.current:
				Game.current.sfx(&"bite", -20.0)
			return


# --- leaves in the wind --------------------------------------------------------------

func _update_leaves(delta: float, view: Rect2, active: bool) -> void:
	var wind := Weather.wind()
	for i in range(_leaves.size() - 1, -1, -1):
		var l: Dictionary = _leaves[i]
		l.t += delta
		if l.pos.y < l.ground:
			l.pos += Vector2(wind * 18.0 + sin(l.t * 3.0 + l.phase) * 10.0, 12.0) * delta
		elif l.t > l.land + 2.0:
			_leaves.remove_at(i)
			continue
		else:
			l.land = minf(l.land, l.t)
	if active and _leaves.size() < 18 and randf() < delta * 3.0:
		var trees := get_tree().get_nodes_in_group(&"leafy").filter(func(n: Node2D) -> bool:
			return n.visible and view.has_point(n.global_position))
		if not trees.is_empty():
			var tree: Node2D = trees.pick_random()
			var p := tree.global_position + Vector2(randf_range(-10, 10), randf_range(-30, -18))
			_leaves.append({"pos": p, "ground": tree.global_position.y + randf_range(-2, 14), "t": 0.0, "land": 999.0,
				"phase": randf() * TAU, "color": LEAF_COLORS.pick_random()})


# --- egrets --------------------------------------------------------------------------

func _update_egrets(delta: float, view: Rect2, active: bool) -> void:
	_egret_t -= delta
	if _egret_t > 0.0:
		return
	_egret_t = randf_range(3.0, 8.0)
	var near := 0
	for e: Egret in get_tree().get_nodes_in_group(&"egrets"):
		if not e.flying and not view.grow(240).has_point(e.global_position):
			e.queue_free()   # far behind the camera
		elif not e.flying:
			near += 1
	for k in (MAX_EGRETS if not _filled else 1):   # a few already wading when the map opens
		if not active or near >= MAX_EGRETS:
			return
		var p := _spot(view, [T.PADDY], 12)
		if p != Vector2.INF and p.distance_to(world.player.global_position) > 80.0:
			var e := Egret.new()
			e.setup(p + Vector2(0, 8))
			e.add_to_group(&"egrets")
			world.entities.add_child(e)
			near += 1


# --- drawing -------------------------------------------------------------------------

## On the ground: shadows of things in the air, rings where fish jump.
func _draw() -> void:
	var shade := Color(0.16, 0.12, 0.2, 0.22)
	for b in _butterflies:
		draw_rect(Rect2(b.pos.round() + Vector2(0, b.alt), Vector2(2, 1)), shade)
	for p in _flock:
		draw_rect(Rect2((p + Vector2(18, 70)).round(), Vector2(3, 1)), Color(shade, 0.18))
	for j in _jumps:
		var k: float = j.t / 0.9
		var r := 1.0 + k * 5.0
		var a := 0.55 * (1.0 - k)
		for at in [j.pos, j.pos + Vector2(j.dir * 8.0, 0)]:
			if (at == j.pos and k < 0.6) or (at != j.pos and k > 0.45):
				for i in 8:
					var ang := TAU * i / 8.0
					draw_rect(Rect2((at + Vector2(cos(ang) * r, sin(ang) * r * 0.5)).round(), Vector2.ONE), Color(0.9, 0.97, 1.0, a))
	for l in _leaves:
		if l.pos.y >= l.ground:
			draw_rect(Rect2(l.pos.round(), Vector2(2, 1)), Color(l.color, clampf(2.0 - (l.t - l.land), 0.0, 1.0)))


## In the air: butterflies, dragonflies, the flock, jumping fish, falling leaves.
func _draw_air() -> void:
	for b in _butterflies:
		var p: Vector2 = b.pos.round()
		var open := sin(_t * 16.0 + b.phase) > 0.0
		var c: Color = b.color
		if open:
			air.draw_rect(Rect2(p + Vector2(-2, -1), Vector2(2, 2)), c)
			air.draw_rect(Rect2(p + Vector2(1, -1), Vector2(2, 2)), c)
			air.draw_rect(Rect2(p + Vector2(-2, 1), Vector2(1, 1)), c.darkened(0.25))
			air.draw_rect(Rect2(p + Vector2(2, 1), Vector2(1, 1)), c.darkened(0.25))
		else:
			air.draw_rect(Rect2(p + Vector2(-1, -2), Vector2(1, 2)), c)
			air.draw_rect(Rect2(p + Vector2(1, -2), Vector2(1, 2)), c)
		air.draw_rect(Rect2(p + Vector2(0, -1), Vector2(1, 3)), Color("3d2b2e"))
	for d in _dragonflies:
		var p: Vector2 = d.pos.round()
		var s := -1.0 if d.flip else 1.0
		var wing := Color(0.92, 0.97, 1.0, 0.55 + 0.35 * sin(_t * 40.0))
		air.draw_rect(Rect2(p + Vector2(-1, -2), Vector2(1, 1)), wing)
		air.draw_rect(Rect2(p + Vector2(1, -2), Vector2(1, 1)), wing)
		air.draw_rect(Rect2(p + Vector2(minf(0.0, -3.0 * s), 0), Vector2(4, 1)), d.color)
		air.draw_rect(Rect2(p + Vector2(2 * s if s > 0 else -2, -1), Vector2(1, 1)), d.color.darkened(0.3))
	for i in _flock.size():
		var p := _flock[i].round()
		var up := sin(_t * 9.0 + i) > 0.0
		var ink := Color(0.24, 0.17, 0.2, 0.85)
		air.draw_rect(Rect2(p, Vector2(1, 1)), ink)
		air.draw_rect(Rect2(p + Vector2(-1, -1 if up else 0), Vector2(1, 1)), ink)
		air.draw_rect(Rect2(p + Vector2(1, -1 if up else 0), Vector2(1, 1)), ink)
	for j in _jumps:
		var k: float = j.t / 0.9
		if k < 0.12 or k > 0.88:
			continue
		var q := (k - 0.12) / 0.76
		var p: Vector2 = (j.pos + Vector2(j.dir * 8.0 * q, -sin(q * PI) * 8.0)).round()
		air.draw_rect(Rect2(p + Vector2(-1, 0), Vector2(3, 1)), Color("d7e4ea"))
		air.draw_rect(Rect2(p + Vector2(-j.dir * 2.0, 0), Vector2(1, 1)), Color("7a909c"))
	for l in _leaves:
		if l.pos.y < l.ground:
			var flat := int(l.t * 4.0 + l.phase) % 2 == 0
			air.draw_rect(Rect2(l.pos.round(), Vector2(2, 1) if flat else Vector2(1, 2)), l.color)
