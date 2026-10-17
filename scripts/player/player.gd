class_name Player
extends CharacterBody2D
## Dara. Moves with the named input actions (keyboard, gamepad or touch joystick
## all feed the same actions) and interacts with whatever is in front of him.

signal target_changed

const REACH_DISTANCE := 12.0

@export var speed := 70.0

var facing := Vector2.DOWN
var reach: Area2D
var lantern: PointLight2D
var camera: Camera2D
var _frame := 0
var _anim_t := 0.0
var _moving := false
var _step_t := 0.0
var _startled := 0.0        # a dog barked right at him: jumpy and slow for a moment
var _startle_cooldown := 0.0
var _dog_hint_day := -1
var _shake := 0.0
var _shake_power := 0.0
var fishing := false          # standing still with the line out (see Fishing)
var locked := false           # in a festival game (boat race, chol chhoung): no walking
var _act_t := 0.0             # a tool swing or a pick-up in progress (seconds left)
var _act_kind := &""
const ACT_TIME := 0.3


func _init() -> void:
	add_to_group(&"player")
	collision_layer = 0
	collision_mask = Interactable.LAYER_SOLID
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var cs := CollisionShape2D.new()
	var feet := RectangleShape2D.new()
	feet.size = Vector2(8, 5)
	cs.shape = feet
	cs.position = Vector2(0, -2.5)
	add_child(cs)
	reach = Area2D.new()
	reach.collision_layer = 0
	reach.collision_mask = Interactable.LAYER_INTERACT
	var rcs := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 9.0
	rcs.shape = circle
	reach.add_child(rcs)
	add_child(reach)
	var cam := Camera2D.new()
	camera = cam
	cam.zoom = Vector2.ONE * Settings.zoom
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 8.0
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = MapData.W * MapData.TILE
	cam.limit_bottom = MapData.H * MapData.TILE
	cam.position = Vector2(0, -12)
	add_child(cam)
	lantern = PointLight2D.new()
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	g.width = 128
	g.height = 128
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 0.85, 0.6, 1))
	grad.set_color(1, Color(1, 0.85, 0.6, 0))
	g.gradient = grad
	lantern.texture = g
	lantern.energy = 0.0
	lantern.position = Vector2(0, -10)
	add_child(lantern)


func _ready() -> void:
	Settings.changed.connect(_apply_zoom)


## Smoothly zooms the camera to the player's chosen level (Settings.zoom).
func _apply_zoom() -> void:
	create_tween().tween_property(camera, "zoom", Vector2.ONE * Settings.zoom, 0.25) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func height() -> float:
	return 20.0 if Story.is_child() else 26.0


func _physics_process(delta: float) -> void:
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	_startled -= delta
	_startle_cooldown -= delta
	var slow := 0.6 if Survival.energy <= 0.0 else 1.0
	if Survival.active_buff() == &"swift":
		slow *= Survival.SWIFT_SPEED
	if _startled > 0.0:
		slow *= 0.55
	if Game.current and Game.current.world and Game.current.world.challenges:
		slow *= Game.current.world.challenges.ground_speed()   # mud, wading
	if fishing or locked:
		dir = Vector2.ZERO
	velocity = dir * speed * slow
	move_and_slide()
	_moving = dir != Vector2.ZERO
	if _moving:
		facing = dir
		reach.position = Vector2(0, -6) + facing.normalized() * REACH_DISTANCE
		_anim_t += delta
		if _anim_t > 0.14:
			_anim_t = 0.0
			_frame = (_frame + 1) % 4
		_step_t -= delta
		if _step_t <= 0.0:
			_step_t = 0.32
			_footstep()
	else:
		_frame = 0
	queue_redraw()
	target_changed.emit()


## Plays a short work animation: &"swing" (hoe, axe), &"pour" (bucket), &"pick" (hands).
func act(kind: StringName) -> void:
	_act_kind = kind
	_act_t = ACT_TIME
	queue_redraw()


## A small camera shake (thunder, a boar crashing past).
func shake(power: float, secs: float) -> void:
	_shake_power = maxf(_shake_power, power)
	_shake = maxf(_shake, secs)


func _process(delta: float) -> void:
	_act_t = maxf(_act_t - delta, 0.0)
	if _shake > 0.0:
		_shake -= delta
		camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)).round() * _shake_power
		if _shake <= 0.0:
			_shake_power = 0.0
			camera.offset = Vector2.ZERO


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		Game.current.player_interact()
	elif event.is_action_pressed("cycle_tool"):
		get_viewport().set_input_as_handled()
		Inventory.cycle_equipped()
	elif event.is_action_pressed("zoom_in"):
		get_viewport().set_input_as_handled()
		Settings.step_zoom(1)
	elif event.is_action_pressed("zoom_out"):
		get_viewport().set_input_as_handled()
		Settings.step_zoom(-1)
	elif event.is_action_pressed("eat"):
		get_viewport().set_input_as_handled()
		Game.current.eat_best_food()


