extends Node
## Seasons and rain. The year has a wet season and a dry season of 14 days each
## (Dev Guide §2.7). In the wet season the paddy is flooded and rice can be
## planted; rainy days water every garden bed. In the dry season the paddy dries
## out and every crop needs the bucket. Some wet-season rain comes as monsoon
## thunderstorms: heavier rain, gusts of wind and lightning.

signal changed

enum Season { WET, DRY }

const SEASON_DAYS := 14
const RAIN_CHANCE := {Season.WET: 0.4, Season.DRY: 0.05}
const STORM_CHANCE := 0.35        # of wet-season rainy days

var rain_today := false
var storm_today := false


func _ready() -> void:
	GameClock.day_started.connect(_on_day_started)


func reset() -> void:
	rain_today = false
	storm_today = false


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


func stormy() -> bool:
	return rain_today and storm_today


## How hard the wind blows (trees sway, rain slants): a breeze on clear days, gusts in a storm.
func wind() -> float:
	if stormy():
		return 1.6
	if rain_today:
		return 0.8
	return 0.45 if is_wet() else 0.3


## How parched the land looks (0 lush … 1 dry): it builds up through the dry season and
## the first days of rain wash it green again.
func dryness() -> float:
	if is_wet():
		return clampf(1.0 - (day_of_season() - 1) / 2.0, 0.0, 1.0) if GameClock.day > SEASON_DAYS else 0.0
	return clampf(day_of_season() / 5.0, 0.0, 1.0)


## How much of the sky is cloud (0 clear … 1 overcast).
func cloud_cover() -> float:
	if rain_today:
		return 0.9
	return 0.42 if is_wet() else 0.28


func season_name() -> String:
	return tr("SEASON_WET") if is_wet() else tr("SEASON_DRY")


## Re-rolls today's weather (used when the story jumps days ahead).
func refresh_today() -> void:
	_on_day_started(GameClock.day)


## The weather `day` brings: [rain, storm] — the same every time it is asked.
func roll(day: int) -> Array[bool]:
	var rng := RandomNumberGenerator.new()
	rng.seed = day * 7919 + 17
	var rain: bool = rng.randf() < RAIN_CHANCE[season(day)]
	if (day - 1) % SEASON_DAYS == SEASON_DAYS - 1:   # the festival at the season's end gets fair weather
		rain = false
	return [rain, rain and is_wet(day) and rng.randf() < STORM_CHANCE]


func _on_day_started(day: int) -> void:
	var w := roll(day)
	rain_today = w[0]
	storm_today = w[1]
	if rain_today:
		FarmState.rain()
	changed.emit()


func to_save() -> Dictionary:
	return {"rain": rain_today, "storm": storm_today}


func from_save(d: Dictionary) -> void:
	rain_today = bool(d.get("rain", false))
	storm_today = bool(d.get("storm", false))
	changed.emit()
