extends Node
## The village's goodwill towards Dara: friendship with each neighbour (hearts that
## grow with a daily chat and gifts; a good friend gives a present), and the requests
## neighbours leave on the sala board each morning — bring what they need before the
## deadline for coins and goodwill. Tastes and what people ask for: data/villagers/.

signal changed

const HEART := 100
const MAX_HEARTS := 5
const PRESENT_HEARTS := 3
## Heart events: as a friendship grows, a neighbour shares something of their life
## (lines HEART_<ID>_<HEARTS>_1..3) and a keepsake. id -> [[hearts, item, amount], ...];
## the item &"reputation" means the whole village hears of Dara's kindness.
const HEART_EVENTS := {
	&"sok": [[2, &"rice_seed", 4], [4, &"corn_seed", 3]],
	&"phalla": [[2, &"krama", 1], [4, &"silk_krama", 1]],
	&"sreymom": [[2, &"egg", 2], [4, &"reputation", 1]],
	&"ta_mao": [[2, &"herb", 3], [4, &"palm_sugar", 2]],
	&"rith": [[2, &"fish_trap", 1], [4, &"prahok", 1]],
	&"pich": [[2, &"flower_pots", 1], [4, &"sankya_lapov", 1]],
	&"bora": [[2, &"wild_fruit", 4], [4, &"roasted_corn", 3]],
	&"chea": [[2, &"pumpkin_seed", 3], [4, &"rice_seed", 6]],
	&"nary": [[2, &"egg", 3], [4, &"fish_amok", 2]],
	&"mealea": [[2, &"prahok", 2], [4, &"trey_ros", 2]],
	&"samnang": [[2, &"grilled_fish", 2], [4, &"fish_trap", 1]],
	&"kosal": [[2, &"chili_seed", 4], [4, &"num_banh_chok", 2]],
	&"sophea": [[2, &"cucumber_seed", 4], [4, &"samlor_machu", 1]],
	&"lim": [[2, &"bowl_of_rice", 2], [4, &"reputation", 1]],
	&"chanthy": [[2, &"bougainvillea", 1], [4, &"silk_krama", 1]],
}
const HEART_LINES := 3
const TALK_POINTS := 8
const GIFT_POINTS := {&"love": 80, &"like": 45, &"nice": 20, &"dislike": -15}
const REQUEST_POINTS := 40
const MAX_REQUESTS := 3
const REQUESTS_PER_MERIT := 3   # every third request helped with: +1 reputation

var friendship: Dictionary[StringName, int] = {}
var gifted: Dictionary[StringName, int] = {}         # villager -> day of the last gift
var chatted: Dictionary[StringName, int] = {}        # villager -> day of the last chat
var known: Dictionary[StringName, Array] = {}        # villager -> gifts Dara knows they love or like
var requests: Array[Dictionary] = []                 # {who, item, n, reward, due}
var requests_done := 0


func _ready() -> void:
	GameClock.day_started.connect(_on_day_started)


func reset() -> void:
	friendship.clear()
	gifted.clear()
	chatted.clear()
	known.clear()
	requests.clear()
	requests_done = 0


# --- friendship -------------------------------------------------------------------------

func hearts(id: StringName) -> int:
	return clampi(friendship.get(id, 0) / HEART, 0, MAX_HEARTS)


## The next heart event `id` has to share (hearts reached, not seen yet), or [].
func heart_event(id: StringName) -> Array:
	for e: Array in HEART_EVENTS.get(id, []):
		if hearts(id) >= e[0] and not Progress.has_flag(StringName("heart_%s_%d" % [id, e[0]])):
			return e
	return []


func met(id: StringName) -> bool:
	return friendship.has(id)


## Friendship points; each new heart is a little more standing in the village, and at
## three hearts the neighbour gives Dara a present.
func add_friendship(id: StringName, points: int) -> void:
	var before := hearts(id)
	friendship[id] = clampi(friendship.get(id, 0) + points, 0, HEART * MAX_HEARTS)
	var now := hearts(id)
	var who := tr("NPC_" + String(id).to_upper())
	if now > before:
		Progress.add_reputation(now - before)
		Story.message.emit(tr("MSG_FRIENDSHIP_UP") % [who, now])
		var taste: VillagerData = Db.villagers.get(id)
		if now >= PRESENT_HEARTS and taste and taste.present != &"" and not Progress.has_flag(StringName("present_" + String(id))):
			Progress.set_flag(StringName("present_" + String(id)))
			Inventory.add(taste.present, taste.present_amount)
			Story.message.emit(tr("MSG_PRESENT") % [who, taste.present_amount, Db.item_name(taste.present)])
	changed.emit()


## The first chat of the day warms a friendship a little.
func chat(id: StringName) -> void:
	if chatted.get(id, -1) == GameClock.day:
		return
	chatted[id] = GameClock.day
	add_friendship(id, TALK_POINTS)


func can_gift(id: StringName) -> bool:
	return Db.villagers.has(id) and gifted.get(id, -1) != GameClock.day


## Items in the bag that can be given (not tools, not the bucket).
func giftable_items() -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in Inventory.items:
		var it := Db.item(id)
		if it and it.kind != ItemData.Kind.TOOL:
			out.append(id)
	out.sort_custom(func(a: StringName, b: StringName) -> bool: return Db.item_name(a) < Db.item_name(b))
	return out


