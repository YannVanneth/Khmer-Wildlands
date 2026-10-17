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


## A pixel strip along the bottom of the card, echoing the Dev Guide scenes.
func _draw_art() -> void:
	var w := _art.size.x
	var y := _art.size.y - 40
	var sky := {&"dawn": Color("e9a77a"), &"night": Color("1f2a4a"), &"road": Color("cdbf9a"), &"end": Color("c9775a"),
		&"festival": Color("e8b36a")}
	_art.draw_rect(Rect2(0, y - 30, w, 30), sky.get(_scene, Color("e9a77a")).darkened(0.35))
	_art.draw_rect(Rect2(0, y, w, 40), Color("3d5a2e") if _scene != &"road" else Color("8c7a55"))
	_art.draw_set_transform(Vector2(w * 0.2, y + 6))
	Px.sugar_palm(_art)
	_art.draw_set_transform(Vector2(w * 0.5, y + 8))
	Px.stilt_house(_art, 2, 50)
	_art.draw_set_transform(Vector2(w * 0.82, y + 6))
	Px.sugar_palm(_art)
	if _scene == &"night":
		_art.draw_set_transform(Vector2(w * 0.65, y + 20))
		Px.boar(_art, -1.0, 0, true)
	_art.draw_set_transform(Vector2.ZERO)
	if _scene == &"festival":   # a string of Buddhist flags across the strip
		var colors := Festival.FLAG_COLORS
		for i in int(w / 8.0):
			var x := i * 8.0
			var sag := sin(x / w * PI) * 6.0
			_art.draw_rect(Rect2(x, y - 26 + sag, 8, 1), Color("5f3d2b"))
			_art.draw_colored_polygon(PackedVector2Array([Vector2(x + 1, y - 25 + sag), Vector2(x + 6, y - 25 + sag),
				Vector2(x + 3.5, y - 19 + sag)]), colors[i % colors.size()])


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		accept_event()
		_done.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("interact") or event.is_action_pressed("ui_accept")):
		get_viewport().set_input_as_handled()
		_done.emit()
