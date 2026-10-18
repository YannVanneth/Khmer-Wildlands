class_name Frog
extends Interactable
## A frog sitting at the edge of the flooded paddy on a wet-season night, its eyes catching
## the lantern light. Walk up quietly and catch it; run at it and it hops away into the dark.

const SPOOK := 26.0       # running closer than this scares it off
const RUNNING := 45.0     # Dara's speed that counts as running

var _hop := 0.0           # hopping away: time left
var _dir := Vector2.ZERO
var _flip := false


func setup(at: Vector2) -> void:
	position = at.round()
	_flip = randf() < 0.5
	add_hitbox(Vector2(14, 10))
	animated = true
	add_to_group(&"night_lights")   # its eyes shine in the dark


func prompt() -> String:
	return tr("PROMPT_CATCH_FROG") if _hop <= 0.0 else ""


func interact(player: Node) -> void:
	if _hop > 0.0:
		return
	Inventory.add(&"frog")
	Progress.add_count(&"caught_frog")
	Game.current.gained(&"frog", 1)
	Game.current.sfx(&"frog", -6.0)
	if player is Player:
		player.act(&"pick")
	queue_free()


func _process(delta: float) -> void:
	super(delta)
	var w: World = Game.current.world if Game.current else null
	if w == null:
		return
	if _hop > 0.0:   # off into the dark in a few big hops
		_hop -= delta
		position += _dir * 60.0 * delta
		if _hop <= 0.0:
			queue_free()
		return
	var off := global_position - w.player.global_position
	if off.length() < SPOOK and w.player.velocity.length() > RUNNING:
		_hop = 0.8
		_dir = off.normalized() if off.length() > 0.1 else Vector2.RIGHT
		_flip = _dir.x < 0.0
		set_deferred("monitorable", false)
		Game.current.sfx(&"water", -18.0)


## NightGlow: two pinpricks of eye-shine (only while it sits still).
func draw_windows(_ci: CanvasItem, _lamps: float) -> void:
	pass


func draw_halos(ci: CanvasItem, _lamps: float, dark: float, halo: Texture2D) -> void:
	if _hop > 0.0 or dark < 0.3:
		return
	ci.draw_set_transform(global_position)
	for ex in [-3.0, 2.0]:
		var e := Vector2(-ex - 1.0 if _flip else ex, -6)
		ci.draw_rect(Rect2(e, Vector2.ONE), Color(1.0, 0.95, 0.5, dark))
	ci.draw_texture_rect(halo, Rect2(-5, -10, 10, 8), false, Color(0.9, 0.85, 0.3, 0.25 * dark))


func _draw() -> void:
	var jump := 0.0
	if _hop > 0.0:
		jump = -absf(sin(_hop * 9.0)) * 5.0
	else:   # now and then a throat-pulse
		jump = -1.0 if fmod(_time + position.x * 0.1, 2.6) < 0.15 else 0.0
	draw_rect(Rect2(-4, -1, 8, 2), Color(0.16, 0.12, 0.2, 0.25))
	Px.sprite(self, "objects/frog", 1 if _hop > 0.0 else 0, 2, _flip, Vector2(0, jump))
