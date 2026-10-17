extends Node2D
## Thin smoke from a family's cooking fire at mealtimes (early morning, evening);
## in the dusk and before dawn the fire under the house glows too.

var _puffs: Array[Vector3] = []   # x, y, age
var _spawn := 0.0
var _t := 0.0


func _ready() -> void:
	add_to_group(&"night_lights")


func _cooking() -> bool:
	var h := GameClock.hour()
	return (h >= 5 and h < 8) or (h >= 17 and h < 19)


func draw_windows(_ci: CanvasItem, _lamps: float) -> void:
	pass


func draw_halos(ci: CanvasItem, _lamps: float, dark: float, halo: Texture2D) -> void:
	if not _cooking() or dark < 0.1:
		return
	var flicker := 0.8 + 0.2 * sin(_t * 11.0 + global_position.x)
	ci.draw_set_transform(global_position)
	ci.draw_texture_rect(halo, Rect2(-8, -8, 16, 14), false, Color(1.0, 0.5, 0.2, 0.6 * dark * flicker))
	ci.draw_rect(Rect2(-1, 3, 2, 1), Color(1.0, 0.65, 0.25, 0.9 * dark))


func _process(delta: float) -> void:
	_t += delta
	var cooking := _cooking()
	if cooking:
		_spawn -= delta
		if _spawn <= 0.0:
			_spawn = 0.45
			_puffs.append(Vector3(randf_range(-1, 1), 0, 0))
	for i in range(_puffs.size() - 1, -1, -1):
		var p := _puffs[i]
		p.z += delta
		p.y -= delta * 9.0
		p.x += delta * 3.0 * sin(p.z * 2.0)
		_puffs[i] = p
		if p.z > 3.0:
			_puffs.remove_at(i)
	if cooking or not _puffs.is_empty():
		queue_redraw()


func _draw() -> void:
	for p in _puffs:
		var a := clampf(0.45 - p.z * 0.15, 0.0, 0.45)
		draw_circle(Vector2(p.x, p.y), 1.5 + p.z * 1.4, Color(0.9, 0.88, 0.85, a))
