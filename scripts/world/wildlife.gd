class_name Wildlife
extends Node2D
## Life that makes the land feel lived in, kept only around the camera so it costs
## little: egrets wading in the paddy, butterflies over gardens and grass, dragonflies
## darting over the water, flocks of birds crossing the sky (their shadows glide over
## the ground), fish jumping in ponds and the lake, leaves blown off the trees in
## strong wind, and a flock of village ducks foraging in the paddy (swimming when it is
## flooded) that scatters, quacking, if Dara runs at it. Ground parts (shadows, rings) draw here, under the villagers; flying
## things draw on the `air` child above everything.

const T := MapData.T
const BUTTERFLY_COLORS := [Color("f7f1e3"), Color("f4d265"), Color("ee9a52"), Color("b08ad1")]
## In the jungle: bigger ones — a deep blue, a dark swallowtail, a golden birdwing.
const JUNGLE_BUTTERFLIES := [Color("4f6fa0"), Color("3d2b2e"), Color("e3b04b")]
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
var _boats: Array[Dictionary] = []   # fishermen paddling across the lake
var _boat_t := 4.0
var bubbles: Array[Dictionary] = []  # where fish are feeding: casting there brings a quicker, bigger bite
var _bubble_t := 2.0
var ducks: Array[Dictionary] = []    # {pos, vel, phase, flap, brown}
var bats: Array[Vector4] = []        # x, y, age, phase: the evening stream out of the hill's cave
var _frog_t := 2.0
const MAX_FROGS := 5
var _bat_acc := 0.0
var _duck_goal := Vector2.ZERO
var _duck_t := 3.0
var _quack_t := 0.0
var _filled := false   # the first fill may place things inside the view
var _t := 0.0


func _ready() -> void:
	add_to_group(&"night_lights_any")   # lanterns on the fishing boats after dark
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
	_update_boats(delta, view, h >= 5.5 and h < 22.5 and not Weather.stormy())
	_update_bubbles(delta, view)
	_update_ducks(delta, view, h >= 6.5 and h < 17.5 and not Weather.stormy())
	_update_bats(delta, h >= 17.6 and h < 18.7 and not Weather.raining())
	_update_frogs(delta, view, Weather.is_wet() and (h >= 19.5 or h < 4.5) and not Weather.stormy())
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
		var p := _spot(view, [T.GARDEN, T.GRASS, T.TALL_GRASS, T.JUNGLE])
		if p != Vector2.INF:
			var big := world.tile_at(Vector2i((p / MapData.TILE).floor())) == T.JUNGLE
			_butterflies.append({"home": p, "pos": p, "alt": 7.0, "phase": randf() * TAU, "big": big,
				"color": JUNGLE_BUTTERFLIES.pick_random() if big else BUTTERFLY_COLORS.pick_random()})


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


# --- ducks ------------------------------------------------------------------------------

const DUCK_SPEED := 9.0
const DUCK_FLEE := 46.0


