extends Node
## Chapters, Dara's age stage, the chore/objective list and the tax deadline.
## Story only decides *when* something happens; the Game scene plays the event
## (dialogue, chapter card) and calls back into Story.

signal objectives_changed
signal event_requested(id: StringName)
signal message(text: String)

enum Chapter { PROLOGUE, LONG_ROAD, BUFFALO_NIGHT, FREE_PLAY }

const HEAD_TAX := 100
## What the family needs before moving to Battambang for a better life.
const MOVE_SAVINGS := 500
const MOVE_REPUTATION := 10
const MOVE_COST := 300           # hiring the ox carts and a deposit on the new land
const NEW_LIFE_SAVINGS := 1000
const LIFE_REQUESTS := 20   # requests helped with, one of the life goals after the epilogue
const LIFE_SUGAR := 20      # palm sugar made, another
const ProvinceData := preload("res://scripts/world/province_data.gd")
const CORVEE_FEE := 40          # buys out 5 corvée days
const CORVEE_DAYS := 5
const TAX_NOTICE_DAYS := 14     # days from Chapter 2 start to tax day
const DEBT_INTEREST := 0.10     # per 14 days
const START_YEAR := {Chapter.PROLOGUE: 1922, Chapter.LONG_ROAD: 1922, Chapter.BUFFALO_NIGHT: 1927, Chapter.FREE_PLAY: 1927}
const NOTES: Array[StringName] = [&"NOTE_VILLAGE", &"NOTE_TAX", &"NOTE_1916", &"NOTE_RICE"]
## Notes about documented history (the rest describe the game's fiction or daily life).
## Every fact must be checked against reliable sources before release.
## Village tales on the lost palm-leaf pages (TALE_1 … TALE_8): the game's own folk-style stories.
const TALES := 8
const NOTE_FACTS: Array[StringName] = [&"NOTE_TAX", &"NOTE_1916", &"NOTE_ANGKOR", &"NOTE_EKPHNOM", &"NOTE_BATTAMBANG",
	&"NOTE_WATER_FESTIVAL", &"NOTE_NEW_YEAR"]


## Grandmother's next untold story, or &"" when she has told them all.
func next_story() -> StringName:
	for n in NOTES:
		if n not in Progress.notes:
			return n
	return &""

var chapter: int = Chapter.PROLOGUE
var tax_day := 0
var _checking := false
var _requested: Dictionary[StringName, bool] = {}   # this session only, never saved
var _postponed: Array[StringName] = []               # asked again next morning (or on retry_postponed)


func _ready() -> void:
	Progress.changed.connect(check)
	Inventory.changed.connect(check)
	GameClock.day_started.connect(_on_day_started)
	GameClock.night_passed.connect(_on_night_passed)


func reset() -> void:
	chapter = Chapter.PROLOGUE
	tax_day = 0
	_requested.clear()
	_postponed.clear()
	_apply_age()


func is_child() -> bool:
	return chapter <= Chapter.LONG_ROAD


func age() -> int:
	return 8 if is_child() else 13


func year() -> int:
	return START_YEAR[chapter]


func tax_total() -> int:
	return HEAD_TAX + CORVEE_FEE


func _apply_age() -> void:
	Survival.max_energy = 60.0 if is_child() else 80.0
	Progress.set_flag(&"youth", not is_child())
	Progress.set_flag(&"chapter1", chapter >= Chapter.LONG_ROAD)


## Called by the Game scene once a chapter card has been shown.
func start_chapter(c: int) -> void:
	if c == Chapter.BUFFALO_NIGHT:
		tax_day = GameClock.day + TAX_NOTICE_DAYS   # before anything triggers check()
		Progress.counters[&"rice_before_ch2"] = Progress.count(&"harvested_rice")
	chapter = c
	_apply_age()
	match c:
		Chapter.LONG_ROAD:
			Inventory.add(&"spinach_seed", 4)
		Chapter.BUFFALO_NIGHT:
			Inventory.add(&"hoe")
			Inventory.add(&"fishing_rod")   # Father's old bamboo rod
			Inventory.add(&"rice_seed", 6)
			Inventory.add_money(20)
			Survival.energy = Survival.max_energy
			Progress.set_flag(&"has_dog")
	objectives_changed.emit()
	check()


# --- objectives -------------------------------------------------------------

