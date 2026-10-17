extends Control
## Speech box at the bottom of the screen: speaker portrait, name plate, text
## that types out with soft blips, and optional choices.
## Usage: var pick: int = await dialogue.say("NPC_MOTHER", "text", ["Yes", "No"])

signal _done(choice: int)

var _panel: PanelContainer
var _portrait_frame: PanelContainer
var _portrait: TextureRect
var _name: Label
var _text: Label
var _choices: VBoxContainer
var _hint: Label
var _typing: Tween
var _has_choices := false
var _choice_buttons: Array[Button] = []
var _choice_index := 0
var _last_chars := 0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	# Anchored to the bottom and growing upwards, so choices never fall off-screen.
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_panel.offset_left = 30
	_panel.offset_right = -30
	_panel.offset_top = -6
	_panel.offset_bottom = -6
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.custom_minimum_size = Vector2(0, 52)
	add_child(_panel)
	var row := UI.hbox(8)
	_panel.add_child(row)
	_portrait_frame = PanelContainer.new()
	_portrait_frame.add_theme_stylebox_override("panel", UI.art_box("ui/slot_selected", 4, 3))
	_portrait_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_portrait_frame)
	_portrait = UI.picture("ui/portrait_grandma", Vector2(48, 48))
	_portrait_frame.add_child(_portrait)
	var v := UI.vbox(2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	_name = UI.label("", UI.GOLD, 10)
	_name.add_theme_color_override("font_outline_color", Color("2a1816"))
	_name.add_theme_constant_override("outline_size", 2)
	v.add_child(_name)
	_text = UI.label("")
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(200, 0)
	v.add_child(_text)
	_choices = UI.vbox(1)
	v.add_child(_choices)
	_hint = UI.label("»", UI.GOLD)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(_hint)


var happy := false   # the next line is said with a smile (a loved gift, a friend's story)


func say(speaker: String, text: String, choices: PackedStringArray = PackedStringArray()) -> int:
	visible = true
	Game.current.push_modal()
	_name.text = tr(speaker) if speaker != "" else ""
	_name.visible = speaker != ""
	var portrait := "ui/portrait_" + speaker.trim_prefix("NPC_").to_lower() if speaker.begins_with("NPC_") else ""
	_portrait_frame.visible = portrait != "" and ResourceLoader.exists("res://art/" + portrait + ".png")
	if _portrait_frame.visible:
		var smile := portrait + "_happy"
		_portrait.texture = Px.tex(smile if happy and Px.has(smile) else portrait)
	happy = false
	_text.text = UI.num(text)
	_text.visible_ratio = 0.0
	_last_chars = 0
	if _typing:
		_typing.kill()
	_typing = create_tween()
	_typing.tween_property(_text, "visible_ratio", 1.0, clampf(text.length() * 0.02, 0.2, 1.5))
	UI.clear(_choices)
	_choice_buttons.clear()
	_has_choices = not choices.is_empty()
	for i in choices.size():
		var idx := i
		var b := UI.button("%d. %s" % [i + 1, choices[i]], func() -> void: _finish(idx))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_choices.add_child(b)
		_choice_buttons.append(b)
	_choice_index = 0
	_highlight()
	_hint.visible = not _has_choices
	_panel.modulate.a = 0.0
	create_tween().tween_property(_panel, "modulate:a", 1.0, 0.12)
	var pick: int = await _done
	visible = false
	Game.current.pop_modal()
	return pick


func _process(_delta: float) -> void:
	# soft "voice" blips while the text types out
	if visible and _typing and _typing.is_running():
		var shown := _text.visible_characters
		if shown - _last_chars >= 4:
			_last_chars = shown
			Game.current.sfx(&"ui", -18.0)


func _finish(choice: int) -> void:
	_done.emit(choice)


func _advance() -> void:
	if _typing and _typing.is_running():
		_typing.kill()
		_text.visible_ratio = 1.0
	elif not _has_choices:
		_finish(0)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_advance()


## Keyboard/gamepad: up/down (or W/S) to move, Act/Enter to pick, or 1–9.
func _highlight() -> void:
	for i in _choice_buttons.size():
		var on := i == _choice_index
		_choice_buttons[i].add_theme_stylebox_override("normal", UI.art_box("ui/button_hover" if on else "ui/button_normal", 5, 6))


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if _has_choices and not (_typing and _typing.is_running()):
		var step := 0
		if event.is_action_pressed("move_down") or event.is_action_pressed("ui_down"):
			step = 1
		elif event.is_action_pressed("move_up") or event.is_action_pressed("ui_up"):
			step = -1
		if step != 0:
			get_viewport().set_input_as_handled()
			_choice_index = posmod(_choice_index + step, _choice_buttons.size())
			_highlight()
			return
		if event is InputEventKey and event.pressed and not event.echo:
			var n: int = event.keycode - KEY_1
			if n >= 0 and n < _choice_buttons.size():
				get_viewport().set_input_as_handled()
				_finish(n)
				return
		if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
			get_viewport().set_input_as_handled()
			_finish(_choice_index)
			return
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_advance()
