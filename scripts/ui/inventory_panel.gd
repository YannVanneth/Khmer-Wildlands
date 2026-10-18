extends Modal
## The bag: a grid of item slots; tapping one shows its details and actions.

var _selected: StringName = &""


func _ready() -> void:
	Inventory.changed.connect(refresh)


func rebuild() -> void:
	title_label.text = tr("UI_BAG")
	UI.clear(body)
	var row := UI.hbox(8)
	body.add_child(row)
	var left := UI.vbox(3)
	row.add_child(left)
	var info := UI.hbox(4)
	info.add_child(UI.picture("ui/icon_coin", Vector2(10, 10)))
	info.add_child(UI.label(str(Inventory.money), UI.GOLD, 9))
	info.add_child(UI.label("   " + tr("UI_REPUTATION") % Progress.reputation, UI.MUTED, 8))
	left.add_child(info)
	var grid := UI.grid(6)
	var ids := Inventory.items.keys()
	ids.sort_custom(func(a, b): return Db.item_name(a) < Db.item_name(b))
	if _selected not in ids:
		_selected = ids[0] if not ids.is_empty() else &""
	for i in maxi(18, ids.size()):
		grid.add_child(_slot(ids[i] if i < ids.size() else &""))
	left.add_child(UI.scroll(grid, 168))
	row.add_child(_details())


func _slot(id: StringName) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(26, 26)
	b.focus_mode = Control.FOCUS_NONE
	var sel := id != &"" and id == _selected
	b.add_theme_stylebox_override("normal", UI.art_box("ui/slot_selected" if sel else "ui/slot", 4, 2))
	b.add_theme_stylebox_override("hover", UI.art_box("ui/slot_selected", 4, 2))
	b.add_theme_stylebox_override("pressed", UI.art_box("ui/slot_selected", 4, 2))
	if id == &"":
		b.disabled = true
		b.add_theme_stylebox_override("disabled", UI.art_box("ui/slot", 4, 2))
		return b
	b.icon = Px.tex("icons/" + String(id))
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.pressed.connect(func() -> void:
		_selected = id
		Game.current.sfx(&"ui", -10.0)
		rebuild())
	var n := UI.label(str(Inventory.count(id)) if Inventory.count(id) > 1 else "", Color.WHITE, 7)
	n.add_theme_color_override("font_outline_color", Color("2a1816"))
	n.add_theme_constant_override("outline_size", 3)
	n.position = Vector2(15, 15)
	b.add_child(n)
	if Inventory.equipped == id:
		var dot := UI.label("•", UI.GOOD, 9)
		dot.position = Vector2(2, -2)
		b.add_child(dot)
	return b


func _details() -> Control:
	var v := UI.vbox(3)
	v.custom_minimum_size = Vector2(120, 0)
	if _selected == &"":
		v.add_child(UI.label(tr("UI_EMPTY"), UI.MUTED))
		return v
	var it := Db.item(_selected)
	v.add_child(UI.picture("icons/" + String(_selected), Vector2(32, 32)))
	var name := UI.label("%s ×%d" % [Db.item_name(_selected), Inventory.count(_selected)], UI.GOLD, 10)
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name.custom_minimum_size = Vector2(120, 0)
	v.add_child(name)
	if it.is_edible():
		v.add_child(UI.label(_food_text(it), UI.GOOD, 8))
	if it.sell_price > 0:
		v.add_child(UI.label(tr("UI_SELLS_FOR") % Trading.price(_selected), UI.MUTED, 8))
	if it.is_edible():
		v.add_child(UI.button(tr("UI_EAT"), func() -> void: Game.current.eat(_selected)))
	if it.is_equippable():
		var holding := Inventory.equipped == _selected
		v.add_child(UI.button(tr("UI_PUT_AWAY") if holding else tr("UI_HOLD"),
			func() -> void: Inventory.equip(&"" if holding else _selected)))
	var near := _neighbour()
	if near != &"" and it.kind != ItemData.Kind.TOOL and Village.can_gift(near):
		var item := _selected
		v.add_child(UI.icon_button("ui/icon_gift", tr("UI_GIVE_TO") % tr("NPC_" + String(near).to_upper()), func() -> void:
			close()
			Game.current.give_gift(near, item)))
	return v


## The neighbour standing right in front of Dara (gifts can be given from the bag).
func _neighbour() -> StringName:
	var obj := Game.current.world.player.closest_interactable()
	if obj is Npc and Db.villagers.has(obj.npc_id):
		return obj.npc_id
	return &""


func _food_text(it: ItemData) -> String:
	var parts: PackedStringArray = []
	if it.food_hunger > 0:
		parts.append("+%d %s" % [it.food_hunger, tr("UI_HUNGER")])
	if it.food_energy > 0:
		parts.append("+%d %s" % [it.food_energy, tr("UI_ENERGY")])
	if it.food_health > 0:
		parts.append("+%d %s" % [it.food_health, tr("UI_HEALTH")])
	if it.buff != &"":
		parts.append("%s · %dh" % [tr("UI_BUFF_%s" % String(it.buff).to_upper()), it.buff_minutes / 60])
	return "\n".join(parts)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("inventory"):
		get_viewport().set_input_as_handled()
		close()
		return
	super(event)
