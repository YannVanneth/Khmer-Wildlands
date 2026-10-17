extends Modal
## Recipe list: shows what each recipe needs and what Dara has.

var cooking_only := false


func open_cooking(on: bool) -> void:
	cooking_only = on
	open()


func _ready() -> void:
	Inventory.changed.connect(refresh)


func rebuild() -> void:
	title_label.text = tr("UI_COOK") if cooking_only else tr("UI_CRAFT")
	UI.clear(body)
	var list := scroll_list(Vector2(330, 170))
	for r in Db.recipes:
		if not Crafting.is_known(r) or (cooking_only and r.station == &""):
			continue
		var row := UI.hbox()
		row.add_child(UI.icon(r.result))
		var col := UI.vbox(0)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(UI.label(Db.item_name(r.result), UI.CREAM))
		var need := UI.cost_text(r.inputs)
		if not Crafting.has_station(r):
			need += "  · " + tr("UI_NEEDS_FIRE")
		col.add_child(UI.label(need, UI.GOOD if Crafting.can_craft(r) else UI.MUTED, 8))
		row.add_child(col)
		var b := UI.button(tr("UI_MAKE"), func() -> void: Game.current.craft(r), 44)
		b.disabled = not Crafting.can_craft(r)
		row.add_child(b)
		list.add_child(row)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("craft"):
		get_viewport().set_input_as_handled()
		close()
		return
	super(event)
