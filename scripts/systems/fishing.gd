class_name Fishing
extends Node2D
## Fishing with a bamboo rod: cast the float onto open water, wait for a bite, strike
## when the float plunges, then reel — hold the button to lift the gold zone under the
## fish and keep it there until the catch meter fills. What bites depends on the water
## (pond, river, lake, flooded paddy), the season and the hour (data/fish/*.tres).
## Walking away or opening a menu reels the line in.

enum State { IDLE, CAST, WAIT, BITE, REEL }

const BITE_WINDOW := 0.9
const ENERGY := 1.0
const REACH_TILES := 3      # how far the float can land
const RODS: Array[StringName] = [&"fishing_rod", &"fine_rod"]
const FINE_ZONE := 0.04     # the peddler's rattan rod: a wider gold zone
const FINE_PULL := 1.2      #   and the catch meter fills faster

var world: World
var state := State.IDLE
var fish: FishData
var water := &""
var zone := 0.5             # reel bar (0..1): centre of the gold zone
var zone_vel := 0.0
var fish_pos := 0.5         # where the fish is pulling on the bar
var progress := 0.0         # catch meter, 0 = gone, 1 = landed
var _float := Vector2.ZERO
var _t := 0.0
var _wait := 0.0
var _nibbles: Array[float] = []
var _fish_target := 0.5
var _retarget := 0.0
var _click := 0.0


func active() -> bool:
	return state != State.IDLE


func zone_half() -> float:
	var fine := FINE_ZONE if Inventory.equipped == &"fine_rod" else 0.0
	return (lerpf(0.2, 0.11, fish.difficulty) if fish else 0.2) + fine


## What bites in `water_kind` right now, picked by weight (null if nothing does).
## At a feeding spot the bigger, harder fish come more often.
static func pick(water_kind: StringName, feeding := false) -> FishData:
	var h := fmod(GameClock.minutes / 60.0, 24.0)
	var options: Array[FishData] = []
	var total := 0.0
	for f: FishData in Db.fish.values():
		if f.bites_in(water_kind, Weather.season()) and f.bites_at(h):
			options.append(f)
			total += _weight(f, feeding)
	var r := randf() * total
	for f in options:
		r -= _weight(f, feeding)
		if r <= 0.0:
			return f
	return options[-1] if not options.is_empty() else null


static func _weight(f: FishData, feeding: bool) -> float:
	return f.weight * (2.5 if feeding and f.difficulty >= 0.4 else 1.0)


## Casts towards the water in front of Dara. Returns false if there is none in reach.
func start() -> bool:
	var p := world.player
	var dir := Vector2i(roundi(p.facing.x), 0) if absf(p.facing.x) > absf(p.facing.y) else Vector2i(0, roundi(signf(p.facing.y)))
	var cell := p.target_cell()
	var best := Vector2i(-1, -1)
	for k in REACH_TILES:
		if world.water_kind(cell + dir * k) == &"":
			break
		best = cell + dir * k
	if best.x < 0:
		return false
	water = world.water_kind(best)
	var spot := world.wildlife.bubble_near(MapData.cell_center(best), 18.0)   # cast onto the bubbles
	_float = (spot.pos if not spot.is_empty() else MapData.cell_center(best)) + Vector2(randf_range(-3, 3), randf_range(-2, 2)).round()
	fish = pick(water, not spot.is_empty())
	var pace := 0.7 if GameClock.hour() in [5, 6, 17, 18] else 1.0   # fish feed at dawn and dusk
	if not spot.is_empty():
		pace *= 0.5
		world.wildlife.bubbles.erase(spot)   # the shoal moves on after this cast
	if Weather.raining():
		pace *= 0.8
	_wait = randf_range(2.5, 7.5) * pace
	_nibbles.clear()
	for i in randi_range(0, 2):
		_nibbles.append(randf_range(0.8, _wait - 0.4))
	state = State.CAST
	_t = 0.0
	p.fishing = true
	Survival.spend_energy(ENERGY)
	Game.current.sfx(&"cast")
	return true


## The interact button while fishing.
func press() -> void:
	match state:
		State.WAIT, State.CAST:
			_end()
			Game.current.toast(tr("MSG_FISH_TOO_SOON"))
		State.BITE:
			state = State.REEL
			_t = 0.0
			zone = 0.3
			zone_vel = 0.0
			fish_pos = 0.5
			_fish_target = randf()
			progress = 0.3
			Game.current.sfx(&"reel")


func cancel() -> void:
	if active():
		_end()


func _end() -> void:
	state = State.IDLE
	world.player.fishing = false
	queue_redraw()


func _process(delta: float) -> void:
	if state == State.IDLE:
		return
	_t += delta
	var p := world.player
	if Input.get_vector("move_left", "move_right", "move_up", "move_down") != Vector2.ZERO or not Inventory.equipped in RODS:
		_end()   # walked off: the line comes in
		return
	match state:
		State.CAST:
			if _t >= 0.45:
				state = State.WAIT
				_t = 0.0
				Fx.splash(world.entities, _float + Vector2(0, 2))
		State.WAIT:
			if _t >= _wait:
				if fish == null:
					_end()
					Game.current.toast(tr("MSG_FISH_NOTHING"))
					return
				state = State.BITE
				_t = 0.0
				Game.current.sfx(&"bite")
				Fx.splash(world.entities, _float + Vector2(0, 2))
		State.BITE:
			if _t > BITE_WINDOW:
				_end()
				Game.current.sfx(&"escape", -6.0)
				Game.current.toast(tr("MSG_FISH_MISSED"))
				return
		State.REEL:
			_reel(delta)
	p.queue_redraw()
	queue_redraw()


