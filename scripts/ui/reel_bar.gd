extends Control
## The reeling mini-game while a fish is on the line: a bamboo bar with the gold zone
## Dara controls (hold the button to lift it) and the fish pulling this way and that;
## the meter beside it fills while the fish stays inside the zone.

const W := 150.0
const H := 14.0

var _fish_icon: Texture2D


func _init() -> void:
	custom_minimum_size = Vector2(W + 16, H + 10)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _process(_delta: float) -> void:
	var f: Fishing = Game.current.world.fishing if Game.current and Game.current.world else null
	var on := f != null and f.state == Fishing.State.REEL
	if on != visible:
		visible = on
		if on:
			_fish_icon = Px.tex("icons/" + String(f.fish.id))
	if on:
		queue_redraw()


func _draw() -> void:
	var f: Fishing = Game.current.world.fishing
	var bar := Rect2(Vector2(4, 2), Vector2(W, H))
	draw_rect(bar.grow(2), Color("2a1816"))
	draw_rect(bar.grow(1), Color("8a6a3a"))
	draw_rect(bar, Color("1a3a4a"))
	for x in range(0, int(W), 12):   # bamboo joints
		draw_rect(Rect2(bar.position + Vector2(x, 0), Vector2(1, H)), Color(1, 1, 1, 0.06))
	var half := f.zone_half()
	var z := Rect2(bar.position + Vector2((f.zone - half) * W, 1), Vector2(half * 2.0 * W, H - 2))
	var inside := absf(f.fish_pos - f.zone) <= half
	draw_rect(z, Color(0.95, 0.78, 0.35, 0.75 if inside else 0.45))
	draw_rect(Rect2(z.position, Vector2(z.size.x, 1)), Color(1, 0.95, 0.7, 0.9))
	var fx := bar.position.x + f.fish_pos * W
	var wiggle := sin(Time.get_ticks_msec() / 60.0) * (1.0 if inside else 2.0)
	if _fish_icon:
		draw_texture_rect(_fish_icon, Rect2(Vector2(fx - 6, bar.position.y + 1 + wiggle), Vector2(12, 12)), false)
	# the catch meter underneath
	var m := Rect2(Vector2(4, H + 5), Vector2(W, 3))
	draw_rect(m.grow(1), Color("2a1816"))
	draw_rect(Rect2(m.position, Vector2(W * clampf(f.progress, 0.0, 1.0), 3)), UI.GOOD if f.progress > 0.3 else UI.BAD)
