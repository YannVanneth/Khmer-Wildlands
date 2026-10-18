class_name DayLight
## Time-of-day light shared by the world, the lamps and the effects: the colour the
## world is tinted with, how dark it is, and when the oil lamps in the houses burn.

## [hour, tint] keys (hours run past 24 during a night watch); colours blend in between.
const KEYS := [
	[0.0, Color(0.27, 0.3, 0.52)], [4.75, Color(0.3, 0.32, 0.55)],
	[5.5, Color(0.56, 0.5, 0.72)],     # first light, violet
	[6.25, Color(0.98, 0.78, 0.72)],   # sunrise, rose
	[7.5, Color(1.0, 0.94, 0.86)], [9.0, Color.WHITE], [15.5, Color.WHITE],
	[17.0, Color(1.0, 0.93, 0.82)],
	[18.0, Color(1.0, 0.8, 0.6)],      # golden hour over the paddy
	[18.75, Color(0.84, 0.6, 0.64)],   # dusk
	[19.5, Color(0.48, 0.48, 0.72)],   # blue hour
	[21.0, Color(0.3, 0.33, 0.55)], [24.0, Color(0.27, 0.3, 0.52)], [26.0, Color(0.25, 0.28, 0.5)],
]


static func hours() -> float:
	return GameClock.minutes / 60.0


## The colour the whole world is multiplied by (the CanvasModulate).
static func tint(h := -1.0) -> Color:
	if h < 0.0:
		h = hours()
	var c: Color = KEYS[-1][1]
	for i in KEYS.size() - 1:
		if h >= KEYS[i][0] and h < KEYS[i + 1][0]:
			c = KEYS[i][1].lerp(KEYS[i + 1][1], (h - KEYS[i][0]) / (KEYS[i + 1][0] - KEYS[i][0]))
			break
	if Weather.raining():
		c *= Color(0.72, 0.76, 0.88) if Weather.stormy() else Color(0.8, 0.84, 0.93)
	else:   # moonlight silvers the night; with no moon it is darker
		var dark := darkness(h)
		c = c.lerp(Moon.MOONLIT, Moon.light() * dark * 0.55)
		c *= lerpf(1.0, 0.84, (1.0 - Moon.light()) * dark)
	return c


## 0 in daylight … 1 in the dead of night.
static func darkness(h := -1.0) -> float:
	if h < 0.0:
		h = hours()
	if h < 12.0:
		return 1.0 - smoothstep(4.75, 6.5, h)
	return smoothstep(18.0, 20.0, h)


## How brightly the oil lamps burn in the houses: from dusk until people go to bed,
## and again before dawn when the rice is cooked for the monks.
static func lamps(h := -1.0) -> float:
	if h < 0.0:
		h = hours()
	if h >= 12.0:
		return smoothstep(17.75, 18.75, h) * (1.0 - smoothstep(22.0, 23.0, h))
	return smoothstep(4.25, 4.75, h) * (1.0 - smoothstep(6.0, 6.75, h))


## Fireflies dance on dry, dark evenings.
static func fireflies() -> float:
	return 0.0 if Weather.raining() else smoothstep(0.45, 0.85, darkness()) * (1.15 - 0.35 * Moon.light())