## &"love", &"like", &"nice" or &"dislike".
func taste(id: StringName, item: StringName) -> StringName:
	var t: VillagerData = Db.villagers.get(id)
	if t == null:
		return &"nice"
	if item == &"silk_krama":   # a silk krama from Takeo is a gift everyone treasures
		return &"love"
	if item in t.loves:
		return &"love"
	if item in t.likes:
		return &"like"
	if item in t.dislikes:
		return &"dislike"
	return &"nice"


## Gives `item` to the villager `id`; returns their reaction (see taste()).
func give(id: StringName, item: StringName) -> StringName:
	if not can_gift(id) or not Inventory.remove(item):
		return &""
	gifted[id] = GameClock.day
	var r := taste(id, item)
	if r in [&"love", &"like"]:
		var k: Array = known.get(id, [])
		if not item in k:
			k.append(item)
		known[id] = k
	add_friendship(id, GIFT_POINTS[r])
	Progress.add_count(&"gifts_given")
	return r


# --- festivals ---------------------------------------------------------------------------

## The festival held on `day`: &"water_festival" — Bon Om Touk, on the last day of the wet
## season — or &"new_year" — Choul Chnam Thmey, on the last day of the dry season — or &"".
func festival(day := -1) -> StringName:
	var d := GameClock.day if day < 0 else day
	if (d - 1) % Weather.SEASON_DAYS != Weather.SEASON_DAYS - 1:
		return &""
	return &"water_festival" if Weather.is_wet(d) else &"new_year"


## Uncle Heng the peddler comes every seventh day (not on festival days), 07:00–17:00.
func peddler_day(day := -1) -> bool:
	var d := GameClock.day if day < 0 else day
	return d % 7 == 0 and festival(d) == &""


func peddler_here() -> bool:
	return peddler_day() and GameClock.hour() >= 7 and GameClock.hour() < 17


# --- the sala board -----------------------------------------------------------------------

## Requests open from the time Dara is old enough to help the neighbours.
func board_open() -> bool:
	return not Story.is_child()


## Each morning: requests past their day are taken down, and neighbours who live in
## this region may leave new ones.
func _on_day_started(day: int) -> void:
	for i in range(requests.size() - 1, -1, -1):
		if requests[i].due < day:
			Story.message.emit(tr("MSG_REQUEST_EXPIRED") % tr("NPC_" + String(requests[i].who).to_upper()))
			requests.remove_at(i)
	if not board_open():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = day * 977 + 3
	var added := 0
	for tries in 6:
		if requests.size() >= MAX_REQUESTS or rng.randf() < 0.3:
			break
		var r := _new_request(rng, day)
		if not r.is_empty():
			requests.append(r)
			added += 1
	if added > 0:
		Story.message.emit(tr("MSG_NEW_REQUESTS"))
	changed.emit()


func _new_request(rng: RandomNumberGenerator, day: int) -> Dictionary:
	var people: Array[StringName] = []
	for v in MapData.layout().VILLAGERS:
		var t: VillagerData = Db.villagers.get(StringName(v[0]))
		if t and not t.asks.is_empty() and not requests.any(func(r: Dictionary) -> bool: return r.who == t.id):
			people.append(t.id)
	if people.is_empty():
		return {}
	var who: StringName = people[rng.randi() % people.size()]
	var asks: Array[StringName] = Db.villagers[who].asks
	var item: StringName = asks[rng.randi() % asks.size()]
	var value := maxf(_value(item), 1.5)
	var n := clampi(roundi(12.0 / value * rng.randf_range(0.7, 1.2)), 1, 6)
	return {"who": who, "item": item, "n": n, "reward": ceili(value * n * 1.8) + 5,
		"due": day + (1 if value >= 10.0 else 2)}


static func _value(item: StringName) -> float:
	var it := Db.item(item)
	if it == null:
		return 2.0
	return float(maxi(it.sell_price, it.buy_price / 2))


## Hands over what request `i` asks for. Returns false if Dara does not have it.
func deliver(i: int) -> bool:
	if i < 0 or i >= requests.size():
		return false
	var r: Dictionary = requests[i]
	if not Inventory.remove(r.item, r.n):
		return false
	requests.remove_at(i)
	Inventory.add_money(r.reward)
	Progress.add_count(&"coins_earned", r.reward)
	requests_done += 1
	add_friendship(r.who, REQUEST_POINTS)
	if requests_done % REQUESTS_PER_MERIT == 0:
		Progress.add_reputation(1)
		Story.message.emit(tr("MSG_REQUEST_MERIT"))
	changed.emit()
	return true


func to_save() -> Dictionary:
	return {"friendship": friendship, "gifted": gifted, "chatted": chatted, "known": known,
		"requests": requests, "requests_done": requests_done}


func from_save(d: Dictionary) -> void:
	reset()
	for k in d.get("friendship", {}):
		friendship[StringName(k)] = int(d.friendship[k])
	for k in d.get("gifted", {}):
		gifted[StringName(k)] = int(d.gifted[k])
	for k in d.get("chatted", {}):
		chatted[StringName(k)] = int(d.chatted[k])
	for k in d.get("known", {}):
		var items: Array = []
		for item in d.known[k]:
			items.append(StringName(item))
		known[StringName(k)] = items
	for r in d.get("requests", []):
		requests.append({"who": StringName(r.who), "item": StringName(r.item), "n": int(r.n),
			"reward": int(r.reward), "due": int(r.due)})
	requests_done = int(d.get("requests_done", 0))
	changed.emit()
