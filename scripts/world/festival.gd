class_name Festival
extends Node2D
## The two great festivals of the village year, each on the last day of a season
## (Village.festival()):
## - Bon Om Touk, the Water Festival (end of the wet season): Buddhist flags along the
##   roads, the boat race (Dara keeps the rowers' rhythm on the drum — BoatRace), lotus
##   lanterns floating on the water at night, and ambok from Grandmother.
## - Choul Chnam Thmey, Khmer New Year (end of the dry season): sand stupas heaped at the
##   pagoda, water poured over the elders' hands for their blessing, num ansom from
##   Mother and games of chol chhoung with the children (CholChhoung).
## Where it all happens comes from the layout's FESTIVAL. On other days this node is idle.

const FLAG_COLORS := [Color("4f6fa0"), Color("f4d265"), Color("d0584f"), Color("f7f1e3"), Color("ee9a52")]
const LANTERNS := 22

var world: World
var today := &""
var race: BoatRace
var _props: Array[Node] = []
var _floats: Array[Dictionary] = []   # lotus lanterns drifting on the water at night
var _t := 0.0


func _ready() -> void:
	add_to_group(&"night_lights_any")
	race = BoatRace.new()
	race.world = world
	race.z_index = 2
	add_child(race)
	GameClock.day_started.connect(func(_d: int) -> void: setup.call_deferred())
	setup()


func F() -> Dictionary:
	return world.L.FESTIVAL


## Sets the village up for today's festival (or clears yesterday's).
func setup() -> void:
	race.abort()
	if world.chol_chhoung:
		world.chol_chhoung.abort()
	today = Village.festival()
	for p in _props:
		if is_instance_valid(p):
			p.queue_free()
	_props.clear()
	_floats.clear()
	if today == &"water_festival":
		_add_prop(&"race_drum", F().race_spot)
		_add_prop(&"float_spot", F().float_spot)
	elif today == &"new_year":
		for i in F().stupas.size():
			var s := _add_prop(&"sand_stupa", F().stupas[i])
			s.index = i
		if Progress.count(&"ansom_day") != GameClock.day:   # Mother's sticky-rice cakes
			Progress.counters[&"ansom_day"] = GameClock.day
			Inventory.add(&"num_ansom", 2)
			Story.message.emit(tr("MSG_NUM_ANSOM"))
	world.apply_routines()
	queue_redraw()


func _add_prop(kind: StringName, at: Vector2) -> Prop:
	var p := Prop.new()
	p.setup(kind, MapData.cell_bottom(at.x, at.y))
	world.entities.add_child(p)
	_props.append(p)
	return p


## The routine a villager follows on a festival day (or [] on ordinary days): out to
## watch the race and stay for the lanterns, or to the pagoda grounds for the New Year.
func routine_for(index: int, normal: Array) -> Array:
	if normal.is_empty():
		return []
	if today == &"":
		return _sel_routine(index, normal) if Moon.is_sel() else []
	var home: Array = normal[-1]
	var spot: Vector2 = (F().crowd if today == &"water_festival" else F().gather) \
		+ Vector2((index % 4) * 1.5 - 2.0, (index / 4) * 1.5)
	if today == &"water_festival":
		return [normal[0], [13.0, spot.x, spot.y, "cheer"], [18.5, spot.x, spot.y, "rest"],
			[21.5, home[1], home[2], "home"]]
	return [[7.0, spot.x, spot.y, "pray"], [10.0, spot.x, spot.y, "play"], [11.5, spot.x, spot.y, "eat"],
		[13.0, spot.x, spot.y, "play"], [18.0, home[1], home[2], "home"]]


## A holy day: first to the pagoda with food for the monks, then on with the day.
func _sel_routine(index: int, normal: Array) -> Array:
	var dir: Vector2 = F().sel_dir
	var spot: Vector2 = F().sel + Vector2(-dir.y, dir.x).abs() * (index % 3) * 0.9 - dir * (index / 3) * 1.3
	var later: Array = normal[0]
	for e: Array in normal:
		if float(e[0]) <= 9.0:
			later = e
	var out: Array = [[6.5, spot.x, spot.y, "offer"], [9.0, later[1], later[2], later[3]]]
	for e: Array in normal:
		if float(e[0]) > 9.0:
			out.append(e)
	return out


## Whether the lanterns are out on the water (Water Festival night).
func lantern_night() -> bool:
	var h := DayLight.hours()
	return today == &"water_festival" and h >= 18.75 and h < 24.0


## Dara sets his own lotus lantern on the water; it drifts out to join the others.
func float_lantern(at: Vector2) -> void:
	_floats.append({"pos": at, "vel": Vector2(randf_range(-2, 2), randf_range(2, 4)), "phase": randf() * TAU, "own": true})


