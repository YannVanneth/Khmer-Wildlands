extends Control
## The race drum while Dara keeps the rhythm: beats slide towards the drum on the left —
## press as each one reaches it. Under it, how well the rowers pull together, and how
## far each boat has come.

const W := 176.0
const H := 18.0
const SPEED := 70.0   # px per second the beats slide


func _init() -> void:
	custom_minimum_size = Vector2(W + 8, H + 26)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _race() -> BoatRace:
	if Game.current and Game.current.world and Game.current.world.festival:
		return Game.current.world.festival.race
	return null


func _process(_delta: float) -> void:
	var r := _race()
	visible = r != null and r.active()
	if visible:
		queue_redraw()


func _draw() -> void:
	var r := _race()
	var font := UI.theme().default_font
	var bar := Rect2(Vector2(4, 10), Vector2(W, H))
	draw_rect(bar.grow(2), Color("2a1816"))
	draw_rect(bar.grow(1), Color("8a6a3a"))
	draw_rect(bar, Color("3b2420"))
	var drum := bar.position + Vector2(12, H / 2.0)
	if r.state == BoatRace.State.RACE:
		var k0 := floori(r.beat_t / BoatRace.BEAT)
		for k in range(k0, k0 + 6):
			var x := drum.x + (k * BoatRace.BEAT - r.beat_t) * SPEED
			if x >= drum.x - 4.0 and x < bar.end.x - 2.0:
				var c := Color("f6d98a") if k > r._judged else Color(1, 1, 1, 0.25)
				draw_colored_polygon(PackedVector2Array([Vector2(x, drum.y - 4), Vector2(x + 3, drum.y),
					Vector2(x, drum.y + 4), Vector2(x - 3, drum.y)]), c)
	var pulse := 1.0 + 0.25 * maxf(0.0, 1.0 - fmod(r.beat_t, BoatRace.BEAT) * 6.0) if r.state == BoatRace.State.RACE else 1.0
	draw_circle(drum, 7.0 * pulse, Color("d0584f"))
	draw_circle(drum, 5.0 * pulse, Color("e3b04b"))
	draw_circle(drum, 3.0, Color("f4e8cc"))
	var label := ""
	var col := UI.CREAM
	match r.state:
		BoatRace.State.COUNTDOWN:
			label = UI.num(str(ceili(r.count)))
		BoatRace.State.RACE:
			if r.judge_t > 0.0:
				label = tr({&"perfect": "UI_RACE_PERFECT", &"good": "UI_RACE_GOOD", &"miss": "UI_RACE_MISS"}.get(r.judgement, "UI_RACE_GOOD"))
				col = {&"perfect": UI.GOOD, &"good": UI.GOLD, &"miss": UI.BAD}.get(r.judgement, UI.CREAM)
				col.a = clampf(r.judge_t * 2.0, 0.0, 1.0)
			elif r.beat_t < 1.0:
				label = tr("UI_RACE_GO")
		BoatRace.State.DONE:
			label = tr("UI_RACE_WON") if r.won else tr("UI_RACE_LOST")
			col = UI.GOOD if r.won else UI.BAD
	if label != "":
		draw_string_outline(font, Vector2(4, 7), label, HORIZONTAL_ALIGNMENT_CENTER, W, 9, 3, Color("2a1816"))
		draw_string(font, Vector2(4, 7), label, HORIZONTAL_ALIGNMENT_CENTER, W, 9, col)
	# the rowers' strength
	var m := Rect2(Vector2(4, bar.end.y + 4), Vector2(W, 3))
	draw_rect(m.grow(1), Color("2a1816"))
	draw_rect(Rect2(m.position, Vector2(W * r.power, 3)), Color("e3b04b"))
	# the race so far: our boat (gold) and theirs (green)
	var line := Rect2(Vector2(4, m.end.y + 6), Vector2(W, 1))
	draw_rect(line, Color(1, 1, 1, 0.3))
	if not r._lanes.is_empty():
		draw_rect(Rect2(Vector2(line.position.x + W * r.progress(r.b, 1) - 2, line.position.y - 2), Vector2(4, 4)), Color("5f9a6a"))
		draw_rect(Rect2(Vector2(line.position.x + W * r.progress(r.a, 0) - 2, line.position.y - 2), Vector2(4, 4)), Color("e3b04b"))
	draw_rect(Rect2(Vector2(line.end.x - 1, line.position.y - 3), Vector2(1, 7)), Color("d0584f"))
