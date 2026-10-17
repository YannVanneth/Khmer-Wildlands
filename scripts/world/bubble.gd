class_name Bubble
## Speech bubbles drawn above characters in the world (short greetings, "Shoo!").


static func draw(ci: CanvasItem, text: String, head_y: float, alpha: float) -> void:
	text = UI.num(text)
	if text == "" or alpha <= 0.0:
		return
	var font := UI.theme().default_font
	var size := 7
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 8.0
	var h := 12.0
	var r := Rect2(-w / 2.0, head_y - h - 6.0, w, h)
	var bg := Color(0.98, 0.95, 0.86, 0.95 * alpha)
	var ink := Color(0.24, 0.17, 0.18, alpha)
	ci.draw_rect(r.grow(1.0), ink)
	ci.draw_rect(r, bg)
	var tail := PackedVector2Array([Vector2(-3, r.end.y), Vector2(3, r.end.y), Vector2(0, r.end.y + 4)])
	ci.draw_colored_polygon(tail, bg)
	ci.draw_polyline(PackedVector2Array([tail[0], tail[2], tail[1]]), ink, 1.0)
	ci.draw_string(font, Vector2(r.position.x + 4, r.end.y - 3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink)