func _update_ducks(delta: float, view: Rect2, active: bool) -> void:
	if ducks.is_empty():
		_duck_t -= delta
		if _duck_t > 0.0 or not active:
			return
		_duck_t = randf_range(8.0, 20.0)
		var p := _spot(view, [T.PADDY], 14)
		if p == Vector2.INF or p.distance_to(world.player.global_position) < 90.0:
			return
		_duck_goal = p
		var brown := randf() < 0.5
		for k in randi_range(4, 7):
			ducks.append({"pos": p + Vector2(randf_range(-10, 10), randf_range(-6, 6)), "vel": Vector2.ZERO,
				"phase": randf() * TAU, "flap": 0.0, "brown": brown and k % 2 == 0})
		return
	var center := Vector2.ZERO
	for d in ducks:
		center += d.pos
	center /= ducks.size()
	if not view.grow(260).has_point(center) or not active:
		ducks.clear()   # wandered off (or home for the evening)
		return
	_duck_t -= delta
	if _duck_t <= 0.0 or center.distance_to(_duck_goal) < 6.0:   # forage somewhere else nearby
		_duck_t = randf_range(4.0, 9.0)
		for i in 6:
			var g := center + Vector2(randf_range(-48, 48), randf_range(-30, 30))
			if world.tile_at(Vector2i((g / MapData.TILE).floor())) == T.PADDY:
				_duck_goal = g
				break
	var player := world.player.global_position
	var running := world.player.velocity.length() > 1.0
	_quack_t -= delta
	for d in ducks:
		var to_goal: Vector2 = (_duck_goal - d.pos).limit_length(1.0)
		var push := Vector2.ZERO
		for o in ducks:   # keep a little apart
			var off: Vector2 = d.pos - o.pos
			if o != d and off.length() < 6.0:
				push += off.normalized() * (6.0 - off.length())
		var want := to_goal * DUCK_SPEED + push * 3.0
		var away: Vector2 = d.pos - player
		if away.length() < 26.0 and running:   # startled: off in a flurry
			want = away.normalized() * DUCK_FLEE
			d.flap = 0.5
			if _quack_t <= 0.0 and Game.current:
				_quack_t = 1.2
				Game.current.sfx(&"quack", -6.0)
				_duck_goal = center + away.normalized() * 50.0
		d.vel = (d.vel as Vector2).lerp(want, clampf(delta * 3.0, 0.0, 1.0))
		var next: Vector2 = d.pos + d.vel * delta
		if world.tile_at(Vector2i((next / MapData.TILE).floor())) in [T.PADDY, T.GRASS, T.PATH]:
			d.pos = next
		d.flap = maxf(d.flap - delta, 0.0)
	if _quack_t <= -6.0 and randf() < delta * 0.3 and player.distance_to(center) < 120.0 and Game.current:
		_quack_t = 0.0   # a contented quack now and then
		Game.current.sfx(&"quack", -16.0)


# --- frogs -------------------------------------------------------------------------------

## On wet-season nights frogs sit along the edges of the flooded paddy, to be caught.
func _update_frogs(delta: float, view: Rect2, active: bool) -> void:
	_frog_t -= delta
	if _frog_t > 0.0:
		return
	_frog_t = randf_range(1.5, 4.0)
	var frogs := get_tree().get_nodes_in_group(&"frogs")
	for f: Node2D in frogs:
		if not active or not view.grow(200).has_point(f.global_position):
			f.queue_free()   # dawn, or far behind
	if not active or frogs.size() >= MAX_FROGS:
		return
	var p := _spot(view, [T.PADDY], 10)
	if p == Vector2.INF or p.distance_to(world.player.global_position) < 50.0:
		return
	var frog := Frog.new()
	frog.setup(p + Vector2(0, 6))
	frog.add_to_group(&"frogs")
	world.entities.add_child(frog)


# --- bats ---------------------------------------------------------------------------------

## In Battambang, at dusk, bats pour out of a cave in the wooded hill east of town and
## stream away over the town in a long winding ribbon (like those of Phnom Sampeau).
const BAT_CAVE := Vector2(69, 38)   # tiles
const BAT_HEADING := Vector2(0.75, -0.66)
const BAT_SPEED := 58.0
const BAT_LIFE := 14.0


func _update_bats(delta: float, active: bool) -> void:
	if not MapData.in_province():
		bats.clear()
		return
	var cave := BAT_CAVE * MapData.TILE
	var side := Vector2(-BAT_HEADING.y, BAT_HEADING.x)
	if active:
		_bat_acc += delta * 70.0
		while _bat_acc >= 1.0:
			_bat_acc -= 1.0
			bats.append(Vector4(cave.x, cave.y, 0.0, randf() * TAU))
	for i in range(bats.size() - 1, -1, -1):
		var b := bats[i]
		b.z += delta
		if b.z > BAT_LIFE:
			bats.remove_at(i)
			continue
		# the whole ribbon winds slowly; each bat flutters about its place in it
		var along := b.z * BAT_SPEED
		var sway := sin(b.z * 0.7 - _t * 0.35) * 26.0 + sin(b.z * 3.1 + b.w) * 4.0
		var p := cave + BAT_HEADING * along + side * sway + Vector2(sin(b.w * 3.0), cos(b.w * 5.0)) * (5.0 + b.z * 0.6)
		b.x = p.x
		b.y = p.y
		bats[i] = b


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


