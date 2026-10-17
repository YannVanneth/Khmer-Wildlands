extends Control
## The in-game HUD, styled with the lacquer-and-gold UI kit:
## status plaque (portrait + icon bars), clock plaque (time, season, coins),
## palm-leaf objectives scroll, item hotbar, prompt chip and toasts.

const BAR_COLORS := {&"hunger": Color("e0a040"), &"energy": Color("f2cf54"), &"health": Color("d9534f")}

var _bars := {}
var _portrait: TextureRect
var _clock: Label
var _clock_icon: TextureRect
var _season: Label
var _season_icon: TextureRect
var _money: Label
var _objectives: VBoxContainer
var _obj_title: Button
var _obj_open := true
var _hotbar: HBoxContainer
var _prompt_chip: PanelContainer
var _prompt: Label
var _toasts: VBoxContainer
var _buttons: HBoxContainer
var _saved: Label


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_status()
	_build_clock()
	_build_bottom()
	_saved = UI.label("", UI.GOOD, 8)
	_saved.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_saved.offset_left = 6
	_saved.offset_top = -16
	_saved.modulate.a = 0.0
	_outline(_saved)
	add_child(_saved)


## Top-left: Dara's portrait and the three survival bars, then the objectives scroll.
func _build_status() -> void:
	var left := UI.vbox(3)
	left.position = Vector2(5, 5)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(left)
	var plaque := PanelContainer.new()
	plaque.add_theme_stylebox_override("panel", UI.art_box("ui/panel", 11, 6))
	plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(plaque)
	var row := UI.hbox(4)
	plaque.add_child(row)
	_portrait = UI.picture("ui/portrait_dara_child", Vector2(30, 30))
	row.add_child(_portrait)
	var bars := UI.vbox(1)
	row.add_child(bars)
	for stat in [&"hunger", &"energy", &"health"]:
		bars.add_child(_make_bar(stat))
	# palm-leaf objectives scroll (tap the title to fold it away)
	var scroll := PanelContainer.new()
	scroll.add_theme_stylebox_override("panel", UI.art_box("ui/leaf_panel", 7, 6))
	left.add_child(scroll)
	var ov := UI.vbox(0)
	scroll.add_child(ov)
	_obj_title = Button.new()
	_obj_title.flat = true
	_obj_title.focus_mode = Control.FOCUS_NONE
	_obj_title.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_obj_title.icon = Px.tex("ui/icon_scroll")
	_obj_title.add_theme_color_override("font_color", Color("5c3a26"))
	_obj_title.add_theme_color_override("font_hover_color", Color("3b2420"))
	_obj_title.add_theme_font_size_override("font_size", 9)
	_obj_title.pressed.connect(func() -> void:
		_obj_open = not _obj_open
		_objectives.visible = _obj_open
		_refresh_objectives())
	ov.add_child(_obj_title)
	_objectives = UI.vbox(0)
	ov.add_child(_objectives)


func _make_bar(stat: StringName) -> Control:
	var row := UI.hbox(2)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(UI.picture("ui/icon_" + String(stat), Vector2(10, 10)))
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(56, 6)
	bar.show_percentage = false
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fill := StyleBoxFlat.new()
	fill.bg_color = BAR_COLORS[stat]
	fill.border_color = BAR_COLORS[stat].lightened(0.35)
	fill.border_width_top = 1
	fill.set_corner_radius_all(2)
	bar.add_theme_stylebox_override("fill", fill)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("1a120f")
	bg.border_color = Color("b5842f")
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(2)
	bar.add_theme_stylebox_override("background", bg)
	var text := UI.label("", UI.CREAM, 7)
	text.custom_minimum_size = Vector2(16, 0)
	row.add_child(bar)
	row.add_child(text)
	_bars[stat] = [bar, text]
	return row


