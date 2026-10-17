extends Node
## Seasons and rain. The year has a wet season and a dry season of 14 days each
## (Dev Guide §2.7). In the wet season the paddy is flooded and rice can be
## planted; rainy days water every garden bed. In the dry season the paddy dries
## out and every crop needs the bucket.

signal changed

enum Season { WET, DRY }

const SEASON_DAYS := 14
const RAIN_CHANCE := {Season.WET: 0.4, Season.DRY: 0.05}

var rain_today := false


func _ready() -> void:
	GameClock.day_started.connect(_on_day_started)


func reset() -> void:
	rain_today = false


func season(day := -1) -> int:
	var d := GameClock.day if day < 0 else day
	return Season.WET if ((d - 1) / SEASON_DAYS) % 2 == 0 else Season.DRY


func is_wet(day := -1) -> bool:
	return season(day) == Season.WET


## 1-based day within the current season.
func day_of_season() -> int:
	return (GameClock.day - 1) % SEASON_DAYS + 1


func days_left_in_season() -> int:
	return SEASON_DAYS - day_of_season() + 1


func raining() -> bool:
	return rain_today


func season_name() -> String:
	return tr("SEASON_WET") if is_wet() else tr("SEASON_DRY")


## Re-rolls today's weather (used when the story jumps days ahead).
func refresh_today() -> void:
	_on_day_started(GameClock.day)


func _on_day_started(day: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = day * 7919 + 17
	rain_today = rng.randf() < RAIN_CHANCE[season()]
	if rain_today:
		FarmState.rain()
	changed.emit()


func to_save() -> Dictionary:
	return {"rain": rain_today}


func from_save(d: Dictionary) -> void:
	rain_today = bool(d.get("rain", false))
	changed.emit()
