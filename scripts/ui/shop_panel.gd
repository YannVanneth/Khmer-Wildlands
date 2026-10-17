extends Modal
## Neang Kim's market stall, laid out like a phone game shop:
## tap an item (to buy on the left, from your bag on the right) to select it,
## then use the buttons in the details strip. Prices change with the season;
## green = a good deal for Dara today, red = a bad one.

var _selected: StringName = &""
var _selling := false


func _ready() -> void:
	Inventory.changed.connect(refresh)


func rebuild() -> void:
	title_label.text = tr({&"lake": "UI_LAKE_MARKET", &"mill": "UI_RICE_MILL", &"peddler": "UI_PEDDLER"}.get(Trading.market, "UI_MARKET"))
	UI.clear(body)
	var top := UI.hbox(4)
	top.add_child(UI.picture("ui/icon_coin", Vector2(10, 10)))
	top.add_child(UI.label(str(Inventory.money), UI.GOLD, 10))
	if Inventory.debt > 0:
		top.add_child(UI.label("   " + tr("UI_DEBT") % Inventory.debt, UI.BAD, 8))
		var pay := UI.button(tr("UI_REPAY"), func() -> void: Game.current.repay(), 50)
		pay.disabled = Inventory.money <= 0
		top.add_child(pay)
	body.add_child(top)
	var cols := UI.hbox(12)
	body.add_child(cols)
	var buy := UI.vbox(2)
	buy.add_child(UI.label(tr("UI_BUY"), UI.GOLD, 9))
	var bg := UI.grid(4)
	for it in Trading.buyable():
		var id := it.id
		var slot := UI.item_slot(id, 0, _select.bind(id, false), _selected == id and not _selling, "%d" % Trading.price(id, true))
		slot.get_child(1).add_theme_color_override("font_color", _deal_color(Trading.trend(id, true), true))
		bg.add_child(slot)
	buy.add_child(UI.scroll(bg, 140))
	cols.add_child(buy)
	var sell := UI.vbox(2)
	sell.add_child(UI.label(tr("UI_SELL"), UI.GOLD, 9))
	var sg := UI.grid(5)
	var any := false
	for id: StringName in Inventory.items:
		var it := Db.item(id)
		if it == null or it.sell_price <= 0:
			continue
		any = true
		var slot := UI.item_slot(id, Inventory.count(id), _select.bind(id, true), _selected == id and _selling, "%d" % Trading.price(id))
		slot.get_child(1).add_theme_color_override("font_color", _deal_color(Trading.trend(id), false))
		sg.add_child(slot)
	if not any:
		sell.add_child(UI.label(tr("UI_NOTHING_TO_SELL"), UI.MUTED, 8))
	sell.add_child(UI.scroll(sg, 140))
	cols.add_child(sell)
	body.add_child(_details())


func _select(id: StringName, selling: bool) -> void:
	_selected = id
	_selling = selling
	rebuild()


## The strip under the grids: what is selected, its price, and the actions.
func _details() -> Control:
	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel", UI.box(Color("2a1816"), Color("8a6a3a"), 4))
	var row := UI.hbox(6)
	strip.add_child(row)
	if _selected == &"" or (_selling and not Inventory.has(_selected)):
		row.add_child(UI.label(tr("UI_MARKET_HINT"), UI.MUTED, 8))
		return strip
	row.add_child(UI.picture("icons/" + String(_selected), Vector2(18, 18)))
	var price := Trading.price(_selected, not _selling)
	var name := UI.label("%s · %d" % [Db.item_name(_selected), price], UI.CREAM, 9)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name)
	if _selling:
		row.add_child(UI.button(tr("UI_SELL_ONE"), func() -> void: Game.current.sell(_selected, 1), 54))
		row.add_child(UI.button(tr("UI_SELL_ALL") % Inventory.count(_selected), func() -> void:
			Game.current.sell(_selected, Inventory.count(_selected)), 64))
	else:
		var b := UI.button(tr("UI_BUY"), func() -> void: Game.current.buy(_selected), 54)
		b.disabled = Inventory.money < price
		row.add_child(b)
	return strip


func _deal_color(t: int, buying: bool) -> Color:
	if t == 0:
		return UI.GOLD
	return UI.GOOD if (t > 0) != buying else UI.BAD
