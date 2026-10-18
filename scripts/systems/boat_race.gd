class_name BoatRace
extends Node2D
## The Water Festival boat race. Dara sits at the bow of the village boat beating the
## skor drum: the paddlers pull together on the beat, so pressing the button in time
## with the rhythm drives the boat on, and missing beats puts them out of step.
## The village boat races a rival boat down the lanes from the layout's FESTIVAL "race".

enum State { IDLE, COUNTDOWN, RACE, DONE }

const BEAT := 0.6            # seconds between drum beats
const PERFECT := 0.09
const GOOD := 0.18
const BASE_SPEED := 13.0     # px/s with the rowers out of step
const RHYTHM_SPEED := 13.0   # extra px/s when the rhythm is perfect
const RIVAL_SPEED := 19.0

var world: World
var state := State.IDLE
var power := 0.35            # how well the rowers keep together (0..1)
var judgement := &""         # the last beat: perfect, good, miss
var judge_t := 0.0
var beat_t := 0.0            # seconds since the start signal
var count := 0.0             # countdown before the start
var a := Vector2.ZERO        # the village boat
var b := Vector2.ZERO        # the rival boat
var won := false
var _lanes: Array[Vector2] = []   # a from, a to, b from, b to (world px)
var _judged := -1                 # the last beat already judged
var _t := 0.0
var _done_t := 0.0


func _lane_points() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for p: Vector2 in world.L.FESTIVAL.race:
		out.append(MapData.cell_center(Vector2i(p)))
	return out


func active() -> bool:
	return state in [State.COUNTDOWN, State.RACE, State.DONE]


func progress(boat: Vector2, lane: int) -> float:
	var from := _lanes[lane * 2]
	var to := _lanes[lane * 2 + 1]
	return clampf((boat - from).length() / maxf(from.distance_to(to), 1.0), 0.0, 1.0)


func start() -> void:
	_lanes = _lane_points()
	a = _lanes[0]
	b = _lanes[2]
	power = 0.35
	judgement = &""
	_judged = -1
	count = 3.0
	state = State.COUNTDOWN
	world.player.locked = true
	world.player.visible = false
	world.player.position = (a + b) / 2.0 + Vector2(0, -8)
	Game.current.sfx(&"drum")


func press() -> void:
	if state != State.RACE:
		return
	var k := roundi(beat_t / BEAT)
	var dt := absf(beat_t - k * BEAT)
	Game.current.sfx(&"drum", -2.0)
	judge_t = 0.6
	if k == _judged:   # a second hit on the same beat throws the rowers off
		judgement = &"miss"
		power = maxf(power - 0.05, 0.0)
		return
	_judged = k
	if dt <= PERFECT:
		judgement = &"perfect"
		power = minf(power + 0.17, 1.0)
	elif dt <= GOOD:
		judgement = &"good"
		power = minf(power + 0.09, 1.0)
	else:
		judgement = &"miss"
		power = maxf(power - 0.08, 0.0)


func _process(delta: float) -> void:
	_t += delta
	judge_t = maxf(judge_t - delta, 0.0)
	match state:
		State.COUNTDOWN:
			var before := ceili(count)
			count -= delta
			if ceili(count) != before and count > 0.0:
				Game.current.sfx(&"ui")
			if count <= 0.0:
				state = State.RACE
				beat_t = 0.0
				Game.current.sfx(&"drum")
		State.RACE:
			beat_t += delta
			var k := floori((beat_t - GOOD) / BEAT)   # beats whose window has passed unhit
			if k > _judged and k >= 1:
				_judged = k
				judgement = &"miss"
				judge_t = 0.6
				power = maxf(power - 0.1, 0.0)
			power = maxf(power - delta * 0.05, 0.0)
			a = a.move_toward(_lanes[1], (BASE_SPEED + RHYTHM_SPEED * power) * delta)
			b = b.move_toward(_lanes[3], (RIVAL_SPEED + sin(_t * 0.8) * 2.5) * delta)
			world.player.position = (a + b) / 2.0 + Vector2(0, -8)   # the camera keeps both boats in view
			if a.distance_to(_lanes[1]) < 0.5 or b.distance_to(_lanes[3]) < 0.5:
				won = a.distance_to(_lanes[1]) < 0.5 and progress(b, 1) < 1.0
				state = State.DONE
				_done_t = 1.6
				Game.current.sfx(&"catch" if won else &"escape")
		State.DONE:
			_done_t -= delta
			if _done_t <= 0.0:
				_finish()
	queue_redraw()


## Stops a race that is still going (the day ended): everyone back on the shore.
func abort() -> void:
	if not active():
		return
	state = State.IDLE
	world.player.visible = true
	world.player.locked = false


func _finish() -> void:
	state = State.IDLE
	var spot: Vector2 = world.L.FESTIVAL.race_spot
	world.player.position = MapData.cell_bottom(spot.x, spot.y + 1.0)
	world.player.reset_physics_interpolation()
	world.player.visible = true
	world.player.locked = false
	Game.current.finish_race(won)


func _draw() -> void:
	if world.festival == null or world.festival.today != &"water_festival":
		return
	if _lanes.is_empty():
		_lanes = _lane_points()
		a = _lanes[0]
		b = _lanes[2]
	for i in [1, 3]:   # finish posts with a red cloth
		var f := _lanes[i]
		var side := (_lanes[i] - _lanes[i - 1]).normalized().orthogonal() * 10.0
		for s: float in [-1.0, 1.0]:
			var p := (f + side * s).round()
			draw_rect(Rect2(p + Vector2(0, -14), Vector2(1, 15)), Color("845537"))
			draw_rect(Rect2(p + Vector2(1, -14), Vector2(4, 3)), Color("d0584f"))
	var in_step := state == State.RACE and power > 0.3
	var stroke := int(beat_t / (BEAT / 2.0)) % 2 if in_step else int(_t * 1.5) % 2
	_boat("objects/race_boat_a", a, _lanes[1] - _lanes[0], stroke if state != State.IDLE else 0)
	_boat("objects/race_boat_b", b, _lanes[3] - _lanes[2], int(_t * 3.4) % 2 if state == State.RACE else 0)


func _boat(sprite: String, at: Vector2, dir: Vector2, frame: int) -> void:
	var rot := dir.angle() + PI / 2.0   # the sprite's bow points up
	if state == State.RACE:   # a wake of foam behind it
		var back := -dir.normalized()
		for i in 5:
			var w := at + back * (34.0 + i * 5.0) + back.orthogonal() * sin(_t * 9.0 + i) * 2.0
			draw_rect(Rect2(w.round(), Vector2(2, 1)), Color(0.95, 0.98, 1.0, 0.6 - i * 0.1))
	draw_set_transform(at.round(), rot)
	Px.sprite(self, sprite, frame, 2, false, Vector2(0, 32))
	draw_set_transform(Vector2.ZERO)