## Each entry: {"text": String (translated), "done": bool}
func objectives() -> Array[Dictionary]:
	var o: Array[Dictionary] = []
	match chapter:
		Chapter.PROLOGUE:
			o.append(_obj("OBJ_TALK_GRANDMA", Progress.has_flag(&"talked_grandma")))
			o.append(_obj("OBJ_FEED_CHICKENS", Progress.has_flag(&"chickens_fed_once")))
			o.append(_obj("OBJ_FETCH_WATER", Progress.has_flag(&"water_jar_filled")))
			o.append(_obj("OBJ_BUILD_FIRE", Progress.level(&"campfire") >= 1))
		Chapter.LONG_ROAD:
			o.append(_count_obj("OBJ_PLANT_SPINACH", &"planted_water_spinach", 4))
			o.append(_count_obj("OBJ_WATER_GARDEN", &"watered", 4))
			o.append(_count_obj("OBJ_SCARE_BIRDS", &"birds_scared", 3))
			o.append(_obj("OBJ_RAT_TRAP", Progress.has_flag(&"rat_trap_set")))
			o.append(_count_obj("OBJ_HARVEST_SPINACH", &"harvested_water_spinach", 1))
			o.append(_obj("OBJ_SELL_MARKET", Progress.has_flag(&"sold_at_market")))
		Chapter.BUFFALO_NIGHT:
			o.append(_obj("OBJ_REPAIR_HOUSE", Progress.level(&"house") >= 1))
			o.append(_obj("OBJ_CRAFT_AXE", Progress.has_flag(&"crafted_axe")))
			o.append(_obj("OBJ_EXPLORE_JUNGLE", Progress.has_flag(&"entered_jungle")))
			o.append(_obj("OBJ_GROW_RICE", Progress.count(&"harvested_rice") > Progress.count(&"rice_before_ch2")))
			o.append(_obj("OBJ_PROTECT_CROPS", Progress.level(&"field_hut") >= 1 or _any_fence()))
			if not Progress.has_flag(&"vannak_left"):
				o.append(_obj("OBJ_HELP_VANNAK", Progress.has_flag(&"helped_vannak")))
			o.append({"id": "OBJ_PAY_TAX", "text": tr("OBJ_PAY_TAX") % [tax_total(), tax_day], "done": Progress.has_flag(&"tax_resolved")})
		Chapter.FREE_PLAY:
			if MapData.in_province() and Progress.has_flag(&"epilogue_seen"):
				o.append_array(life_goals())
			else:
				o.append_array(new_life_goals() if MapData.in_province() else province_goals())
	return o


## After the epilogue: the things a good life in the village is made of.
func life_goals() -> Array[Dictionary]:
	var o: Array[Dictionary] = []
	var kinds := 0
	for id in Db.fish:
		if Progress.count(StringName("fish_" + String(id))) > 0:
			kinds += 1
	o.append({"id": "LIFE_FISH", "text": tr("LIFE_FISH") % [kinds, Db.fish.size()], "done": kinds >= Db.fish.size()})
	o.append(_obj("LIFE_FRIEND", Village.friendship.values().any(func(p: int) -> bool: return p >= Village.HEART * Village.MAX_HEARTS)))
	o.append(_obj("LIFE_RACE", Progress.count(&"races_won") > 0))
	o.append({"id": "LIFE_REQUESTS", "text": tr("LIFE_REQUESTS") % [mini(Village.requests_done, LIFE_REQUESTS), LIFE_REQUESTS],
		"done": Village.requests_done >= LIFE_REQUESTS})
	o.append(_obj("LIFE_STUPAS", Progress.has_flag(&"stupas_done")))
	o.append({"id": "LIFE_HOME", "text": tr("LIFE_HOME") % [Progress.yard.size(), ProvinceData.YARD.size()],
		"done": Progress.yard.size() >= ProvinceData.YARD.size()})
	var stories := 0
	var all_stories := 0
	for id: StringName in Village.HEART_EVENTS:
		for e: Array in Village.HEART_EVENTS[id]:
			all_stories += 1
			if Progress.has_flag(StringName("heart_%s_%d" % [id, e[0]])):
				stories += 1
	o.append({"id": "LIFE_STORIES", "text": tr("LIFE_STORIES") % [stories, all_stories], "done": stories >= all_stories})
	var sugar := Progress.count(&"made_palm_sugar")
	o.append({"id": "LIFE_SUGAR", "text": tr("LIFE_SUGAR") % [mini(sugar, LIFE_SUGAR), LIFE_SUGAR], "done": sugar >= LIFE_SUGAR})
	return o


