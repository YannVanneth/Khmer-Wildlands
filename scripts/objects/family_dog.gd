class_name FamilyDog
extends Node2D
## The family dog. It trots after Dara along the paths, sits and waits when he stops,
## and runs out to chase the boars on a night watch. If he gets far ahead (an ox cart
## ride, the boat race) it catches up on its own.

const NEAR := 20.0       # close enough: sit down
const SPEED := 62.0      # a little slower than Dara, so it trails behind
const LOST := 260.0      # further than this: it finds its own way and turns up behind him

var world: World
var chasing := false     # off after a boar (see World.dog_chase)
var _path := PackedVector2Array()
var _repath := 0.0
var _still := 0.0
var _anim := 0.0
var _flip := false
var _moving := false


func _process(delta: float) -> void:
	if not visible or chasing or world == null or world.player == null:
		return
	var player := world.player
	var f := player.facing.normalized()
	# trots a little behind and to one side, never right on top of him
	var spot := player.global_position - f * 12.0 + (Vector2(13, 0) if absf(f.y) > 0.5 else Vector2(0, 5))
	var d := position.distance_to(spot)
	if d > LOST or not player.visible:
		if player.visible:   # came running: appear just behind him
			position = world.spot_for(spot.x / MapData.TILE, spot.y / MapData.TILE - 1.0)
			_path.clear()
		return
	_moving = false
	if d > NEAR:
		_repath -= delta
		if _repath <= 0.0 or _path.is_empty():
			_repath = 0.5
			_path = world.find_path(position, spot)
			if _path.is_empty():
				_path = PackedVector2Array([spot])
		var next := _path[0]
		var step := next - position
		if step.length() <= SPEED * delta:
			position = next
			_path.remove_at(0)
		else:
			position += step.normalized() * SPEED * delta
		_flip = step.x < 0.0
		_moving = true
		_still = 0.0
		_anim += delta
	else:
		_path.clear()
		_still += delta
		if absf(player.global_position.x - position.x) > 2.0:
			_flip = player.global_position.x < position.x   # looks up at Dara
	queue_redraw()


func _draw() -> void:
	Px.shadow(self, 12)
	var frame := int(_anim * 7.0) % 2 if _moving else (2 if _still > 0.8 else 0)
	Px.sprite(self, "objects/dog_tan", frame, 4, _flip)
	var cx := -3.0 if _flip else 3.0   # a red cord collar: the family's dog
	draw_rect(Rect2(cx - 1.0, -7.0, 2.0, 1.0), Color("d0584f"))
