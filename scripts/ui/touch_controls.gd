extends Control
## On-screen joystick (left) and action buttons (right) for phones.
## They feed the same Input Map actions as the keyboard, so game code is unchanged.

const RADIUS := 34.0

var _stick_center := Vector2.ZERO
var _stick_pos := Vector2.ZERO
var _touch_index := -1
var _buttons: VBoxContainer
var _touches: Dictionary[int, Vector2] = {}   # fingers that may form a pinch
var _pinch_start := 0.0
var _pinch_zoom := 2.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_buttons = UI.vbox(6)
	_buttons.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_buttons.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_buttons.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_buttons.offset_right = -12
	_buttons.offset_bottom = -12
	add_child(_buttons)


func _ready() -> void:
	_rebuild()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_rebuild()


func _rebuild() -> void:
	UI.clear(_buttons)
	_buttons.add_child(_action_button(tr("UI_TOOL"), "cycle_tool", Vector2(50, 30)))
	_buttons.add_child(_action_button(tr("UI_EAT"), "eat", Vector2(50, 30)))
	_buttons.add_child(_action_button(tr("UI_ACT"), "interact", Vector2(50, 50)))


## A button that sends a real input event, so _unhandled_input handlers see it.
func _action_button(text: String, action: String, size: Vector2) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = size
	b.focus_mode = Control.FOCUS_NONE
	b.button_down.connect(func() -> void: _send(action, true))
	b.button_up.connect(func() -> void: _send(action, false))
	return b


func _send(action: String, pressed: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = pressed
	Input.parse_input_event(ev)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if _buttons.get_global_rect().has_point(event.position):
				return
			_touches[event.index] = event.position
			if _touches.size() == 2:
				_begin_pinch()
			elif _touch_index == -1 and event.position.x < get_viewport_rect().size.x * 0.4:
				_touch_index = event.index
				_stick_center = event.position
				_stick_pos = event.position
				_apply()
		else:
			var was_pinch := _touches.size() == 2
			_touches.erase(event.index)
			if was_pinch:
				Settings.set_zoom(Settings.zoom)   # save the final zoom
			if event.index == _touch_index:
				_touch_index = -1
				_apply()
	elif event is InputEventScreenDrag:
		if _touches.has(event.index):
			_touches[event.index] = event.position
		if _touches.size() == 2 and _pinch_start > 0.0:
			var d := _pinch_distance()
			Settings.set_zoom(_pinch_zoom * d / _pinch_start, false)
		elif event.index == _touch_index:
			_stick_pos = event.position
			_apply()


## Two fingers on the screen: stop walking and zoom the camera instead.
func _begin_pinch() -> void:
	if _touch_index != -1:
		_touch_index = -1
		_apply()
	_pinch_start = maxf(_pinch_distance(), 1.0)
	_pinch_zoom = Settings.zoom


func _pinch_distance() -> float:
	var pts := _touches.values()
	return (pts[0] as Vector2).distance_to(pts[1])


func _apply() -> void:
	var v := Vector2.ZERO
	if _touch_index != -1:
		v = (_stick_pos - _stick_center).limit_length(RADIUS) / RADIUS
	for pair in [["move_left", -v.x], ["move_right", v.x], ["move_up", -v.y], ["move_down", v.y]]:
		if pair[1] > 0.2:
			Input.action_press(pair[0], pair[1])
		else:
			Input.action_release(pair[0])
	queue_redraw()


func _draw() -> void:
	if _touch_index == -1:
		var hint := Vector2(60, get_viewport_rect().size.y - 60)
		draw_circle(hint, RADIUS, Color(1, 1, 1, 0.08))
		draw_arc(hint, RADIUS, 0, TAU, 32, Color(1, 1, 1, 0.25), 1.0)
		return
	draw_circle(_stick_center, RADIUS, Color(1, 1, 1, 0.12))
	draw_arc(_stick_center, RADIUS, 0, TAU, 32, Color(1, 1, 1, 0.35), 1.0)
	draw_circle(_stick_center + (_stick_pos - _stick_center).limit_length(RADIUS), 12, Color(1, 1, 1, 0.4))