## A village dog is barking right next to him (only happens as a small child).
func startle() -> void:
	if _startle_cooldown > 0.0:
		return
	_startle_cooldown = 3.0
	_startled = 1.2
	Survival.spend_energy(1.0)
	var game := Game.current
	if _dog_hint_day != GameClock.day:   # explain once a day
		_dog_hint_day = GameClock.day
		game.toast(tr("MSG_DOG_BARKS"))


var _left_foot := false


func _footstep() -> void:
	var game := Game.current
	if game == null:
		return
	var cell := Vector2i(global_position / MapData.TILE)
	var t: int = game.world.tile_at(cell)
	if t == MapData.T.PADDY and Weather.is_wet():   # wading: soft splashes and ripples
		game.sfx(&"water", -22.0)
		Fx.ripple(get_parent(), global_position)
		return
	match t:
		MapData.T.BRIDGE: game.sfx(&"step_wood", -8.0)
		MapData.T.SAND: game.sfx(&"step_sand", -10.0)
		_: game.sfx(&"step", -16.0 if t in [MapData.T.GRASS, MapData.T.JUNGLE, MapData.T.TALL_GRASS] else -10.0)
	if t in [MapData.T.PATH, MapData.T.SAND, MapData.T.GARDEN]:
		_left_foot = not _left_foot
		if Weather.wetness() > 0.25:   # muddy prints instead of dust
			game.world.wet_ground.step(global_position, _left_foot)
		else:
			Fx.dust(get_parent(), global_position)
	elif t == MapData.T.TALL_GRASS:   # pushing through: blades flick up round his legs
		Fx.burst(get_parent(), global_position + Vector2(0, -3), [Color("74a855"), Color("a9d47a"), Color("5e8f49")], 4, 22.0, 14.0, 0.35)
		game.sfx(&"pick", -24.0)


## The closest interactable object in front of Dara, or null.
func closest_interactable() -> Interactable:
	var best: Interactable = null
	var best_d := INF
	for area in reach.get_overlapping_areas():
		if area is Interactable and area.visible and area.prompt() != "":   # e.g. a dog that ignores a child
			var d := reach.global_position.distance_to(area.global_position)
			if d < best_d:
				best_d = d
				best = area
	return best


## The tile in front of Dara (for farming).
func target_cell() -> Vector2i:
	var p := global_position + Vector2(0, -4) + facing.normalized() * REACH_DISTANCE
	return Vector2i(floori(p.x / MapData.TILE), floori(p.y / MapData.TILE))


func _draw() -> void:
	var jump := Vector2(0, -2) if _startled > 0.9 else Vector2.ZERO   # a little start
	var k := 1.0 - _act_t / ACT_TIME   # 0 → 1 through a work animation
	var squash := Vector2.ONE
	if _act_t > 0.0:   # lean into the work: squash down, then spring back
		var s := sin(k * PI) * 0.08
		squash = Vector2(1.0 + s, 1.0 - s)
	draw_set_transform(jump, 0.0, squash)
	var f := _frame if _moving else 0
	Px.person(self, &"dara", facing, 4 if f == 0 and Px.blink(0.4) else f, height())
	if Weather.raining():
		Px.rain_hat(self, Story.is_child())
	draw_set_transform(Vector2.ZERO)
	if _startled > 0.0:   # "!" over his head
		draw_rect(Rect2(-1, -height() - 12, 2, 5), Color("f4d265"))
		draw_rect(Rect2(-1, -height() - 6, 2, 2), Color("f4d265"))
	var eq := Inventory.equipped
	if eq != &"":
		var side := 1.0 if facing.x >= 0 else -1.0
		var hand := Vector2(6 * side, -height() * 0.45)
		var angle := 0.0
		if fishing and eq in Fishing.RODS:   # rod held up and out over the water
			angle = -0.75 * side
			hand += Vector2(2 * side, -2)
		elif _act_t > 0.0:
			match _act_kind:
				&"swing":   # raised high, then brought down hard
					angle = lerpf(-1.4, 0.7, ease(k, 0.4)) * side
					hand += Vector2(0, -4.0 * sin(k * PI))
				&"pour":
					angle = sin(k * PI) * 0.9 * side
		draw_set_transform(hand, angle)
		Px.item_icon(self, eq, Vector2.ZERO, 0.5)
		draw_set_transform(Vector2.ZERO)
