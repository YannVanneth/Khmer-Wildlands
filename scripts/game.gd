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
const GiftPanel := preload("res://scripts/ui/gift_panel.gd")
const RequestsPanel := preload("res://scripts/ui/requests_panel.gd")
const UnlockPanel := preload("res://scripts/ui/unlock_panel.gd")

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
var gift_panel: Modal
var requests_panel: Modal
var unlock_panel: Modal
var _audio: Array[AudioStreamPlayer] = []
var _audio_next := 0
var _sfx: Dictionary[StringName, AudioStream] = {}
var _night_log: PackedStringArray = []     # overnight messages, shown in the morning summary
var _yesterday: Dictionary = {}            # counters at the start of the day
var suppress_morning := false
var _talked_today: Dictionary[StringName, int] = {}   # villager -> day they last gave their own line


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
	gift_panel = GiftPanel.new()
	requests_panel = RequestsPanel.new()
	unlock_panel = UnlockPanel.new()
	for c in [hud, touch, inventory_panel, craft_panel, shop_panel, storage_panel, build_panel, pause_menu,
			morning_panel, bug_report_panel, gift_panel, requests_panel, unlock_panel, dialogue, _fade, card]:
		root.add_child(c)
	for i in 4:   # a few voices so quick sounds don't cut each other off
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(p)
		_audio.append(p)
	Story.event_requested.connect(queue_event)
	Inventory.changed.connect(_tips)
	Story.message.connect(_on_story_message)
	_yesterday = _day_counters()
	Survival.fainted.connect(_on_fainted)
	GameClock.day_started.connect(_on_day_started)
	Weather.rain_changed.connect(_on_rain_changed)
	GameClock.hour_changed.connect(_on_hour)
	Store.message.connect(_on_store_message)
	Store.reward_earned.connect(_on_reward_earned)
	Store.changed.connect(_on_store_changed)
	SaveManager.in_game = true
	Music.refresh()
	get_tree().paused = false
	if SaveManager.fresh:
		SaveManager.fresh = false
		queue_event(&"intro")
	if Progress.has_flag(&"arrive_pending"):
		queue_event(&"arrive_province")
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

## Photo mode: hides the interface for a moment and saves the view as a picture (in the
## Pictures folder when the system has one, otherwise in the game's own folder).
func take_photo() -> void:
	var ui: Array[CanvasItem] = [hud, touch]
	var shown: Array[bool] = []
	for c in ui:
		shown.append(c.visible)
		c.visible = false
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	for i in ui.size():
		ui[i].visible = shown[i]
	if img == null or img.is_empty():
		return
	if Store.supporter() and Store.photo_frame:
		_frame_photo(img)
	var dir := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	dir = dir.path_join("Khmer Wildlands") if dir != "" else OS.get_user_data_dir().path_join("photos")
	var path := dir.path_join("photo_%s.png" % Time.get_datetime_string_from_system().replace(":", "-"))
	if DirAccess.make_dir_recursive_absolute(dir) != OK or img.save_png(path) != OK:
		path = OS.get_user_data_dir().path_join("photo_%d.png" % Time.get_unix_time_from_system())
		img.save_png(path)
	sfx(&"ui")
	toast(tr("MSG_PHOTO") % path.get_base_dir())


