class_name Npc
extends Interactable
## A villager. Ambles around their spot like a farming-game NPC, stops and turns
## to face Dara when he comes close, and talks through Game.talk().
## Background villagers follow a daily routine from the layout's ROUTINES: they leave
## the house at dawn, walk the roads to work (field, pier, stall, well, pagoda),
## come home to eat at midday, go back to work and go inside at dusk.


const SPEED := 12.0
const WALK_SPEED := 20.0      # on the way somewhere
const SET_OFF := 90   # minutes after the day's first routine slot starts that a villager is still on the way
## Activities that move about a little while working, and how far.
const ROAM := {&"farm": 10.0, &"play": -1.0, &"herd": 14.0, &"water": 4.0}
## Activities with a greeting of their own (BUBBLE_WORK_<ACT>).
const WORK_BUBBLES: Array[StringName] = [&"farm", &"fish", &"sell", &"study", &"eat", &"water", &"herd", &"cheer"]
const NOTICE := 34.0          # turns to look at Dara
const GREET_RADIUS := 56.0    # notices him and calls out a greeting
const GREET_EVERY := 180      # game minutes between greetings from the same person

const CHILDREN: Array[StringName] = [&"pich", &"bora", &"samnang", &"kid_boy", &"kid_girl"]
## Story characters (family, traders) keep house hours too: out from WAKE, inside at their
## bedtime (hours); the family sits out in the evening, the stalls close at six.
const WAKE := 5.5
const BEDTIME := {&"grandma": 21.0, &"mother": 20.5, &"father": 20.5, &"trader": 18.0, &"heng": 18.0}
const BEDTIME_DEFAULT := 19.5

var npc_id: StringName
var ambient := false          # a villager going about the day (not part of the story)
var present := true           # story characters: in this chapter / on this day at all
var is_child := false
var facing := Vector2.DOWN
var height := 26.0
var home := Vector2.ZERO
var wanders := true
var wander_radius := 14.0
var _target := Vector2.ZERO
var _wait := 0.0
var _frame := 0
var _anim := 0.0
var _bubble := ""
var _bubble_t := 0.0
var _hop := 0.0
var _last_greet := -100000
var routine: Array = []       # [[hour, tile x, tile y, activity], ...]; the last entry is "home"
var activity: StringName = &""
var _slot := -2
var _last_min := -1
var _path := PackedVector2Array()
var _inside := false
var _work_t := 0.0
var _base_wander := 14.0
var _cheer_t := 1.0
var _storm := false   # sheltering from a thunderstorm under the house


func setup(id: StringName, at: Vector2, h := 26.0) -> void:
	npc_id = id
	is_child = id in CHILDREN
	if is_child:
		h = 20.0
	position = at
	home = at
	_target = at
	height = h
	add_hitbox(Vector2(16, h))
	add_solid(Vector2(10, 5))
	_wait = randf_range(1.0, 4.0)


## Starts the routine afresh (a new routine was set, e.g. for a festival day).
func restart_routine() -> void:
	_slot = -2
	_last_min = -1


## Moves the villager (for story scenes / chapter changes) and resets their wander.
func place(at: Vector2) -> void:
	position = at
	home = at
	_target = at


## Shows or hides the villager (indoors), switching off their solid footprint too.
func _set_out(out: bool) -> void:
	_inside = not out
	if out == visible:
		return
	visible = out
	set_deferred("monitorable", out)
	for c in get_children():   # nobody to bump into at night
		if c is StaticBody2D:
			c.process_mode = Node.PROCESS_MODE_INHERIT if out else Node.PROCESS_MODE_DISABLED


## A story character is here today (World.refresh_cast); still only out in waking hours.
func set_present(on: bool) -> void:
	present = on
	_set_out(on and awake())


## Story characters' waking hours (later on the Water Festival night, for the lanterns).
## The mekhum stays out while a story scene needs him.
func awake() -> bool:
	if npc_id == &"mekhum" and Progress.has_flag(&"mekhum_here"):
		return true
	var h := GameClock.minutes / 60.0   # past 24 during a night watch: still night
	var bed: float = BEDTIME.get(npc_id, BEDTIME_DEFAULT)
	if Village.festival() == &"water_festival":
		bed = maxf(bed, 21.5)
	return h >= WAKE and h < bed


## Index of the routine entry for game minute `m` (-1 = before the first: still at home).
func _slot_at(m: int) -> int:
	var s := -1
	for i in routine.size():
		if m >= roundi(float(routine[i][0]) * 60.0):
			s = i
	return s


