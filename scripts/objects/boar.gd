class_name Boar
extends Interactable
## Night raider. Walks from the forest edge to a crop; fences hold it up for a
## while (and wear out), a scare sends it running. Defend without combat.

signal finished(boar: Boar)

const SPEED := 18.0
const FENCE_WAIT := 6.0

var target: Vector2i
var _state := &"walk"
var _wait := 0.0
var _passed_fence := false
var _dir := 1.0


func setup(from: Vector2, crop_cell: Vector2i) -> void:
	position = from
	target = crop_cell
	add_hitbox(Vector2(22, 16))
	animated = true


func prompt() -> String:
	return tr("PROMPT_SCARE")


func interact(_player: Node) -> void:
	scare()


func scare() -> void:
	if _state == &"flee":
		return
	_state = &"flee"
	set_deferred("monitorable", false)
	Progress.add_count(&"boars_scared")
	Game.current.sfx(&"boar")
	Fx.dust(get_parent(), global_position)


func _process(delta: float) -> void:
	super(delta)
	var goal := MapData.cell_center(target) + Vector2(0, 6)
	match _state:
		&"walk":
			var fence := _fence_ahead()
			if fence:
				_state = &"fence"
				_wait = FENCE_WAIT
				_passed_fence = true
				Game.current.world.damage_fence(fence)
				return
			_step_towards(goal, delta)
			if position.distance_to(goal) < 3.0:
				_state = &"eat"
				_wait = 3.0
		&"fence":
			_wait -= delta
			if _wait <= 0.0:
				_state = &"walk"
		&"eat":
			_wait -= delta
			if _wait <= 0.0:
				FarmState.set_back(target)
				Game.current.toast(tr("MSG_BOAR_ATE"))
				_state = &"flee"
		&"flee":
			_step_towards(Vector2(position.x, MapData.H * MapData.TILE + 40), delta * 2.5)
			if position.y > (MapData.H - 3) * MapData.TILE:
				finished.emit(self)
				queue_free()


func _step_towards(goal: Vector2, delta: float) -> void:
	var v := goal - position
	if v.length() < 0.5:
		return
	_dir = signf(v.x) if absf(v.x) > 0.5 else _dir
	position += v.normalized() * minf(SPEED * delta, v.length())


func _fence_ahead() -> BuildSpot:
	if _passed_fence:
		return null
	return Game.current.world.fence_at(position)


func _draw() -> void:
	Px.boar(self, _dir, int(_time * 6.0), GameClock.is_night())
