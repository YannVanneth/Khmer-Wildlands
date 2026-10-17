class_name StrayBuffalo
extends Interactable
## A neighbour's buffalo has wandered onto the road and won't budge.
## Shoo it a few times, or give it some fibre to munch, and it ambles home.

const SHOOS_NEEDED := 3

var _shoos := 0
var _leaving := false
var _dir := 1.0
var _frame := 0.0


func setup(at: Vector2) -> void:
	position = at
	add_hitbox(Vector2(30, 18))
	add_solid(Vector2(24, 6))
	animated = true
	_dir = 1.0 if randf() < 0.5 else -1.0


func _process(delta: float) -> void:
	super(delta)
	if _leaving:
		var home: Vector2 = MapData.layout().BUFFALO_HOME   # where it is usually tied
		var goal := MapData.cell_bottom(home.x, home.y)
		var v := goal - position
		_dir = signf(v.x) if absf(v.x) > 0.5 else _dir
		position += v.normalized() * minf(14.0 * delta, v.length())
		_frame += delta * 3.0
		if v.length() < 2.0:
			queue_free()


func prompt() -> String:
	if _leaving:
		return ""
	return tr("PROMPT_FEED_BUFFALO") if Inventory.has(&"fibre") else tr("PROMPT_SHOO_BUFFALO")


func interact(_player: Node) -> void:
	if _leaving:
		return
	var g := Game.current
	if Inventory.remove(&"fibre"):
		g.toast(tr("MSG_BUFFALO_FED"))
		_leave()
		return
	_shoos += 1
	shake()
	g.sfx(&"boar", -6.0)
	Survival.spend_energy(1.0)
	if _shoos >= SHOOS_NEEDED:
		g.toast(tr("MSG_BUFFALO_MOVES"))
		_leave()
	else:
		g.toast(tr("MSG_BUFFALO_STUBBORN"))


func _leave() -> void:
	_leaving = true
	set_deferred("monitorable", false)
	for c in get_children():   # stop blocking the road
		if c is StaticBody2D:
			c.process_mode = Node.PROCESS_MODE_DISABLED
	Game.current.world.challenges.buffalo_cleared()


func _draw() -> void:
	Px.shadow(self, 26)
	Px.sprite(self, "objects/buffalo", int(_frame) % 2 if _leaving else int(_time / 1.6) % 2, 2, _dir < 0)