## The family's long-term goals after the first tax day: own land, a good house,
## a good name and savings — then the provincial road to Battambang opens.
func province_goals() -> Array[Dictionary]:
	var o: Array[Dictionary] = []
	o.append(_obj("GOAL_DEBT", Inventory.debt == 0))
	o.append({"id": "GOAL_FIELDS", "text": tr("GOAL_FIELDS") % [fields_owned(), MapData.FIELDS.size()],
		"done": fields_owned() >= MapData.FIELDS.size()})
	o.append(_obj("GOAL_HOUSE", Progress.level(&"house") >= 3))
	o.append({"id": "GOAL_REPUTATION", "text": tr("GOAL_REPUTATION") % [Progress.reputation, MOVE_REPUTATION],
		"done": Progress.reputation >= MOVE_REPUTATION})
	o.append({"id": "GOAL_SAVINGS", "text": tr("GOAL_SAVINGS") % [Inventory.money, MOVE_SAVINGS],
		"done": Inventory.money >= MOVE_SAVINGS})
	if province_ready():
		o.append(_obj("GOAL_MOVE", false))
	return o


## Goals for the new life in Battambang.
func new_life_goals() -> Array[Dictionary]:
	var o: Array[Dictionary] = []
	o.append(_obj("PGOAL_HARVEST", Progress.count(&"harvested_rice") > Progress.count(&"rice_before_move")))
	o.append(_obj("PGOAL_MILL", Progress.has_flag(&"sold_at_mill")))
	o.append(_obj("PGOAL_EKPHNOM", Progress.has_flag(&"seen_ekphnom")))
	var owned := 0
	for f in ProvinceData.FIELDS:
		if Progress.has_flag(f[0]):
			owned += 1
	o.append({"id": "PGOAL_FIELDS", "text": tr("PGOAL_FIELDS") % [owned, ProvinceData.FIELDS.size()],
		"done": owned >= ProvinceData.FIELDS.size()})
	o.append({"id": "PGOAL_SAVINGS", "text": tr("PGOAL_SAVINGS") % [Inventory.money, NEW_LIFE_SAVINGS],
		"done": Inventory.money >= NEW_LIFE_SAVINGS})
	return o


func fields_owned() -> int:
	var n := 0
	for f in MapData.FIELDS:
		if Progress.has_flag(f[0]):
			n += 1
	return n


func province_ready() -> bool:
	return chapter == Chapter.FREE_PLAY and Inventory.debt == 0 and fields_owned() >= MapData.FIELDS.size() \
		and Progress.level(&"house") >= 3 and Progress.reputation >= MOVE_REPUTATION and Inventory.money >= MOVE_SAVINGS


func _obj(key: String, done: bool) -> Dictionary:
	return {"id": key, "text": tr(key), "done": done}


func _count_obj(key: String, counter: StringName, need: int) -> Dictionary:
	var n := mini(Progress.count(counter), need)
	return {"id": key, "text": "%s (%d/%d)" % [tr(key), n, need], "done": n >= need}


func _any_fence() -> bool:
	for spot in Progress.built:
		if String(spot).begins_with("fence") and Progress.level(spot) >= 1:
			return true
	return false


func _all_done() -> bool:
	for o in objectives():
		if not o.done:
			return false
	return true


## Re-evaluates objectives and requests story events. Safe to call often.
func check() -> void:
	if _checking:
		return
	_checking = true
	objectives_changed.emit()
	match chapter:
		Chapter.PROLOGUE:
			if _all_done():
				_request_session(&"mekhum_visit")
		Chapter.LONG_ROAD:
			if _all_done():
				_request_session(&"years_pass")
		Chapter.BUFFALO_NIGHT:
			if Progress.has_flag(&"tax_resolved"):
				_request_session(&"ending")   # also replays if the app closed during the ending
			elif tax_day > 0 and GameClock.day > tax_day:
				_request_session(&"tax_missed")
		Chapter.FREE_PLAY:
			if MapData.in_province() and not Progress.has_flag(&"epilogue_seen") \
					and new_life_goals().all(func(g: Dictionary) -> bool: return g.done):
				_request_session(&"epilogue")
	_checking = false


## Chapter-ending events are requested again after loading if the game was quit
## mid-event: their condition stays true until the Game scene finishes them.
func _request_session(id: StringName) -> void:
	if _requested.has(id):
		return
	_requested[id] = true
	event_requested.emit(id)


