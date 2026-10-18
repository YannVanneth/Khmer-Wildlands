extends Control
## Rain streaks over the whole screen on rainy days: denser, longer and slanted by
## the wind in a monsoon storm.

const MAX_DROPS := 260
const RAIN_DROPS := 140

var _drops: Array[Vector3] = []   # x, y (0..1), speed


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in MAX_DROPS:
		_drops.append(Vector3(randf(), randf(), randf_range(0.8, 1.3)))


func _process(delta: float) -> void:
	visible = Weather.raining()
	if not visible:
		return
	var drift := 0.06 + 0.1 * Weather.wind()
	var fall := 1.5 if Weather.stormy() else 1.1
	for i in _drops.size():
		var d := _drops[i]
		d.y += delta * fall * d.z
		d.x -= delta * drift * d.z
		if d.y > 1.0 or d.x < -0.05:
			d = Vector3(randf() * 1.2, 0.0, d.z)
		_drops[i] = d
	queue_redraw()


func _draw() -> void:
	var s := get_viewport_rect().size   # (a Control under a CanvasLayer may not have been sized yet)
	var n := MAX_DROPS if Weather.stormy() else RAIN_DROPS
	var lean := -(1.5 + 2.5 * Weather.wind())
	var length := 12.0 if Weather.stormy() else 9.0
	for i in n:
		var d := _drops[i]
		var p := Vector2(d.x * s.x, d.y * s.y)
		draw_line(p, p + Vector2(lean, length) * d.z, Color(0.82, 0.9, 1.0, 0.45 + 0.25 * (d.z - 0.8) / 0.5), 1.0)
