extends Node2D
## Draws tilled soil, water and crops from FarmState, plus the tile cursor.

var cursor := Vector2i(-1, -1)
var cursor_ok := false


func _ready() -> void:
	FarmState.tile_changed.connect(func(_c: Vector2i) -> void: queue_redraw())
	Weather.changed.connect(queue_redraw)


func set_cursor(cell: Vector2i, ok: bool) -> void:
	if cell != cursor or ok != cursor_ok:
		cursor = cell
		cursor_ok = ok
		queue_redraw()


func _draw() -> void:
	var s := MapData.TILE
	var soil := Px.tex("tiles/soil")
	for cell in FarmState.plots:
		var p: Dictionary = FarmState.plots[cell]
		var o := Vector2(cell) * s
		if p.tilled:
			var frame := 2 if FarmState.is_flooded(cell) else (1 if p.watered else 0)
			draw_texture_rect_region(soil, Rect2(o, Vector2(s, s)), Rect2(frame * s, 0, s, s))
		var crop := FarmState.crop_at(cell)
		if crop:
			var t := Px.tex("crops/" + String(crop.id))
			draw_texture_rect_region(t, Rect2(o + Vector2(0, s - 24), Vector2(16, 24)),
				Rect2(FarmState.stage_at(cell) * 16, 0, 16, 24))
	if cursor.x >= 0:
		var c := Color(1, 0.97, 0.8, 0.9) if cursor_ok else Color(1, 1, 1, 0.3)
		var r := Rect2(Vector2(cursor) * s, Vector2(s, s))
		for k in [[r.position, Vector2(4, 0)], [r.position, Vector2(0, 4)],
				[Vector2(r.end.x, r.position.y), Vector2(-4, 0)], [Vector2(r.end.x, r.position.y), Vector2(0, 4)],
				[Vector2(r.position.x, r.end.y), Vector2(4, 0)], [Vector2(r.position.x, r.end.y), Vector2(0, -4)],
				[r.end, Vector2(-4, 0)], [r.end, Vector2(0, -4)]]:
			draw_line(k[0], k[0] + k[1], c, 1.0)