## The Game scene could not play `id` yet (the full story isn't unlocked): ask again
## tomorrow morning, or as soon as retry_postponed() is called.
func postpone(id: StringName) -> void:
	if id not in _postponed:
		_postponed.append(id)


func retry_postponed() -> void:
	if _postponed.is_empty():
		return
	for id in _postponed:
		_requested.erase(id)
	_postponed.clear()
	check()


func _request_once(id: StringName) -> void:
	var f := StringName("ev_" + id)
	if Progress.has_flag(f):
		return
	Progress.set_flag(f)
	event_requested.emit(id)


func _on_day_started(day: int) -> void:
	for id in _postponed:
		_requested.erase(id)
	_postponed.clear()
	if Inventory.debt > 0 and day % 14 == 0:
		Inventory.debt = ceili(Inventory.debt * (1.0 + DEBT_INTEREST))
		Inventory.changed.emit()
		message.emit(tr("MSG_DEBT_GREW") % Inventory.debt)
	if chapter == Chapter.BUFFALO_NIGHT and not Progress.has_flag(&"tax_resolved"):
		if day == tax_day - 7:
			_request_once(&"tax_reminder")
	if chapter == Chapter.BUFFALO_NIGHT and Progress.has_flag(&"helped_vannak") and not Progress.has_flag(&"vannak_left"):
		Progress.set_flag(&"vannak_left")
		message.emit(tr("MSG_VANNAK_LEFT"))
	check()


func _on_night_passed(_day: int) -> void:
	# Rats raid the granary every night until a trap is set.
	if chapter >= Chapter.LONG_ROAD and not Progress.has_flag(&"rat_trap_set"):
		var rice: int = Inventory.storage.get(&"rice", 0)
		if rice > 0:
			var eaten := maxi(1, rice / 5)
			Inventory.storage[&"rice"] = rice - eaten
			if Inventory.storage[&"rice"] <= 0:
				Inventory.storage.erase(&"rice")
			Inventory.changed.emit()
			message.emit(tr("MSG_RATS_ATE") % eaten)


# --- tax ----------------------------------------------------------------------

func is_tax_day() -> bool:
	return chapter == Chapter.BUFFALO_NIGHT and GameClock.day == tax_day and not Progress.has_flag(&"tax_resolved")


## How the player settles the tax. Returns false if they cannot afford that option.
func pay_tax(option: StringName) -> bool:
	match option:
		&"coins":
			if not Inventory.spend(tax_total()):
				return false
		&"corvee":
			if not Inventory.spend(HEAD_TAX):
				return false
			Progress.set_flag(&"worked_corvee")
		&"borrow":
			var short := tax_total() - Inventory.money
			Inventory.debt += ceili(short * (1.0 + DEBT_INTEREST))
			Inventory.money = 0
			Progress.set_flag(&"borrowed")
		&"cannot":
			_confiscate(tax_total() + 20)
	Progress.set_flag(&"tax_resolved")
	Progress.set_flag(StringName("tax_" + option))
	Inventory.changed.emit()
	return true


## The mekhum takes coins, then goods from the granary and bag by market value.
## Anything still owed stays as debt (the buffalo is held until it is paid).
func _confiscate(amount: int) -> void:
	var owed := amount
	var coins := mini(Inventory.money, owed)
	Inventory.money -= coins
	owed -= coins
	for source in [Inventory.storage, Inventory.items]:
		for id in source.keys():
			var it := Db.item(id)
			if owed <= 0 or it == null or it.sell_price <= 0:
				continue
			var n := mini(source[id], ceili(float(owed) / it.sell_price))
			source[id] -= n
			if source[id] <= 0:
				source.erase(id)
			owed -= n * it.sell_price
	if owed > 0:
		Inventory.debt += owed
		Progress.set_flag(&"buffalo_held")
	Inventory.changed.emit()


func finish_demo() -> void:
	chapter = Chapter.FREE_PLAY
	objectives_changed.emit()


func to_save() -> Dictionary:
	return {"chapter": chapter, "tax_day": tax_day}


func from_save(d: Dictionary) -> void:
	chapter = int(d.get("chapter", 0))
	tax_day = int(d.get("tax_day", 0))
	_requested.clear()
	_apply_age()
	objectives_changed.emit()


## Called by the Game scene once it can play events (after a load or new game).
func resume() -> void:
	_requested.clear()
	Progress.set_flag(&"mekhum_here", false)
	check()