## Top-right: sun/moon + time, season, coins; icon buttons; toasts.
func _build_clock() -> void:
	var right := UI.vbox(3)
	right.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	right.offset_right = -5
	right.offset_top = 5
	right.alignment = BoxContainer.ALIGNMENT_END
	add_child(right)
	var plaque := PanelContainer.new()
	plaque.add_theme_stylebox_override("panel", UI.art_box("ui/panel", 11, 6))
	plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plaque.size_flags_horizontal = Control.SIZE_SHRINK_END
	right.add_child(plaque)
	var v := UI.vbox(1)
	plaque.add_child(v)
	var r1 := UI.hbox(3)
	_clock_icon = UI.picture("objects/shadow", Vector2(10, 10))
	r1.add_child(_clock_icon)
	_clock = UI.label("", UI.CREAM, 9)
	r1.add_child(_clock)
	v.add_child(r1)
	var r2 := UI.hbox(3)
	_season_icon = UI.picture("ui/icon_wet", Vector2(10, 10))
	r2.add_child(_season_icon)
	_season = UI.label("", UI.MUTED, 7)
	r2.add_child(_season)
	v.add_child(r2)
	var r3 := UI.hbox(3)
	r3.add_child(UI.picture("ui/icon_coin", Vector2(10, 10)))
	_money = UI.label("", UI.GOLD, 9)
	r3.add_child(_money)
	v.add_child(r3)
	_buttons = UI.hbox(2)
	_buttons.alignment = BoxContainer.ALIGNMENT_END
	right.add_child(_buttons)
	_toasts = UI.vbox(2)
	_toasts.alignment = BoxContainer.ALIGNMENT_END
	right.add_child(_toasts)


## Bottom: the prompt chip ("Talk to Mother") above the item hotbar.
func _build_bottom() -> void:
	var bottom := UI.vbox(2)
	bottom.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bottom.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.offset_bottom = -4
	bottom.alignment = BoxContainer.ALIGNMENT_END
	add_child(bottom)
	_prompt_chip = PanelContainer.new()
	_prompt_chip.add_theme_stylebox_override("panel", UI.box(Color(0.1, 0.07, 0.06, 0.85), Color("e3b04b"), 2))
	_prompt_chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_prompt_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(_prompt_chip)
	_prompt = UI.label("", Color.WHITE, 9)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_chip.add_child(_prompt)
	_hotbar = UI.hbox(2)
	_hotbar.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_child(_hotbar)


func _ready() -> void:
	Story.objectives_changed.connect(_refresh_objectives)
	SaveManager.saved.connect(_flash_saved)
	Inventory.changed.connect(_rebuild_hotbar)
	_rebuild_buttons()
	_refresh_objectives()
	_rebuild_hotbar()


func _outline(l: Label) -> void:
	l.add_theme_color_override("font_outline_color", Color("2a1d20"))
	l.add_theme_constant_override("outline_size", 3)


func _rebuild_buttons() -> void:
	UI.clear(_buttons)
	var g := Game.current
	_buttons.add_child(UI.icon_button("ui/icon_bag", tr("UI_BAG"), func() -> void: if not g.is_busy(): g.inventory_panel.open(), 0))
	_buttons.add_child(UI.icon_button("ui/icon_craft", tr("UI_CRAFT"), func() -> void: if not g.is_busy(): g.craft_panel.open_cooking(false), 0))
	_buttons.add_child(UI.icon_button("ui/icon_menu", tr("UI_MENU"), func() -> void: if not g.is_busy(): g.pause_menu.open(), 0))


## One slot per tool or seed Dara carries; tap a slot to hold that item.
func _rebuild_hotbar() -> void:
	if _hotbar == null:
		return
	UI.clear(_hotbar)
	for id in Inventory.equippable_ids():
		var b := Button.new()
		b.custom_minimum_size = Vector2(24, 24)
		b.focus_mode = Control.FOCUS_NONE
		var selected := Inventory.equipped == id
		var st := UI.art_box("ui/slot_selected" if selected else "ui/slot", 4, 2)
		for s in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(s, st if s != "hover" else UI.art_box("ui/slot_selected", 4, 2))
		b.icon = Px.tex("icons/" + String(id))
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.tooltip_text = Db.item_name(id)
		b.pressed.connect(func() -> void: Inventory.equip(&"" if Inventory.equipped == id else id))
		var n := UI.label("", Color.WHITE, 7)
		n.text = "%d" % Inventory.water if id == &"bucket" else ("%d" % Inventory.count(id) if Inventory.count(id) > 1 else "")
		_outline(n)
		n.position = Vector2(14, 13)
		b.add_child(n)
		if selected:
			b.scale = Vector2(1.08, 1.08)
		_hotbar.add_child(b)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_rebuild_buttons()
		_refresh_objectives()


