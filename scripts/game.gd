class_name Game
extends Node
## The running game: owns the world and all UI, turns player input into actions,
## and plays story events (dialogue, chapter cards) requested by Story.

const Hud := preload("res://scripts/ui/hud.gd")
const TouchControls := preload("res://scripts/ui/touch_controls.gd")
const InventoryPanel := preload("res://scripts/ui/inventory_panel.gd")
const CraftPanel := preload("res://scripts/ui/craft_panel.gd")
const ShopPanel := preload("res://scripts/ui/shop_panel.gd")
const StoragePanel := preload("res://scripts/ui/storage_panel.gd")
const BuildPanel := preload("res://scripts/ui/build_panel.gd")
const PauseMenu := preload("res://scripts/ui/pause_menu.gd")
const DialogueBox := preload("res://scripts/ui/dialogue_box.gd")
const Card := preload("res://scripts/ui/card.gd")
const MorningPanel := preload("res://scripts/ui/morning_panel.gd")
const BugReportPanel := preload("res://scripts/ui/bug_report_panel.gd")

static var current: Game

var world: World
var hud: Control
var touch: Control
var inventory_panel: Modal
var craft_panel: Modal
var shop_panel: Modal
var storage_panel: Modal
var build_panel: Modal
var pause_menu: Modal
var dialogue: Control
var card: Control
var _fade: ColorRect
var _modal := 0
var _events: Array[StringName] = []
var _playing := false
var morning_panel: Modal
var bug_report_panel: Modal
var _audio: Array[AudioStreamPlayer] = []
var _audio_next := 0
var _sfx: Dictionary[StringName, AudioStream] = {}
var _night_log: PackedStringArray = []     # overnight messages, shown in the morning summary
var _collecting_night := false
var _yesterday: Dictionary = {}            # counters at the start of the day
var suppress_morning := false


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null
	SaveManager.in_game = false
	for p in _audio:
		p.stop()
		p.stream = null
	_sfx.clear()