# --- feeding fish ---------------------------------------------------------------------

## Bubbles rising where fish are feeding, here and there on the water near Dara.
func _update_bubbles(delta: float, view: Rect2) -> void:
	for i in range(bubbles.size() - 1, -1, -1):
		bubbles[i].life -= delta
		if bubbles[i].life <= 0.0:
			bubbles.remove_at(i)
	_bubble_t -= delta
	if _bubble_t > 0.0 or bubbles.size() >= 2:
		return
	_bubble_t = randf_range(6.0, 16.0)
	for tries in 12:
		var p := Vector2(randf_range(view.position.x, view.end.x), randf_range(view.position.y, view.end.y)).floor()
		var c := Vector2i((p / MapData.TILE).floor())
		if world.water_kind(c) in [&"pond", &"river", &"lake"] and world.water_kind(c + Vector2i.UP) != &"":
			bubbles.append({"pos": MapData.cell_center(c), "life": randf_range(30.0, 60.0), "phase": randf() * TAU})
			return


## A feeding spot near `at` (world position), or an empty Dictionary.
func bubble_near(at: Vector2, radius := 14.0) -> Dictionary:
	for b in bubbles:
		if b.pos.distance_to(at) <= radius:
			return b
	return {}


# --- kites ---------------------------------------------------------------------------

## Khleng ek: on dry-season afternoons the children fly kites over the village, a bow on
## each kite humming in the wind. Drawn above the children who are out playing.
func _draw_kites() -> void:
	var h := DayLight.hours()
	if Weather.is_wet() or Weather.raining() or h < 13.0 or h >= 17.75:
		return
	var view := Atmosphere.view_rect(self).grow(60)
	for v in world.villagers:
		if not (v.is_child and v.visible and v.activity == &"play" and v._path.is_empty() and view.has_point(v.global_position)):
			continue
		var k := float(hash(v.npc_id) % 100) / 100.0
		var hand := v.global_position + Vector2(4, -12)
		var kite := v.global_position + Vector2(18.0 + k * 20.0 + sin(_t * 0.7 + k * 6.0) * 6.0, -52.0 - k * 16.0 + sin(_t * 1.1 + k) * 4.0)
		var mid := hand.lerp(kite, 0.5) + Vector2(0, 8)
		air.draw_polyline(PackedVector2Array([hand, mid, kite]), Color(0.97, 0.95, 0.88, 0.6), 1.0)
		var body := Color("d0584f") if k < 0.5 else Color("4f6fa0")
		var kp := kite.round()
		air.draw_colored_polygon(PackedVector2Array([kp + Vector2(0, -5), kp + Vector2(6, 0), kp + Vector2(0, 4), kp + Vector2(-6, 0)]), body)
		air.draw_rect(Rect2(kp + Vector2(-7, -4), Vector2(15, 1)), Color("f4e8cc"))   # the bow that hums
		air.draw_rect(Rect2(kp + Vector2(-1, -5), Vector2(1, 9)), Color("845537"))
		for i in 4:   # a fluttering tail
			air.draw_rect(Rect2((kp + Vector2(-2 - i * 3, 5 + i * 3 + sin(_t * 6.0 + i) * 1.5)).round(), Vector2(2, 1)), Color("f4d265"))


# --- fishing boats --------------------------------------------------------------------

