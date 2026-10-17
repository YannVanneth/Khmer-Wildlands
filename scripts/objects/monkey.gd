class_name Monkey
extends Interactable
## A jungle macaque after Dara's food. It sneaks up, snatches something edible
## from his bag and runs. Scare it in time (Act, or the bamboo clapper) and it
## drops the food.

enum State { SNEAK, FLEE }

var state := State.SNEAK
var stolen: StringName = &""
var _dir := 1.0
var _t := 0.0
var _life := 0.0


func setup(at: Vector2) -> void:
	position = at
	add_hitbox(Vector2(18, 16))
	animated = true


func _process(delta: float) -> void:
	super(delta)
	_life += delta
	var player: Node2D = Game.current.world.player
	var to := player.global_position - global_position
	match state:
		State.SNEAK:
			_dir = signf(to.x) if absf(to.x) > 0.5 else _dir
			position += to.normalized() * minf(48.0 * delta, to.length())
			if to.length() < 10.0:
				_steal()
			elif _life > 8.0:   # lost interest
				_run_off()
		State.FLEE:
			_t += delta
			_dir = signf(-to.x) if absf(to.x) > 0.5 else _dir
			position -= to.normalized() * 44.0 * delta
			if _t > 6.0:
				if stolen != &"":
					Game.current.toast(tr("MSG_MONKEY_GONE") % Db.item_name(stolen))
				queue_free()


func _steal() -> void:
	var food: Array[StringName] = []
	for id: StringName in Inventory.items:
		var it := Db.item(id)
		if it and it.is_edible():
			food.append(id)
	if not food.is_empty():
		stolen = food.pick_random()
		Inventory.remove(stolen)
		Game.current.toast(tr("MSG_MONKEY_STOLE") % Db.item_name(stolen), stolen)
		Game.current.sfx(&"scare", -4.0)
	_run_off()


func _run_off() -> void:
	state = State.FLEE
	_t = 0.0


func prompt() -> String:
	return tr("PROMPT_SCARE")


func interact(_player: Node) -> void:
	scare()


## Scared: it drops whatever it stole and bolts back into the trees.
func scare() -> void:
	if stolen != &"":
		var drop := ItemDrop.new()
		drop.setup(stolen, global_position)
		get_parent().add_child(drop)
		Game.current.toast(tr("MSG_MONKEY_DROPPED") % Db.item_name(stolen))
		stolen = &""
	Game.current.sfx(&"scare")
	set_deferred("monitorable", false)
	_run_off()
	_t = 4.5


func _draw() -> void:
	Px.shadow(self, 10)
	var frame := (int(_time * 10.0) % 2) + (2 if stolen != &"" else 0)
	Px.sprite(self, "objects/monkey", frame, 4, _dir < 0)
