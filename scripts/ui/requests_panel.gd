extends Modal
## The sala board: what the neighbours need today, what they offer for it, and a
## button to hand it over when Dara has it in the bag.


func _ready() -> void:
	Inventory.changed.connect(refresh)
	Village.changed.connect(refresh)


func rebuild() -> void:
	title_label.text = tr("UI_REQUESTS")
	UI.clear(body)
	if Village.requests.is_empty():
		var l := UI.label(tr("UI_REQ_NONE"), UI.MUTED, 8)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(240, 0)
		body.add_child(l)
		return
	for i in Village.requests.size():
		body.add_child(_row(i, Village.requests[i]))


func _row(i: int, r: Dictionary) -> Control:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UI.box(Color("2a1816"), Color("8a6a3a"), 3))
	var row := UI.hbox(UI.GAP)
	card.add_child(row)
	row.add_child(UI.picture("ui/portrait_" + String(r.who), Vector2(24, 24)))
	var v := UI.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.custom_minimum_size = Vector2(170, 0)
	row.add_child(v)
	var who := tr("NPC_" + String(r.who).to_upper())
	var line := UI.hbox(UI.GAP_S)
	line.add_child(UI.label(tr("UI_REQ_NEEDS") % [who, r.n, Db.item_name(r.item)], UI.CREAM, 8))
	line.add_child(UI.picture("icons/" + String(r.item), Vector2(10, 10)))
	v.add_child(line)
	var due := tr("UI_REQ_DUE_TODAY") if r.due <= GameClock.day else tr("UI_REQ_DUE_TOMORROW")
	var info := UI.hbox(UI.GAP_S)
	info.add_child(UI.picture("ui/icon_coin", Vector2(8, 8)))
	info.add_child(UI.label(tr("UI_REQ_REWARD") % r.reward + "  ·  " + due, UI.GOLD, 7))
	v.add_child(info)
	var have := Inventory.count(r.item)
	v.add_child(UI.label("%d/%d" % [have, r.n], UI.GOOD if have >= r.n else UI.BAD, 7))
	var b := UI.button(tr("UI_DELIVER"), func() -> void: Game.current.deliver_request(i), 44)
	b.disabled = have < r.n
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(b)
	return card
