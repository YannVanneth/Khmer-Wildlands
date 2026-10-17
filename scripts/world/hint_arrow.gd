extends Node2D
## Guides new players: a bouncing arrow over the next chore's target, or a small
## compass arrow beside Dara pointing towards it when it is far away.

const NEAR := 100.0

var world: Node
var target := Vector2.INF
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	target = Game.current.hint_target() if Settings.hints and Game.current else Vector2.INF
	queue_redraw()


func _draw() -> void:
	if target == Vector2.INF:
		return
	var player: Node2D = world.player
	var to := target - player.global_position
	var gold := Color("f4d265")
	var ink := Color("3d2b2e")
	if to.length() < NEAR:
		var bob := sin(_t * 5.0) * 2.0
		var tip := target + Vector2(0, -30 + bob)
		_arrow(tip, Vector2.DOWN, gold, ink)
	else:
		var dir := to.normalized()
		var at := player.global_position + Vector2(0, -12) + dir * (22.0 + sin(_t * 5.0) * 1.5)
		_arrow(at, dir, Color(gold, 0.9), ink)


func _arrow(tip: Vector2, dir: Vector2, fill: Color, ink: Color) -> void:
	var side := Vector2(-dir.y, dir.x)
	var base := tip - dir * 7.0
	var pts := PackedVector2Array([tip, base + side * 5.0, base + side * 2.0, base - dir * 5.0 + side * 2.0,
		base - dir * 5.0 - side * 2.0, base - side * 2.0, base - side * 5.0])
	var outline := PackedVector2Array(pts)
	outline.append(tip)
	draw_colored_polygon(pts, fill)
	draw_polyline(outline, ink, 1.0)
