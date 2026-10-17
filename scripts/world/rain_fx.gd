extends Node2D
## Raindrops landing in the world: rings spreading on water and the flooded paddy,
## tiny splashes on the ground. Only around the camera, so it stays cheap.

const RING_LIFE := 0.6
const SPLASH_LIFE := 0.22
const T := MapData.T

var world: World
var _drops: Array[Vector4] = []   # x, y, age, 1 = on water
var _acc := 0.0


func _process(delta: float) -> void:
	if not Weather.raining():
		if not _drops.is_empty():
			_drops.clear()
			queue_redraw()
		return
	_acc += delta * (95.0 if Weather.stormy() else 50.0) * (1.0 if Settings.effects else 0.35)
	var view := Atmosphere.view_rect(self)
	while _acc >= 1.0:
		_acc -= 1.0
		var p := Vector2(randf_range(view.position.x, view.end.x), randf_range(view.position.y, view.end.y)).floor()
		var t: int = world.tile_at(Vector2i((p / MapData.TILE).floor()))
		if t == T.FOREST:
			continue   # lost in the canopy
		var water := t == T.WATER or (t == T.PADDY and Weather.is_wet())
		_drops.append(Vector4(p.x, p.y, 0.0, 1.0 if water else 0.0))
	for i in range(_drops.size() - 1, -1, -1):
		var d := _drops[i]
		d.z += delta
		_drops[i] = d
		if d.z > (RING_LIFE if d.w > 0.5 else SPLASH_LIFE):
			_drops.remove_at(i)
	queue_redraw()


func _draw() -> void:
	for d in _drops:
		if d.w > 0.5:   # a ring of pixels widening on the water
			var k := d.z / RING_LIFE
			var r := 1.0 + k * 6.0
			var c := Color(0.86, 0.94, 1.0, 0.5 * (1.0 - k))
			for i in 10:
				var a := TAU * i / 10.0
				draw_rect(Rect2((Vector2(d.x, d.y) + Vector2(cos(a) * r, sin(a) * r * 0.5)).round(), Vector2.ONE), c)
		else:   # a two-pixel crown jumping up
			var k := d.z / SPLASH_LIFE
			var c := Color(0.88, 0.94, 1.0, 0.75 * (1.0 - k))
			var up := roundf(sin(k * PI) * 2.0)
			draw_rect(Rect2(d.x - 1 - roundf(k), d.y - 1 - up, 1, 1), c)
			draw_rect(Rect2(d.x + 1 + roundf(k), d.y - 1 - up, 1, 1), c)
