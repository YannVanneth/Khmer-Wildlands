extends Modal
## Picking a gift for a neighbour: the bag's items (tools stay out); tap one to give it.
## Usage: var item: StringName = await gift_panel.choose(&"sok")   # &"" = changed their mind

signal chosen(item: StringName)

var _who := &""


func choose(who: StringName) -> StringName:
	_who = who
	open()
	return await chosen


func rebuild() -> void:
	title_label.text = tr("UI_GIFT_FOR") % tr("NPC_" + String(_who).to_upper())
	UI.clear(body)
	body.add_child(UI.label(tr("UI_GIFT_HINT"), UI.MUTED, 8))
	var g := UI.grid(8)
	for id in Village.giftable_items():
		g.add_child(UI.item_slot(id, Inventory.count(id), _pick.bind(id), false, "", 24.0))
	body.add_child(UI.scroll(g, 160))


func _pick(id: StringName) -> void:
	super.close()
	chosen.emit(id)


func close() -> void:
	if visible:
		super.close()
		chosen.emit(&"")
