class_name Egret
extends Node2D
## A great egret wading in the paddy: it stands, steps and pecks for small fish and
## frogs, and flies off when Dara comes too close (or when evening falls).

const FLEE := 40.0
const T := MapData.T

var flying := false
var _vel := Vector2.ZERO
var _alt := 0.0         # height above its shadow while flying
var _t := 0.0
var _next := 0.0        # time until it steps or pecks again
var _peck := 0.0
var _flip := false


func setup(at: Vector2) -> void:
	position = at.round()
	_flip = randf() < 0.5
	_next = randf_range(0.5, 3.0)


func _process(delta: float) -> void:
	_t += delta
	var world: World = Game.current.world if Game.current else null
	if world == null:
		return
	if flying:
		position += _vel * delta
		_alt = minf(_alt + 26.0 * delta, 48.0)
		if not Atmosphere.view_rect(self).grow(80).has_point(global_position):
			queue_free()
	elif world.player.global_position.distance_to(global_position) < FLEE or DayLight.darkness() > 0.5 \
			or Weather.stormy():
		take_off(world.player.global_position)
	else:
		_next -= delta
		_peck = maxf(_peck - delta, 0.0)
		if _next <= 0.0:
			_next = randf_range(1.2, 3.6)
			if randf() < 0.45:
				_peck = 0.7
			else:   # a slow step through the water, staying in the field
				var step := Vector2(-4.0 if _flip else 4.0, randf_range(-2.0, 2.0)).round()
				if world.tile_at(Vector2i(((position + step) / MapData.TILE).floor())) == T.PADDY:
					position += step
				else:
					_flip = not _flip
			if randf() < 0.2:
				_flip = not _flip
	queue_redraw()


func take_off(from: Vector2) -> void:
	if flying:
		return
	flying = true
	z_index = 10
	var away := (global_position - from).normalized()
	if away == Vector2.ZERO:
		away = Vector2.RIGHT
	_vel = (away + Vector2(0, -0.3)).normalized() * randf_range(48.0, 62.0)
	_flip = _vel.x < 0.0
	if Game.current and from.distance_to(global_position) < 90.0:
		Game.current.sfx(&"flap", -14.0)


func _draw() -> void:
	if flying:
		Px.shadow(self, 10, 3.0)
		Px.sprite(self, "objects/egret", 2 + int(_t * 7.0) % 2, 4, _flip, Vector2(0, -_alt))
		return
	var cell := Vector2i((global_position / MapData.TILE).floor())
	if Weather.is_wet() and Game.current and Game.current.world.tile_at(cell) == T.PADDY:   # wading: ripples at its legs
		var a := 0.35 + 0.15 * sin(_t * 2.0)
		draw_rect(Rect2(-5, -1, 10, 1), Color(0.9, 0.97, 1.0, a))
		draw_rect(Rect2(-3, 0, 6, 1), Color(0.9, 0.97, 1.0, a * 0.6))
	else:
		Px.shadow(self, 10, 3.0)
	Px.sprite(self, "objects/egret", 1 if _peck > 0.0 else 0, 4, _flip, Vector2(0, 1))
