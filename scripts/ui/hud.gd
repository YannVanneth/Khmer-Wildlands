extends Control
## Compact in-game HUD, kept small so the village stays visible on a phone:
## - top-left: portrait + three icon bars, and a one-line task tracker (tap to expand)
## - top-right: time / season / coins, and round Bag · Craft · Menu buttons
## - bottom: prompt chip and the item hotbar; toasts slide in on the right.

const BAR_COLORS := {&"hunger": Color("e0a040"), &"energy": Color("f2cf54"), &"health": Color("d9534f")}

var _bars := {}
var _portrait: TextureRect
var _clock: Label
var _clock_icon: TextureRect
var _season_icon: TextureRect
var _money: Label
var _tracker: Button
var _tasks: VBoxContainer
var _tasks_open := false
var _hotbar: HBoxContainer
var _prompt_chip: PanelContainer
var _prompt: Label
var _toasts: VBoxContainer
var _round_buttons: HBoxContainer
var _saved: Label
var _reel: Control
var _last_seed: StringName = &""
var _buff: TextureRect
var _catch: PanelContainer


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_status()
	_build_clock()
	_build_bottom()
	_saved = _small_label("", UI.GOOD)
	_saved.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_saved.offset_left = 6
	_saved.offset_top = -14
	_saved.modulate.a = 0.0
	add_child(_saved)


func _small_label(text: String, color := UI.CREAM, size := 8) -> Label:
	var l := UI.label(text, color, size)
	l.add_theme_color_override("font_outline_color", Color("2a1d20"))
	l.add_theme_constant_override("outline_size", 3)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _plaque() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.art_box("ui/panel", 11, 4))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _build_status() -> void:
	var left := UI.vbox(2)
	left.position = Vector2(4, 4)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(left)
	var plaque := _plaque()
	plaque.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left.add_child(plaque)
	var row := UI.hbox(3)
	plaque.add_child(row)
	_portrait = UI.picture("ui/portrait_dara_child", Vector2(22, 22))
	row.add_child(_portrait)
	var bars := UI.vbox(0)
	row.add_child(bars)
	for stat in [&"hunger", &"energy", &"health"]:
		bars.add_child(_make_bar(stat))
	_buff = UI.picture("icons/fish_amok", Vector2(10, 10))   # the good meal still keeping Dara going
	_buff.visible = false
	row.add_child(_buff)
	# task tracker: the next unfinished task; tap to see all of them
	var scroll := PanelContainer.new()
	scroll.add_theme_stylebox_override("panel", UI.art_box("ui/leaf_panel", 7, 4))
	scroll.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left.add_child(scroll)
	var v := UI.vbox(0)
	scroll.add_child(v)
	_tracker = Button.new()
	_tracker.flat = true
	_tracker.focus_mode = Control.FOCUS_NONE
	_tracker.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_tracker.icon = Px.tex("ui/icon_scroll")
	_tracker.add_theme_color_override("font_color", Color("3b2420"))
	_tracker.add_theme_color_override("font_hover_color", Color("5c3a26"))
	_tracker.add_theme_color_override("font_pressed_color", Color("5c3a26"))
	_tracker.add_theme_font_size_override("font_size", 8)
	_tracker.custom_minimum_size = Vector2(0, 14)
	_tracker.pressed.connect(func() -> void:
		_tasks_open = not _tasks_open
		_refresh_objectives())
	v.add_child(_tracker)
	_tasks = UI.vbox(0)
	v.add_child(_tasks)


func _make_bar(stat: StringName) -> Control:
	var row := UI.hbox(2)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(UI.picture("ui/icon_" + String(stat), Vector2(8, 8)))
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(44, 5)
	bar.show_percentage = false
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fill := StyleBoxFlat.new()
	fill.bg_color = BAR_COLORS[stat]
	fill.set_corner_radius_all(2)
	bar.add_theme_stylebox_override("fill", fill)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("1a120f")
	bg.border_color = Color("8a6a3a")
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(2)
	bar.add_theme_stylebox_override("background", bg)
	row.add_child(bar)
	_bars[stat] = bar
	return row


func _build_clock() -> void:
	var right := UI.vbox(3)
	right.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	right.offset_right = -4
	right.offset_top = 4
	add_child(right)
	var plaque := _plaque()
	plaque.size_flags_horizontal = Control.SIZE_SHRINK_END
	right.add_child(plaque)
	var v := UI.vbox(0)
	plaque.add_child(v)
	var r1 := UI.hbox(3)
	_clock_icon = UI.picture("ui/icon_energy", Vector2(9, 9))
	r1.add_child(_clock_icon)
	_clock = UI.label("", UI.CREAM, 8)
	r1.add_child(_clock)
	v.add_child(r1)
	var r2 := UI.hbox(3)
	_season_icon = UI.picture("ui/icon_wet", Vector2(9, 9))
	r2.add_child(_season_icon)
	r2.add_child(UI.picture("ui/icon_coin", Vector2(9, 9)))
	_money = UI.label("", UI.GOLD, 8)
	r2.add_child(_money)
	v.add_child(r2)
	_round_buttons = UI.hbox(3)
	_round_buttons.alignment = BoxContainer.ALIGNMENT_END
	right.add_child(_round_buttons)
	var gap := Control.new()   # breathing room between the round buttons and messages
	gap.custom_minimum_size = Vector2(0, UI.GAP)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(gap)
	_toasts = UI.vbox(UI.GAP_S)
	_toasts.alignment = BoxContainer.ALIGNMENT_END
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(_toasts)


