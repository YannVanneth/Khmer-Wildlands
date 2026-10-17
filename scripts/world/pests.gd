extends Node2D
## Birds by day (Chapter 1+), boar raids by night (Chapter 2+).
## At 19:00 the player chooses: keep watch (play the night) or sleep (auto-resolve:
## damage = threat power − defence score, applied to random crop tiles).

var BOAR_SPAWN_Y: float = MapData.layout().BOAR_Y * MapData.TILE

var world: Node
var watching := false
var _spawn_at: Array[int] = []     # minutes at which the remaining boars appear
var _boars: Array[Boar] = []
var _dog_cooldown := 0.0


func _ready() -> void:
	GameClock.day_started.connect(_on_day_started)
	GameClock.hour_changed.connect(_on_hour)
	GameClock.minute_passed.connect(_on_minute)
	GameClock.night_passed.connect(_on_night_passed)


func threat_power() -> int:
	return Progress.count(&"threat_power")


func _roll_threat() -> void:
	var power := 0
	if Story.chapter >= Story.Chapter.BUFFALO_NIGHT and not FarmState.crop_cells(1).is_empty():
		power = randi_range(0, 2) + (1 if not FarmState.crop_cells(2).is_empty() else 0)
	Progress.counters[&"threat_power"] = power


func _on_day_started(_day: int) -> void:
	_roll_threat()


func _on_hour(h: int) -> void:
	if Story.chapter >= Story.Chapter.LONG_ROAD and h >= 8 and h <= 16:
		_maybe_spawn_bird()
	if h == 17 and threat_power() >= 2:
		Game.current.toast(tr("MSG_BOAR_TRACKS"))
	if h == 19 and threat_power() > 0 and not watching:
		Game.current.ask_night_choice()


func _maybe_spawn_bird() -> void:
	var birds := get_tree().get_nodes_in_group(&"birds").size()
	var chance := 0.2 if Progress.level(&"scarecrow") >= 1 else 0.55
	var cells := FarmState.crop_cells(1)
	if birds >= 2 or cells.is_empty() or randf() > chance:
		return
	var b := Bird.new()
	b.setup(cells.pick_random())
	b.add_to_group(&"birds")
	world.entities.add_child(b)


func start_watch() -> void:
	watching = true
	GameClock.watching = true
	_spawn_at.clear()
	for i in threat_power():
		_spawn_at.append(randi_range(GameClock.minutes + 20, 25 * 60))
	_spawn_at.sort()
	Game.current.toast(tr("MSG_WATCH_STARTED"))


func _on_minute(m: int) -> void:
	while watching and not _spawn_at.is_empty() and m >= _spawn_at[0]:
		_spawn_at.pop_front()
		_spawn_boar()
	if watching and _spawn_at.is_empty() and _boars.is_empty() and m >= 21 * 60:
		watching = false
		GameClock.watching = false   # go to bed normally now
		Progress.counters[&"threat_power"] = 0
		Game.current.toast(tr("MSG_WATCH_CLEAR"))


func _spawn_boar() -> void:
	var cells := FarmState.crop_cells(0)
	if cells.is_empty():
		return
	var target: Vector2i = cells.pick_random()
	var b := Boar.new()
	b.setup(Vector2(target.x * MapData.TILE + randf_range(-40, 40), BOAR_SPAWN_Y), target)
	b.finished.connect(func(x: Boar) -> void: _boars.erase(x))
	_boars.append(b)
	world.entities.add_child(b)
	Game.current.sfx(&"boar")


func _process(delta: float) -> void:
	if not watching or not Progress.has_flag(&"has_dog") or _boars.is_empty():
		return
	_dog_cooldown -= delta
	if _dog_cooldown <= 0.0:
		_dog_cooldown = 12.0
		var b: Boar = _boars.pick_random()
		world.dog_chase(b.global_position)
		b.scare()
		Game.current.toast(tr("MSG_DOG_CHASED"))


func _on_night_passed(_day: int) -> void:
	# Boars still to come (or still in the field) are resolved as if Dara slept.
	var power := threat_power() if not watching else _spawn_at.size() + _boars.size()
	watching = false
	_spawn_at.clear()
	for b in _boars:
		b.queue_free()
	_boars.clear()
	for b in get_tree().get_nodes_in_group(&"birds"):
		b.queue_free()
	Progress.counters[&"threat_power"] = 0
	if power <= 0:
		return
	var defence: int = world.defence_score()
	var damage := maxi(0, power - defence)
	world.wear_fences()
	var cells := FarmState.crop_cells(0)
	cells.shuffle()
	for i in mini(damage, cells.size()):
		FarmState.set_back(cells[i])
	if damage > 0:
		Story.message.emit(tr("MSG_RAID_DAMAGE") % damage)
	else:
		Story.message.emit(tr("MSG_RAID_HELD"))
