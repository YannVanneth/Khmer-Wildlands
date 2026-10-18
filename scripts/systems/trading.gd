class_name Trading
## Market transactions with Neang Kim (village) and Bong Mealea (the lake market
## at Kampong Prak). Prices live in the item data files.

## Fish foods only the lake market sells.
const LAKE_GOODS: Array[StringName] = [&"prahok", &"grilled_fish"]
## The fishing village grows no rice: Mealea pays more for farm produce.
const LAKE_PAYS := {&"rice": 1.25, &"corn": 1.15, &"water_spinach": 1.15, &"egg": 1.2}

## Lim's rice mill in Battambang town pays the best price for paddy rice.
const MILL_PAYS := {&"rice": 1.5, &"corn": 1.1}
const MILL_GOODS: Array[StringName] = [&"rice_seed"]

## What Uncle Heng the peddler brings from the city every seventh day (nobody else sells it).
const PEDDLER_GOODS: Array[StringName] = [&"iron_hoe", &"fine_rod", &"kerosene_lantern", &"silk_krama", &"pumpkin_seed", &"chili_seed"]

static var market := &"village"   # which stall the shop panel is showing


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
		&"water_spinach", &"corn", &"cucumber", &"chili", &"pumpkin":
			m = 0.9 if Weather.is_wet() else 1.3
	if market == &"lake" and not buying:
		m *= LAKE_PAYS.get(id, 0.85 if it.kind == ItemData.Kind.FISH else 1.0)   # the fishing village has fish enough
	elif market == &"mill" and not buying:
		m *= MILL_PAYS.get(id, 1.0)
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


## Whether the current stall sells `id`.
static func sells_here(id: StringName) -> bool:
	match market:
		&"lake": return id in LAKE_GOODS or id in [&"fishing_rod", &"pratip", &"fish_trap"]
		&"mill": return id in MILL_GOODS
		&"peddler": return id in PEDDLER_GOODS
	return not id in LAKE_GOODS and not (id in PEDDLER_GOODS and not id.ends_with("_seed"))


static func buyable() -> Array[ItemData]:
	var out: Array[ItemData] = []
	for id in Db.items:
		if Db.items[id].buy_price > 0 and sells_here(id):
			out.append(Db.items[id])
	out.sort_custom(func(a, b): return a.buy_price < b.buy_price)
	return out


static func buy(id: StringName) -> bool:
	var it := Db.item(id)
	if it == null or it.buy_price <= 0 or not sells_here(id) or not Inventory.spend(price(id, true)):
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
	if market == &"mill" and id == &"rice":
		Progress.set_flag(&"sold_at_mill")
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
