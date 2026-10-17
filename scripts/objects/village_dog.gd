class_name VillageDog
extends Interactable
## A neighbour's dog. It lazes and potters about near its house. When Dara is a
## small child wandering far from home on his own, a dog that doesn't know him
## barks and follows him for a while — the way village dogs do — until he heads
## back home or near a grown-up. Once he's older, the dogs know him: they wag
## their tails and let him pat them.

const SEE := 80.0           # how far away the dog notices a lone child
const KEEP := 14.0          # follows at this distance, never bites
const CHASE_TIME := 5.0
const WANDER_SPEED := 10.0
const CHASE_SPEED := 36.0
const SAFE_RADIUS := 9 * 16.0         # within this of home a child isn't "alone"

enum State { IDLE, WANDER, ALERT, CHASE, RETURN }

var coat := "tan"
var home := Vector2.ZERO
var state := State.IDLE
var _target := Vector2.ZERO
var _timer := 0.0
var _cooldown := 0.0
var _bark_t := 0.0
var _dir := 1.0
var _frame := 0
var _anim := 0.0
var _barking := 0.0


func setup(c: String, at: Vector2) -> void:
	coat = c
	position = at
	home = at
	_target = at
	add_hitbox(Vector2(18, 14))
	_timer = randf_range(1.0, 5.0)


## A child counts as "out alone" when far from his yard and no grown-up is near.
static func child_alone(world: Node) -> bool:
	if not Story.is_child():
		return false
	var p: Vector2 = world.player.global_position
	var home: Vector2 = MapData.layout().HOME   # Dara's yard
	if p.distance_to(MapData.cell_bottom(home.x, home.y)) < SAFE_RADIUS:
		return false
	for npc in world.npcs.values() + world.villagers:
		if npc.visible and not npc.is_child and npc.global_position.distance_to(p) < 48.0:
			return false
	return true


func _process(delta: float) -> void:
	var world: Node = Game.current.world if Game.current else null
	if world == null:
		return
	var player: Node2D = world.player
	var dist := global_position.distance_to(player.global_position)
	_cooldown -= delta
	_barking -= delta
	var moving := false
	match state:
		State.IDLE, State.WANDER:
			if _cooldown <= 0.0 and dist < SEE and child_alone(world):
				state = State.ALERT
				_timer = 0.6
				_bark()
			elif state == State.IDLE:
				_timer -= delta
				if _timer <= 0.0:
					state = State.WANDER
					_target = home + Vector2(randf_range(-24, 24), randf_range(-12, 12))
			else:
				moving = _walk_to(_target, WANDER_SPEED, delta)
				if not moving:
					state = State.IDLE
					_timer = randf_range(3.0, 8.0)
		State.ALERT:
			_dir = signf(player.global_position.x - global_position.x)
			_timer -= delta
			if _timer <= 0.0:
				state = State.CHASE
				_timer = CHASE_TIME
		State.CHASE:
			_timer -= delta
			_bark_t -= delta
			if _bark_t <= 0.0:
				_bark()
			if dist > KEEP:
				moving = _walk_to(player.global_position + (global_position - player.global_position).normalized() * KEEP, CHASE_SPEED, delta)
			if dist < 22.0:
				player.startle()
			if _timer <= 0.0 or dist > 150.0 or not child_alone(world):
				if Story.is_child() and not child_alone(world):
					_adult_shoos(world)
				state = State.RETURN
				_cooldown = 10.0
		State.RETURN:
			moving = _walk_to(home, WANDER_SPEED * 2.0, delta)
			if not moving:
				state = State.IDLE
				_timer = randf_range(3.0, 8.0)
	if moving:
		_anim += delta
		if _anim > 0.12:
			_anim = 0.0
			_frame = 1 - _frame
	queue_redraw()


## A grown-up nearby waves the dog off.
func _adult_shoos(world: Node) -> void:
	var p: Vector2 = world.player.global_position
	for npc in world.npcs.values() + world.villagers:
		if npc.visible and not npc.is_child and npc.global_position.distance_to(p) < 60.0:
			npc.bubble(tr("BUBBLE_SHOO"))
			return


func _walk_to(goal: Vector2, speed: float, delta: float) -> bool:
	var v := goal - position
	if v.length() < 1.0:
		return false
	if absf(v.x) > 0.5:
		_dir = signf(v.x)
	position += v.normalized() * minf(speed * delta, v.length())
	return true


func _bark() -> void:
	_bark_t = 1.2
	_barking = 0.35
	Game.current.sfx(&"bark", -4.0)


func prompt() -> String:
	return "" if Story.is_child() else tr("PROMPT_PAT_DOG")


func interact(_player: Node) -> void:
	if Story.is_child():
		return
	Game.current.toast(tr("MSG_DOG_WAGS"))
	Fx.burst(get_parent(), global_position + Vector2(0, -12), [Color("ee9ab0"), Color("f7f1e3")], 5, 20.0, 30.0, 0.7)
	_barking = 0.0


func _draw() -> void:
	var frame := 3 if _barking > 0.0 else (2 if state == State.IDLE else _frame)
	Px.shadow(self, 12)
	Px.sprite(self, "objects/dog_" + coat, frame, 4, _dir < 0)
	if state == State.ALERT or (state == State.CHASE and _barking > 0.0):   # "!" above its head
		draw_rect(Rect2(-1, -22, 2, 5), Color("f4d265"))
		draw_rect(Rect2(-1, -16, 2, 2), Color("f4d265"))
