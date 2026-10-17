class_name Modal
extends Control
## Base for full-screen menus: dims the game, pauses it while open, closes on Esc.

signal closed

var panel: PanelContainer
var body: VBoxContainer
var title_label: Label


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	panel = PanelContainer.new()
	center.add_child(panel)
	panel.custom_minimum_size = Vector2(200, 0)
	var outer := UI.vbox(UI.GAP_S)
	panel.add_child(outer)
	# compact header: title on the left, a small round close button on the right
	var head := UI.hbox(UI.GAP)
	title_label = UI.label("", UI.GOLD, UI.TITLE_SIZE)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(title_label)
	var x := UI.round_button("ui/icon_close", 16, close, tr("UI_CLOSE"))
	x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(x)
	outer.add_child(head)
	outer.add_child(UI.divider(140))
	body = UI.vbox(UI.GAP)
	outer.add_child(body)


func open() -> void:
	if visible:
		return
	visible = true
	Game.current.push_modal()
	rebuild()
	_pop_in()


## Panels pop in with a small bounce instead of just appearing.
func _pop_in() -> void:
	panel.modulate.a = 0.0
	panel.scale = Vector2(0.92, 0.92)
	await get_tree().process_frame
	panel.pivot_offset = panel.size / 2.0
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(panel, "scale", Vector2.ONE, 0.18)
	t.tween_property(panel, "modulate:a", 1.0, 0.12)


func close() -> void:
	if not visible:
		return
	visible = false
	Game.current.pop_modal()
	closed.emit()


## Subclasses fill `body` here; called on open and after every change.
func rebuild() -> void:
	pass


## Rebuild after the current signal finishes (buttons may free themselves).
func refresh() -> void:
	if visible:
		rebuild.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		close()


## A scrollable list area of fixed size inside the body.
func scroll_list(min_size: Vector2) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = min_size
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(sc)
	var v := UI.vbox(2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	return v
