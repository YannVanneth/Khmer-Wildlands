class_name Monk
extends Interactable
## A monk on the morning alms round (driven by alms_round.gd).

var round: Node
var facing := Vector2.DOWN
var walking := false
var _anim := 0.0
var _frame := 0


func _init() -> void:
	super()
	add_hitbox(Vector2(16, 26))


func _process(delta: float) -> void:
	if not visible:
		return
	if walking:
		_anim += delta
		if _anim > 0.2:
			_anim = 0.0
			_frame = (_frame + 1) % 4
	else:
		_frame = 0
	queue_redraw()


func prompt() -> String:
	if Progress.count(&"alms_day") == GameClock.day:
		return tr("PROMPT_MONKS")
	return tr("PROMPT_OFFER_RICE")


func interact(_player: Node) -> void:
	round.offer()


func _draw() -> void:
	Px.person(self, &"monk", facing, 4 if _frame == 0 and Px.blink(position.x * 0.013) else _frame, 26.0)
