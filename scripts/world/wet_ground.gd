extends Node2D
## After rain: puddles on the paths and the sand (rings spreading in them while it still
## rains) and Dara's muddy footprints, which fade as the ground dries. Only the part of
## the map in view is drawn, and nothing at all when the ground is dry.

const T := MapData.T
const FOOTPRINT_LIFE := 25.0   # seconds a footprint lasts in the mud
const MAX_FOOTPRINTS := 60

var world: World
var _prints: Array[Dictionary] = []   # {pos, t, left}
var _puddles: Array[Vector3] = []     # x, y, size: where water stands after rain (found once)
var _t := 0.0


func _ready() -> void:
	_find_puddles.call_deferred()
	Weather.changed.connect(_find_puddles)   # (the lake shore moves with the seasons)


func _find_puddles() -> void:
	_puddles.clear()
	for y in MapData.H:
		for x in MapData.W:
			var h := _hash(x, y)
			if h < 70 and world.tile_at(Vector2i(x, y)) in [T.PATH, T.SAND]:
				_puddles.append(Vector3(x * MapData.TILE + 4 + h % 8, y * MapData.TILE + 5 + h % 6, 4.0 + h % 3))


func _process(delta: float) -> void:
	_t += delta
	for p in _prints:
		p.t += delta
	while not _prints.is_empty() and _prints[0].t > FOOTPRINT_LIFE:
		_prints.pop_front()
	if Weather.wetness() > 0.0 or not _prints.is_empty():
		queue_redraw()


## A footprint where Dara just stepped (called from his footsteps).
func step(at: Vector2, left: bool) -> void:
	if Weather.wetness() < 0.25:
		return
	var cell := Vector2i((at / MapData.TILE).floor())
	if not world.tile_at(cell) in [T.PATH, T.SAND, T.GARDEN]:
		return
	_prints.append({"pos": at + Vector2(-2 if left else 2, 0), "t": 0.0, "left": left})
	if _prints.size() > MAX_FOOTPRINTS:
		_prints.pop_front()


static func _hash(x: int, y: int) -> int:
	return posmod((x * 48271) ^ (y * 16807) ^ 0x5bd1e995, 1000)


func _draw() -> void:
	var wet := Weather.wetness()
	if wet > 0.0:
		var view := Atmosphere.view_rect(self).grow(16)
		var raining := Weather.raining()
		for pd in _puddles:
			var c := Vector2(pd.x, pd.y)
			if not view.has_point(c):
				continue
			var w := pd.z
			var h := int(pd.x + pd.y)
			draw_set_transform(c, 0.0, Vector2(1.0, 0.45))   # a flat puddle reflecting the sky
			draw_circle(Vector2.ZERO, w, Color(0.42, 0.55, 0.66, 0.55 * wet))
			draw_circle(Vector2(-1, -1), w * 0.6, Color(0.75, 0.86, 0.94, 0.35 * wet))
			if raining:   # drops landing in it
				var k := fmod(_t * 1.3 + h * 0.37, 1.0)
				draw_arc(Vector2((h % 5) - 2.0, 0), 0.5 + k * w * 0.8, 0.0, TAU, 12, Color(0.9, 0.96, 1.0, 0.5 * (1.0 - k)), 1.0)
			draw_set_transform(Vector2.ZERO)
	for p in _prints:
		var a := 0.35 * clampf(1.0 - p.t / FOOTPRINT_LIFE, 0.0, 1.0)
		draw_rect(Rect2(p.pos.round() + Vector2(-1, -1), Vector2(2, 2)), Color(0.28, 0.2, 0.15, a))
