extends Node2D
## A hen or rooster pecking around a yard; it scatters when Dara runs past.

var home := Vector2.ZERO
var hen := true
var _target := Vector2.ZERO
var _wait := 0.0
var _dir := 1.0
var _peck := 0.0


func setup(at: Vector2, is_hen: bool) -> void:
	position = at
	home = at
	_target = at
	hen = is_hen
	_wait = randf_range(0.5, 3.0)


func _process(delta: float) -> void:
	var player: Node2D = Game.current.world.player if Game.current and Game.current.world else null
	var speed := 8.0
	if player and player.global_position.distance_to(global_position) < 22.0:
		_target = global_position + (global_position - player.global_position).normalized() * 20.0   # flap away
		speed = 40.0
	var v := _target - position
	if v.length() > 0.6:
		_dir = signf(v.x) if absf(v.x) > 0.3 else _dir
		position += v.normalized() * minf(speed * delta, v.length())
	else:
		_wait -= delta
		_peck += delta
		if _wait <= 0.0:
			_wait = randf_range(1.0, 4.0)
			_target = home + Vector2(randf_range(-20, 20), randf_range(-12, 12))
	queue_redraw()


func _draw() -> void:
	var frame := int(_peck * 4.0) % 2
	draw_set_transform(Vector2.ZERO, 0, Vector2(_dir, 1))
	Px.chicken(self, frame, hen)
	draw_set_transform(Vector2.ZERO)
