class_name Bird
extends Interactable
## Daytime pest: lands on a ripening crop and eats it unless scared away in time.

const LIFETIME_MINUTES := 60

var cell: Vector2i
var _age := 0
var _leaving := false


func setup(c: Vector2i) -> void:
	cell = c
	position = MapData.cell_center(c) + Vector2(0, 4)
	add_hitbox(Vector2(18, 18), Vector2(0, 6))
	animated = true


func _ready() -> void:
	GameClock.minute_passed.connect(_on_minute)


func _on_minute(_m: int) -> void:
	if _leaving:
		return
	_age += 1
	if _age >= LIFETIME_MINUTES:
		var crop := FarmState.crop_at(cell)
		if crop:
			FarmState.set_back(cell)
			Game.current.toast(tr("MSG_BIRD_ATE") % tr(crop.name_key))
		_fly_away()


func prompt() -> String:
	return tr("PROMPT_SCARE")


func interact(_player: Node) -> void:
	scare()


func scare() -> void:
	if _leaving:
		return
	Progress.add_count(&"birds_scared")
	Game.current.sfx(&"scare")
	Fx.burst(get_parent(), global_position, [Color("6f5646"), Color("f7f1e3")], 6, 40.0, 30.0, 0.5)
	_fly_away()


func _fly_away() -> void:
	_leaving = true
	set_deferred("monitorable", false)
	var t := create_tween()
	t.tween_property(self, "position", position + Vector2(randf_range(-60, 60), -90), 1.2)
	t.tween_callback(queue_free)


func _draw() -> void:
	Px.bird(self, int(_time * (10.0 if _leaving else 3.0)))
