extends Node2D
## Thin smoke from a family's cooking fire at mealtimes (early morning, evening).

var _puffs: Array[Vector3] = []   # x, y, age
var _spawn := 0.0


func _process(delta: float) -> void:
	var h := GameClock.hour()
	var cooking := (h >= 6 and h < 8) or (h >= 17 and h < 19)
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
