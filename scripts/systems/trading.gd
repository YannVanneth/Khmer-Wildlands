class_name Trading
## Market transactions with Neang Kim. Prices live in the item data files.


## Today's price. Rice is cheap right after the dry-season harvest (everyone
## sells at once) and dearer in the wet season; vegetables need watering in the
## dry season, so they fetch more then. A small daily drift keeps it lively.
static func price(id: StringName, buying := false) -> int:
	var it := Db.item(id)
	if it == null:
		return 0
	var base := it.buy_price if buying else it.sell_price
	if base <= 0:
		return 0
	var m := 1.0
	match id:
		&"rice", &"rice_seed":
			m = 1.2 if Weather.is_wet() else 0.8
			if Progress.has_flag(&"rice_crash") and id == &"rice":
				m *= 0.5
		&"water_spinach", &"corn":
			m = 0.9 if Weather.is_wet() else 1.3
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(id)) + GameClock.day * 31
	m *= rng.randf_range(0.92, 1.08)
	return maxi(1, roundi(base * m))


## -1 cheaper than usual, 0 normal, +1 dearer (for the market's colours).
static func trend(id: StringName, buying := false) -> int:
	var it := Db.item(id)
	var base := it.buy_price if buying else it.sell_price
	var p := price(id, buying)
	return 0 if absi(p - base) <= maxi(1, base / 10) else (1 if p > base else -1)


static func buyable() -> Array[ItemData]:
	var out: Array[ItemData] = []
	for id in Db.items:
		if Db.items[id].buy_price > 0:
			out.append(Db.items[id])
	out.sort_custom(func(a, b): return a.buy_price < b.buy_price)
	return out


static func buy(id: StringName) -> bool:
	var it := Db.item(id)
	if it == null or it.buy_price <= 0 or not Inventory.spend(price(id, true)):
		return false
	Inventory.add(id)
	return true


static func sell(id: StringName, n := 1) -> bool:
	var it := Db.item(id)
	if it == null or it.sell_price <= 0 or not Inventory.remove(id, n):
		return false
	var total := price(id) * n
	Inventory.add_money(total)
	Progress.set_flag(&"sold_at_market")
	Progress.add_count(&"coins_earned", total)
	return true


static func repay(amount: int) -> int:
	var pay := mini(amount, mini(Inventory.money, Inventory.debt))
	if pay <= 0:
		return 0
	Inventory.money -= pay
	Inventory.debt -= pay
	if Inventory.debt == 0:
		Progress.set_flag(&"buffalo_held", false)
	Inventory.changed.emit()
	return pay