func _process(_delta: float) -> void:
	var vals := {&"hunger": [Survival.hunger, 100.0], &"energy": [Survival.energy, Survival.max_energy],
		&"health": [Survival.health, 100.0]}
	for stat in vals:
		var v: Array = vals[stat]
		_bars[stat][0].max_value = v[1]
		_bars[stat][0].value = maxf(v[0], 0.0)
		_bars[stat][1].text = "%d" % int(v[0])
		var low: bool = v[0] < v[1] * 0.2
		_bars[stat][1].add_theme_color_override("font_color", UI.BAD if low else UI.CREAM)
	_portrait.texture = Px.tex("ui/portrait_dara_child" if Story.is_child() else "ui/portrait_dara")
	_clock.text = tr("UI_DAY_TIME") % [GameClock.day, GameClock.time_text()]
	_clock_icon.texture = Px.tex("ui/icon_moon" if GameClock.is_night() else ("ui/icon_rain" if Weather.raining() else "ui/icon_energy"))
	_season_icon.texture = Px.tex("ui/icon_wet" if Weather.is_wet() else "ui/icon_dry")
	_season.text = tr("UI_SEASON_LINE") % [Weather.season_name(), Story.year(), Story.age()]
	_money.text = str(Inventory.money) + ("   " + tr("UI_DEBT") % Inventory.debt if Inventory.debt > 0 else "")
	var p: String = Game.current.current_prompt()
	_prompt.text = p
	_prompt_chip.visible = p != ""


func _refresh_objectives() -> void:
	var all := Story.objectives()
	var done := 0
	for o in all:
		if o.done:
			done += 1
	_obj_title.text = "%s  %d/%d  %s" % [tr("UI_CHORES") if Story.is_child() else tr("UI_OBJECTIVES"), done, all.size(), "−" if _obj_open else "+"]
	UI.clear(_objectives)
	if not _obj_open:
		return
	for o in all:
		if o.done:
			continue   # only what is left, so the scroll stays small on a phone
		var l := UI.label("• " + o.text, Color("3b2420"), 8)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_objectives.add_child(l)


func _flash_saved() -> void:
	_saved.text = "• " + tr("MSG_SAVED")
	var t := create_tween()
	t.tween_property(_saved, "modulate:a", 1.0, 0.3)
	t.tween_interval(1.5)
	t.tween_property(_saved, "modulate:a", 0.0, 0.6)


## A message sliding in on the right, with an optional item icon.
func toast(text: String, icon_id: StringName = &"") -> void:
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", UI.box(Color(0.1, 0.07, 0.06, 0.82), Color("b5842f"), 2))
	chip.size_flags_horizontal = Control.SIZE_SHRINK_END
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := UI.hbox(3)
	chip.add_child(row)
	if icon_id != &"":
		row.add_child(UI.picture("icons/" + String(icon_id), Vector2(12, 12)))
	var l := UI.label(text, Color.WHITE, 8)
	if text.length() > 34:   # wrap only long messages
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(150, 0)
	row.add_child(l)
	_toasts.add_child(chip)
	while _toasts.get_child_count() > 4:
		_toasts.get_child(0).free()
	chip.modulate.a = 0.0
	chip.position.x += 20
	var t := chip.create_tween()
	t.tween_property(chip, "modulate:a", 1.0, 0.2)
	t.tween_interval(2.8)
	t.tween_property(chip, "modulate:a", 0.0, 0.6)
	t.tween_callback(chip.queue_free)