## Now and then a fisherman paddles across open water (a lake or a wide stretch of river).
func _update_boats(delta: float, view: Rect2, active: bool) -> void:
	for i in range(_boats.size() - 1, -1, -1):
		var b: Dictionary = _boats[i]
		b.pos += Vector2(b.dir * (11.0 if DayLight.darkness() < 0.5 else 7.0) * delta, 0)   # slower, fishing, at night
		if not view.grow(120).has_point(b.pos):
			_boats.remove_at(i)
	_boat_t -= delta
	if _boat_t > 0.0 or not active or _boats.size() >= 2:
		return
	_boat_t = randf_range(8.0, 20.0)
	for tries in 10:
		var c := Vector2i(randi_range(int(view.position.x / MapData.TILE), int(view.end.x / MapData.TILE)),
			randi_range(int(view.position.y / MapData.TILE), int(view.end.y / MapData.TILE)))
		var run := 0
		for dx in range(-6, 7):
			if world.tile_at(c + Vector2i(dx, 0)) == T.WATER and world.tile_at(c + Vector2i(dx, -1)) == T.WATER:
				run += 1
		if run >= 13:   # wide open water both ways
			var dir := -1.0 if randf() < 0.5 else 1.0
			var start := Vector2((view.position.x - 40.0) if dir > 0 else (view.end.x + 40.0), MapData.cell_center(c).y + 4.0)
			_boats.append({"pos": start, "dir": dir, "phase": randf() * TAU})
			return


# --- drawing -------------------------------------------------------------------------

## A boat's lantern at the bow (lit after dark).
func _lantern(b: Dictionary) -> Vector2:
	var p: Vector2 = (b.pos + Vector2(0, sin(_t * 1.4 + b.phase))).round()
	return p + Vector2(13.0 * b.dir, -5)


## NightGlow: the lantern flames, above the night tint.
func draw_windows(ci: CanvasItem, _lamps: float) -> void:
	var dark := DayLight.darkness()
	if dark < 0.3:
		return
	ci.draw_set_transform(Vector2.ZERO)
	for b in _boats:
		var lp := _lantern(b)
		ci.draw_rect(Rect2(lp + Vector2(-1, -2), Vector2(2, 3)), Color(1.0, 0.82, 0.45, dark))
		ci.draw_rect(Rect2(lp + Vector2(-1, -3), Vector2(2, 1)), Color(0.35, 0.22, 0.16, dark))


## NightGlow: their glow, and its reflection trembling on the water.
func draw_halos(ci: CanvasItem, _lamps: float, dark: float, halo: Texture2D) -> void:
	if dark < 0.3:
		return
	ci.draw_set_transform(Vector2.ZERO)
	for b in _boats:
		var lp := _lantern(b)
		ci.draw_texture_rect(halo, Rect2(lp - Vector2(13, 12), Vector2(26, 24)), false, Color(1.0, 0.6, 0.3, 0.55 * dark))
		var wob := sin(_t * 3.0 + b.phase) * 1.5
		ci.draw_texture_rect(halo, Rect2(lp + Vector2(-4 + wob, 5), Vector2(8, 16)), false, Color(1.0, 0.65, 0.3, 0.3 * dark))

