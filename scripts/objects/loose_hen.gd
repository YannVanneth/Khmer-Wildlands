class_name LooseHen
extends Interactable
## A hen that got out of the coop overnight. It scurries off when Dara comes
## close, but tires after a few dashes — then he can scoop it up.

const FLEE_RADIUS := 22.0
const FLEE_SPEED := 42.0

var _dir := 1.0
var _dashes := 0
var _dash_t := 0.0
var _rest_t := 0.0
var _target := Vector2.ZERO


func setup(at: Vector2) -> void:
	position = at
	_target = at
	add_hitbox(Vector2(16, 14))
	animated = true


func setup_position(cell: Vector2) -> void:
	position = MapData.cell_bottom(cell.x, cell.y)
	_target = position
	_dashes = 0


## Moves by `step` unless that would put the hen in water, forest or a wall.
func _step(step: Vector2) -> void:
	var to := position + step
	var tile: int = Game.current.world.tile_at(Vector2i(to / MapData.TILE))
	if tile in MapData.SOLID:
		_target = position
		return
	position = to


func _process(delta: float) -> void:
	super(delta)
	var player: Node2D = Game.current.world.player
	var away := global_position - player.global_position
	_rest_t -= delta
	if _dash_t > 0.0:
		_dash_t -= delta
		_step(away.normalized() * FLEE_SPEED * delta)
		_dir = signf(away.x) if absf(away.x) > 0.5 else _dir
		if _dash_t <= 0.0:
			_rest_t = 1.4   # catch your breath — this is Dara's chance
	elif away.length() < FLEE_RADIUS and _rest_t <= 0.0 and _dashes < 3:
		_dashes += 1
		_dash_t = 0.55
		Game.current.sfx(&"cluck", -6.0)
	elif position.distance_to(_target) > 1.0:
		_step((_target - position).normalized() * 8.0 * delta)
	elif randf() < delta * 0.4:
		_target = position + Vector2(randf_range(-14, 14), randf_range(-8, 8))


func prompt() -> String:
	return tr("PROMPT_CATCH_HEN")


func interact(_player: Node) -> void:
	Game.current.world.challenges.hen_caught(self)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0, Vector2(_dir, 1))
	Px.chicken(self, int(_time * (10.0 if _dash_t > 0.0 else 3.0)) % 2, true)
	draw_set_transform(Vector2.ZERO)
	if _rest_t > 0.0 and _dashes > 0:   # puffing: a little sweat drop
		draw_rect(Rect2(4, -12, 1, 2), Color("a7dcef"))