func _build_bottom() -> void:
	var bottom := UI.vbox(2)
	bottom.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bottom.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.offset_bottom = -3
	bottom.alignment = BoxContainer.ALIGNMENT_END
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bottom)
	_prompt_chip = PanelContainer.new()
	_prompt_chip.add_theme_stylebox_override("panel", UI.box(Color(0.1, 0.07, 0.06, 0.8), Color("e3b04b"), 2))
	_prompt_chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_prompt_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(_prompt_chip)
	_prompt = UI.label("", Color.WHITE, 8)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_chip.add_child(_prompt)
	_reel = preload("res://scripts/ui/reel_bar.gd").new()
	_reel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bottom.add_child(_reel)
	bottom.move_child(_reel, 0)
	var drum := preload("res://scripts/ui/drum_bar.gd").new()
	drum.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bottom.add_child(drum)
	bottom.move_child(drum, 0)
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


## Small round shortcut buttons, icon only (the meaning shows as a tooltip/long text in menus).
func _rebuild_buttons() -> void:
	UI.clear(_round_buttons)
	var g := Game.current
	_round_buttons.add_child(UI.round_button("ui/icon_bag", 22, func() -> void: if not g.is_busy(): g.inventory_panel.open(), tr("UI_BAG")))
	_round_buttons.add_child(UI.round_button("ui/icon_craft", 22, func() -> void: if not g.is_busy(): g.craft_panel.open_cooking(false), tr("UI_CRAFT")))
	_round_buttons.add_child(UI.round_button("ui/icon_menu", 22, func() -> void: if not g.is_busy(): g.pause_menu.open(), tr("UI_MENU")))


## One slot per tool; tap to hold it, tap again to put it away. All the seeds share one
## slot (so the bar stays short on a phone): tap it to hold seeds, again for the next kind.
func _rebuild_hotbar() -> void:
	if _hotbar == null:
		return
	UI.clear(_hotbar)
	var seeds: Array[StringName] = []
	for id in Inventory.equippable_ids():
		if Db.item(id).kind == ItemData.Kind.SEED:
			seeds.append(id)
		else:
			_hotbar.add_child(_slot(id, func() -> void: Inventory.equip(&"" if Inventory.equipped == id else id)))
	if seeds.is_empty():
		return
	var shown: StringName = Inventory.equipped if Inventory.equipped in seeds else (_last_seed if _last_seed in seeds else seeds[0])
	_hotbar.add_child(_slot(shown, func() -> void:
		if Inventory.equipped in seeds:
			var i := seeds.find(Inventory.equipped)
			Inventory.equip(seeds[i + 1] if i + 1 < seeds.size() else &"")   # the next kind, then hands free
		else:
			Inventory.equip(shown), seeds.size() > 1))
	if Inventory.equipped in seeds:
		_last_seed = Inventory.equipped


func _slot(id: StringName, on_press: Callable, more := false) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(22, 22)
	b.focus_mode = Control.FOCUS_NONE
	var selected := Inventory.equipped == id
	var st := UI.art_box("ui/slot_selected" if selected else "ui/slot", 4, 2)
	for s in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(s, st)
	b.icon = Px.tex("icons/" + String(id))
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.tooltip_text = Db.item_name(id)
	b.pressed.connect(on_press)
	var count := ""
	if id == &"bucket":
		count = "%d/%d" % [Inventory.water, Inventory.bucket_capacity()] if Inventory.water > 0 else ""
	elif Inventory.count(id) > 1:
		count = str(Inventory.count(id))
	var n := _small_label(count, Color.WHITE, 7)
	n.position = Vector2(12 if count.length() < 3 else 6, 12)
	b.add_child(n)
	if more:   # a small mark: more kinds of seed behind this slot
		var dots := _small_label("•••", UI.GOLD, 6)
		dots.position = Vector2(4, -4)
		b.add_child(dots)
	return b


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_rebuild_buttons()
		_refresh_objectives()


