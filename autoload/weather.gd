extends Node
## Seasons and rain. The year has a wet season and a dry season of 14 days each
## (Dev Guide §2.7). In the wet season the paddy is flooded and rice can be
## planted; rainy days water every garden bed. In the dry season the paddy dries
## out and every crop needs the bucket. Some wet-season rain comes as monsoon
## thunderstorms: heavier rain, gusts of wind and lightning.
## Rain comes in showers: a rainy day has a window when it actually falls (a wet
## morning, the afternoon downpour of the monsoon, a thunderstorm after midday, or rain
## all day). Clouds gather before it; afterwards the ground stays wet for a while and,
## if the sun is out, a rainbow may stand over the fields.

signal changed
signal rain_changed   # a shower began or ended

enum Season { WET, DRY }

const SEASON_DAYS := 14
const RAIN_CHANCE := {Season.WET: 0.4, Season.DRY: 0.05}
const STORM_CHANCE := 0.35        # of wet-season rainy days

var rain_today := false:   # it rains at some point today (set by hand: rain all day)
	set(v):
		rain_today = v
		rain_from = 0.0 if v else -1.0
		rain_to = 48.0 if v else -1.0
var storm_today := false
var rain_from := -1.0        # the hours it rains today
var rain_to := -1.0
var _was_raining := false


func _ready() -> void:
	GameClock.day_started.connect(_on_day_started)


func _process(_delta: float) -> void:
	var now := raining()
	if now != _was_raining:
		_was_raining = now
		rain_changed.emit()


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


func _hours() -> float:
	return GameClock.minutes / 60.0


## Raining right now.
func raining() -> bool:
	var h := _hours()
	return rain_today and h >= rain_from and h < rain_to


func stormy() -> bool:
	return storm_today and raining()


## When today's rain falls: the hours [from, to), or (-1, -1) on a dry day.
func window(day: int) -> Vector2:
	var w := roll(day)
	if not w[0]:
		return Vector2(-1, -1)
	var rng := RandomNumberGenerator.new()
	rng.seed = day * 1543 + 5
	if w[1]:   # a thunderstorm builds up after midday
		var start := rng.randi_range(13, 15)
		return Vector2(start, start + rng.randi_range(2, 4))
	if not is_wet(day):   # a short shower in the dry season
		var s := rng.randi_range(14, 16)
		return Vector2(s, s + 1)
	match rng.randi() % 4:
		0: return Vector2(0, 48)                               # rain all day long
		1: return Vector2(4, rng.randi_range(9, 11))           # a wet morning
	var from := rng.randi_range(12, 16)                        # the monsoon's afternoon downpour
	return Vector2(from, from + rng.randi_range(2, 5))


## How the morning summary describes today's rain: "all", "morning" or "later".
func rain_kind() -> String:
	if not rain_today:
		return ""
	if rain_from <= 0.0 and rain_to >= 24.0:
		return "all"
	return "morning" if rain_from < 6.0 else "later"


## Hours since the rain stopped today (INF if it has not rained yet, or it is still raining).
func since_rain() -> float:
	var h := _hours()
	if not rain_today or raining() or h < rain_to:
		return INF
	return h - rain_to


## 0 before rain is near … 1 under it: clouds gather ahead of a shower and clear after.
func _rain_near() -> float:
	if not rain_today:
		return 0.0
	if raining():
		return 1.0
	var h := _hours()
	if h < rain_from:
		return clampf(1.0 - (rain_from - h) / 1.5, 0.0, 1.0)
	return clampf(1.0 - (h - rain_to) / 1.5, 0.0, 1.0)


## How wet the ground is: soaked in the rain, drying out over two hours after it.
func wetness() -> float:
	if raining():
		return 1.0
	var since := since_rain()
	return clampf(1.0 - since / 2.0, 0.0, 1.0) if since != INF else 0.0


## A rainbow after a daytime shower, while the sun comes out again (0 … 1).
func rainbow() -> float:
	var since := since_rain()
	var h := _hours()
	if since == INF or h < 7.0 or h > 17.5:
		return 0.0
	return clampf(since / 0.3, 0.0, 1.0) * clampf(1.0 - (since - 0.6) / 0.8, 0.0, 1.0)


## How hard the wind blows (trees sway, rain slants): a breeze on clear days, gusts in a storm.
func wind() -> float:
	if stormy():
		return 1.6
	var calm := 0.45 if is_wet() else 0.3
	return lerpf(calm, 1.2 if storm_today else 0.8, _rain_near())


## How parched the land looks (0 lush … 1 dry): it builds up through the dry season and
## the first days of rain wash it green again.
func dryness() -> float:
	if is_wet():
		return clampf(1.0 - (day_of_season() - 1) / 2.0, 0.0, 1.0) if GameClock.day > SEASON_DAYS else 0.0
	return clampf(day_of_season() / 5.0, 0.0, 1.0)


## How much of the sky is cloud (0 clear … 1 overcast).
func cloud_cover() -> float:
	return lerpf(0.42 if is_wet() else 0.28, 0.9, _rain_near())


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
	_set_window(day)
	if rain_today:
		FarmState.rain()
	changed.emit()


func _set_window(day: int) -> void:
	var win := window(day)
	if rain_today and win.x >= 0.0:
		rain_from = win.x
		rain_to = win.y


func to_save() -> Dictionary:
	return {"rain": rain_today, "storm": storm_today}


func from_save(d: Dictionary) -> void:
	rain_today = bool(d.get("rain", false))
	storm_today = bool(d.get("storm", false))
	_set_window(GameClock.day)
	changed.emit()
