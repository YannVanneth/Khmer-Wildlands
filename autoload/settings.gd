extends Node
## Player preferences (language, touch controls). Stored apart from the save game.

const PATH := "user://settings.cfg"

signal changed

## Camera zoom levels. 1.5 shows about 20×11 tiles on a phone, like most farming games.
const ZOOM_STEPS: Array[float] = [1.0, 1.25, 1.5, 2.0, 2.5]

var locale := "en"
var touch_controls := false
var zoom := 1.5           # camera zoom on Dara
var music_volume := 0.8
var sfx_volume := 1.0
var hints := true        # guiding arrow towards the next chore
var effects := true      # rich effects (lights, clouds, mist, swaying plants); off for older phones
var effects_chosen := false   # the player picked it; otherwise a slow phone may switch to simple


func _ready() -> void:
	touch_controls = DisplayServer.is_touchscreen_available()
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		locale = cfg.get_value("general", "locale", locale)
		touch_controls = cfg.get_value("general", "touch_controls", touch_controls)
		zoom = clampf(cfg.get_value("general", "zoom", zoom), ZOOM_STEPS[0], ZOOM_STEPS[-1])
		music_volume = cfg.get_value("general", "music_volume", music_volume)
		sfx_volume = cfg.get_value("general", "sfx_volume", sfx_volume)
		hints = cfg.get_value("general", "hints", hints)
		effects = cfg.get_value("general", "effects", effects)
		effects_chosen = cfg.get_value("general", "effects_chosen", effects_chosen)
	TranslationServer.set_locale(locale)


func set_locale(l: String) -> void:
	locale = l
	TranslationServer.set_locale(l)
	save()


func toggle_locale() -> void:
	set_locale("km" if locale == "en" else "en")


func set_touch_controls(on: bool) -> void:
	touch_controls = on
	save()


## Steps the camera zoom up (+1) or down (-1) through ZOOM_STEPS.
func step_zoom(dir: int) -> void:
	set_zoom(ZOOM_STEPS[clampi(_nearest_zoom_step() + dir, 0, ZOOM_STEPS.size() - 1)])


func cycle_zoom() -> void:
	set_zoom(ZOOM_STEPS[(_nearest_zoom_step() + 1) % ZOOM_STEPS.size()])


## Any zoom between the smallest and largest step (pinch gesture). persist=false
## while the fingers are still moving; save once they lift.
func set_zoom(z: float, persist := true) -> void:
	zoom = clampf(z, ZOOM_STEPS[0], ZOOM_STEPS[-1])
	if persist:
		save()
	changed.emit()


func _nearest_zoom_step() -> int:
	var best := 0
	for i in ZOOM_STEPS.size():
		if absf(ZOOM_STEPS[i] - zoom) < absf(ZOOM_STEPS[best] - zoom):
			best = i
	return best


## Music volume steps: 100 % → 60 % → 30 % → off → 100 %.
func cycle_music() -> void:
	var steps := [1.0, 0.6, 0.3, 0.0]
	var i := steps.find(snappedf(music_volume, 0.1))
	music_volume = steps[(i + 1) % steps.size()] if i != -1 else 1.0
	save()
	Music.apply_volume()
	changed.emit()


func cycle_sfx() -> void:
	var steps := [1.0, 0.6, 0.3, 0.0]
	var i := steps.find(snappedf(sfx_volume, 0.1))
	sfx_volume = steps[(i + 1) % steps.size()] if i != -1 else 1.0
	save()
	Music.apply_volume()
	changed.emit()


func toggle_hints() -> void:
	hints = not hints
	save()
	changed.emit()


func toggle_effects() -> void:
	effects = not effects
	effects_chosen = true
	save()
	changed.emit()


## A phone that struggles with the rich effects switches to simple ones (once, and only if
## the player hasn't chosen themselves).
func fall_back_to_simple() -> void:
	effects = false
	effects_chosen = true
	save()
	changed.emit()


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("general", "locale", locale)
	cfg.set_value("general", "touch_controls", touch_controls)
	cfg.set_value("general", "zoom", zoom)
	cfg.set_value("general", "music_volume", music_volume)
	cfg.set_value("general", "sfx_volume", sfx_volume)
	cfg.set_value("general", "hints", hints)
	cfg.set_value("general", "effects", effects)
	cfg.set_value("general", "effects_chosen", effects_chosen)
	cfg.save(PATH)