func _update_routine() -> void:
	var m := GameClock.minutes
	if m == _last_min and Weather.stormy() == _storm:
		return
	var jumped := _last_min < 0 or absi(m - _last_min) > 20   # slept, loaded, fainted…
	_last_min = m
	var s := _slot_at(m)
	var storm := Weather.stormy()
	if storm != _storm:   # a storm broke (or passed): think again where to be
		_storm = storm
		_slot = -2
	if s == _slot:
		if jumped and not _path.is_empty():   # time skipped while walking: already there
			position = _path[-1]
			_path.clear()
			_arrive()
		return
	_slot = s
	var world: World = Game.current.world
	var e: Array = routine[s] if s >= 0 else routine[-1]
	var home_e: Array = routine[-1]
	activity = StringName(e[3])
	var goal := world.spot_for(e[1], e[2])
	if _storm and s >= 0 and activity != &"home":   # everyone hurries home to shelter under the house
		goal = world.spot_for(home_e[1], home_e[2]) + Vector2(0, 6)
		activity = &"shelter"
	var set_off := s == 0 and m - roundi(float(e[0]) * 60.0) < SET_OFF   # (later on, already at work)
	if jumped and (s < 0 or set_off or activity == &"home"):
		# a new morning: start from the doorstep and walk out to work
		position = world.spot_for(home_e[1], home_e[2])
		_set_out(s >= 0 and activity != &"home")
		_path = world.find_path(position, goal) if not _inside else PackedVector2Array()
	elif jumped:
		position = goal
		_path.clear()
		_arrive()
	else:
		_set_out(true)
		_path = world.find_path(position, goal)
	if _path.is_empty() and not jumped:
		_arrive()


## Reached the routine spot: settle into the activity.
func _arrive() -> void:
	home = position
	_target = position
	if activity == &"home":
		_set_out(false)   # goes inside
		return
	_set_out(true)
	var roam: float = ROAM.get(activity, 0.0)
	wander_radius = _base_wander if roam < 0.0 else roam
	wanders = roam != 0.0
	match activity:
		&"pray", &"study": facing = Vector2.UP
		&"offer": facing = Game.current.world.L.FESTIVAL.get("sel_dir", Vector2.UP)   # towards the pagoda
		&"fish": facing = Vector2.RIGHT
		&"sell", &"eat", &"weave", &"mend", &"rest", &"shelter": facing = Vector2.DOWN


func _walk_path(delta: float) -> void:
	var next := _path[0]
	var d := position.distance_to(next)
	var step := WALK_SPEED * delta
	if d <= step:
		position = next
		_path.remove_at(0)
		if _path.is_empty():
			_arrive()
		return
	facing = (next - position) / d
	position += facing * step


func _process(delta: float) -> void:
	if ambient and not routine.is_empty() and Game.current and Game.current.world:
		_update_routine()
	elif ambient:   # no routine: out in daylight, home after dark
		_set_out(GameClock.minutes >= 6 * 60 and GameClock.minutes < 19 * 60)
	else:   # the family, traders and story characters go inside at night too
		_set_out(present and awake())
	_work_t += delta
	if activity == &"cheer" and _path.is_empty() and visible:   # watching the race: little jumps of joy
		_cheer_t -= delta
		if _cheer_t <= 0.0:
			_cheer_t = randf_range(0.7, 2.2)
			_hop = 0.25
	var player: Node2D = Game.current.world.player if Game.current and Game.current.world else null
	_bubble_t -= delta
	_hop = maxf(_hop - delta, 0.0)
	if player and visible and player.global_position.distance_to(global_position) < GREET_RADIUS:
		_maybe_greet()
	var moving := false
	if not _path.is_empty():   # on the way to work / home: greets but keeps walking
		_walk_path(delta)
		moving = true
	elif player and player.global_position.distance_to(global_position) < NOTICE:
		facing = (player.global_position - global_position).normalized()   # look at Dara
	elif wanders:
		if position.distance_to(_target) > 0.6:
			var dir := (_target - position).normalized()
			position += dir * minf(SPEED * delta, position.distance_to(_target))
			facing = dir
			moving = true
		else:
			_wait -= delta
			if _wait <= 0.0:
				_wait = randf_range(2.0, 6.0)
				_target = home + Vector2(randf_range(-wander_radius, wander_radius), randf_range(-wander_radius * 0.6, wander_radius * 0.6))
	if moving:
		_anim += delta
		if _anim > 0.16:
			_anim = 0.0
			_frame = (_frame + 1) % 4
	else:
		_frame = 0
	queue_redraw()


## Says something short in a bubble over their head.
func bubble(text: String, secs := 2.6) -> void:
	if text == "":
		return
	_bubble = text
	_bubble_t = secs
	_hop = 0.25
	queue_redraw()


## One greeting at a time: neighbours standing together take turns calling out.
static var _last_bubble_ms := -100000


func _maybe_greet() -> void:
	var now := GameClock.day * 1440 + GameClock.minutes
	if now - _last_greet < GREET_EVERY or (Game.current and Game.current.is_busy()):
		return
	if Time.get_ticks_msec() - _last_bubble_ms < 1800:
		return
	_last_greet = now
	_last_bubble_ms = Time.get_ticks_msec()
	bubble(tr(greeting_key()))


