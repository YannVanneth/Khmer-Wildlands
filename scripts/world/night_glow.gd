extends Node2D
## Everything that shines in the dark, drawn above the night tint so it keeps its colour:
## lamp-lit windows (each building's *_lit overlay), soft halos around lamps and fires,
## and fireflies over the water, the fields and the tall grass on dry evenings.
## Light sources are nodes in the "night_lights" group with two methods:
##   draw_windows(ci, lamps)                 — opaque lit shapes (normal blending)
##   draw_halos(ci, lamps, darkness, halo)   — soft glows (additive blending)

const FIREFLIES := 28
const T := MapData.T

var world: World
var _halos: Node2D
var _halo: Texture2D
var _flies: Array[Dictionary] = []
var _t := 0.0


func _ready() -> void:
	_halo = Atmosphere.soft_circle(32, Color(1, 1, 1, 1))
	_halos = Node2D.new()
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_halos.material = add
	_halos.draw.connect(_draw_halos)
	add_child(_halos)


func _process(delta: float) -> void:
	_t += delta
	var lit := DayLight.lamps() > 0.01 or DayLight.darkness() > 0.05
	visible = lit
	if not lit:
		_flies.clear()
		return
	_update_flies(delta)
	queue_redraw()
	_halos.queue_redraw()


func _sources() -> Array:
	var view := Atmosphere.view_rect(self).grow(96)
	return get_tree().get_nodes_in_group(&"night_lights").filter(func(n: Node) -> bool:
		return n.is_visible_in_tree() and view.has_point(n.global_position)) \
		+ get_tree().get_nodes_in_group(&"night_lights_any")   # spread over the map; they cull themselves


func _draw() -> void:
	var lamps := DayLight.lamps()
	if lamps > 0.01:
		for n in _sources():
			n.draw_windows(self, lamps)
	draw_set_transform(Vector2.ZERO)


func _draw_halos() -> void:
	var lamps := DayLight.lamps()
	var dark := DayLight.darkness()
	for n in _sources():
		n.draw_halos(_halos, lamps, dark, _halo)
	_halos.draw_set_transform(Vector2.ZERO)
	var glow := DayLight.fireflies()
	for f in _flies:
		var blink: float = clampf(sin(_t * f.speed + f.phase) * 1.6 - 0.2, 0.0, 1.0) * glow
		if blink <= 0.01:
			continue
		var p: Vector2 = f.pos.round()
		_halos.draw_texture_rect(_halo, Rect2(p - Vector2(5, 5), Vector2(10, 10)), false, Color(0.55, 0.75, 0.2, 0.55 * blink))
		_halos.draw_rect(Rect2(p, Vector2.ONE), Color(0.95, 1.0, 0.55, blink))


## Fireflies drift around spots near water, paddy and long grass inside the camera view.
func _update_flies(delta: float) -> void:
	if DayLight.fireflies() <= 0.0 or not Settings.effects:
		_flies.clear()
		return
	var view := Atmosphere.view_rect(self)
	for i in range(_flies.size() - 1, -1, -1):
		var f: Dictionary = _flies[i]
		f.home += Vector2(sin(_t * 0.3 + f.phase), cos(_t * 0.23 + f.phase * 2.0)) * 3.0 * delta
		f.pos = f.home + Vector2(sin(_t * 0.9 + f.phase) * 6.0, cos(_t * 0.7 + f.phase * 1.7) * 4.0)
		if not view.grow(48).has_point(f.pos):
			_flies.remove_at(i)
	for tries in 6:
		if _flies.size() >= FIREFLIES:
			break
		var p := Vector2(randf_range(view.position.x, view.end.x), randf_range(view.position.y, view.end.y))
		var t: int = world.tile_at(Vector2i((p / MapData.TILE).floor()))
		var likes := {T.PADDY: 1.0, T.TALL_GRASS: 1.0, T.JUNGLE: 0.8, T.WATER: 0.5, T.GARDEN: 0.6, T.GRASS: 0.25}
		if randf() < likes.get(t, 0.0):
			_flies.append({"home": p, "pos": p, "phase": randf() * TAU, "speed": randf_range(1.2, 2.4)})
