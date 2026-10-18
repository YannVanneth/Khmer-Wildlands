class_name FishData
extends Resource
## One kind of fish (or prawn, or eel) Dara can catch: where and when it bites, how
## hard it fights on the line, and how big it grows. Its item is data/items/<id>.tres.

@export var id: StringName
@export var waters: Array[StringName] = []    # pond, river, lake, paddy
@export var season: int = -1                  # Weather.Season it bites in, -1 = all year
@export var from_hour := 0.0                  # bites from … (a range past midnight wraps,
@export var to_hour := 24.0                   # e.g. 18 → 6 = at night)
@export var weight := 10.0                    # how common, against the others biting there
@export var difficulty := 0.3                 # 0 = gentle … 1 = fights like a giant
@export var min_cm := 8
@export var max_cm := 15
@export var legendary := false


func bites_at(hour: float) -> bool:
	if from_hour <= to_hour:
		return hour >= from_hour and hour < to_hour
	return hour >= from_hour or hour < to_hour


func bites_in(water: StringName, season_now: int) -> bool:
	return water in waters and (season < 0 or season == season_now)
