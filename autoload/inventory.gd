extends Node
## Carried items, money, equipped tool, the family granary (storage) and debt.

signal changed

const BUCKET_CAPACITY := 5
const POLE_CAPACITY := 10   # two buckets on a carrying pole

var items: Dictionary[StringName, int] = {}
var storage: Dictionary[StringName, int] = {}   # the family granary
var money := 0
var debt := 0
var equipped: StringName = &""
var water := 0                                  # charges left in the bucket


func reset() -> void:
	items.clear()
	storage.clear()
	money = 5
	debt = 0
	equipped = &""
	water = 0
	add(&"bucket")
	add(&"bowl_of_rice", 2)
	storage[&"rice"] = 10
	changed.emit()


## How many waterings a full bucket gives (two buckets once Dara has a carrying pole).
func bucket_capacity() -> int:
	return POLE_CAPACITY if has(&"carrying_pole") else BUCKET_CAPACITY


func add(id: StringName, n := 1) -> void:
	if n <= 0:
		return
	items[id] = items.get(id, 0) + n
	changed.emit()


func count(id: StringName) -> int:
	return items.get(id, 0)


func has(id: StringName, n := 1) -> bool:
	return count(id) >= n


func remove(id: StringName, n := 1) -> bool:
	if n <= 0:
		return true
	if count(id) < n:
		return false
	items[id] -= n
	if items[id] == 0:
		items.erase(id)
		if equipped == id:
			equipped = &""
	changed.emit()
	return true


func has_all(cost: Dictionary) -> bool:
	for id in cost:
		if count(id) < cost[id]:
			return false
	return true


func remove_all(cost: Dictionary) -> bool:
	if not has_all(cost):
		return false
	for id in cost:
		remove(id, cost[id])
	return true


func store(id: StringName, n := 1) -> bool:
	if not remove(id, n):
		return false
	storage[id] = storage.get(id, 0) + n
	changed.emit()
	return true


func take(id: StringName, n := 1) -> bool:
	if storage.get(id, 0) < n:
		return false
	storage[id] -= n
	if storage[id] == 0:
		storage.erase(id)
	add(id, n)
	return true


func add_money(n: int) -> void:
	money += n
	changed.emit()


func spend(n: int) -> bool:
	if money < n:
		return false
	money -= n
	changed.emit()
	return true


func equip(id: StringName) -> void:
	equipped = id if has(id) else &""
	changed.emit()


## Items that can be held in the hand, in a stable order (for the Tool button).
func equippable_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for id in items:
		var it := Db.item(id)
		if it and it.is_equippable():
			out.append(id)
	out.sort_custom(func(a, b): return String(a) < String(b))
	return out


func cycle_equipped() -> void:
	var ids := equippable_ids()
	if ids.is_empty():
		equip(&"")
		return
	var i := ids.find(equipped)
	equip(ids[(i + 1) % ids.size()])


## Fainting penalty: lose a quarter of everything carried (the granary is safe).
func lose_share(share: float) -> Dictionary:
	var lost: Dictionary = {}
	for id in items.keys():
		var it := Db.item(id)
		if it and it.kind == ItemData.Kind.TOOL:
			continue
		var n := int(floor(items[id] * share))
		if n > 0:
			lost[id] = n
	for id in lost:
		remove(id, lost[id])
	var coins := int(floor(money * share))
	money -= coins
	lost[&"money"] = coins
	changed.emit()
	return lost


func to_save() -> Dictionary:
	return {"items": items, "storage": storage, "money": money, "debt": debt,
		"equipped": equipped, "water": water}


func from_save(d: Dictionary) -> void:
	items.clear()
	storage.clear()
	for k in d.get("items", {}):
		items[StringName(k)] = int(d["items"][k])
	for k in d.get("storage", {}):
		storage[StringName(k)] = int(d["storage"][k])
	money = int(d.get("money", 0))
	debt = int(d.get("debt", 0))
	equipped = StringName(d.get("equipped", ""))
	water = int(d.get("water", 0))
	changed.emit()
