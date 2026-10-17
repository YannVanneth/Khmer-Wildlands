extends Modal
## Recipe cards grouped into Tools and Cooking. Each card shows the result,
## its ingredients as icons (green when Dara has enough) and a Make button.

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
	for group in [[tr("UI_GROUP_TOOLS"), false], [tr("UI_GROUP_COOKING"), true]]:
		if cooking_only and not group[1]:
			continue
		var recipes := Db.recipes.filter(func(r): return Crafting.is_known(r) and (r.station == &"campfire") == group[1])
		if recipes.is_empty():
			continue
		list.add_child(UI.label(group[0], UI.GOLD, 9))
		var g := UI.grid(2)
		g.add_theme_constant_override("h_separation", 4)
		g.add_theme_constant_override("v_separation", 4)
		for r in recipes:
			g.add_child(_card(r))
		list.add_child(g)


func _card(r: RecipeData) -> Control:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UI.box(Color("2a1816"), Color("8a6a3a"), 3))
	card.custom_minimum_size = Vector2(158, 0)
	var row := UI.hbox(4)
	card.add_child(row)
	row.add_child(UI.picture("icons/" + String(r.result), Vector2(20, 20)))
	var v := UI.vbox(1)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	v.add_child(UI.label(Db.item_name(r.result), UI.CREAM, 8))
	var needs := UI.hbox(3)
	for id in r.inputs:
		var have := Inventory.count(id)
		needs.add_child(UI.picture("icons/" + String(id), Vector2(10, 10)))
		needs.add_child(UI.label("%d/%d" % [have, r.inputs[id]], UI.GOOD if have >= r.inputs[id] else UI.BAD, 7))
	v.add_child(needs)
	if not Crafting.has_station(r):
		v.add_child(UI.label(tr("UI_NEEDS_FIRE"), UI.MUTED, 7))
	var b := UI.button(tr("UI_MAKE"), func() -> void: Game.current.craft(r), 38)
	b.disabled = not Crafting.can_craft(r)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(b)
	if b.disabled:
		card.modulate = Color(1, 1, 1, 0.75)
	return card


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("craft"):
		get_viewport().set_input_as_handled()
		close()
		return
	super(event)
