extends Control
## Rain streaks over the whole screen on rainy days.

var _drops: Array[Vector3] = []   # x, y (0..1), speed
var _t := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 140:
		_drops.append(Vector3(randf(), randf(), randf_range(0.8, 1.3)))


func _process(delta: float) -> void:
	visible = Weather.raining()
	if not visible:
		return
	for i in _drops.size():
		var d := _drops[i]
		d.y += delta * 1.1 * d.z
		d.x -= delta * 0.12 * d.z
		if d.y > 1.0:
			d = Vector3(randf() * 1.1, 0.0, d.z)
		_drops[i] = d
	queue_redraw()


func _draw() -> void:
	var s := size
	for d in _drops:
		var p := Vector2(d.x * s.x, d.y * s.y)
		draw_line(p, p + Vector2(-3, 9) * d.z, Color(0.85, 0.92, 1.0, 0.55), 1.0)