## What this person calls out when they notice Dara.
func greeting_key() -> String:
	match npc_id:
		&"grandma": return "BUBBLE_GRANDMA"
		&"mother":
			for o in Story.objectives():
				if not o.done and Story.is_child():
					return "BUBBLE_MOTHER_CHORES"
			return "BUBBLE_MOTHER"
		&"father": return "BUBBLE_FATHER"
		&"trader", &"mealea", &"sophea", &"lim": return "BUBBLE_TRADER"
		&"vannak": return "BUBBLE_VANNAK"
		&"ta_mao", &"chea": return "BUBBLE_ELDER"
		&"mekhum": return ""
	if ambient and _path.is_empty() and activity in WORK_BUBBLES:
		return "BUBBLE_WORK_%s" % String(activity).to_upper()
	if is_child:
		return "BUBBLE_KIDS_%d" % (posmod(hash(String(npc_id)) + GameClock.day, 2) + 1)
	return "BUBBLE_HELLO_%d" % (posmod(hash(String(npc_id)) + GameClock.day, 3) + 1)


func prompt() -> String:
	return tr("PROMPT_TALK") % tr("NPC_" + String(npc_id).to_upper())


func interact(player: Node) -> void:
	facing = (player.global_position - global_position).normalized()
	_target = position
	queue_redraw()
	Game.current.talk(npc_id)


func _draw() -> void:
	var hop := -sin(_hop / 0.25 * PI) * 2.0 if _hop > 0.0 else 0.0   # a happy little hop
	var bob := 0.0
	if _path.is_empty() and activity in [&"farm", &"mend", &"weave"]:
		bob = -absf(sin(_work_t * 3.0)) * 1.0   # bending to the work
	draw_set_transform(Vector2(0, hop + bob))
	var blink := _frame == 0 and Px.blink(float(posmod(hash(String(npc_id)), 997)) / 97.0)
	Px.person(self, npc_id, facing, 4 if blink else _frame, height)
	if Weather.raining() and npc_id != &"monk":   # straw hats against the rain
		Px.rain_hat(self, is_child or height < 22.0)
	draw_set_transform(Vector2.ZERO)
	if ambient and _path.is_empty():
		_draw_work()
	if _bubble_t > 0.0:
		Bubble.draw(self, _bubble, -height, clampf(_bubble_t * 2.0, 0.0, 1.0))
	elif ambient and visible and not Story.is_child() and not Village.heart_event(npc_id).is_empty():
		var lift := roundf(sin(_work_t * 3.0))   # a little heart: they have something to tell Dara
		draw_texture_rect(Px.tex("ui/icon_heart"), Rect2(-4, -height - 11 + lift, 8, 8), false)


## Sets how far this villager ambles from their spot.
func set_wander(radius: float) -> void:
	wander_radius = radius
	_base_wander = radius
	wanders = radius > 0.0


## The tool or task in hand, so you can see who is doing what.
func _draw_work() -> void:
	var side := -1.0 if facing.x < -0.1 else 1.0
	var hand := Vector2(6 * side, -height * 0.45)
	match activity:
		&"farm":
			var swing := sin(_work_t * 3.0) * 2.5
			Px.item_icon(self, &"hoe", hand + Vector2(0, swing), 0.6)
		&"water":
			Px.item_icon(self, &"bucket", hand + Vector2(0, 3), 0.55)
		&"eat":
			Px.item_icon(self, &"bowl_of_rice", Vector2(0, -height * 0.4), 0.55)
		&"offer":   # rice and flowers for the monks, and an incense stick
			Px.item_icon(self, &"bowl_of_rice", hand + Vector2(0, 2), 0.5)
			draw_line(hand + Vector2(-2 * side, -1), hand + Vector2(-2 * side, -7), Color("c9a25b"), 1.0)
			draw_rect(Rect2(hand + Vector2(-2 * side - 0.5, -8), Vector2(1, 1)), Color("f7a943"))
		&"weave":
			Px.item_icon(self, &"krama", Vector2(0, -4), 0.7)
		&"mend":
			Px.item_icon(self, &"fish_trap", Vector2(7 * side, -4), 0.6)
		&"fish":   # a bamboo rod and a line bobbing on the water
			var tip := Vector2(20 * side, -height * 0.8)
			draw_line(Vector2(3 * side, -height * 0.45), tip, Color("82a046"), 1.0)
			var float_pos := Vector2(26 * side, 2 + sin(_work_t * 2.0))
			draw_line(tip, float_pos, Color(1, 1, 1, 0.5), 1.0)
			draw_rect(Rect2(float_pos - Vector2(1, 1), Vector2(2, 2)), Color("d0584f"))
		&"study":   # a palm-leaf manuscript
			draw_rect(Rect2(-4, -height * 0.5, 8, 3), Color("cdb27a"))
			draw_rect(Rect2(-4, -height * 0.5 + 1, 8, 1), Color("b0955e"))
		&"pray":   # an incense stick with a glowing tip
			draw_line(Vector2(0, -height * 0.45), Vector2(0, -height * 0.45 - 6), Color("c9a25b"), 1.0)
			draw_rect(Rect2(-0.5, -height * 0.45 - 7, 1, 1), Color("f7a943"))
		&"herd":   # a long switch for the buffalo
			draw_line(Vector2(4 * side, -height * 0.4), Vector2(14 * side, -height * 0.9), Color("845537"), 1.0)