## Supporter perk: a lacquer-and-gold border around photos, like a picture in a frame.
func _frame_photo(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var t := maxi(4, mini(w, h) / 40)
	for band: Array in [[0, t, UI.BG], [t / 3, maxi(1, t / 6), UI.GOLD], [t - maxi(1, t / 6), maxi(1, t / 6), UI.GOLD]]:
		var o: int = band[0]
		var bw: int = band[1]
		var c: Color = band[2]
		img.fill_rect(Rect2i(o, o, w - 2 * o, bw), c)
		img.fill_rect(Rect2i(o, h - o - bw, w - 2 * o, bw), c)
		img.fill_rect(Rect2i(o, o, bw, h - 2 * o), c)
		img.fill_rect(Rect2i(w - o - bw, o, bw, h - 2 * o), c)


# --- store ------------------------------------------------------------------------

func _on_store_message(key: String) -> void:
	if key != "":
		toast(tr(key))


func _on_reward_earned(reward: StringName) -> void:
	match reward:
		&"storm_help":
			sfx(&"ui")
			toast(tr("MSG_AD_STORM_HELP") % Store.DATA.storm_help_wood, &"wood")
		&"forecast":
			toast(tr("MSG_AD_FORECAST"))
		&"fishing_luck":
			toast(tr("MSG_AD_FISHING_LUCK"), &"fishing_rod")


## Bought from the menu while Chapter 2 was waiting: the story goes on.
func _on_store_changed() -> void:
	if Store.owns(Store.FULL_STORY):
		Story.retry_postponed()


## At dusk, a reminder for a player with nothing to light the way.
func _on_hour(h: int) -> void:
	if h == 18 and not Inventory.has(&"torch") and not Inventory.has(&"kerosene_lantern"):
		toast(tr("MSG_NEED_TORCH"), &"torch")


## A shower begins (rain that falls all day needs no news).
func _on_rain_changed() -> void:
	if Weather.raining() and Weather.rain_kind() != "all" and not GameClock.in_transition:
		toast(tr("MSG_STORM_STARTS") if Weather.stormy() else tr("MSG_RAIN_STARTS"))


## One-time tips the first time Dara holds something new.
func _tips() -> void:
	if Inventory.equipped in Fishing.RODS and not Progress.has_flag(&"tip_fishing"):
		Progress.set_flag(&"tip_fishing")
		toast(tr("MSG_TIP_FISHING"), &"fishing_rod")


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
	if GameClock.in_transition:   # overnight news goes into the morning summary
		_night_log.append(text)
	else:
		toast(text)


func say(speaker: String, key: String, args: Array = []) -> void:
	dialogue.happy = (key.begins_with("GIFT") and key.get_slice("_", 1) in ["LOVE", "LIKE"]) or key.ends_with("_FRIEND") \
		or (key.begins_with("HEART_") and key.ends_with("_3")) or key in ["DLG_AMBOK"]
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
	if world.fishing.active():
		world.fishing.press()
		return
	if world.festival.race.active():
		world.festival.race.press()
		return
	if world.chol_chhoung.active():
		world.chol_chhoung.press()
		return
	var obj := p.closest_interactable()
	if obj:
		obj.interact(p)
		return
	if Inventory.equipped == &"clapper":
		_clap()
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
		if world.tile_at(cell) == MapData.T.WATER and Inventory.water < Inventory.bucket_capacity():
			return &"refill"
		if Inventory.water > 0 and FarmState.needs_water(cell):
			return &"water"
	elif eq in [&"hoe", &"iron_hoe"] and FarmState.can_till(cell):
		return &"till"
	elif eq in Fishing.RODS and world.water_kind(cell) != &"":
		return &"fish"
	elif eq == &"fish_trap" and world.water_kind(cell) in [&"pond", &"river", &"lake"] and _can_set_trap(cell):
		return &"set_trap"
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
		&"fish": return tr("PROMPT_FISH")
		&"set_trap": return tr("PROMPT_SET_TRAP")
	return ""


func tile_error(cell: Vector2i) -> String:
	var eq := Inventory.equipped
	var item := Db.item(eq) if eq != &"" else null
	var farm := FarmState.soil_at(cell) != FarmState.Soil.NONE
	if world.tile_at(cell) == MapData.T.WATER:
		return "MSG_BUCKET_FULL" if eq == &"bucket" else ("" if eq in Fishing.RODS else "MSG_HOLD_BUCKET")
	if item and item.kind == ItemData.Kind.SEED and farm:
		return FarmState.plant_error(cell, eq)
	if eq == &"bucket" and Inventory.water == 0 and FarmState.needs_water(cell):
		return "MSG_BUCKET_EMPTY"
	if farm and eq == &"":
		return "MSG_HOLD_TOOL"
	return ""


func _do_tile_action(act: StringName, cell: Vector2i) -> void:
	if act == &"fish":
		world.fishing.start()
		return
	if act == &"set_trap":
		_set_trap(cell)
		return
	world.player.act({&"till": &"swing", &"water": &"pour", &"refill": &"pour"}.get(act, &"pick"))
	match act:
		&"harvest":
			if Inventory.equipped == &"sickle":   # the sickle cuts the plants on either side too
				for side in _row_sides(cell):
					if FarmState.is_ripe(side):
						_harvest_one(side)
			var c := FarmState.harvest(cell)
			Survival.spend_energy(1.0)
			Progress.add_count(StringName("harvested_" + String(c.id)))
			Progress.add_count(&"harvested_total")
			gained(c.harvest_item, c.harvest_amount)
			sfx(&"harvest")
			Fx.harvest(world.entities, _cell_ground(cell), c.ripe_color)
		&"refill":
			Inventory.water = Inventory.bucket_capacity()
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
			if Inventory.equipped == &"iron_hoe":   # the iron blade turns the beds on either side too
				var side := Vector2i(1, 0) if absf(world.player.facing.y) >= absf(world.player.facing.x) else Vector2i(0, 1)
				for c in [cell + side, cell - side]:
					if FarmState.can_till(c):
						FarmState.till(c)
						Fx.soil(world.entities, _cell_ground(c))
			Survival.spend_energy(2.0)
			sfx(&"chop", -3.0)
			Fx.soil(world.entities, _cell_ground(cell))
		&"plant":
			var crop := Db.item(Inventory.equipped).plants_crop
			FarmState.plant(cell, Inventory.equipped)
			if Db.crop(crop).needs_paddy:   # rice seedlings go in a row, as they are transplanted
				for side in _row_sides(cell):
					if FarmState.plant_error(side, Inventory.equipped) == "":
						FarmState.plant(side, Inventory.equipped)
						Progress.add_count(StringName("planted_" + String(crop)))
			Survival.spend_energy(0.5)
			Progress.add_count(StringName("planted_" + String(crop)))
			sfx(&"pick")
			Fx.soil(world.entities, _cell_ground(cell))


## The cells left and right of `cell` across Dara's facing (a row worked in one go).
func _row_sides(cell: Vector2i) -> Array[Vector2i]:
	var f := world.player.facing
	var side := Vector2i(1, 0) if absf(f.y) >= absf(f.x) else Vector2i(0, 1)
	return [cell - side, cell + side]


func _harvest_one(cell: Vector2i) -> void:
	var c := FarmState.harvest(cell)
	if c:
		Progress.add_count(StringName("harvested_" + String(c.id)))
		Progress.add_count(&"harvested_total")
		Inventory.changed.emit()
		Fx.harvest(world.entities, _cell_ground(cell), c.ripe_color)


# --- the yard -----------------------------------------------------------------------

## Setting out a decoration on a yard spot, or taking one back in.
func _decorate(prop: Prop) -> void:
	var d := prop.decoration()
	if d != &"":
		var pick := await ask("", tr("DLG_YARD_SET") % Db.item_name(d), [tr("CHOICE_KEEP_IT"), tr("CHOICE_TAKE_IN")])
		if pick == 1:
			Progress.yard.erase(prop.index)
			Inventory.add(d)
			prop.queue_redraw()
		return
	var owned := Prop.owned_decorations()
	if owned.is_empty():
		return
	var labels := []
	for id in owned:
		labels.append(Db.item_name(id))
	labels.append(tr("CHOICE_NOT_NOW"))
	var pick := await ask("", tr("DLG_YARD_CHOOSE"), labels)
	if pick >= owned.size() or not Inventory.remove(owned[pick]):
		return
	Progress.yard[prop.index] = owned[pick]
	Progress.changed.emit()
	sfx(&"build")
	Fx.build(world.entities, prop.global_position)
	prop.queue_redraw()
	if Progress.yard.size() == world.L.YARD.size():
		toast(tr("MSG_YARD_DONE"))


# --- fish traps ---------------------------------------------------------------------

const MAX_TRAPS := 3


func _can_set_trap(cell: Vector2i) -> bool:
	if Progress.traps.size() >= MAX_TRAPS:
		return false
	return not Progress.traps.any(func(t: Dictionary) -> bool: return t.x == cell.x and t.y == cell.y)


func _set_trap(cell: Vector2i) -> void:
	if not Inventory.remove(&"fish_trap"):
		return
	Progress.traps.append({"x": cell.x, "y": cell.y, "day": GameClock.day})
	world.add_trap(cell)
	world.player.act(&"pick")
	sfx(&"water", -6.0)
	Fx.splash(world.entities, _cell_ground(cell))
	toast(tr("MSG_TRAP_IN_WATER") % [Progress.traps.size(), MAX_TRAPS])


## Palm-sugar tapping: bamboo tubes hung under a sugar palm's crown fill with sap overnight;
## climb up the ladder in the morning to empty them. The sap runs best in the dry season.
const SAP_DRY := 2
const SAP_WET := 1


func _tap_palm(prop: Prop) -> void:
	if Story.is_child():
		toast(tr("MSG_TOO_YOUNG_CLIMB"))
		return
	if prop.sap_day() == 0:
		if not Inventory.remove(&"bamboo"):
			toast(tr("MSG_TAP_NEEDS_BAMBOO"))
			return
		Progress.counters[prop.sap_key()] = GameClock.day
		world.player.act(&"pick")
		sfx(&"build", -8.0)
		toast(tr("MSG_TUBES_HUNG"))
		prop.queue_redraw()
		return
	if not prop.sap_ready():
		toast(tr("MSG_SAP_TOMORROW"))
		return
	var n := SAP_WET if Weather.is_wet() else SAP_DRY
	Survival.spend_energy(2.0)
	Progress.counters[prop.sap_key()] = GameClock.day
	Inventory.add(&"palm_sap", n)
	Progress.add_count(&"gathered_palm_sap", n)
	gained(&"palm_sap", n)
	world.player.act(&"pick")
	sfx(&"water", -8.0)
	prop.queue_redraw()
	if not Progress.has_flag(&"tip_palm_sugar"):
		Progress.set_flag(&"tip_palm_sugar")
		toast(tr("MSG_SAP_TIP"))


## Boiling all the palm sap Dara carries down into palm sugar at the sugar stove.
func _boil_sap() -> void:
	var n := Inventory.count(&"palm_sap") / 3
	if n == 0:
		toast(tr("MSG_STOVE_NEEDS_SAP"))
		return
	Inventory.remove(&"palm_sap", n * 3)
	Inventory.add(&"palm_sugar", n)
	Progress.add_count(&"made_palm_sugar", n)
	Progress.counters[&"sugar_boiled_day"] = GameClock.day
	Survival.spend_energy(1.0)
	sfx(&"build", -10.0)
	gained(&"palm_sugar", n)


## Emptying a fish trap left overnight; an empty one can be taken back up.
func _use_trap(prop: Prop) -> void:
	var t := prop.trap()
	if t.is_empty():
		return
	if prop.trap_ready():
		var water := world.water_kind(Vector2i(t.x, t.y))
		var caught: Dictionary = {}
		for i in randi_range(1, 3):
			var f := Fishing.pick(water)
			if f and not f.legendary:
				caught[f.id] = caught.get(f.id, 0) + 1
		var parts: PackedStringArray = []
		for id in caught:
			Inventory.add(id, caught[id])
			Progress.add_count(StringName("fish_" + String(id)), caught[id])
			parts.append("%d %s" % [caught[id], Db.item_name(id)])
		t.day = GameClock.day
		prop.queue_redraw()
		sfx(&"water", -4.0)
		Fx.splash(world.entities, prop.global_position)
		toast(tr("MSG_TRAP_CATCH") % ", ".join(parts) if not parts.is_empty() else tr("MSG_TRAP_EMPTY"))
		return
	var pick := await ask("", tr("DLG_TRAP_SET"), [tr("CHOICE_LEAVE_TRAP"), tr("CHOICE_TAKE_TRAP")])
	if pick == 1:
		Progress.traps.erase(t)
		Inventory.add(&"fish_trap")
		prop.queue_free()


## The bamboo clapper: a loud clack that scares every bird and boar nearby.
const CLAP_RADIUS := 80.0


func _clap() -> void:
	Survival.spend_energy(0.5)
	sfx(&"scare")
	Fx.burst(world.entities, world.player.global_position + Vector2(0, -16), [Color("cfe28a"), Color("f7f1e3")], 8, 50.0, 10.0, 0.4)
	var scared := 0
	for n in get_tree().get_nodes_in_group(&"birds") + get_tree().get_nodes_in_group(&"monkeys") + world.pests._boars:
		if is_instance_valid(n) and n.global_position.distance_to(world.player.global_position) < CLAP_RADIUS:
			n.scare()
			scared += 1
	toast(tr("MSG_CLAP") if scared > 0 else tr("MSG_CLAP_NOTHING"))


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
	if world.fishing.active():
		return world.fishing.prompt()
	if world.festival.race.active():
		return tr("PROMPT_RACE")
	if world.chol_chhoung.active():
		return tr("PROMPT_CHHOUNG") % [world.chol_chhoung.caught, world.chol_chhoung.throws]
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
	var it := Db.item(id)
	if it and Survival.hunger >= 97.0 and it.food_health <= 0.0 and it.buff == &"" and Survival.energy >= Survival.max_energy - 1.0:
		toast(tr("MSG_NOT_HUNGRY"))
		return
	if Survival.eat(id):
		toast(tr("MSG_ATE") % Db.item_name(id))
		sfx(&"eat")
		if it and it.buff != &"":
			toast(tr("MSG_BUFF_%s" % String(it.buff).to_upper()) % (it.buff_minutes / 60), id)


## The Eat button: picks the most filling food (herbs only when hurt).
func eat_best_food() -> void:
	if Survival.hunger >= 97.0 and Survival.health >= 70.0 and Survival.energy >= Survival.max_energy - 1.0:
		toast(tr("MSG_NOT_HUNGRY"))
		return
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
		if r.result == &"carrying_pole":
			toast(tr("MSG_CARRYING_POLE") % Inventory.POLE_CAPACITY)


## Better tools from the peddler replace the old ones (the hoe, the bamboo rod).
const UPGRADES := {&"iron_hoe": &"hoe", &"fine_rod": &"fishing_rod"}


func buy(id: StringName) -> void:
	if Trading.buy(id):
		sfx(&"coin")
		if UPGRADES.has(id):
			Inventory.remove(UPGRADES[id])
			Inventory.equip(id)
		if id in [&"iron_hoe", &"fine_rod", &"kerosene_lantern"]:
			toast(tr("MSG_BOUGHT_%s" % String(id).to_upper()), id)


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
	var opts: Array[StringName] = [&"sleep"]
	var labels := [tr("CHOICE_SLEEP_HOUSE")]
	if world.pests.threat_power() > 0 and not world.pests.watching and GameClock.minutes >= 19 * 60:
		opts.append(&"watch")
		labels.append(tr("CHOICE_KEEP_WATCH"))
	var b := spot.next_building()
	if b:
		opts.append(&"build")
		labels.append(tr("CHOICE_IMPROVE") % tr(b.name_key))
	opts.append(&"cancel")
	labels.append(tr("CHOICE_CANCEL"))
	var pick := await ask("", tr("DLG_HOUSE"), labels)
	match opts[pick]:
		&"sleep":
			if GameClock.minutes < 18 * 60 and Survival.energy > Survival.max_energy * 0.3:
				toast(tr("MSG_NOT_SLEEPY"))   # only a real night's sleep (or real exhaustion) passes the day
			else:
				go_to_sleep(1.0 if spot.is_built() else 0.85)
		&"watch": world.pests.start_watch()
		&"build": build_panel.open_spot(spot)


func use_prop(prop: Prop) -> void:
	match prop.kind:
		&"sugar_palm":
			_tap_palm(prop)
		&"sugar_stove":
			_boil_sap()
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
		&"stele_ekphnom":
			await say("", "DLG_STELE_EKPHNOM")
			if Progress.unlock_note(&"NOTE_EKPHNOM"):
				toast(tr("MSG_NOTE_UNLOCKED"))
		&"stele":
			await say("", "DLG_STELE")
			if Progress.unlock_note(&"NOTE_ANGKOR"):
				toast(tr("MSG_NOTE_UNLOCKED"))
		&"land_sign":
			await _buy_field(prop.field)
		&"notice_board":
			if Village.board_open():
				requests_panel.open()
			else:
				await say("", "DLG_BOARD_CHILD")
		&"race_drum":
			await _race_drum()
		&"cart_stop":
			await _cart_ride(prop)
		&"family_buffalo":
			await _plough()
		&"fish_trap":
			await _use_trap(prop)
		&"yard_spot":
			await _decorate(prop)
		&"lost_page":
			Progress.set_flag(StringName("page_%d" % prop.index))
			Progress.unlock_note(StringName("TALE_%d" % prop.index))
			sfx(&"gift")
			Fx.build(world.entities, prop.global_position)
			prop.queue_free()
			var found := 0
			for i in range(1, Story.TALES + 1):
				if Progress.has_flag(StringName("page_%d" % i)):
					found += 1
			await say("", "DLG_PAGE_FOUND", [tr("TALE_%d_TITLE" % prop.index)])
			toast(tr("MSG_PAGES") % [found, Story.TALES])
		&"float_spot":
			await _float_lantern()
		&"sand_stupa":
			if not prop.stupa_built():
				Progress.counters[StringName("stupa_%d" % prop.index)] = GameClock.day
				Survival.spend_energy(1.0)
				world.player.act(&"pick")
				sfx(&"build")
				Fx.burst(world.entities, prop.global_position, [Color("ead5a6"), Color("f5e6c4")], 10, 30.0, 25.0, 0.5)
				prop.queue_redraw()
				var built := 0
				for i in world.L.FESTIVAL.stupas.size():
					if Progress.count(StringName("stupa_%d" % i)) == GameClock.day:
						built += 1
				if built == world.L.FESTIVAL.stupas.size():
					Progress.add_reputation(2)
					Progress.set_flag(&"stupas_done")
					toast(tr("MSG_STUPAS_DONE"))
				else:
					toast(tr("MSG_STUPA_BUILT") % [built, world.L.FESTIVAL.stupas.size()])
		&"province_sign":
			if Story.province_ready():
				var pick := await ask("", tr("DLG_PROVINCE_READY") % Story.MOVE_COST, [tr("CHOICE_MOVE_PROVINCE"), tr("CHOICE_NOT_NOW")])
				if pick == 0:
					await move_to_province()
			else:
				await say("", "DLG_PROVINCE_NOT_YET")


## The family loads the ox carts and takes the provincial road to Battambang.
## The district map is swapped for the province by reloading the game scene.
func move_to_province() -> void:
	if not Story.province_ready() or not Inventory.spend(Story.MOVE_COST):
		return
	await say("NPC_FATHER", "DLG_MOVE_1")
	await say("NPC_GRANDMA", "DLG_MOVE_2")
	await card.show_card(tr("CARD_MOVE_TITLE"), tr("CARD_MOVE_TEXT"), "1928", &"road")
	apply_move()
	SaveManager.save()
	get_tree().paused = false
	get_tree().change_scene_to_file.call_deferred("res://scenes/main.tscn")


## The state change of moving to the province (the scene reload builds the new map).
func apply_move() -> void:
	Progress.counters[&"rice_before_move"] = Progress.count(&"harvested_rice")
	Progress.counters[&"hens_loose"] = 0
	Progress.depleted.clear()
	Village.requests.clear()           # the old neighbours' requests stay behind
	Progress.traps.clear()             # so do the fish traps in the old ponds
	for i in Progress.yard:            # the yard decorations are packed onto the carts
		Inventory.add(Progress.yard[i])
	Progress.yard.clear()
	Progress.player_pos = Vector2.ZERO
	Progress.set_flag(&"moved_province")
	Progress.set_flag(&"arrive_pending")
	FarmState.reset()                  # the old fields were sold with the house plot
	GameClock.day += 3                 # three days on the road
	GameClock.minutes = 8 * 60
	Weather.refresh_today()


# --- the buffalo plough ---------------------------------------------------------------

const PLOUGH_ENERGY := 10.0
const PLOUGH_MINUTES := 60


## The buffalo pulls the plough through every bed of the family's paddies that isn't tilled.
func _plough() -> void:
	var beds: Array[Vector2i] = []
	for cell in FarmState.soil:
		if FarmState.soil[cell] == FarmState.Soil.PADDY and FarmState.can_till(cell):
			beds.append(cell)
	if Progress.count(&"plough_day") == GameClock.day:
		await say("", "DLG_BUFFALO_TIRED")
		return
	if beds.is_empty():
		await say("", "DLG_BUFFALO_NOTHING")
		return
	var pick := await ask("", tr("DLG_BUFFALO_ASK") % beds.size(), [tr("CHOICE_PLOUGH"), tr("CHOICE_NOT_NOW")])
	if pick != 0:
		return
	if Survival.energy < PLOUGH_ENERGY:
		toast(tr("MSG_TOO_TIRED"))
		return
	push_modal()
	var t := _fade.create_tween()
	t.tween_property(_fade, "color:a", 1.0, 0.4)
	await t.finished
	sfx(&"chop", -6.0)
	for cell in beds:
		FarmState.till(cell)
	Progress.counters[&"plough_day"] = GameClock.day
	Progress.add_count(&"ploughed", beds.size())
	Survival.spend_energy(PLOUGH_ENERGY)
	GameClock.minutes = mini(GameClock.minutes + PLOUGH_MINUTES, GameClock.MIDNIGHT - 1)
	await get_tree().create_timer(0.4, true).timeout
	t = _fade.create_tween()
	t.tween_property(_fade, "color:a", 0.0, 0.4)
	pop_modal()
	toast(tr("MSG_PLOUGHED") % beds.size())


# --- travel --------------------------------------------------------------------------

const CART_FARE := 2
const CART_MINUTES := 40


## An ox cart ride to another stop Dara has already found.
func _cart_ride(prop: Prop) -> void:
	if Story.is_child():
		await say("", "DLG_CART_CHILD")
		return
	var stops: Array = []
	for st in world.L.CART_STOPS:
		if st[0] != prop.field[0] and Progress.has_flag(StringName("seen_" + String(st[0]))):
			stops.append(st)
	if stops.is_empty():
		await say("", "DLG_CART_NOWHERE")
		return
	var labels := []
	for st in stops:
		labels.append(tr("AREA_" + String(st[0]).to_upper()))
	labels.append(tr("CHOICE_NOT_NOW"))
	var pick := await ask("", tr("DLG_CART_ASK") % CART_FARE, labels)
	if pick >= stops.size():
		return
	if not Inventory.spend(CART_FARE):
		toast(tr("MSG_CART_NO_MONEY") % CART_FARE)
		return
	var to: Array = stops[pick]
	push_modal()
	var t := _fade.create_tween()
	t.tween_property(_fade, "color:a", 1.0, 0.4)
	await t.finished
	GameClock.minutes = mini(GameClock.minutes + CART_MINUTES, GameClock.MIDNIGHT - 1)
	world.player.position = MapData.cell_bottom(to[1] - 1.5, to[2] + 1.2)
	world.player.reset_physics_interpolation()
	world.player.camera.reset_smoothing()
	await get_tree().create_timer(0.3, true).timeout
	t = _fade.create_tween()
	t.tween_property(_fade, "color:a", 0.0, 0.4)
	pop_modal()
	toast(tr("MSG_CART_ARRIVED") % tr("AREA_" + String(to[0]).to_upper()))


# --- festivals ------------------------------------------------------------------------

## The race drum on the shore: join the village boat as its drummer (once a festival).
func _race_drum() -> void:
	var h := GameClock.hour()
	if Progress.count(&"raced_day") == GameClock.day:
		await say("", "DLG_RACE_OVER")
	elif h < 14:
		await say("", "DLG_RACE_LATER")
	elif h >= 18:
		await say("", "DLG_RACE_OVER")
	elif Story.is_child():
		await say("", "DLG_RACE_CHILD")
	else:
		var pick := await ask("", tr("DLG_RACE_ASK"), [tr("CHOICE_RACE_YES"), tr("CHOICE_NOT_NOW")])
		if pick == 0:
			Progress.counters[&"raced_day"] = GameClock.day
			world.festival.race.start()


func finish_race(won: bool) -> void:
	if won:
		Inventory.add_money(30)
		Progress.add_count(&"coins_earned", 30)
		Progress.add_reputation(2)
		Progress.add_count(&"races_won")
		toast(tr("MSG_RACE_WON"), &"")
	else:
		Inventory.add_money(5)
		toast(tr("MSG_RACE_LOST"), &"")


## Setting a lotus lantern on the water at night, with a wish.
func _float_lantern() -> void:
	if not world.festival.lantern_night():
		await say("", "DLG_FLOAT_LATER")
	elif Progress.count(&"lantern_day") == GameClock.day:
		await say("", "DLG_FLOAT_DONE")
	elif not Inventory.has(&"pratip"):
		await say("", "DLG_FLOAT_NEED")
	else:
		Inventory.remove(&"pratip")
		Progress.counters[&"lantern_day"] = GameClock.day
		Progress.add_reputation(1)
		world.festival.float_lantern(world.player.global_position + world.player.facing.normalized() * 14.0)
		sfx(&"water", -6.0)
		await say("", "DLG_FLOAT_WISH")


func finish_chol_chhoung(id: StringName, caught: int) -> void:
	var first := Progress.count(&"chhoung_day") != GameClock.day
	Progress.counters[&"chhoung_day"] = GameClock.day
	var sp := "NPC_" + String(id).to_upper()
	if caught >= 4:
		if first:
			Inventory.add(&"num_ansom", 2)
			Village.add_friendship(id, 40)
		say(sp, "DLG_CHHOUNG_WON", [caught])
	else:
		if first:
			Inventory.add(&"num_ansom", 1)
			Village.add_friendship(id, 15)
		say(sp, "DLG_CHHOUNG_LOST", [caught])


## At New Year Dara pours scented water over an elder's hands, and is blessed.
const ELDERS: Array[StringName] = [&"grandma", &"ta_mao", &"chea", &"lim"]


func _new_year_blessing(id: StringName, sp: String) -> bool:
	if Village.festival() != &"new_year" or not id in ELDERS or Progress.count(StringName("blessed_" + String(id))) == GameClock.day:
		return false
	if Inventory.water <= 0:
		if Progress.count(&"bless_hint_day") != GameClock.day:
			Progress.counters[&"bless_hint_day"] = GameClock.day
			toast(tr("MSG_BLESS_HINT"))
		return false
	Inventory.water -= 1
	Inventory.changed.emit()
	Progress.counters[StringName("blessed_" + String(id))] = GameClock.day
	sfx(&"water", -4.0)
	var who := _npc_node(id)
	if who:
		Fx.splash(world.entities, who.global_position + Vector2(0, -8))
		Fx.hearts(world.entities, who.global_position + Vector2(0, -who.height - 4), 3)
	await say(sp, "DLG_BLESSING")
	Village.add_friendship(id, 60)
	return true


## A rice field for sale on the plain: the commune chief's notice names the price.
func _buy_field(f: Array) -> void:
	var id: StringName = f[0]
	var price: int = f[5]
	if Progress.has_flag(id):
		await say("", "DLG_FIELD_OWNED")
		return
	if Story.is_child():
		await say("", "DLG_FIELD_CHILD")
		return
	var pick := await ask("", tr("DLG_FIELD_FOR_SALE") % price, [tr("CHOICE_BUY_FIELD") % price, tr("CHOICE_NOT_NOW")])
	if pick != 0:
		return
	if not Inventory.spend(price):
		toast(tr("MSG_FIELD_NO_MONEY") % (price - Inventory.money))
		return
	Progress.set_flag(id)
	world.register_soil()
	world.farm_layer.queue_redraw()
	sfx(&"coin")
	toast(tr("MSG_FIELD_BOUGHT"))
	Story.objectives_changed.emit()


# --- sleep, night, fainting ---------------------------------------------------------

func go_to_sleep(energy_ratio: float) -> void:
	push_modal()
	# The tree is paused now, so tween the fade overlay (it always processes).
	var t := _fade.create_tween()
	t.tween_property(_fade, "color:a", 1.0, 0.5)
	await t.finished
	GameClock.sleep(energy_ratio)
	await get_tree().create_timer(0.4, true).timeout
	t = _fade.create_tween()
	t.tween_property(_fade, "color:a", 0.0, 0.5)
	pop_modal()


func ask_night_choice() -> void:
	if is_busy():
		return
	var threat: int = world.pests.threat_power()
	var signs := tr("THREAT_HIGH") if threat >= 3 else (tr("THREAT_SOME") if threat == 2 else tr("THREAT_LOW"))
	var text := tr("DLG_NIGHT_CHOICE") + "\n" + tr("NIGHT_ODDS") % [signs, world.defence_score()]
	var pick := await ask("", text, [tr("CHOICE_KEEP_WATCH"), tr("CHOICE_SLEEP"), tr("CHOICE_LATER")])
	match pick:
		0: world.pests.start_watch()
		1: go_to_sleep(1.0 if world.spots[&"house"].is_built() else 0.85)


func _on_day_started(day: int) -> void:
	world.fishing.cancel()
	world.player.position = world.home_position()
	world.player.reset_physics_interpolation()
	if Progress.count(&"coop_fed_day") == day - 1 and Progress.count(&"hens_loose") == 0:   # eggs pile up (up to 6) until collected
		Progress.counters[&"coop_eggs"] = mini(Progress.count(&"coop_eggs") + 2, 6)
	_show_morning.call_deferred(_night_log.duplicate())
	_night_log.clear()
	sfx.call_deferred(&"rooster", -6.0)


func _day_counters() -> Dictionary:
	return {"coins": Progress.count(&"coins_earned"), "harvest": Progress.count(&"harvested_total"),
		"scared": Progress.count(&"birds_scared") + Progress.count(&"boars_scared")}


func _flush_news() -> void:
	for line in _night_log:
		toast(line)
	_night_log.clear()


## The morning summary: what happened yesterday and overnight, what today brings.
func _show_morning(overnight: PackedStringArray) -> void:
	var before := _yesterday
	_yesterday = _day_counters()
	if suppress_morning:
		_night_log.append_array(overnight)   # shown after the corvée by _flush_news
		return
	await get_tree().create_timer(1.0, true).timeout
	if _playing or card.visible or suppress_morning or not is_inside_tree():
		for line in overnight:   # don't lose the news: show it as messages instead
			toast(line)
		if is_inside_tree() and Village.festival() != &"":
			queue_event(&"festival")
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
	today.append(tr("MORNING_ALMS"))
	if Moon.is_sel():
		today.append(tr("MORNING_SEL"))
	match Weather.rain_kind():
		"all": today.append(tr("MORNING_RAIN"))
		"morning": today.append(tr("MORNING_RAIN_MORNING") % ("%02d:00" % int(Weather.rain_to)))
		"later": today.append(tr("MORNING_STORM_LATER" if Weather.storm_today else "MORNING_RAIN_LATER") % ("%02d:00" % int(Weather.rain_from)))
	var ripe := 0
	for cell in FarmState.plots:
		if FarmState.is_ripe(cell):
			ripe += 1
	if ripe > 0:
		today.append(tr("MORNING_RIPE") % ripe)
	if Progress.count(&"coop_eggs") > 0:
		today.append(tr("MORNING_EGGS"))
	if Progress.traps.any(func(t: Dictionary) -> bool: return t.day < GameClock.day):
		today.append(tr("MORNING_TRAPS"))
	if Story.chapter == Story.Chapter.BUFFALO_NIGHT and not Progress.has_flag(&"tax_resolved"):
		var left := Story.tax_day - GameClock.day
		today.append(tr("MORNING_TAX_TODAY") if left == 0 else tr("MORNING_TAX") % [left, Story.tax_total()])
	if Village.festival(GameClock.day + 1) != &"":
		today.append(tr("MORNING_FESTIVAL_TOMORROW") % tr("FESTIVAL_" + String(Village.festival(GameClock.day + 1)).to_upper()))
	if not Village.requests.is_empty() and Village.board_open():
		today.append(tr("MORNING_REQUESTS") % Village.requests.size())
	if Village.peddler_day():
		today.append(tr("MORNING_PEDDLER"))
	if world.entities.get_children().any(func(n: Node) -> bool: return n is Prop and n.kind == &"sugar_palm" and n.sap_ready()):
		today.append(tr("MORNING_SAP"))
	if ResourceNode.mushrooms_up() and Progress.has_flag(&"entered_jungle"):
		today.append(tr("MORNING_MUSHROOMS"))
	var tomorrow := Weather.roll(GameClock.day + 1)   # Grandmother reads the sky
	if tomorrow[1]:
		today.append(tr("MORNING_STORM_TOMORROW"))
	elif tomorrow[0]:
		today.append(tr("MORNING_RAIN_TOMORROW"))
	morning_panel.show_summary(lines, today)
	if Village.festival() != &"":   # after the summary: today's festival
		await morning_panel.closed
		queue_event(&"festival")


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
	if Db.villagers.has(id):
		Village.chat(id)
	var sp := "NPC_" + String(id).to_upper()
	if await _new_year_blessing(id, sp):
		return
	if id == &"grandma" and Village.festival() == &"water_festival" and GameClock.hour() >= 19 \
			and Progress.count(&"ambok_day") != GameClock.day:   # ak ambok under the full moon
		Progress.counters[&"ambok_day"] = GameClock.day
		await say(sp, "DLG_AMBOK")
		Inventory.add(&"ambok", 3)
		gained(&"ambok", 3)
		return
	if id in [&"pich", &"bora", &"samnang"] and Village.festival() == &"new_year" and not Story.is_child() \
			and GameClock.hour() >= 9 and GameClock.hour() < 18:
		var pick := await ask(sp, tr("DLG_CHHOUNG_ASK"), [tr("CHOICE_CHHOUNG_YES"), tr("CHOICE_NOT_NOW")])
		if pick == 0:
			world.chol_chhoung.start(_npc_node(id))
		return
	var ch := Story.chapter
	match id:
		&"grandma":
			if ch == Story.Chapter.PROLOGUE and not Progress.has_flag(&"talked_grandma"):
				await say(sp, "DLG_GRANDMA_P1")
				await say(sp, "DLG_GRANDMA_P2")
				await say(sp, "DLG_GRANDMA_P3")
				Progress.set_flag(&"talked_grandma")
			elif _story_ready():
				var note: StringName = Story.next_story()
				await say(sp, "DLG_STORY_INTRO")
				await say(sp, String(note) + "_TELL")
				Progress.unlock_note(note)
				Progress.counters[&"story_day"] = GameClock.day
				toast(tr("MSG_NOTE_UNLOCKED"))
			else:
				await say(sp, "DLG_GRANDMA_C%d" % ch)
				if Story.next_story() != &"" and GameClock.hour() < 17:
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
			if GameClock.minutes < 6 * 60 or GameClock.minutes >= 18 * 60:   # also closed after midnight
				await say(sp, "DLG_TRADER_CLOSED")
			else:
				if not Progress.has_flag(&"met_trader"):
					Progress.set_flag(&"met_trader")
					await say(sp, "DLG_TRADER_HELLO")
				Trading.market = &"village"
				shop_panel.open()
		&"mealea":
			await _trader_hello(id, sp, "DLG_MEALEA_HELLO")
			Trading.market = &"lake"
			shop_panel.open()
		&"sophea":
			await _trader_hello(id, sp, "DLG_SOPHEA_HELLO")
			Trading.market = &"village"
			shop_panel.open()
		&"lim":
			await _trader_hello(id, sp, "DLG_LIM_HELLO")
			Trading.market = &"mill"
			shop_panel.open()
		&"heng":
			if _talked_today.get(id, -1) != GameClock.day:
				_talked_today[id] = GameClock.day
				await say(sp, "DLG_HENG_HELLO")
			Trading.market = &"peddler"
			shop_panel.open()
		&"mekhum":
			if Story.is_tax_day():
				await _tax_conversation()
			else:
				await say(sp, "DLG_MEKHUM_IDLE")
		&"vannak":
			await _talk_vannak(sp)
		_:
			await _talk_villager(id, sp)


## A stall-keeper's greeting, once a day (or a friend's story instead, see _heart_event).
func _trader_hello(id: StringName, sp: String, hello: String) -> void:
	if _talked_today.get(id, -1) == GameClock.day or await _heart_event(id, sp):
		return
	_talked_today[id] = GameClock.day
	await say(sp, _friend_line(id, hello))


## Villagers: their own line once a day (different for little Dara and for the
## youth), then a bit of small talk.
func _talk_villager(id: StringName, sp: String) -> void:
	if _talked_today.get(id, -1) != GameClock.day and await _heart_event(id, sp):
		return
	var key := "DLG_V_SMALLTALK_%d" % (posmod(hash(String(id)) + GameClock.day, 5) + 1)
	if _talked_today.get(id, -1) != GameClock.day:
		_talked_today[id] = GameClock.day
		key = _friend_line(id, "DLG_V_%s_%s" % [String(id).to_upper(), "CHILD" if Story.is_child() else "YOUTH"])
	if Village.can_gift(id) and not Village.giftable_items().is_empty():
		var pick := await ask(sp, tr(key), [tr("CHOICE_GIVE_GIFT"), tr("CHOICE_GOODBYE")])
		if pick == 0:
			var item: StringName = await gift_panel.choose(id)
			if item != &"":
				await give_gift(id, item)
	else:
		await say(sp, key)


## A friend's story (see Village.HEART_EVENTS): plays it and hands over the keepsake.
func _heart_event(id: StringName, sp: String) -> bool:
	var e := Village.heart_event(id)
	if e.is_empty() or Story.is_child():
		return false
	_talked_today[id] = GameClock.day
	Progress.set_flag(StringName("heart_%s_%d" % [id, e[0]]))
	var who := _npc_node(id)
	if who:
		who.facing = (world.player.global_position - who.global_position).normalized()
		Fx.hearts(world.entities, who.global_position + Vector2(0, -who.height - 4), 3)
	for i in Village.HEART_LINES:
		await say(sp, "HEART_%s_%d_%d" % [String(id).to_upper(), e[0], i + 1])
	if e[1] == &"reputation":
		Progress.add_reputation(e[2])
		toast(tr("MSG_HEART_MERIT"))
	else:
		Inventory.add(e[1], e[2])
		gained(e[1], e[2])
	sfx(&"gift")
	toast(tr("MSG_HEART_STORY") % tr(sp))
	return true


## A good friend (three hearts) sometimes shares something personal instead of the usual line.
func _friend_line(id: StringName, usual: String) -> String:
	if Village.hearts(id) >= Village.PRESENT_HEARTS and GameClock.day % 2 == 0:
		return "DLG_V_%s_FRIEND" % String(id).to_upper()
	return usual


## Hands a gift to a neighbour and plays their reaction (hearts rise if they like it).
func give_gift(id: StringName, item: StringName) -> void:
	var r := Village.give(id, item)
	if r == &"":
		return
	var who := _npc_node(id)
	if who:
		who.facing = (world.player.global_position - who.global_position).normalized()
		if r in [&"love", &"like"]:
			Fx.hearts(world.entities, who.global_position + Vector2(0, -who.height - 4), 4 if r == &"love" else 2)
	sfx(&"gift" if r != &"dislike" else &"ui")
	await say("NPC_" + String(id).to_upper(), "GIFT_%s_%d" % [String(r).to_upper(), randi_range(1, 2)])


func deliver_request(i: int) -> void:
	var r: Dictionary = Village.requests[i] if i < Village.requests.size() else {}
	if r.is_empty() or not Village.deliver(i):
		return
	sfx(&"quest")
	toast(tr("MSG_REQUEST_DONE") % [tr("NPC_" + String(r.who).to_upper()), r.reward], &"")


func _npc_node(id: StringName) -> Npc:
	if world.npcs.has(id):
		return world.npcs[id]
	for v in world.villagers:
		if v.npc_id == id:
			return v
	return null


func _story_ready() -> bool:
	return GameClock.hour() >= 17 and Story.next_story() != &"" \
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
			Progress.add_reputation(1)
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
	# Talk first, then settle: settling marks the tax resolved, and Story then
	# requests the ending (also replayed after a reload if the app closes here).
	match choice:
		&"coins":
			await say(sp, "DLG_MEKHUM_PAID")
			Story.pay_tax(choice)
		&"corvee":
			await say(sp, "DLG_MEKHUM_CORVEE")
			await card.show_card(tr("CARD_CORVEE_TITLE"), tr("CARD_CORVEE_TEXT"), "", &"road")
			Story.pay_tax(choice)
			suppress_morning = true
			for i in Story.CORVEE_DAYS:
				GameClock.sleep(0.8)
			set_deferred("suppress_morning", false)   # after the queued morning summaries
			_flush_news.call_deferred()
			Survival.hunger = maxf(Survival.hunger, 50.0)
		&"borrow":
			await say("NPC_TRADER", "DLG_TRADER_LEND")
			await say(sp, "DLG_MEKHUM_PAID")
			Story.pay_tax(choice)
		&"cannot":
			await say(sp, "DLG_MEKHUM_CANNOT")
			Story.pay_tax(choice)


# --- story events -------------------------------------------------------------------

func queue_event(id: StringName) -> void:
	_events.append(id)
	if not _playing:
		_pump.call_deferred()


func _pump() -> void:
	if _playing:
		return
	_playing = true
	while _modal > 0 and is_inside_tree():   # let the player close the shop / granary first
		await get_tree().process_frame
	while not _events.is_empty():
		var id: StringName = _events.pop_front()
		await _play_event(id)
	_playing = false
	Story.check()


func _play_event(id: StringName) -> void:
	match id:
		&"festival":
			var f := Village.festival()
			if f == &"":
				return
			var key := String(f).to_upper()
			await card.show_card(tr("CARD_%s_TITLE" % key), tr("CARD_%s_TEXT" % key), "", &"festival")
			if Progress.unlock_note(StringName("NOTE_" + key)):
				toast(tr("MSG_NOTE_UNLOCKED"))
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
			if not await unlock_panel.offer():
				Story.postpone(id)   # Chapter 1's village stays open; asked again tomorrow
				return
			await card.show_card(tr("CARD_CH2_TITLE"), tr("CARD_CH2_TEXT"), "1927", &"night")
			GameClock.sleep(1.0)
			# Years pass: start the new chapter at the beginning of a wet season (planting time).
			while not (Weather.is_wet() and Weather.day_of_season() == 1):
				GameClock.day += 1
			FarmState.reset()          # five years later: last chapter's crops are long gone
			Weather.refresh_today()
			Story.start_chapter(Story.Chapter.BUFFALO_NIGHT)
			await say("NPC_FATHER", "DLG_FATHER_CH2_1")
			await say("NPC_FATHER", "DLG_FATHER_CH2_2")
			_mekhum_here(true)
			await say("NPC_MEKHUM", "DLG_MEKHUM_CH2", [Story.HEAD_TAX, Story.CORVEE_DAYS, Story.CORVEE_FEE, Story.tax_day])
			await say("NPC_FATHER", "DLG_FATHER_CH2_3")
			_mekhum_here(false)
		&"epilogue":
			await say("NPC_FATHER", "DLG_EPILOGUE_1")
			await say("NPC_GRANDMA", "DLG_EPILOGUE_2")
			await say("NPC_MOTHER", "DLG_EPILOGUE_3")
			await card.show_card(tr("CARD_EPILOGUE_TITLE"), tr("CARD_EPILOGUE_TEXT"), "1930", &"end")
			Progress.set_flag(&"epilogue_seen")
			Story.objectives_changed.emit()
			SaveManager.save()
		&"arrive_province":
			await say("NPC_FATHER", "DLG_ARRIVE_1")
			await say("NPC_MOTHER", "DLG_ARRIVE_2")
			await say("NPC_GRANDMA", "DLG_ARRIVE_3")
			Progress.set_flag(&"arrive_pending", false)
			if Progress.unlock_note(&"NOTE_BATTAMBANG"):
				toast(tr("MSG_NOTE_UNLOCKED"))
			SaveManager.save()
		&"tax_reminder":
			_mekhum_here(true)
			await say("NPC_MEKHUM", "DLG_MEKHUM_REMIND", [Story.tax_day, Story.tax_total()])
			_mekhum_here(false)
		&"tax_missed":
			_mekhum_here(true)
			await say("NPC_MEKHUM", "DLG_MEKHUM_MISSED")
			Story.pay_tax(&"cannot")
			_mekhum_here(false)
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
	if is_busy() or world == null or world.player.locked or world.fishing.active():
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
				if FarmState.is_ripe(cell) and FarmState.crop_at(cell).id == &"water_spinach":
					return MapData.cell_center(cell)
			return Vector2.INF
		"OBJ_SELL_MARKET": return world.npcs[&"trader"].global_position
		"OBJ_REPAIR_HOUSE": return world.spots[&"house"].global_position
		"OBJ_EXPLORE_JUNGLE": return Vector2(41 * MapData.TILE, 19 * MapData.TILE)
		"OBJ_GROW_RICE": return MapData.cell_center(Vector2i(10, 25))
		"OBJ_PROTECT_CROPS": return world.spots[&"field_hut"].global_position
		"OBJ_HELP_VANNAK": return world.npcs[&"vannak"].global_position if Inventory.has(&"water_spinach", 3) else Vector2.INF
		"OBJ_PAY_TAX": return world.npcs[&"mekhum"].global_position if Story.is_tax_day() else Vector2.INF
		"GOAL_FIELDS":
			for n in world.entities.get_children():
				if n is Prop and n.kind == &"land_sign" and not Progress.has_flag(n.field[0]):
					return n.global_position if Inventory.money >= n.field[5] else Vector2.INF
			return Vector2.INF
		"GOAL_HOUSE": return world.spots[&"house"].global_position
		"GOAL_MOVE": return _prop_pos(&"province_sign")
		"PGOAL_MILL": return _villager_pos(&"lim")
		"PGOAL_EKPHNOM": return _prop_pos(&"stele_ekphnom")
		"PGOAL_FIELDS":
			for n in world.entities.get_children():
				if n is Prop and n.kind == &"land_sign" and not Progress.has_flag(n.field[0]):
					return n.global_position if Inventory.money >= n.field[5] else Vector2.INF
			return Vector2.INF
	return Vector2.INF


func _villager_pos(id: StringName) -> Vector2:
	for v in world.villagers:
		if v.npc_id == id and v.visible:
			return v.global_position
	return Vector2.INF


func _prop_pos(kind: StringName) -> Vector2:
	for n in world.entities.get_children():
		if n is Prop and n.kind == kind:
			return n.global_position
	return Vector2.INF


func _pond() -> Vector2:
	return MapData.cell_bottom(world.L.POND.x, world.L.POND.y)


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