func _ready() -> void:
	world = World.new()
	add_child(world)
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UI.theme()
	root.process_mode = Node.PROCESS_MODE_ALWAYS
	layer.add_child(root)
	hud = Hud.new()
	touch = TouchControls.new()
	touch.visible = Settings.touch_controls
	inventory_panel = InventoryPanel.new()
	craft_panel = CraftPanel.new()
	shop_panel = ShopPanel.new()
	storage_panel = StoragePanel.new()
	build_panel = BuildPanel.new()
	pause_menu = PauseMenu.new()
	dialogue = DialogueBox.new()
	_fade = ColorRect.new()
	_fade.color = Color(0.05, 0.04, 0.08, 0.0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card = Card.new()
	morning_panel = MorningPanel.new()
	bug_report_panel = BugReportPanel.new()
	for c in [hud, touch, inventory_panel, craft_panel, shop_panel, storage_panel, build_panel, pause_menu,
			morning_panel, bug_report_panel, dialogue, _fade, card]:
		root.add_child(c)
	for i in 4:   # a few voices so quick sounds don't cut each other off
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(p)
		_audio.append(p)
	Story.event_requested.connect(queue_event)
	Story.message.connect(_on_story_message)
	GameClock.night_passed.connect(func(_d: int) -> void:
		_collecting_night = true
		_night_log.clear())
	_yesterday = _day_counters()
	Survival.fainted.connect(_on_fainted)
	GameClock.day_started.connect(_on_day_started)
	SaveManager.in_game = true
	Music.refresh()
	get_tree().paused = false
	if SaveManager.fresh:
		SaveManager.fresh = false
		queue_event(&"intro")
	Story.resume()


# --- modal bookkeeping ----------------------------------------------------------

func push_modal() -> void:
	_modal += 1
	get_tree().paused = true


func pop_modal() -> void:
	_modal = maxi(_modal - 1, 0)
	if _modal == 0:
		get_tree().paused = false


func is_busy() -> bool:
	return _modal > 0 or _playing


func _unhandled_input(event: InputEvent) -> void:
	if is_busy():
		return
	if event.is_action_pressed("inventory"):
		get_viewport().set_input_as_handled()
		inventory_panel.open()
	elif event.is_action_pressed("craft"):
		get_viewport().set_input_as_handled()
		craft_panel.open_cooking(false)


# --- feedback -------------------------------------------------------------------

func toast(text: String, icon_id: StringName = &"") -> void:
	hud.toast(text, icon_id)


## Item gained: floating "+N" with its icon over Dara, and a toast.
func gained(id: StringName, n: int) -> void:
	Fx.pickup(world.entities, world.player.global_position, id, n)
	toast("+%d %s" % [n, Db.item_name(id)], id)


## Plays res://audio/sfx/<id>.wav with a little pitch variation.
func sfx(id: StringName, volume_db := 0.0) -> void:
	if not _sfx.has(id):
		var path := "res://audio/sfx/%s.wav" % id
		_sfx[id] = load(path) if ResourceLoader.exists(path) else null
	if _sfx[id] == null:
		return
	var p := _audio[_audio_next]
	_audio_next = (_audio_next + 1) % _audio.size()
	p.stream = _sfx[id]
	p.volume_db = volume_db
	p.pitch_scale = randf_range(0.94, 1.06)
	p.play()


func _on_story_message(text: String) -> void:
	if _collecting_night:
		_night_log.append(text)
	else:
		toast(text)


func say(speaker: String, key: String, args: Array = []) -> void:
	await dialogue.say(speaker, tr(key) % args if not args.is_empty() else tr(key))


func ask(speaker: String, text: String, choices: Array) -> int:
	var labels := PackedStringArray()
	for c in choices:
		labels.append(c)
	return await dialogue.say(speaker, text, labels)


# --- player actions -------------------------------------------------------------

func player_interact() -> void:
	if is_busy():
		return
	var p := world.player
	var obj := p.closest_interactable()
	if obj:
		obj.interact(p)
		return
	var cell := p.target_cell()
	var act := tile_action(cell)
	if act == &"":
		var why := tile_error(cell)
		if why != "":
			toast(tr(why))
		return
	_do_tile_action(act, cell)


## What the interact button would do to this tile with the held item.
func tile_action(cell: Vector2i) -> StringName:
	if FarmState.is_ripe(cell):
		return &"harvest"
	var eq := Inventory.equipped
	var item := Db.item(eq) if eq != &"" else null
	if eq == &"bucket":
		if world.tile_at(cell) == MapData.T.WATER and Inventory.water < Inventory.BUCKET_CAPACITY:
			return &"refill"
		if Inventory.water > 0 and FarmState.needs_water(cell):
			return &"water"
	elif eq == &"hoe" and FarmState.can_till(cell):
		return &"till"
	elif item and item.kind == ItemData.Kind.SEED and FarmState.plant_error(cell, eq) == "":
		return &"plant"
	return &""


func tile_action_key(cell: Vector2i) -> String:
	match tile_action(cell):
		&"harvest": return tr("PROMPT_HARVEST") % tr(FarmState.crop_at(cell).name_key)
		&"refill": return tr("PROMPT_REFILL")
		&"water": return tr("PROMPT_WATER")
		&"till": return tr("PROMPT_TILL")
		&"plant": return tr("PROMPT_PLANT") % Db.item_name(Inventory.equipped)
	return ""


func tile_error(cell: Vector2i) -> String:
	var eq := Inventory.equipped
	var item := Db.item(eq) if eq != &"" else null
	var farm := FarmState.soil_at(cell) != FarmState.Soil.NONE
	if world.tile_at(cell) == MapData.T.WATER:
		return "MSG_BUCKET_FULL" if eq == &"bucket" else "MSG_HOLD_BUCKET"
	if item and item.kind == ItemData.Kind.SEED and farm:
		return FarmState.plant_error(cell, eq)
	if eq == &"bucket" and Inventory.water == 0 and FarmState.needs_water(cell):
		return "MSG_BUCKET_EMPTY"
	if farm and eq == &"":
		return "MSG_HOLD_TOOL"
	return ""


func _do_tile_action(act: StringName, cell: Vector2i) -> void:
	match act:
		&"harvest":
			var c := FarmState.harvest(cell)
			Survival.spend_energy(1.0)
			Progress.add_count(StringName("harvested_" + String(c.id)))
			Progress.add_count(&"harvested_total")
			gained(c.harvest_item, c.harvest_amount)
			sfx(&"harvest")
			Fx.harvest(world.entities, _cell_ground(cell), c.ripe_color)
		&"refill":
			Inventory.water = Inventory.BUCKET_CAPACITY
			Inventory.changed.emit()
			toast(tr("MSG_BUCKET_FILLED"))
			sfx(&"water")
			Fx.splash(world.entities, _cell_ground(cell))
		&"water":
			Inventory.water -= 1
			FarmState.water(cell)
			Survival.spend_energy(1.0)
			Progress.add_count(&"watered")
			Inventory.changed.emit()
			sfx(&"water", -4.0)
			Fx.splash(world.entities, _cell_ground(cell))
		&"till":
			FarmState.till(cell)
			Survival.spend_energy(2.0)
			sfx(&"chop", -3.0)
			Fx.soil(world.entities, _cell_ground(cell))
		&"plant":
			var crop := Db.item(Inventory.equipped).plants_crop
			FarmState.plant(cell, Inventory.equipped)
			Survival.spend_energy(0.5)
			Progress.add_count(StringName("planted_" + String(crop)))
			sfx(&"pick")
			Fx.soil(world.entities, _cell_ground(cell))


func _cell_ground(cell: Vector2i) -> Vector2:
	return MapData.cell_center(cell) + Vector2(0, 4)


## "Rice · day 5/8 · needs water" for the plot in front of Dara.
func crop_info(cell: Vector2i) -> String:
	var c := FarmState.crop_at(cell)
	if c == null or FarmState.is_ripe(cell):
		return ""
	var info := tr("PROMPT_CROP_INFO") % [tr(c.name_key), FarmState.plot(cell).days, c.growth_days]
	if FarmState.needs_water(cell):
		info += " · " + tr("PROMPT_NEEDS_WATER")
	return info


func current_prompt() -> String:
	if is_busy() or world == null or world.player == null:
		return ""
	var obj := world.player.closest_interactable()
	if obj:
		return obj.prompt()
	var cell := world.player.target_cell()
	var parts: PackedStringArray = []
	for s in [tile_action_key(cell), crop_info(cell)]:
		if s != "":
			parts.append(s)
	return "  ·  ".join(parts)


func eat(id: StringName) -> void:
	if Survival.eat(id):
		toast(tr("MSG_ATE") % Db.item_name(id))
		sfx(&"eat")


## The Eat button: picks the most filling food (herbs only when hurt).
func eat_best_food() -> void:
	var best: StringName = &""
	var best_v := 0.0
	for id: StringName in Inventory.items:
		var it := Db.item(id)
		if it == null or not it.is_edible():
			continue
		var v := it.food_hunger + it.food_energy + (it.food_health if Survival.health < 70.0 else 0.0)
		if v > best_v:
			best_v = v
			best = id
	if best == &"":
		toast(tr("MSG_NO_FOOD"))
	else:
		eat(best)


func craft(r: RecipeData) -> void:
	if Crafting.craft(r):
		toast(tr("MSG_MADE") % Db.item_name(r.result))
		sfx(&"build")


func buy(id: StringName) -> void:
	if Trading.buy(id):
		sfx(&"coin")


func sell(id: StringName, n: int) -> void:
	if n > 0 and Trading.sell(id, n):
		sfx(&"coin")


func repay() -> void:
	var paid := Trading.repay(Inventory.money)
	if paid > 0:
		toast(tr("MSG_REPAID") % paid)


func build(spot: BuildSpot) -> void:
	var b := spot.next_building()
	if spot.build():
		toast(tr("MSG_BUILT") % tr(b.name_key))
		sfx(&"build")
		Fx.build(world.entities, spot.global_position)
		build_panel.close()


func set_rat_trap() -> void:
	if Inventory.remove(&"rat_trap"):
		Progress.set_flag(&"rat_trap_set")
		toast(tr("MSG_TRAP_SET"))


func use_build_spot(spot: BuildSpot) -> void:
	match spot.spot_id:
		&"house":
			_house_menu(spot)
		&"granary":
			if spot.is_built():
				storage_panel.open()
			else:
				build_panel.open_spot(spot)
		&"campfire":
			if spot.is_built():
				craft_panel.open_cooking(true)
			else:
				build_panel.open_spot(spot)
		_:
			build_panel.open_spot(spot)


func _house_menu(spot: BuildSpot) -> void:
	var choices := [tr("CHOICE_SLEEP_HOUSE")]
	var b := spot.next_building()
	if b:
		choices.append(tr("CHOICE_IMPROVE") % tr(b.name_key))
	choices.append(tr("CHOICE_CANCEL"))
	var pick := await ask("", tr("DLG_HOUSE"), choices)
	if pick == 0:
		go_to_sleep(1.0 if spot.is_built() else 0.85)
	elif b and pick == 1:
		build_panel.open_spot(spot)


func use_prop(prop: Prop) -> void:
	match prop.kind:
		&"coop":
			var eggs := Progress.count(&"coop_eggs")
			if eggs > 0:
				Inventory.add(&"egg", eggs)
				Progress.counters[&"coop_eggs"] = 0
				gained(&"egg", eggs)
				sfx(&"cluck")
			elif Progress.count(&"coop_fed_day") == GameClock.day:
				toast(tr("MSG_CHICKENS_FULL"))
			else:
				Progress.counters[&"coop_fed_day"] = GameClock.day
				Progress.set_flag(&"chickens_fed_once")
				Story.check()
				toast(tr("MSG_FED_CHICKENS"))
				sfx(&"cluck")
		&"water_jar":
			if Progress.has_flag(&"water_jar_filled"):
				toast(tr("MSG_JAR_FULL"))
			elif Inventory.water > 0:
				Inventory.water = 0
				Inventory.changed.emit()
				Progress.set_flag(&"water_jar_filled")
				toast(tr("MSG_JAR_FILLED"))
				sfx(&"water")
			else:
				toast(tr("MSG_JAR_NEEDS_WATER"))
		&"tax_table":
			if Story.is_tax_day():
				talk(&"mekhum")
			else:
				say("", "DLG_TAX_TABLE")


# --- sleep, night, fainting ---------------------------------------------------------

func go_to_sleep(energy_ratio: float) -> void:
	push_modal()
	var t := create_tween()
	t.tween_property(_fade, "color:a", 1.0, 0.5)
	await t.finished
	GameClock.sleep(energy_ratio)
	await get_tree().create_timer(0.4).timeout
	t = create_tween()
	t.tween_property(_fade, "color:a", 0.0, 0.5)
	pop_modal()


func ask_night_choice() -> void:
	if is_busy():
		return
	var pick := await ask("", tr("DLG_NIGHT_CHOICE"), [tr("CHOICE_KEEP_WATCH"), tr("CHOICE_SLEEP"), tr("CHOICE_LATER")])
	match pick:
		0: world.pests.start_watch()
		1: go_to_sleep(1.0 if world.spots[&"house"].is_built() else 0.85)


func _on_day_started(day: int) -> void:
	world.player.position = world.home_position()
	world.player.reset_physics_interpolation()
	if Progress.count(&"coop_fed_day") == day - 1:
		Progress.counters[&"coop_eggs"] = 2
	_collecting_night = false
	_show_morning.call_deferred(_night_log.duplicate())
	_night_log.clear()
	sfx.call_deferred(&"rooster", -6.0)


func _day_counters() -> Dictionary:
	return {"coins": Progress.count(&"coins_earned"), "harvest": Progress.count(&"harvested_total"),
		"scared": Progress.count(&"birds_scared") + Progress.count(&"boars_scared")}


## The morning summary: what happened yesterday and overnight, what today brings.
func _show_morning(overnight: PackedStringArray) -> void:
	var before := _yesterday
	_yesterday = _day_counters()
	if suppress_morning:
		return
	await get_tree().create_timer(1.0, true).timeout
	if _playing or card.visible or suppress_morning or not is_inside_tree():
		return
	var lines: PackedStringArray = []
	var coins: int = _yesterday.coins - before.get("coins", 0)
	var crops: int = _yesterday.harvest - before.get("harvest", 0)
	var scared: int = _yesterday.scared - before.get("scared", 0)
	if coins > 0:
		lines.append(tr("MORNING_COINS") % coins)
	if crops > 0:
		lines.append(tr("MORNING_HARVESTS") % crops)
	if scared > 0:
		lines.append(tr("MORNING_SCARED") % scared)
	lines.append_array(overnight)
	var today: PackedStringArray = [tr("MORNING_SEASON") % [Weather.season_name(), Weather.days_left_in_season()]]
	if Weather.raining():
		today.append(tr("MORNING_RAIN"))
	var ripe := 0
	for cell in FarmState.plots:
		if FarmState.is_ripe(cell):
			ripe += 1
	if ripe > 0:
		today.append(tr("MORNING_RIPE") % ripe)
	if Progress.count(&"coop_eggs") > 0:
		today.append(tr("MORNING_EGGS"))
	if Story.chapter == Story.Chapter.BUFFALO_NIGHT and not Progress.has_flag(&"tax_resolved"):
		var left := Story.tax_day - GameClock.day
		today.append(tr("MORNING_TAX_TODAY") if left == 0 else tr("MORNING_TAX") % [left, Story.tax_total()])
	morning_panel.show_summary(lines, today)


func _on_fainted(lost: Dictionary) -> void:
	var parts: PackedStringArray = []
	for id in lost:
		if lost[id] > 0:
			parts.append("%d %s" % [lost[id], tr("UI_COINS") if id == &"money" else Db.item_name(id)])
	var what := ", ".join(parts) if not parts.is_empty() else tr("UI_NOTHING")
	await card.show_card(tr("CARD_FAINT_TITLE"), tr("CARD_FAINT_TEXT") % what, "", &"night")


# --- conversations ------------------------------------------------------------------

func talk(id: StringName) -> void:
	if _playing:
		return
	var sp := "NPC_" + String(id).to_upper()
	var ch := Story.chapter
	match id:
		&"grandma":
			if ch == Story.Chapter.PROLOGUE and not Progress.has_flag(&"talked_grandma"):
				await say(sp, "DLG_GRANDMA_P1")
				await say(sp, "DLG_GRANDMA_P2")
				await say(sp, "DLG_GRANDMA_P3")
				Progress.set_flag(&"talked_grandma")
			elif _story_ready():
				var note: StringName = Story.NOTES[Progress.notes.size()]
				await say(sp, "DLG_STORY_INTRO")
				await say(sp, String(note) + "_TELL")
				Progress.unlock_note(note)
				Progress.counters[&"story_day"] = GameClock.day
				toast(tr("MSG_NOTE_UNLOCKED"))
			else:
				await say(sp, "DLG_GRANDMA_C%d" % ch)
				if Progress.notes.size() < Story.NOTES.size() and GameClock.hour() < 17:
					await say(sp, "DLG_GRANDMA_EVENING")
		&"mother":
			if ch == Story.Chapter.LONG_ROAD and not Progress.has_flag(&"mother_ch1"):
				for i in 4:
					await say(sp, "DLG_MOTHER_C1_%d" % (i + 1))
				Progress.set_flag(&"mother_ch1")
			else:
				await say(sp, "DLG_MOTHER_C%d" % ch)
			# Never leave the player stuck without seeds for a chore.
			if ch == Story.Chapter.LONG_ROAD and Progress.count(&"planted_water_spinach") < 4 and not Inventory.has(&"spinach_seed"):
				Inventory.add(&"spinach_seed", 4 - Progress.count(&"planted_water_spinach"))
				await say(sp, "DLG_MOTHER_MORE_SEEDS")
		&"father":
			await say(sp, "DLG_FATHER_C%d" % ch)
			if ch == Story.Chapter.BUFFALO_NIGHT:
				await say(sp, "DLG_FATHER_HINT_%d" % (GameClock.day % 3 + 1))
		&"trader":
			if GameClock.hour() >= 18:
				await say(sp, "DLG_TRADER_CLOSED")
			else:
				if not Progress.has_flag(&"met_trader"):
					Progress.set_flag(&"met_trader")
					await say(sp, "DLG_TRADER_HELLO")
				shop_panel.open()
		&"mekhum":
			if Story.is_tax_day():
				await _tax_conversation()
			else:
				await say(sp, "DLG_MEKHUM_IDLE")
		&"vannak":
			await _talk_vannak(sp)


func _story_ready() -> bool:
	return GameClock.hour() >= 17 and Progress.notes.size() < Story.NOTES.size() \
		and Progress.count(&"story_day") < GameClock.day


func _talk_vannak(sp: String) -> void:
	if Story.chapter == Story.Chapter.LONG_ROAD:
		await say(sp, "DLG_VANNAK_C1")
	elif Progress.has_flag(&"helped_vannak"):
		await say(sp, "DLG_VANNAK_BYE")
	elif Inventory.has(&"water_spinach", 3):
		var pick := await ask(sp, tr("DLG_VANNAK_ASK"), [tr("CHOICE_GIVE_SPINACH"), tr("CHOICE_NOT_NOW")])
		if pick == 0:
			Inventory.remove(&"water_spinach", 3)
			Progress.reputation += 1
			Progress.set_flag(&"helped_vannak")
			await say(sp, "DLG_VANNAK_THANKS")
	else:
		await say(sp, "DLG_VANNAK_ASK")
		await say(sp, "DLG_VANNAK_ASK_LATER")


func _tax_conversation() -> void:
	var sp := "NPC_MEKHUM"
	await say(sp, "DLG_MEKHUM_TAXDAY", [Story.HEAD_TAX, Story.CORVEE_DAYS, Story.CORVEE_FEE])
	var total := Story.tax_total()
	var opts: Array[StringName] = []
	var labels := []
	if Inventory.money >= total:
		opts.append(&"coins")
		labels.append(tr("CHOICE_TAX_COINS") % total)
	if Inventory.money >= Story.HEAD_TAX:
		opts.append(&"corvee")
		labels.append(tr("CHOICE_TAX_CORVEE") % [Story.HEAD_TAX, Story.CORVEE_DAYS])
	if Inventory.money < total:
		opts.append(&"borrow")
		labels.append(tr("CHOICE_TAX_BORROW") % (total - Inventory.money))
	opts.append(&"cannot")
	labels.append(tr("CHOICE_TAX_CANNOT"))
	opts.append(&"later")
	labels.append(tr("CHOICE_LATER"))
	var pick := await ask(sp, tr("DLG_MEKHUM_TAX_ASK") % Inventory.money, labels)
	var choice := opts[pick]
	if choice == &"later":
		return
	Story.pay_tax(choice)
	match choice:
		&"coins":
			await say(sp, "DLG_MEKHUM_PAID")
		&"corvee":
			await say(sp, "DLG_MEKHUM_CORVEE")
			await card.show_card(tr("CARD_CORVEE_TITLE"), tr("CARD_CORVEE_TEXT"), "", &"road")
			suppress_morning = true
			for i in Story.CORVEE_DAYS:
				GameClock.sleep(0.8)
			suppress_morning = false
			Survival.hunger = maxf(Survival.hunger, 50.0)
		&"borrow":
			await say("NPC_TRADER", "DLG_TRADER_LEND")
			await say(sp, "DLG_MEKHUM_PAID")
		&"cannot":
			await say(sp, "DLG_MEKHUM_CANNOT")
	queue_event(&"ending")


# --- story events -------------------------------------------------------------------

func queue_event(id: StringName) -> void:
	_events.append(id)
	if not _playing:
		_pump.call_deferred()


func _pump() -> void:
	if _playing:
		return
	_playing = true
	while not _events.is_empty():
		var id: StringName = _events.pop_front()
		await _play_event(id)
	_playing = false
	Story.check()


func _play_event(id: StringName) -> void:
	match id:
		&"intro":
			await card.show_card(tr("CARD_PROLOGUE_TITLE"), tr("CARD_PROLOGUE_TEXT"), "1922", &"dawn")
			await say("NPC_GRANDMA", "DLG_INTRO_1")
			await say("NPC_GRANDMA", "DLG_INTRO_2")
		&"mekhum_visit":
			_mekhum_here(true)
			await say("NPC_MEKHUM", "DLG_MEKHUM_VISIT_1")
			await say("NPC_MEKHUM", "DLG_MEKHUM_VISIT_2")
			await say("NPC_GRANDMA", "DLG_GRANDMA_VISIT")
			await say("NPC_FATHER", "DLG_FATHER_VISIT")
			_mekhum_here(false)
			await card.show_card(tr("CARD_CH1_TITLE"), tr("CARD_CH1_TEXT"), "1922", &"road")
			Story.start_chapter(Story.Chapter.LONG_ROAD)
			_prepare_chapter1_fields()
			GameClock.sleep(1.0)
			toast(tr("MSG_TALK_TO_MOTHER"))
		&"years_pass":
			await card.show_card(tr("CARD_CH2_TITLE"), tr("CARD_CH2_TEXT"), "1927", &"night")
			GameClock.sleep(1.0)
			# Years pass: start the new chapter at the beginning of a wet season (planting time).
			while not (Weather.is_wet() and Weather.day_of_season() == 1):
				GameClock.day += 1
			Story.start_chapter(Story.Chapter.BUFFALO_NIGHT)
			await say("NPC_FATHER", "DLG_FATHER_CH2_1")
			await say("NPC_FATHER", "DLG_FATHER_CH2_2")
			_mekhum_here(true)
			await say("NPC_MEKHUM", "DLG_MEKHUM_CH2", [Story.HEAD_TAX, Story.CORVEE_DAYS, Story.CORVEE_FEE, Story.tax_day])
			await say("NPC_FATHER", "DLG_FATHER_CH2_3")
			_mekhum_here(false)
		&"tax_reminder":
			_mekhum_here(true)
			await say("NPC_MEKHUM", "DLG_MEKHUM_REMIND", [Story.tax_day, Story.tax_total()])
			_mekhum_here(false)
		&"tax_missed":
			_mekhum_here(true)
			await say("NPC_MEKHUM", "DLG_MEKHUM_MISSED")
			Story.pay_tax(&"cannot")
			_mekhum_here(false)
			await _play_event(&"ending")
		&"ending":
			var how := "END_COINS"
			for o in ["corvee", "borrow", "cannot"]:
				if Progress.has_flag(StringName("tax_" + o)):
					how = "END_" + o.to_upper()
			await card.show_card(tr("CARD_END_TITLE"), tr(how) + "\n\n" + tr("END_COMMON"), "1927", &"end")
			Story.finish_demo()
			SaveManager.save()


func _mekhum_here(on: bool) -> void:
	Progress.set_flag(&"mekhum_here", on)
	world.refresh_cast()


## Father planted part of the paddy before leaving (birds come for it), and
## Mother turned the garden beds, since a child cannot use the hoe yet.
func _prepare_chapter1_fields() -> void:
	for y in range(22, 25):
		for x in range(4, 12):
			FarmState.force_plant(Vector2i(x, y), &"rice", 3)
	for cell in FarmState.soil:
		if FarmState.soil[cell] == FarmState.Soil.GARDEN:
			FarmState.till(cell)


# --- hints ------------------------------------------------------------------------------

## Where the guiding arrow points: the target of the first unfinished objective.
func hint_target() -> Vector2:
	if is_busy() or world == null:
		return Vector2.INF
	for o in Story.objectives():
		if o.done:
			continue
		var p := _objective_target(o.get("id", ""))
		if p != Vector2.INF:
			return p
	return Vector2.INF


func _objective_target(id: String) -> Vector2:
	var bucket_empty := Inventory.water == 0
	match id:
		"OBJ_TALK_GRANDMA": return world.npcs[&"grandma"].global_position
		"OBJ_FEED_CHICKENS": return _prop_pos(&"coop")
		"OBJ_FETCH_WATER": return _pond() if bucket_empty else _prop_pos(&"water_jar")
		"OBJ_BUILD_FIRE":
			if Inventory.count(&"wood") < 3:
				return _nearest_node(&"branch")
			if Inventory.count(&"stone") < 2:
				return _nearest_node(&"stone")
			return world.spots[&"campfire"].global_position
		"OBJ_PLANT_SPINACH": return MapData.cell_center(Vector2i(17, 13))
		"OBJ_WATER_GARDEN": return _pond() if bucket_empty else MapData.cell_center(Vector2i(17, 13))
		"OBJ_SCARE_BIRDS":
			var birds := get_tree().get_nodes_in_group(&"birds")
			return birds[0].global_position if not birds.is_empty() else Vector2.INF
		"OBJ_RAT_TRAP": return world.spots[&"granary"].global_position if Inventory.has(&"rat_trap") else Vector2.INF
		"OBJ_HARVEST_SPINACH":
			for cell in FarmState.plots:
				if FarmState.is_ripe(cell):
					return MapData.cell_center(cell)
			return Vector2.INF
		"OBJ_SELL_MARKET": return world.npcs[&"trader"].global_position
		"OBJ_REPAIR_HOUSE": return world.spots[&"house"].global_position
		"OBJ_EXPLORE_JUNGLE": return Vector2(41 * MapData.TILE, 19 * MapData.TILE)
		"OBJ_GROW_RICE": return MapData.cell_center(Vector2i(10, 25))
		"OBJ_PROTECT_CROPS": return world.spots[&"field_hut"].global_position
		"OBJ_HELP_VANNAK": return world.npcs[&"vannak"].global_position if Inventory.has(&"water_spinach", 3) else Vector2.INF
		"OBJ_PAY_TAX": return world.npcs[&"mekhum"].global_position if Story.is_tax_day() else Vector2.INF
	return Vector2.INF


func _prop_pos(kind: StringName) -> Vector2:
	for n in world.entities.get_children():
		if n is Prop and n.kind == kind:
			return n.global_position
	return Vector2.INF


func _pond() -> Vector2:
	return MapData.cell_bottom(24, 8)


func _nearest_node(kind: StringName) -> Vector2:
	var best := Vector2.INF
	var p := world.player.global_position
	for n in world.entities.get_children():
		if n is ResourceNode and n.kind == kind and not n.is_depleted() and n.global_position.distance_to(p) < best.distance_to(p):
			best = n.global_position
	return best


func open_bug_report() -> void:
	bug_report_panel.open()


func quit_to_title() -> void:
	SaveManager.save()
	SaveManager.in_game = false
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/title.tscn")
