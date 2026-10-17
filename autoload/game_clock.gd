extends Node
## Game time. One game minute = REAL_SECONDS_PER_GAME_MINUTE real seconds.
## The clock stops whenever the tree is paused (menus, dialogue).

signal minute_passed(total_minutes: int)
signal hour_changed(hour: int)
signal night_passed(day: int)   # emitted just before the day number advances
signal day_started(day: int)

const REAL_SECONDS_PER_GAME_MINUTE := 0.7   # 6:00–24:00 ≈ 12.6 real minutes
const DAY_START := 6 * 60
const MIDNIGHT := 24 * 60
const WATCH_END := 26 * 60                  # 02:00, end of a night watch

var day := 1
var minutes := DAY_START                    # minutes since midnight of `day` (may exceed 24h during a watch)
var running := true
var watching := false                       # night watch keeps the clock going past midnight
var in_transition := false                  # true while one day turns into the next (overnight events)
var _acc := 0.0


func reset() -> void:
	day = 1
	minutes = DAY_START
	watching = false
	_acc = 0.0


func _process(delta: float) -> void:
	if not running or not SaveManager.in_game:   # the clock stops on the title screen
		return
	_acc += delta
	while _acc >= REAL_SECONDS_PER_GAME_MINUTE:
		_acc -= REAL_SECONDS_PER_GAME_MINUTE
		minutes += 1
		minute_passed.emit(minutes)
		if minutes % 60 == 0:
			hour_changed.emit(hour())
		if minutes >= (WATCH_END if watching else MIDNIGHT):
			# Too late: Dara falls asleep where he stands and is carried home.
			sleep(0.7 if watching else 0.5)
			return


func hour() -> int:
	return (minutes / 60) % 24


func time_text() -> String:
	return "%02d:%02d" % [hour(), minutes % 60]


func is_night() -> bool:
	return minutes >= 19 * 60 or minutes < 5 * 60


## Ends the day. energy_ratio is the share of max energy restored.
func sleep(energy_ratio: float = 1.0) -> void:
	watching = false
	in_transition = true
	night_passed.emit(day)
	day += 1
	minutes = DAY_START
	_acc = 0.0
	Survival.wake(energy_ratio)
	day_started.emit(day)
	in_transition = false


func to_save() -> Dictionary:
	return {"day": day, "minutes": minutes}


func from_save(d: Dictionary) -> void:
	day = int(d.get("day", 1))
	minutes = mini(int(d.get("minutes", DAY_START)), MIDNIGHT - 1)   # a save made during a night watch
	watching = false
