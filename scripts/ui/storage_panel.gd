extends Modal
## The family granary. Items stored here are safe if Dara faints, but rats eat
## the rice every night until a trap is set.


func _ready() -> void:
	Inventory.changed.connect(refresh)
	Progress.changed.connect(refresh)


func rebuild() -> void:
	title_label.text = tr("UI_GRANARY")
	UI.clear(body)
	if not Progress.has_flag(&"rat_trap_set"):
		var row := UI.hbox()
		row.add_child(UI.label(tr("UI_RATS_WARNING"), UI.BAD, 8))
		if Inventory.has(&"rat_trap"):
			row.add_child(UI.button(tr("UI_SET_TRAP"), func() -> void: Game.current.set_rat_trap(), 70))
		body.add_child(row)
	var cols := UI.hbox(8)
	body.add_child(cols)
	_fill(cols, tr("UI_BAG"), Inventory.items, tr("UI_STORE"), func(id: StringName, n: int) -> void: Inventory.store(id, n))
	_fill(cols, tr("UI_GRANARY"), Inventory.storage, tr("UI_TAKE"), func(id: StringName, n: int) -> void: Inventory.take(id, n))


func _fill(parent: Control, title: String, source: Dictionary, verb: String, move: Callable) -> void:
	var v := UI.vbox(2)
	v.add_child(UI.label(title, UI.GOLD))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(180, 150)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list := UI.vbox(2)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	v.add_child(sc)
	parent.add_child(v)
	for id: StringName in source.keys():
		var it := Db.item(id)
		if it == null or it.kind == ItemData.Kind.TOOL:
			continue
		var row := UI.hbox()
		row.add_child(UI.icon(id))
		var l := UI.label("%s ×%d" % [tr(it.name_key), source[id]])
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		row.add_child(UI.button(verb, func() -> void: move.call(id, 1), 36))
		row.add_child(UI.button(tr("UI_ALL"), func() -> void: move.call(id, source.get(id, 0)), 26))
		list.add_child(row)
	if list.get_child_count() == 0:
		list.add_child(UI.label(tr("UI_EMPTY"), UI.MUTED))