func _process(delta: float) -> void:
	if today == &"":
		return
	_t += delta
	if lantern_night():
		var r: Rect2 = F().lanterns
		var area := Rect2(r.position * MapData.TILE, r.size * MapData.TILE)
		var tries := 0
		while _floats.size() < LANTERNS and tries < LANTERNS * 6:
			tries += 1
			var at := area.position + Vector2(randf() * area.size.x, randf() * area.size.y)
			if _on_water(at):
				_floats.append({"pos": at, "vel": Vector2(randf_range(-3, 3), randf_range(-2, 2)), "phase": randf() * TAU, "own": false})
		for f in _floats:
			var next: Vector2 = f.pos + f.vel * delta
			if not f.own and (not area.has_point(next) or not _on_water(next)):
				f.vel = -f.vel   # bumped the shore: drift back out
			else:
				f.pos = next
	elif not _floats.is_empty():
		_floats.clear()
	queue_redraw()


func _on_water(at: Vector2) -> bool:
	return world.tile_at(Vector2i((at / MapData.TILE).floor())) == MapData.T.WATER


# --- drawing -----------------------------------------------------------------------------

## Strings of Buddhist flags along the roads, on bamboo poles.
func _draw() -> void:
	if today == &"":
		return
	for line in F().flags:
		var a := Vector2(line[0], line[1]) * MapData.TILE + Vector2(8, 4)
		var b := Vector2(line[2], line[3]) * MapData.TILE + Vector2(8, 4)
		var n := maxi(1, ceili(a.distance_to(b) / 96.0))   # a pole every 6 tiles or so
		for k in n + 1:
			var p := a.lerp(b, float(k) / n)
			draw_rect(Rect2(p + Vector2(0, -22), Vector2(1, 24)), Color("82a046"))
		for k in n:
			_flag_string(a.lerp(b, float(k) / n) + Vector2(0, -22), a.lerp(b, float(k + 1) / n) + Vector2(0, -22))


func _flag_string(p0: Vector2, p1: Vector2) -> void:
	var steps := maxi(2, int(p0.distance_to(p1) / 5.0))
	var sway := sin(_t * 1.5 + p0.x * 0.01) * 0.6 * Weather.wind()
	for i in steps + 1:
		var k := float(i) / steps
		var p := p0.lerp(p1, k) + Vector2(0, sin(k * PI) * 5.0)   # the string sags
		draw_rect(Rect2(p.round(), Vector2.ONE), Color("5f3d2b"))
		if i % 2 == 0 and i < steps:   # a little triangular flag
			var c: Color = FLAG_COLORS[(i / 2) % FLAG_COLORS.size()]
			var tip := p + Vector2(sway, 4)
			draw_colored_polygon(PackedVector2Array([p.round(), (p + Vector2(3, 0)).round(), tip.round()]), c)


## Lit openings: the lantern floats on the water (opaque so they keep their colour).
func draw_windows(ci: CanvasItem, _lamps: float) -> void:
	if _floats.is_empty():
		return
	ci.draw_set_transform(Vector2.ZERO)
	for f in _floats:
		var p: Vector2 = (f.pos + Vector2(0, sin(_t * 1.3 + f.phase))).round()
		var petal := Color("f2a7bd") if not f.own else Color("f6d98a")
		ci.draw_rect(Rect2(p + Vector2(-2, 0), Vector2(5, 1)), petal)
		ci.draw_rect(Rect2(p + Vector2(-1, -1), Vector2(3, 1)), petal.lightened(0.2))
		ci.draw_rect(Rect2(p + Vector2(0, -3), Vector2(1, 2)), Color("f4e8cc"))
		ci.draw_rect(Rect2(p + Vector2(0, -4), Vector2(1, 1)), Color("ffe28a"))


func draw_halos(ci: CanvasItem, _lamps: float, dark: float, halo: Texture2D) -> void:
	if today == &"":
		return
	ci.draw_set_transform(Vector2.ZERO)
	for f in _floats:
		var p: Vector2 = f.pos + Vector2(0, sin(_t * 1.3 + f.phase))
		var flick := 0.8 + 0.2 * sin(_t * 9.0 + f.phase * 3.0)
		ci.draw_texture_rect(halo, Rect2(p - Vector2(9, 11), Vector2(18, 16)), false, Color(1.0, 0.6, 0.25, 0.75 * dark * flick))
	if dark > 0.3:   # paper lanterns hung on the flag strings
		for line in F().flags:
			var a := Vector2(line[0], line[1]) * MapData.TILE + Vector2(8, -18)
			var b := Vector2(line[2], line[3]) * MapData.TILE + Vector2(8, -18)
			var n := maxi(1, int(a.distance_to(b) / 48.0))
			for k in n:
				var p := a.lerp(b, (k + 0.5) / n) + Vector2(0, 4)
				ci.draw_texture_rect(halo, Rect2(p - Vector2(7, 7), Vector2(14, 14)), false, Color(1.0, 0.35, 0.2, 0.6 * dark))
				ci.draw_rect(Rect2(p.round() - Vector2(1, 1), Vector2(3, 4)), Color(1.0, 0.45, 0.3, dark))
