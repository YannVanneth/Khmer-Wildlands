extends Modal
## Shows the next structure for a build spot, its cost and a Build button.

var spot: BuildSpot


func open_spot(s: BuildSpot) -> void:
	spot = s
	open()


func _ready() -> void:
	Inventory.changed.connect(refresh)


func rebuild() -> void:
	UI.clear(body)
	var b := spot.next_building()
	if b == null:
		title_label.text = tr(spot.current_building().name_key)
		body.add_child(UI.label(tr("UI_FULLY_BUILT"), UI.MUTED))
		return
	title_label.text = tr(b.name_key)
	var desc := UI.label(tr(b.desc_key), UI.CREAM)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(260, 0)
	body.add_child(desc)
	if b.defence > 0:
		body.add_child(UI.label(tr("UI_DEFENCE") % b.defence, UI.MUTED, 8))
	if not spot.is_unlocked():
		body.add_child(UI.label(tr("UI_NOT_YET"), UI.BAD))
		return
	var cost := UI.label(tr("UI_NEEDS") % UI.cost_text(b.cost, b.money_cost), UI.GOOD if spot.can_afford(b) else UI.MUTED)
	cost.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cost.custom_minimum_size = Vector2(260, 0)
	body.add_child(cost)
	var btn := UI.button(tr("UI_BUILD"), func() -> void: Game.current.build(spot), 80)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.disabled = not spot.can_afford(b)
	body.add_child(btn)
