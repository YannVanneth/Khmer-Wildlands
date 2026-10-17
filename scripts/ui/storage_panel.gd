extends Modal
## The family granary: two slot grids. Tap an item to move the whole stack across.
## Things kept here are safe if Dara faints, but rats eat the rice every night
## until a trap is set.


func _ready() -> void:
	Inventory.changed.connect(refresh)
	Progress.changed.connect(refresh)


func rebuild() -> void:
	title_label.text = tr("UI_GRANARY")
	UI.clear(body)
	if not Progress.has_flag(&"rat_trap_set"):
		var row := UI.hbox(4)
		row.add_child(UI.label(tr("UI_RATS_WARNING"), UI.BAD, 8))
		if Inventory.has(&"rat_trap"):
			row.add_child(UI.button(tr("UI_SET_TRAP"), func() -> void: Game.current.set_rat_trap(), 70))
		body.add_child(row)
	body.add_child(UI.label(tr("UI_TAP_TO_MOVE"), UI.MUTED, UI.SMALL_SIZE))
	var cols := UI.hbox(UI.GAP_L)
	body.add_child(cols)
	cols.add_child(_side(tr("UI_BAG"), Inventory.items, func(id: StringName) -> void: Inventory.store(id, Inventory.count(id))))
	cols.add_child(_side(tr("UI_GRANARY"), Inventory.storage, func(id: StringName) -> void: Inventory.take(id, Inventory.storage.get(id, 0))))


func _side(title: String, source: Dictionary, move: Callable) -> Control:
	var v := UI.vbox(2)
	v.add_child(UI.label(title, UI.GOLD, UI.SMALL_SIZE))
	var g := UI.grid(5)
	var ids: Array = source.keys().filter(func(id): return Db.item(id) != null and Db.item(id).kind != ItemData.Kind.TOOL)
	ids.sort_custom(func(a, b): return Db.item_name(a) < Db.item_name(b))
	for i in maxi(10, ids.size()):
		if i < ids.size():
			var id: StringName = ids[i]
			g.add_child(UI.item_slot(id, source[id], move.bind(id)))
		else:
			g.add_child(UI.item_slot(&"", 0, Callable()))
	v.add_child(UI.scroll(g, 150))
	return v