## On the ground: shadows of things in the air, rings where fish jump, boats on the water.
func _draw() -> void:
	var shade := Color(0.16, 0.12, 0.2, 0.22)
	for b in _boats:   # a little touk with a fisherman paddling at the stern
		var p: Vector2 = (b.pos + Vector2(0, sin(_t * 1.4 + b.phase))).round()
		Px.sprite(self, "objects/boat", 0, 1, b.dir < 0.0, p + Vector2(0, 4))
		var stern := p + Vector2(-14.0 * b.dir, -8)
		draw_rect(Rect2(stern + Vector2(-1, -4), Vector2(3, 3)), Color("2f2328"))
		draw_rect(Rect2(stern + Vector2(-3, -6), Vector2(7, 2)), Color("e6bd6a"))   # straw hat
		draw_rect(Rect2(stern + Vector2(-1, -1), Vector2(3, 3)), Color("5f8f9f"))
		var stroke := sin(_t * 2.2 + b.phase)
		draw_line(stern + Vector2(1, 0), stern + Vector2(-6.0 * b.dir + stroke * 3.0, 8), Color("845537"), 1.0)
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
	for d in ducks:
		var p: Vector2 = d.pos.round()
		var swim := Weather.is_wet() and world.tile_at(Vector2i((p / MapData.TILE).floor())) == T.PADDY
		var moving: bool = (d.vel as Vector2).length() > 2.0
		var f := 3 if d.flap > 0.0 else (2 if swim else (int(_t * 5.0 + d.phase) % 2 if moving else 0))
		var bob := sin(_t * 2.0 + d.phase) * 0.5 if swim else 0.0
		if not swim:
			draw_rect(Rect2(p + Vector2(-4, 0), Vector2(8, 1)), Color(0.16, 0.12, 0.2, 0.2))
		Px.sprite(self, "objects/duck", f, 4, d.vel.x < 0.0, p + Vector2(0, 1 + bob), 1.0,
			Color("c9a27a") if d.brown else Color.WHITE)
		if swim and moving:   # a little wake
			draw_rect(Rect2(p + Vector2(-6.0 * signf(d.vel.x), 1), Vector2(2, 1)), Color(0.9, 0.97, 1.0, 0.5))
	for b in bubbles:   # little bubbles popping up where fish feed
		for k in 3:
			var cycle := fmod(_t * 0.9 + b.phase + k * 0.33, 1.0)
			var p: Vector2 = b.pos + Vector2((k - 1) * 3.0 + sin(b.phase + k) * 1.5, 2.0 - cycle * 3.0)
			draw_rect(Rect2(p.round(), Vector2.ONE), Color(0.92, 0.98, 1.0, 0.8 * (1.0 - cycle)))
		var r := 2.0 + fmod(_t * 1.5 + b.phase, 1.0) * 4.0
		draw_arc(b.pos + Vector2(0, 2), r, 0.0, TAU, 10, Color(0.9, 0.97, 1.0, 0.25), 1.0)


## In the air: butterflies, dragonflies, the flock, jumping fish, falling leaves; kites.
func _draw_air() -> void:
	_draw_kites()
	if not bats.is_empty():
		var view := Atmosphere.view_rect(self).grow(8)
		var ink := Color(0.16, 0.11, 0.14, 0.9)
		for b in bats:
			var p := Vector2(b.x, b.y).round()
			if not view.has_point(p):
				continue
			var up := sin(_t * 18.0 + b.w) > 0.0   # quick wingbeats
			air.draw_rect(Rect2(p, Vector2.ONE), ink)
			air.draw_rect(Rect2(p + Vector2(-1, -1 if up else 0), Vector2.ONE), ink)
			air.draw_rect(Rect2(p + Vector2(1, -1 if up else 0), Vector2.ONE), ink)
	for b in _butterflies:
		var p: Vector2 = b.pos.round()
		var open := sin(_t * (11.0 if b.big else 16.0) + b.phase) > 0.0
		var c: Color = b.color
		if b.big:   # a big jungle butterfly: broad wings with a pale spot, slower beats
			if open:
				air.draw_rect(Rect2(p + Vector2(-4, -2), Vector2(3, 3)), c)
				air.draw_rect(Rect2(p + Vector2(2, -2), Vector2(3, 3)), c)
				air.draw_rect(Rect2(p + Vector2(-3, 1), Vector2(2, 2)), c.darkened(0.2))
				air.draw_rect(Rect2(p + Vector2(2, 1), Vector2(2, 2)), c.darkened(0.2))
				air.draw_rect(Rect2(p + Vector2(-3, -1), Vector2(1, 1)), Color("f7f1e3"))
				air.draw_rect(Rect2(p + Vector2(3, -1), Vector2(1, 1)), Color("f7f1e3"))
			else:
				air.draw_rect(Rect2(p + Vector2(-1, -3), Vector2(1, 3)), c)
				air.draw_rect(Rect2(p + Vector2(1, -3), Vector2(1, 3)), c)
			air.draw_rect(Rect2(p + Vector2(0, -2), Vector2(1, 4)), Color("3d2b2e"))
			continue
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