## The tug of war: hold to push the zone up the bar, let go and it slides back.
func _reel(delta: float) -> void:
	var d := fish.difficulty
	var half := zone_half()
	var hold := Input.is_action_pressed("interact")
	zone_vel = clampf(zone_vel + (2.4 if hold else -2.0) * delta, -1.3, 1.3)
	zone += zone_vel * delta
	if zone < half:
		zone = half
		zone_vel = maxf(-zone_vel * 0.3, 0.0)
	elif zone > 1.0 - half:
		zone = 1.0 - half
		zone_vel = minf(-zone_vel * 0.3, 0.0)
	_retarget -= delta
	if _retarget <= 0.0:
		_retarget = randf_range(0.5, 1.6) * (1.3 - d)
		_fish_target = clampf(fish_pos + randf_range(-0.6, 0.6) * (0.5 + d), 0.05, 0.95)
	fish_pos = move_toward(fish_pos, _fish_target, delta * (0.22 + d * 0.95))
	var inside := absf(fish_pos - zone) <= half
	var pull := FINE_PULL if Inventory.equipped == &"fine_rod" else 1.0
	progress += ((0.34 - d * 0.12) * pull if inside else -(0.16 + d * 0.14)) * delta
	_click -= delta
	if inside and _click <= 0.0:
		_click = 0.45
		Game.current.sfx(&"reel", -10.0)
	if progress >= 1.0:
		_land()
	elif progress <= 0.0:
		_end()
		Game.current.sfx(&"escape")
		Game.current.toast(tr("MSG_FISH_GOT_AWAY") % Db.item_name(fish.id))


func _land() -> void:
	var f := fish
	_end()
	var cm := roundi(lerpf(f.min_cm, f.max_cm, pow(randf(), 1.7)))
	var first := Progress.count(StringName("fish_" + String(f.id))) == 0
	Inventory.add(f.id)
	if Store.active(&"fishing_luck"):   # a lucky fishing day (rewarded ad): an extra fish
		Inventory.add(f.id, Store.DATA.fishing_luck_extra)
	Progress.add_count(StringName("fish_" + String(f.id)))
	Progress.add_count(&"fish_caught")
	if cm > Progress.count(StringName("fish_cm_" + String(f.id))):
		Progress.counters[StringName("fish_cm_" + String(f.id))] = cm
	if f.legendary and first:
		Progress.add_reputation(2)   # the whole village talks about it
	if first and caught_all():
		Progress.set_flag(&"fish_journal_done")
	Fx.splash(world.entities, _float + Vector2(0, 2))
	Game.current.sfx(&"catch")
	Game.current.hud.show_catch(f.id, cm, first, f.legendary)
	Story.check()


static func caught_all() -> bool:
	for id in Db.fish:
		if Progress.count(StringName("fish_" + String(id))) == 0:
			return false
	return true


func prompt() -> String:
	match state:
		State.CAST, State.WAIT: return tr("PROMPT_FISH_WAIT")
		State.BITE: return tr("PROMPT_FISH_BITE")
		State.REEL: return tr("PROMPT_FISH_REEL")
	return ""


## The rod tip, the line and the float bobbing on the water.
func _draw() -> void:
	if state == State.IDLE:
		return
	var p := world.player
	var side := 1.0 if p.facing.x >= 0 else -1.0
	var tip := p.global_position + Vector2(side * 12.0, -p.height() * 0.45 - 9.0)
	var bob := _float
	match state:
		State.CAST:   # the float flying out in an arc
			var k := clampf(_t / 0.45, 0.0, 1.0)
			bob = tip.lerp(_float, k) + Vector2(0, -sin(k * PI) * 14.0)
		State.WAIT:
			bob.y += roundf(sin(_t * 2.2))
			for n in _nibbles:   # a small tug on the float
				if _t > n and _t < n + 0.25:
					bob.y += 1.0
		State.BITE:
			bob.y += 2.0
		State.REEL:
			bob += Vector2(sin(_t * 17.0) * 2.0, 1.0).round()
	var sag := 0.0 if state in [State.BITE, State.REEL] else 5.0   # slack line sags
	var mid := (tip + bob) / 2.0 + Vector2(0, sag)
	var line := Color(0.97, 0.95, 0.88, 0.75)
	draw_polyline(PackedVector2Array([tip - global_position, mid - global_position, bob - global_position]), line, 1.0)
	if state != State.REEL:
		var f := (bob - global_position).round()
		draw_rect(Rect2(f + Vector2(-1, -3), Vector2(2, 2)), Color("d0584f"))
		draw_rect(Rect2(f + Vector2(-1, -1), Vector2(2, 1)), Color("f7f1e3"))
	if state in [State.BITE, State.REEL]:   # rings where the fish thrashes
		var r := 2.0 + fmod(_t * 8.0, 4.0)
		for i in 8:
			var a := TAU * i / 8.0
			draw_rect(Rect2((bob - global_position + Vector2(cos(a) * r, sin(a) * r * 0.5 + 1)).round(), Vector2.ONE), Color(0.9, 0.97, 1.0, 0.6))
	if state == State.BITE:   # "!" over Dara: strike now
		var head := p.global_position - global_position + Vector2(0, -p.height() - 12)
		draw_rect(Rect2(head + Vector2(-1, 0), Vector2(2, 5)), Color("f4d265"))
		draw_rect(Rect2(head + Vector2(-1, 6), Vector2(2, 2)), Color("f4d265"))
