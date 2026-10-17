extends Node
## Hunger, energy and health. Fainting is never game over: Dara wakes at home.

signal stats_changed
signal fainted(lost: Dictionary)

const HUNGER_PER_MINUTE := 0.07        # full → empty in about one game day
const STARVING_HEALTH_PER_MINUTE := 0.15
const SLEEP_HUNGER_COST := 15.0

var hunger := 100.0
var energy := 60.0
var health := 100.0
var max_energy := 60.0                 # set by Story from Dara's age
var buff: StringName = &""             # from a good meal (ItemData.buff)
var buff_food: StringName = &""        # the dish that gave it (shown in the HUD)
var buff_until := 0                    # absolute game minute it wears off

const STRONG_ENERGY := 0.6             # "well fed": work tires Dara less
const SWIFT_SPEED := 1.15              # "light on his feet": walks faster


func _ready() -> void:
	GameClock.minute_passed.connect(func(_m: int) -> void: _tick())


func reset() -> void:
	hunger = 100.0
	health = 100.0
	energy = max_energy
	buff = &""
	buff_food = &""
	buff_until = 0
	stats_changed.emit()


static func now() -> int:
	return GameClock.day * 1440 + GameClock.minutes


## The meal's effect still going, or &"".
func active_buff() -> StringName:
	return buff if buff != &"" and now() < buff_until else &""


func buff_minutes_left() -> int:
	return maxi(buff_until - now(), 0) if active_buff() != &"" else 0


func _tick() -> void:
	hunger = maxf(hunger - HUNGER_PER_MINUTE, 0.0)
	energy = maxf(energy - preload("res://scripts/world/challenges.gd").heat_drain(), -20.0)   # dry-season midday sun
	if hunger <= 0.0 or energy < 0.0:
		health -= STARVING_HEALTH_PER_MINUTE
	if health <= 0.0:
		faint()
		return
	stats_changed.emit()


func spend_energy(cost: float) -> void:
	if active_buff() == &"strong":
		cost *= STRONG_ENERGY
	energy = maxf(energy - cost, -20.0)
	stats_changed.emit()


## `lethal` = false for small dangers (leeches, snakes): they hurt but never make Dara faint.
func damage(amount: float, lethal := true) -> void:
	health = health - amount if lethal else maxf(health - amount, 1.0)
	if health <= 0.0:
		faint()
	else:
		stats_changed.emit()


func eat(id: StringName) -> bool:
	var it := Db.item(id)
	if it == null or not it.is_edible() or not Inventory.remove(id):
		return false
	hunger = minf(hunger + it.food_hunger, 100.0)
	energy = minf(energy + it.food_energy, max_energy)
	health = minf(health + it.food_health, 100.0)
	if it.buff != &"":
		buff = it.buff
		buff_food = id
		buff_until = now() + it.buff_minutes
	stats_changed.emit()
	return true


func wake(energy_ratio: float) -> void:
	energy = max_energy * energy_ratio
	health = minf(health + 20.0 * energy_ratio, 100.0)   # a night's rest heals a little
	hunger = maxf(hunger - SLEEP_HUNGER_COST, 0.0)
	stats_changed.emit()


func faint() -> void:
	var lost := Inventory.lose_share(0.25)
	hunger = maxf(hunger, 30.0)
	health = 50.0
	GameClock.sleep(0.8)
	health = 50.0   # a faint is not a restful night: wake at exactly half health
	stats_changed.emit()
	fainted.emit(lost)


func to_save() -> Dictionary:
	return {"hunger": hunger, "energy": energy, "health": health, "buff": buff, "buff_food": buff_food,
		"buff_until": buff_until}


func from_save(d: Dictionary) -> void:
	hunger = float(d.get("hunger", 100.0))
	energy = float(d.get("energy", max_energy))
	health = float(d.get("health", 100.0))
	buff = StringName(d.get("buff", ""))
	buff_food = StringName(d.get("buff_food", ""))
	buff_until = int(d.get("buff_until", 0))
	stats_changed.emit()
