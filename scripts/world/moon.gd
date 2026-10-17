class_name Moon
## The moon over the village. A lunar month is 28 game days, so the Water Festival (the
## full moon of Kadeuk, day 14 of each year) always falls on a full moon. Moonlit nights
## are brighter and silvery, nights without a moon darker. The Buddhist holy days (thngai
## sel) come on the 8th and the 15th of the waxing and of the waning moon: neighbours go
## to the pagoda in the morning, and food offered to the monks then brings more merit.

const MONTH := 28
const SEL_DAYS: Array[int] = [8, 15, 22, 28]   # lunar days: waxing 8th, full moon, waning 8th, new moon
const MOONLIT := Color(0.52, 0.58, 0.8)        # the night tint under a full moon


## Day of the lunar month, 1 (new moon) … 15 (full moon) … 28.
static func lunar_day(day := -1) -> int:
	if day < 0:
		day = GameClock.day
	return posmod(day, MONTH) + 1


## How full the moon is: 0 new … 1 full.
static func light(day := -1) -> float:
	return (1.0 - cos(TAU * float(lunar_day(day) - 1) / MONTH)) / 2.0


## Which of the 8 phase pictures (0 new, 4 full; 1-3 waxing, 5-7 waning).
static func phase(day := -1) -> int:
	return int(roundf(float(lunar_day(day) - 1) / MONTH * 8.0)) % 8


static func is_sel(day := -1) -> bool:
	return lunar_day(day) in SEL_DAYS


## How much moonlight there is right now (0 by day, under clouds, or with no moon).
static func shine() -> float:
	if Weather.raining():
		return 0.0
	return light() * DayLight.darkness()
