extends Modal
## Neang Kim's market stall: buy seeds and rice, sell anything with a price.


func _ready() -> void:
	Inventory.changed.connect(refresh)


func rebuild() -> void:
	title_label.text = tr("UI_MARKET")
	UI.clear(body)
	body.add_child(UI.label(tr("UI_YOUR_COINS") % Inventory.money, UI.GOLD))
	var cols := UI.hbox(8)
	body.add_child(cols)
	var buy := _column(cols, tr("UI_BUY"))
	for it in Trading.buyable():
		var row := UI.hbox()
		row.add_child(UI.icon(it.id))
		var l := UI.label("%s  %d" % [tr(it.name_key), Trading.price(it.id, true)], _trend_color(Trading.trend(it.id, true), true))
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var b := UI.button(tr("UI_BUY"), func() -> void: Game.current.buy(it.id), 34)
		b.disabled = Inventory.money < Trading.price(it.id, true)
		row.add_child(b)
		buy.add_child(row)
	var sell := _column(cols, tr("UI_SELL"))
	var any := false
	for id: StringName in Inventory.items:
		var it := Db.item(id)
		if it == null or it.sell_price <= 0:
			continue
		any = true
		var row := UI.hbox()
		row.add_child(UI.icon(id))
		var l := UI.label("%s ×%d  %d" % [tr(it.name_key), Inventory.count(id), Trading.price(id)], _trend_color(Trading.trend(id), false))
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		row.add_child(UI.button("1", func() -> void: Game.current.sell(id, 1), 18))
		row.add_child(UI.button(tr("UI_ALL"), func() -> void: Game.current.sell(id, Inventory.count(id)), 26))
		sell.add_child(row)
	if not any:
		sell.add_child(UI.label(tr("UI_NOTHING_TO_SELL"), UI.MUTED))
	if Inventory.debt > 0:
		var debt_row := UI.hbox()
		debt_row.add_child(UI.label(tr("UI_DEBT") % Inventory.debt, UI.BAD))
		var b := UI.button(tr("UI_REPAY"), func() -> void: Game.current.repay(), 60)
		b.disabled = Inventory.money <= 0
		debt_row.add_child(b)
		body.add_child(debt_row)


## Green = a good deal for Dara today, red = a bad one.
func _trend_color(t: int, buying: bool) -> Color:
	if t == 0:
		return UI.CREAM
	return UI.GOOD if (t > 0) != buying else UI.BAD


func _column(parent: Control, title: String) -> VBoxContainer:
	var v := UI.vbox(2)
	v.add_child(UI.label(title, UI.GOLD))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(190, 150)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list := UI.vbox(2)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	v.add_child(sc)
	parent.add_child(v)
	return list