func _process(_delta: float) -> void:
	_set_bar(&"hunger", Survival.hunger, 100.0)
	_set_bar(&"energy", Survival.energy, Survival.max_energy)
	_set_bar(&"health", Survival.health, 100.0)
	_portrait.texture = Px.tex("ui/portrait_dara_child" if Story.is_child() else "ui/portrait_dara")
	var b := Survival.active_buff()
	_buff.visible = b != &""
	if _buff.visible:
		_buff.texture = Px.tex("icons/" + String(Survival.buff_food))
		_buff.tooltip_text = tr("UI_BUFF_%s" % String(b).to_upper()) + UI.num(" (%d:%02d)" % [Survival.buff_minutes_left() / 60, Survival.buff_minutes_left() % 60])
		_buff.modulate.a = 0.6 + 0.4 * absf(sin(Time.get_ticks_msec() / 400.0)) if Survival.buff_minutes_left() < 20 else 1.0
	_clock.text = UI.num(tr("UI_DAY_TIME") % [GameClock.day, GameClock.time_text()])
	_clock_icon.texture = Px.tex(("ui/moon_%d" % Moon.phase()) if GameClock.is_night() and not Weather.raining() \
		else ("ui/icon_rain" if Weather.raining() else "ui/icon_energy"))
	_season_icon.texture = Px.tex("ui/icon_wet" if Weather.is_wet() else "ui/icon_dry")
	_money.text = UI.num(str(Inventory.money) + ("  (-%d)" % Inventory.debt if Inventory.debt > 0 else ""))
	var p: String = Game.current.current_prompt()
	_prompt.text = UI.num(p)
	_prompt_chip.visible = p != ""
	var w: World = Game.current.world
	_hotbar.visible = not (w and w.festival and w.festival.race and w.festival.race.active())   # oars, not tools: keeps the boats in view


func _set_bar(stat: StringName, value: float, max_value: float) -> void:
	var bar: ProgressBar = _bars[stat]
	bar.max_value = max_value
	bar.value = maxf(value, 0.0)
	# low values blink gently so the player notices before fainting
	bar.modulate = Color(1, 1, 1, 0.55 + 0.45 * absf(sin(Time.get_ticks_msec() / 250.0))) if value < max_value * 0.2 else Color.WHITE
	bar.tooltip_text = UI.num("%d / %d" % [int(value), int(max_value)])


func _refresh_objectives() -> void:
	var all := Story.objectives()
	var open: Array = all.filter(func(o): return not o.done)
	UI.clear(_tasks)
	if open.is_empty():
		_tracker.text = tr("UI_CHORES") if Story.is_child() else tr("UI_OBJECTIVES")
		return
	var first: String = open[0].text
	_tracker.text = UI.num(first + ("   (+%d)" % (open.size() - 1) if open.size() > 1 and not _tasks_open else ""))
	if not _tasks_open:
		return
	for i in range(1, open.size()):
		var l := UI.label("• " + open[i].text, Color("3b2420"), 8)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tasks.add_child(l)


func _flash_saved() -> void:
	_saved.text = "• " + tr("MSG_SAVED")
	var t := create_tween()
	t.tween_property(_saved, "modulate:a", 1.0, 0.3)
	t.tween_interval(1.5)
	t.tween_property(_saved, "modulate:a", 0.0, 0.6)


## The catch, shown big at the top of the screen: the fish, its size, "New!" for the journal.
func show_catch(id: StringName, cm: int, first: bool, legendary: bool) -> void:
	if is_instance_valid(_catch):
		_catch.queue_free()
	_catch = PanelContainer.new()
	_catch.add_theme_stylebox_override("panel", UI.art_box("ui/panel", 11, 6))
	_catch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := UI.hbox(UI.GAP)
	_catch.add_child(row)
	row.add_child(UI.picture("icons/" + String(id), Vector2(32, 32)))
	var v := UI.vbox(0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(v)
	var head := tr("UI_LEGENDARY_CATCH") if legendary else (tr("UI_NEW_FISH") if first else tr("UI_CAUGHT"))
	v.add_child(UI.label(head, UI.GOLD if first or legendary else UI.MUTED, 8))
	v.add_child(UI.label(Db.item_name(id), UI.CREAM, 10))
	v.add_child(UI.label(tr("UI_FISH_SIZE") % cm, UI.GOOD, 8))
	add_child(_catch)
	_catch.reset_size()
	_catch.position = Vector2((size.x - _catch.size.x) / 2.0, -_catch.size.y)
	var card := _catch
	var t := card.create_tween()
	t.tween_property(card, "position:y", 30.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(2.4 if not legendary else 4.0)
	t.tween_property(card, "modulate:a", 0.0, 0.5)
	t.tween_callback(card.queue_free)


## A message chip sliding in on the right, with an optional item icon.
func toast(text: String, icon_id: StringName = &"") -> void:
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", UI.box(Color(0.1, 0.07, 0.06, 0.82), Color("b5842f"), 2))
	chip.size_flags_horizontal = Control.SIZE_SHRINK_END
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := UI.hbox(3)
	chip.add_child(row)
	if icon_id != &"":
		row.add_child(UI.picture("icons/" + String(icon_id), Vector2(10, 10)))
	var l := UI.label(text, Color.WHITE, 8)
	if text.length() > 30:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(120, 0)
	row.add_child(l)
	_toasts.add_child(chip)
	while _toasts.get_child_count() > 3:
		_toasts.get_child(0).free()
	chip.modulate.a = 0.0
	var t := chip.create_tween()
	t.tween_property(chip, "modulate:a", 1.0, 0.2)
	t.tween_interval(2.6)
	t.tween_property(chip, "modulate:a", 0.0, 0.5)
	t.tween_callback(chip.queue_free)
