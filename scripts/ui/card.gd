extends Control
## Full-screen chapter card / short scene ("years later…", fainting, the ending).

signal _done

var _title: Label
var _sub: Label
var _text: Label
var _art: Control
var _scene := &""
var _hint: Label


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var bg := ColorRect.new()
	bg.color = Color("1b1510")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_art = Control.new()
	_art.set_anchors_preset(Control.PRESET_FULL_RECT)
	_art.draw.connect(_draw_art)
	add_child(_art)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var v := UI.vbox(6)
	v.custom_minimum_size = Vector2(340, 0)
	center.add_child(v)
	_sub = UI.label("", UI.MUTED)
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_sub)
	_title = UI.label("", UI.GOLD, 16)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_title)
	_text = UI.label("")
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_text)
	_hint = UI.label("", UI.MUTED, 8)
	var hint := _hint
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(hint)
	var room := Control.new()   # keeps the text clear of the painted scene below
	room.custom_minimum_size = Vector2(0, 80)
	v.add_child(room)


## scene: &"dawn", &"night", &"road" … selects the little illustration strip.
func show_card(title: String, text: String, sub := "", scene := &"dawn") -> void:
	_title.text = UI.num(title)
	_text.text = UI.num(text)
	_hint.text = tr("UI_TAP_CONTINUE")
	_sub.text = UI.num(sub)   # the year
	_scene = scene
	_art.queue_redraw()
	visible = true
	modulate.a = 0.0
	Game.current.push_modal()
	create_tween().tween_property(self, "modulate:a", 1.0, 0.4)
	await get_tree().create_timer(0.5).timeout
	await _done
	visible = false
	Game.current.pop_modal()


## A little painted scene along the bottom of the card: the sky of the moment over the
## paddy, sugar palms and the family's stilt house, with the story's detail (egrets at
## dawn, a boar and lamplight at night, the ox cart on the road, festival flags and a
## race boat, the sunset at the end).
const SKIES := {
	&"dawn": ["3a3566", "6a4b7a", "b8697a", "e9926f", "f6c47c"],
	&"night": ["0f1430", "17203f", "1f2a4a", "28355a", "33416a"],
	&"road": ["8fb7d6", "a9c7dd", "c4d7e0", "dfe4d8", "efe6c8"],
	&"festival": ["2b2f5c", "54406e", "8f4f72", "d0705f", "f0a860"],
	&"end": ["5a3a5e", "8f4f6a", "c9675f", "e9925f", "f6c47c"],
}


func _draw_art() -> void:
	var w := _art.size.x
	var h := _art.size.y
	var top := h - 92.0
	var horizon := h - 46.0
	var sky: Array = SKIES.get(_scene, SKIES[&"dawn"])
	var band := (horizon - top) / sky.size()
	for i in sky.size():
		_art.draw_rect(Rect2(0, top + i * band, w, band + 1), Color(sky[i]))
	var night := _scene == &"night"
	if night:   # stars and a moon
		for i in 36:
			_art.draw_rect(Rect2(fmod(i * 97.3, w), top + fmod(i * 31.7, horizon - top - 10), 1, 1), Color(1, 0.96, 0.85, 0.5 + 0.5 * fmod(i * 0.37, 1.0)))
		_art.draw_circle(Vector2(w * 0.78, top + 16), 7, Color("f4e8cc"))
		_art.draw_circle(Vector2(w * 0.78 + 3, top + 14), 6, Color(sky[1]))
	elif _scene != &"road":   # the sun low on the horizon
		var sun := Vector2(w * 0.68, horizon - 4)
		_art.draw_circle(sun, 20, Color(1, 0.85, 0.55, 0.22))
		_art.draw_circle(sun, 13, Color("ffd98a"))
	# far tree line
	var far := Color(sky[0]).darkened(0.35) if night else Color(sky[1]).darkened(0.45)
	_art.draw_rect(Rect2(0, horizon - 6, w, 7), far)
	for x in range(0, int(w), 12):
		_art.draw_circle(Vector2(x + 6, horizon - 6), 5 + (x * 7 % 4), far)
	# the paddy, with the sky in the water
	var ground := Color("1c2a24") if night else Color("3e5a4a")
	_art.draw_rect(Rect2(0, horizon, w, h - horizon), ground)
	for k in 4:
		var y := horizon + 5 + k * 10
		_art.draw_rect(Rect2(0, y, w, 6), Color(sky[3]).lerp(ground, 0.5 + k * 0.1))
		_art.draw_rect(Rect2(0, y + 6, w, 1), Color("8a7a52").darkened(0.5 if night else 0.0))
	var tint := Color(0.45, 0.5, 0.75) if night else Color.WHITE
	for i in 4:   # sugar palms along the dikes
		_art.draw_set_transform(Vector2(w * (0.08 + i * 0.12) + (i % 2) * 8, horizon + 3 - (i % 2) * 2))
		Px.sprite(_art, "objects/palm", 0, 1, false, Vector2.ZERO, 1.0, tint)
	_art.draw_set_transform(Vector2(w * 0.86, horizon + 3))
	Px.sprite(_art, "objects/palm", 0, 1, false, Vector2.ZERO, 1.0, tint)
	var home := Vector2(w * 0.55, horizon + 14)
	_art.draw_set_transform(home, 0.0, Vector2(0.8, 0.8))
	Px.sprite(_art, "objects/house", 3, 4, false, Vector2.ZERO, 1.0, tint)
	if night or _scene in [&"end", &"festival"]:
		Px.sprite(_art, "objects/house_lit", 3, 4)   # lamplight at home
	_art.draw_set_transform(Vector2.ZERO)
	match _scene:
		&"dawn":
			for i in 3:   # egrets flying out to the fields
				_art.draw_set_transform(Vector2(w * (0.2 + i * 0.07), top + 22 + i * 6))
				Px.sprite(_art, "objects/egret", 2 + i % 2, 4)
		&"night":
			_art.draw_set_transform(Vector2(w * 0.3, h - 10))
			Px.boar(_art, -1.0, 0, true)
			_art.draw_set_transform(Vector2.ZERO)
			for i in 10:   # fireflies
				_art.draw_rect(Rect2(fmod(i * 61.0, w), horizon + 6 + fmod(i * 13.0, 30.0), 1, 1), Color(0.9, 1.0, 0.5))
		&"road":
			_art.draw_set_transform(Vector2(w * 0.3, h - 8))
			Px.sprite(_art, "objects/ox_cart")
			Px.sprite(_art, "objects/buffalo", 0, 2, false, Vector2(34, 0))
		&"festival":
			var colors := Festival.FLAG_COLORS
			for i in int(w / 8.0):   # a string of Buddhist flags across the sky
				var x := i * 8.0
				var sag := sin(x / w * PI) * 8.0
				_art.draw_rect(Rect2(x, top + 6 + sag, 8, 1), Color("5f3d2b"))
				_art.draw_colored_polygon(PackedVector2Array([Vector2(x + 1, top + 7 + sag), Vector2(x + 6, top + 7 + sag),
					Vector2(x + 3.5, top + 13 + sag)]), colors[i % colors.size()])
			_art.draw_set_transform(Vector2(w * 0.25, h - 18), PI / 2.0)
			Px.sprite(_art, "objects/race_boat_a", 0, 2, false, Vector2(0, 32))
	_art.draw_set_transform(Vector2.ZERO)
	_art.draw_rect(Rect2(0, top, w, 1), Color("e3b04b"))   # a thin gold frame line


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		accept_event()
		_done.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("interact") or event.is_action_pressed("ui_accept")):
		get_viewport().set_input_as_handled()
		_done.emit()
