class_name CholChhoung
extends Node2D
## Chol chhoung, a game played at Khmer New Year: two lines of players toss a chhoung —
## a krama knotted into a ball — back and forth. Here a village child throws it to Dara:
## press the button just as it drops into his hands (when the ring closes on it).

enum State { IDLE, WAIT, FLY, SHOW }

const THROWS := 5
const WINDOW := 0.14

var world: World
var thrower: Npc
var state := State.IDLE
var caught := 0
var throws := 0
var last := &""          # the last throw: caught or dropped
var _t := 0.0
var _air := 1.0
var _from := Vector2.ZERO


func active() -> bool:
	return state != State.IDLE


func start(npc: Npc) -> void:
	thrower = npc
	caught = 0
	throws = 0
	last = &""
	world.player.locked = true
	var to := world.player.global_position - npc.global_position
	npc.facing = to.normalized()
	world.player.facing = -to.normalized()
	_next()


func _next() -> void:
	state = State.WAIT
	_t = 0.0
	_air = randf_range(0.8, 1.4)
	_from = thrower.global_position + Vector2(0, -16)


func abort() -> void:
	if active():
		state = State.IDLE
		world.player.locked = false


func _hands() -> Vector2:
	return world.player.global_position + Vector2(0, -14)


func press() -> void:
	if state != State.FLY:
		return
	_settle(absf(_t - _air) <= WINDOW)


func _settle(ok: bool) -> void:
	throws += 1
	last = &"caught" if ok else &"dropped"
	if ok:
		caught += 1
		Game.current.sfx(&"pick")
		Fx.burst(world.entities, _hands(), [Color("4f6fa0"), Color("f3e3cf")], 6, 20.0, 15.0, 0.4)
	else:
		Game.current.sfx(&"step")
	state = State.SHOW
	_t = 0.0


func _process(delta: float) -> void:
	if state == State.IDLE:
		return
	_t += delta
	match state:
		State.WAIT:
			if _t >= 0.7:
				state = State.FLY
				_t = 0.0
				Game.current.sfx(&"cast", -8.0)
		State.FLY:
			if _t > _air + WINDOW:
				_settle(false)   # it fell at his feet
		State.SHOW:
			if _t >= 0.8:
				if throws >= THROWS:
					state = State.IDLE
					world.player.locked = false
					Game.current.finish_chol_chhoung(thrower.npc_id, caught)
				else:
					_next()
	queue_redraw()


func _draw() -> void:
	if state == State.IDLE:
		return
	var hands := _hands()
	if state == State.FLY:
		var k := clampf(_t / _air, 0.0, 1.2)
		var ground := _from.lerp(hands, k) + Vector2(0, 16)
		draw_rect(Rect2((ground - Vector2(2, 1)).round(), Vector2(4, 2)), Color(0.16, 0.12, 0.2, 0.3))
		var ball := _from.lerp(hands, k) + Vector2(0, -sin(clampf(k, 0.0, 1.0) * PI) * 34.0)
		_ball(ball)
		var r := 3.0 + 16.0 * clampf(1.0 - k, 0.0, 1.0)   # the ring closes as it arrives
		for i in 12:
			var a := TAU * i / 12.0
			draw_rect(Rect2((hands + Vector2(cos(a), sin(a)) * r).round(), Vector2.ONE), Color(1.0, 0.9, 0.5, 0.85))
	elif state == State.SHOW and last == &"caught":
		_ball(hands)
	elif state == State.SHOW:
		_ball(world.player.global_position + Vector2(6, -1))
	else:
		_ball(_from)


## The chhoung: a blue-and-white krama tied into a ball with a tail.
func _ball(at: Vector2) -> void:
	var p := at.round()
	draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), Color("4f6fa0"))
	draw_rect(Rect2(p - Vector2(1, 2), Vector2(1, 4)), Color("f3e3cf"))
	draw_rect(Rect2(p - Vector2(2, 0), Vector2(4, 1)), Color("f3e3cf"))
	draw_rect(Rect2(p + Vector2(2, -3), Vector2(2, 1)), Color("4f6fa0"))
