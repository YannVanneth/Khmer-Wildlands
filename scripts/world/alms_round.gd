extends Node2D
## The morning alms round (bindabat): from 06:00 three monks leave the pagoda in
## single file, walk the village roads and pause at the houses while families
## offer rice, then return. Dara can offer a bowl of rice (or raw rice) once a
## day for merit. Shown quietly and respectfully — the monks don't banter.

const SPEED := 16.0
const GAP := 21.0          # distance between monks in the line
const START := 6 * 60
const LATEST_START := 7 * 60
const END := 11 * 60       # back in the pagoda by late morning, even if the clock jumped

## Waypoints come from the region's layout (MapData.ALMS_ROUTE / ProvinceData.ALMS_ROUTE).
var ROUTE: Array = MapData.layout().ALMS_ROUTE

var world: Node
var monks: Array[Node] = []
var _active := false
var _leg := 0
var _pause := 0.0
var _trail: Array[Vector2] = []
var _done_day := -1


func _ready() -> void:
	for i in 3:
		var m := Monk.new()
		m.round = self
		m.visible = false
		m.monitorable = false
		monks.append(m)
		world.entities.add_child(m)
	GameClock.day_started.connect(func(_d: int) -> void: _done_day = -1)


func is_active() -> bool:
	return _active


func _start() -> void:
	_active = true
	_done_day = GameClock.day
	_leg = 1
	_pause = 0.0
	var p0 := _point(0)
	_trail = [p0]
	for m in monks:
		m.position = p0
		m.visible = true
		m.set_deferred("monitorable", true)
	Game.current.toast(tr("MSG_ALMS_ROUND"))


func _finish() -> void:
	_active = false
	for m in monks:
		m.visible = false
		m.set_deferred("monitorable", false)


func _point(i: int) -> Vector2:
	var w: Array = ROUTE[i]
	return MapData.cell_bottom(w[0], w[1])


func _process(delta: float) -> void:
	if _active and (_done_day != GameClock.day or GameClock.minutes >= END or GameClock.minutes < START):
		_finish()   # slept, rode a cart or ploughed past the morning: the monks are home
		return
	if not _active:
		if _done_day != GameClock.day and GameClock.minutes >= START and GameClock.minutes < LATEST_START:
			_start()
		return
	var leader: Node2D = monks[0]
	if _pause > 0.0:
		_pause -= delta
	else:
		var goal := _point(_leg)
		var v := goal - leader.position
		var step := SPEED * delta
		if v.length() <= step:
			leader.position = goal
			if ROUTE[_leg].size() > 2:
				_pause = ROUTE[_leg][2]
			_leg += 1
			if _leg >= ROUTE.size():
				_finish()
				return
		else:
			leader.position += v.normalized() * step
			leader.facing = v.normalized()
		if _trail.is_empty() or _trail[-1].distance_to(leader.position) > 1.0:
			_trail.append(leader.position)
			if _trail.size() > 200:
				_trail.pop_front()
	# followers walk in the leader's footsteps
	for i in range(1, monks.size()):
		var target := _trail_point(GAP * i)
		var m: Node2D = monks[i]
		var dv := target - m.position
		if dv.length() > 0.3:
			m.facing = dv.normalized()
		m.position = target
	for m in monks:
		m.walking = _pause <= 0.0


## The point on the trail `dist` pixels behind the leader.
func _trail_point(dist: float) -> Vector2:
	var left := dist
	for i in range(_trail.size() - 1, 0, -1):
		var seg := _trail[i].distance_to(_trail[i - 1])
		if seg >= left:
			return _trail[i].lerp(_trail[i - 1], left / seg)
		left -= seg
	return _trail[0] if not _trail.is_empty() else monks[0].position


## Dara offers food: a bowl of rice if he has one, otherwise a measure of raw rice.
func offer() -> void:
	var g := Game.current
	if Progress.count(&"alms_day") == GameClock.day:
		g.toast(tr("MSG_ALMS_ALREADY"))
		return
	var gift := &"bowl_of_rice" if Inventory.has(&"bowl_of_rice") else (&"rice" if Inventory.has(&"rice") else &"")
	if gift == &"":
		g.toast(tr("MSG_ALMS_NO_RICE"))
		return
	Inventory.remove(gift)
	Progress.counters[&"alms_day"] = GameClock.day
	Progress.add_reputation(2 if Moon.is_sel() else 1)   # more merit on a holy day
	Progress.add_count(&"alms_given")
	_pause = maxf(_pause, 3.0)
	g.sfx(&"harvest", -6.0)
	Fx.burst(world.entities, monks[0].global_position + Vector2(0, -20), [Color("f4d265"), Color("f7f1e3")], 10, 18.0, 20.0, 1.0)
	g.toast(tr("MSG_ALMS_BLESSING"))
