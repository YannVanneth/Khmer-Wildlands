extends Modal
## The end of the free part: Chapter 1 is done, and the full story (Chapter 2, Battambang,
## the festivals and the epilogue) can be unlocked with one purchase. "Not now" keeps
## Chapter 1's village to play in; the offer comes back the next morning.


func _ready() -> void:
	Store.changed.connect(func() -> void:
		if visible and Store.owns(Store.FULL_STORY):
			close()
		else:
			refresh())


## Shows the offer; true once the full story is owned.
func offer() -> bool:
	if Store.owns(Store.FULL_STORY):
		return true
	open()
	await closed
	return Store.owns(Store.FULL_STORY)


func rebuild() -> void:
	title_label.text = tr("UI_UNLOCK_TITLE")
	UI.clear(body)
	var text := UI.label(tr("UI_UNLOCK_TEXT"))
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(250, 0)
	body.add_child(text)
	for key in ["UI_UNLOCK_CH2", "UI_UNLOCK_PROVINCE", "UI_UNLOCK_FESTIVALS", "UI_UNLOCK_EPILOGUE"]:
		body.add_child(UI.label("• " + tr(key), UI.CREAM, UI.SMALL_SIZE))
	var p := Store.price(Store.FULL_STORY)
	var buy := UI.button(tr("UI_UNLOCK_BUY") + (" — " + p if p != "" else ""), func() -> void: Store.buy(Store.FULL_STORY))
	body.add_child(buy)
	var row := UI.hbox(UI.GAP)
	row.add_child(UI.button(tr("UI_STORE_RESTORE"), Store.restore))
	var later := UI.button(tr("UI_UNLOCK_LATER"), close)
	later.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(later)
	body.add_child(row)
	body.add_child(UI.label(tr("UI_UNLOCK_NOTE"), UI.MUTED, 7))
