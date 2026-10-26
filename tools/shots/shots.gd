extends Node
## Renders landscape screenshots of the real game (1920x1080, the game's 480x270 base
## scaled 4x) for reviews and store pages. Every shot is a place, a time and a weather.
## Run:  godot --path . res://tools/shots/shots.tscn -- <out_dir> [shot names...]

const SIZE := Vector2i(1920, 1080)
const BASE := Vector2i(480, 270)

## name: [province?, tile x, tile y, minutes, zoom, rain, hud]
const SHOTS := {
	"home_morning": [false, 13, 14, 7 * 60, 1.0, false, true],
	"dawn_mist": [false, 12, 21, 5 * 60 + 50, 1.0, false, false],
	"dusk": [false, 30, 20, 18 * 60 + 40, 1.0, false, false],
	"night_village": [false, 28, 16, 20 * 60 + 30, 1.0, false, false],
	"storm": [false, 26, 20, 14 * 60, 1.0, true, false],
	"village_noon": [false, 26, 20, 12 * 60, 1.0, false, true],
	"paddy_evening": [false, 10, 25, 18 * 60, 1.0, false, true],
	"night": [false, 13, 18, 21 * 60, 1.0, false, true],
	"rain": [false, 20, 18, 10 * 60, 1.0, true, true],
	"temple": [false, 55, 12, 9 * 60, 1.0, false, false],
	"lake": [false, 87, 14.6, 16 * 60, 1.0, false, false],
	"tbong": [false, 31, 64, 11 * 60, 1.0, false, false],
	"jungle": [false, 52, 24.4, 10 * 60, 1.0, false, false],
	"temple_night": [false, 55, 18, 21 * 60, 1.0, false, false],
	"town": [true, 69, 17, 14 * 60, 1.0, false, true],
	"province_farm": [true, 14, 19, 8 * 60, 1.0, false, false],
	"ekphnom": [true, 100.5, 59.6, 16 * 60, 1.0, false, false],
	"town_night": [true, 72, 22, 20 * 60, 1.0, false, false],
	"fishing": [false, 24, 8.2, 16 * 60, 1.5, false, true],
	"board": [false, 32, 18, 9 * 60, 1.5, false, true],
	"requests": [false, 26, 17, 9 * 60, 1.5, false, true],
	"friends": [false, 26, 17, 9 * 60, 1.5, false, true],
	"journal": [false, 26, 17, 9 * 60, 1.5, false, true],
	"calendar": [false, 26, 17, 9 * 60, 1.5, false, true],
	"guide": [false, 26, 17, 9 * 60, 1.5, false, true],
	"map": [false, 26, 17, 9 * 60, 1.5, false, true],
	"pause": [false, 26, 17, 9 * 60, 1.5, false, true],
	"town_board": [true, 83.5, 26, 11 * 60, 1.0, false, true],
	"race": [false, 96, 14, 15 * 60, 1.0, false, true],
	"dry_season": [false, 14, 22, 10 * 60, 1.0, false, false],
	"cart_village": [false, 31, 30, 10 * 60, 1.5, false, false],
	"cart_lake": [false, 78, 29, 10 * 60, 1.5, false, false],
	"peddler": [false, 33, 27.5, 10 * 60, 1.5, false, false],
	"buffalo": [false, 14, 22, 10 * 60, 2.0, false, false],
	"kites": [false, 23, 18, 15 * 60, 1.5, false, false],
	"page_temple": [false, 57, 6, 10 * 60, 2.0, false, false],
	"bag_full": [false, 11, 12, 10 * 60, 1.0, false, true],
	"shop_full": [false, 30, 25, 10 * 60, 1.0, false, true],
	"card_dawn": [false, 11, 12, 6 * 60, 1.0, false, true],
	"card_road": [false, 11, 12, 6 * 60, 1.0, false, true],
	"card_night": [false, 11, 12, 6 * 60, 1.0, false, true],
	"card_festival": [false, 11, 12, 6 * 60, 1.0, false, true],
	"page_jungle": [false, 62, 33, 10 * 60, 2.0, false, false],
	"yard": [false, 9.5, 12, 18 * 60 + 50, 1.4, false, false],
	"province_yard": [true, 13.5, 13.5, 10 * 60, 1.4, false, false],
	"lake_boats": [false, 88, 15.4, 9 * 60, 1.5, false, false],
	"mill": [true, 93, 23, 10 * 60, 1.5, false, false],
	"lanterns": [false, 88, 15, 20 * 60 + 30, 1.0, false, false],
	"new_year": [false, 20.5, 8, 10 * 60, 1.0, false, false],
	"forage": [false, 60, 22, 9 * 60, 2.0, true, true],
	"full_moon": [false, 28, 16, 21 * 60 + 30, 1.0, false, false],
	"sel_morning": [false, 21, 8, 7 * 60 + 30, 1.5, false, false],
	"rainbow": [false, 10, 21, 15 * 60, 1.0, false, false],
	"touch": [false, 26, 20, 12 * 60, 1.5, false, true],
	"sugar": [false, 13.5, 29.6, 7 * 60 + 30, 1.5, false, true],
	"ducks": [false, 9, 21, 9 * 60, 2.0, false, false],
	"dialogue": [false, 8, 12.5, 9 * 60, 1.5, false, true],
	"lake_wide": [false, 84, 18, 11 * 60, 0.5, false, false],
	"lake_dry": [false, 84, 18, 11 * 60, 0.5, false, false],
	"heart": [false, 87, 15.4, 9 * 60, 2.0, false, false],
	"lake_night": [false, 92, 15.2, 20 * 60 + 30, 1.0, false, false],
	"bats": [true, 74, 28, 18 * 60 + 5, 0.75, false, false],
	"frogs": [false, 9, 21.4, 21 * 60, 2.0, false, true],
	"story": [false, 80, 18.6, 9 * 60, 2.0, false, true],
	"story_km": [false, 80, 18.6, 9 * 60, 2.0, false, true],
	"store_unlock": [false, 11, 12, 10 * 60, 1.5, false, true],
	"store_unlock_km": [false, 11, 12, 10 * 60, 1.5, false, true],
	"store_support": [false, 26, 17, 9 * 60, 1.5, false, true],
	"store_supporter": [false, 26, 17, 9 * 60, 1.5, false, true],
	"store_supporter_km": [false, 26, 17, 9 * 60, 1.5, false, true],
	"store_journal_km": [false, 26, 17, 9 * 60, 1.5, false, true],
	"store_calendar": [false, 26, 17, 9 * 60, 1.5, false, true],
	"store_forecast": [false, 26, 17, 9 * 60, 1.5, false, true],
	"store_journal": [false, 26, 17, 9 * 60, 1.5, false, true],
	"store_storm": [false, 11, 12, 7 * 60, 1.5, false, true],
	"store_krama": [false, 11, 12, 10 * 60, 2.5, false, false],
	"store_frame": [false, 26, 20, 12 * 60, 1.0, false, false],
	"store_test_ad": [false, 26, 17, 9 * 60, 1.5, false, true],
	"store_test_ad_km": [false, 26, 17, 9 * 60, 1.5, false, true],
	"store_toasts": [false, 26, 17, 9 * 60, 1.5, false, true],
	"store_toasts_km": [false, 26, 17, 9 * 60, 1.5, false, true],
}

var out_dir := ""
var sv: SubViewport
var game: Game
var _locale := ""


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	out_dir = args[0] if args.size() > 0 else OS.get_user_data_dir().path_join("shots")
	var only := args.slice(1)
	_locale = TranslationServer.get_locale()
	DirAccess.make_dir_recursive_absolute(out_dir)
	sv = SubViewport.new()
	sv.size = SIZE
	sv.size_2d_override = BASE
	sv.size_2d_override_stretch = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sv.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(sv)
	if only.is_empty() or "title" in only:   # the title screen, as the game opens
		var t: Control = load("res://scenes/title.tscn").instantiate()
		sv.add_child(t)
		for i in 90:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		sv.get_texture().get_image().save_png(out_dir.path_join("title.png"))
		t.queue_free()
		await get_tree().process_frame
	for nm in ["title_name", "title_name_km"]:   # a new game asks for the main character's name
		if not nm in only:
			continue
		TranslationServer.set_locale("km" if nm.ends_with("_km") else "en")
		var tn: Control = load("res://scenes/title.tscn").instantiate()
		sv.add_child(tn)
		tn._ask_name(1)
		for i in 90:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		sv.get_texture().get_image().save_png(out_dir.path_join(nm + ".png"))
		tn.queue_free()
		TranslationServer.set_locale(_locale)
		await get_tree().process_frame
	var province := -1
	for name: String in SHOTS:
		if not only.is_empty() and not name in only:
			continue
		var s: Array = SHOTS[name]
		if int(s[0]) != province:
			province = int(s[0])
			await _new_game(s[0])
		await _shot(name, s)
	print("SHOTS DONE")
	get_tree().quit()


func _new_game(province: bool) -> void:
	if game:
		game.queue_free()
		await get_tree().process_frame
	SaveManager.path = "user://shots_save.json"
	SaveManager.new_game()
	SaveManager.fresh = false
	Settings.set_zoom(1.0, false)
	Story.chapter = Story.Chapter.FREE_PLAY
	Progress.set_flag(&"tax_resolved")
	Progress.set_level(&"house", 3)
	Progress.set_level(&"granary", 1)
	Progress.set_level(&"campfire", 1)
	Progress.set_flag(&"has_dog")
	for a in ["village", "temple", "jungle", "plain", "tbong", "road", "lake", "farm", "town", "ekphnom"]:
		Progress.set_flag(StringName("seen_" + a))
	if province:
		Progress.set_flag(&"moved_province")
	Survival.max_energy = 80.0
	Survival.energy = 80.0
	Inventory.add(&"hoe")
	Inventory.add(&"bucket")
	Inventory.add(&"rice_seed", 12)
	Inventory.add(&"corn_seed", 4)
	Inventory.add(&"chili_seed", 3)
	Inventory.add(&"fishing_rod")
	Inventory.add(&"sickle")
	Inventory.add(&"torch")   # Dara's light at night
	Inventory.add_money(240)
	GameClock.day = 2
	GameClock.minutes = 6 * 60
	game = load("res://scenes/main.tscn").instantiate()
	sv.add_child(game)
	await get_tree().process_frame
	for x in range(4, 16):
		for y in range(22, 25):
			FarmState.force_plant(Vector2i(x, y), &"rice", 3 + (x % 6))
	for i in 30:
		if game.dialogue.visible: game.dialogue._finish(0)
		if game.card.visible: game.card._done.emit()
		if game.morning_panel.visible: game.morning_panel.close()
		await get_tree().process_frame
	game.touch.visible = false


func _shot(name: String, s: Array) -> void:
	await _stage(name, s)
	var img := sv.get_texture().get_image()
	if name == "store_frame":   # what a supporter's photo looks like
		game._frame_photo(img)
	img.save_png(out_dir.path_join(name + ".png"))
	await _unstage()


## Sets the scene for shot `name`: place, time, weather, and any special set-up.
func _stage(name: String, s: Array) -> void:
	UI.clear(game.hud._toasts)
	GameClock.day = {"dry_season": 20, "peddler": 7, "kites": 20, "full_moon": 13, "sel_morning": 35,
		"lake_dry": 20}.get(name, 2)
	Weather.changed.emit()
	game.world.festival.setup()   # (no flags left up from a festival shot)
	Weather.rain_today = s[5]
	Weather.storm_today = name == "storm"
	GameClock.minutes = s[3]
	game.world.player.position = MapData.cell_bottom(s[1], s[2])
	game.world.player.reset_physics_interpolation()
	game.world.player.camera.zoom = Vector2.ONE * float(s[4])
	game.world.player.camera.reset_smoothing()
	game.hud.visible = s[6]
	game.world.refresh_cast()
	game.touch.visible = name == "touch"   # the phone controls, for checking their layout
	if name == "frogs":   # a wet-season night by the paddy, frogs' eyes in the lantern light
		for off in [Vector2(-22, 26), Vector2(18, 34), Vector2(40, 18), Vector2(-40, 44)]:
			var f := Frog.new()
			f.setup(game.world.player.position + off)
			f.add_to_group(&"frogs")
			game.world.entities.add_child(f)
		game.world.player.facing = Vector2.DOWN
	if name == "bats":   # the evening stream of bats over the town
		var w := game.world.wildlife
		for i in 240:
			w._update_bats(0.05, true)
	if name == "lake_night":   # fishing boats out with their lanterns
		var w := game.world.wildlife
		for i in 5:   # (the camera has to arrive first, or the boats count as out of sight)
			await get_tree().process_frame
		w._boats.clear()
		for k in 3:
			w._boats.append({"pos": game.world.player.position + Vector2(-70 + k * 70, 40 + k * 26), "dir": 1.0 if k % 2 else -1.0, "phase": k * 2.0})
		w._boat_t = 999.0
	if name == "heart":   # Rith on the pier has a story for Dara
		Village.friendship[&"rith"] = Village.HEART * 2 + 10
	if name.begins_with("story"):   # Aunt Mealea at the lake market has a story for Dara
		TranslationServer.set_locale("km" if name.ends_with("_km") else "en")
		Progress.flags.erase(&"heart_mealea_2")
		Village.friendship[&"mealea"] = Village.HEART * 2 + 10
		game._talked_today.erase(&"mealea")
		for i in 5:
			await get_tree().process_frame
		game.talk(&"mealea")
		for i in 20:
			await get_tree().process_frame
		if game.dialogue._typing and game.dialogue._typing.is_running():
			game.dialogue._advance()   # (the whole first line)
		for i in 5:
			await get_tree().process_frame
	if name == "dialogue":   # chatting with Grandmother in the yard
		game.world.player.facing = Vector2.LEFT
		for i in 5:   # let the morning light settle before the talk pauses the world
			await get_tree().process_frame
		game.talk(&"grandma")
		for i in 40:
			await get_tree().process_frame
	if name == "ducks":   # a flock foraging in the flooded paddy
		var w := game.world.wildlife
		w.ducks.clear()
		w._filled = false
		w._duck_t = 0.0
		for i in 3:
			await get_tree().process_frame
		w._filled = false
		if w.ducks.is_empty():
			w._duck_t = 0.0
			await get_tree().process_frame
		for i in 90:
			await get_tree().process_frame
	if name == "sugar":   # palms tapped, sap waiting, the stove steaming
		GameClock.day = 16
		for n in game.world.entities.get_children():
			if n is Prop and n.kind == &"sugar_palm":
				Progress.counters[n.sap_key()] = GameClock.day - 1
				n.queue_redraw()
		Progress.counters[&"sugar_boiled_day"] = GameClock.day
		game.world.player.facing = Vector2.RIGHT
	if name == "rainbow":   # just after an afternoon shower
		for d in range(2, 400):
			var win := Weather.window(d)
			if win.x >= 12.0 and win.y <= 15.0 and Weather.is_wet(d):
				GameClock.day = d
				Weather.refresh_today()
				GameClock.minutes = int(win.y * 60.0) + 40
				break
	if name == "sel_morning":   # a holy day: neighbours praying by the pagoda
		game.world.festival.setup()
		for i in 3:
			await get_tree().process_frame
		for v in game.world.villagers:
			if not v.routine.is_empty() and v.routine[0][3] == "offer":
				v.position = game.world.spot_for(v.routine[0][1], v.routine[0][2])
				v._path.clear()
				v._arrive()
	if name == "forage":   # by a forest giant with a bees' comb, mushrooms up after the rain
		for n in game.world.entities.get_children():
			if n is ResourceNode and n.kind == &"honey":
				game.world.player.position = n.position + Vector2(4, 22)
				game.world.player.facing = Vector2.UP
				game.world.player.reset_physics_interpolation()
				game.world.player.camera.reset_smoothing()
				break
		for n in game.world.entities.get_children():
			if n is ResourceNode:
				n.refresh()
	if name == "fishing":   # a snakehead on the line at the lotus pond
		Inventory.add(&"fishing_rod")
		Inventory.equip(&"fishing_rod")
		game.world.player.facing = Vector2.UP
		game.world.fishing.start()
		for i in 40:
			await get_tree().process_frame
		game.world.fishing.fish = Db.fish[&"trey_ros"]
		game.world.fishing.state = Fishing.State.BITE
		game.world.fishing.press()
	if name in ["race", "lanterns", "new_year"]:   # festival days
		GameClock.day = 14 if name != "new_year" else 28
		game.world.festival.setup()
		for i in 5:
			await get_tree().process_frame
		if name == "race":
			var r := game.world.festival.race
			r.start()
			r.count = 0.0
			for i in 3:
				await get_tree().process_frame
			r.a = r._lanes[0].lerp(r._lanes[1], 0.45)
			r.b = r._lanes[2].lerp(r._lanes[3], 0.4)
			r.power = 0.8
			r.beat_t = 6.1
			r._judged = roundi(r.beat_t / BoatRace.BEAT)   # that beat was hit on time
			r.judgement = &"perfect"
			r.judge_t = 3.0
		if name == "new_year":
			for i in 3:
				Progress.counters[StringName("stupa_%d" % i)] = GameClock.day
	if name in ["requests", "friends", "journal", "calendar", "guide", "map"]:
		Village.requests = [{"who": &"ta_mao", "item": &"wood", "n": 4, "reward": 16, "due": GameClock.day},
			{"who": &"sreymom", "item": &"water_spinach", "n": 3, "reward": 21, "due": GameClock.day + 1},
			{"who": &"rith", "item": &"bamboo", "n": 3, "reward": 16, "due": GameClock.day + 1}]
		Inventory.add(&"wood", 6)
		for id in [&"sok", &"ta_mao", &"pich", &"phalla", &"rith", &"grandma", &"mother", &"bora"]:
			Village.friendship[id] = randi_range(20, 420)
		Village.known[&"sok"] = [&"grilled_fish", &"rice"]
		Village.known[&"pich"] = [&"wild_fruit"]
		for f in [&"trey_riel", &"trey_kranh", &"trey_ros", &"bangkear", &"trey_chhdau"]:
			Progress.counters[StringName("fish_" + String(f))] = 2
			Progress.counters[StringName("fish_cm_" + String(f))] = Db.fish[f].max_cm - 3
		if name == "requests":
			game.requests_panel.open()
		else:
			game.pause_menu.open()
			game.pause_menu._go({"friends": game.pause_menu.Page.FRIENDS, "calendar": game.pause_menu.Page.CALENDAR,
				"guide": game.pause_menu.Page.GUIDE, "map": game.pause_menu.Page.MAP}.get(name, game.pause_menu.Page.FISH))
	if name == "pause":
		game.pause_menu.open()
	if name.begins_with("store_"):   # a pretend store; the supporter shots own everything
		Store.simulated = true
		Store.persist = false
		Store.fast_test_ads = true
		Store.owned.clear()
		Store.used.clear()
		if name in ["store_supporter", "store_supporter_km", "store_krama", "store_frame"]:
			Store.owned[Store.FULL_STORY] = true
			Store.owned[Store.SUPPORTER] = true
			Store.silk_krama = true
			Store.photo_frame = true
		TranslationServer.set_locale("km" if name.ends_with("_km") else "en")
		match name:
			"store_unlock", "store_unlock_km":
				game.unlock_panel.open()
			"store_support", "store_supporter", "store_supporter_km":
				game.pause_menu.open()
				game.pause_menu._go(game.pause_menu.Page.SUPPORT)
			"store_calendar", "store_forecast":
				if name == "store_forecast":
					Store.used[&"forecast"] = GameClock.day
				game.pause_menu.open()
				game.pause_menu._go(game.pause_menu.Page.CALENDAR)
			"store_test_ad", "store_test_ad_km":   # the desktop stand-in for a video ad
				Store.fast_test_ads = false
				Store._play_test_ad(game)
			"store_toasts", "store_toasts_km":   # every notice the store can show
				for r in Store.REWARDS:
					game._on_reward_earned(r)
				for k in ["MSG_STORE_THANKS", "MSG_AD_NOT_READY", "MSG_STORE_OFFLINE"]:
					game._on_store_message(k)
			"store_journal", "store_journal_km":
				game.pause_menu.open()
				game.pause_menu._go(game.pause_menu.Page.FISH)
			"store_storm":   # the morning after a thunderstorm
				var d := 2
				while not Weather.roll(d - 1)[1]:
					d += 1
				GameClock.day = d
				game.morning_panel.show_summary(PackedStringArray([tr("MSG_STORM_BRANCHES")]),
					PackedStringArray([tr("MORNING_ALMS")]))
		for n in game.world.entities.get_children():
			n.queue_redraw()
	if name in ["bag_full", "shop_full"]:   # a bag full of everything the game has
		for id in Db.items:
			Inventory.add(id, randi_range(1, 9))
		if name == "bag_full":
			game.inventory_panel.open()
		else:
			Trading.market = &"village"
			game.shop_panel.open()
	if name.begins_with("card_"):   # a story card over the game
		var kind := StringName(name.trim_prefix("card_"))
		game.card.show_card(tr("CARD_PROLOGUE_TITLE"), tr("CARD_PROLOGUE_TEXT"), "1922", kind)
	if name == "yard":   # a decorated yard in the evening
		var items := [&"flower_pots", &"hanging_lantern", &"bench", &"lotus_jar", &"bougainvillea", &"hanging_lantern"]
		for i in items.size():
			Progress.yard[i] = items[i]
		for n in game.world.entities.get_children():
			n.queue_redraw()
	if name == "lake_boats":   # bring a fisherman's boat into view
		var w := game.world.wildlife
		for i in 5:   # let the camera arrive first
			await get_tree().process_frame
		w._boat_t = 0.0
		for i in 3:
			await get_tree().process_frame
		if not w._boats.is_empty():
			w._boats[0].pos = game.world.player.global_position + Vector2(-30, 24)
	for i in 45:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw


## Closes whatever the shot opened, and stops any game it started.
func _unstage() -> void:
	TranslationServer.set_locale(_locale)
	game.world.fishing.cancel()
	game.world.festival.race.abort()
	game.world.chol_chhoung.abort()
	game.world.player.visible = true
	game.world.player.locked = false
	Inventory.equip(&"")
	UI.clear(game.hud._toasts)
	for n in game.get_children():   # a test ad still playing
		if n is CanvasLayer and n.layer == 100:
			n.queue_free()
	for m in [game.requests_panel, game.pause_menu, game.inventory_panel, game.shop_panel, game.unlock_panel,
			game.morning_panel]:
		if m.visible:
			m.close()
	if game.card.visible:
		game.card._done.emit()
		for i in 3:
			await get_tree().process_frame
	for i in 60:   # a conversation or a card still going: see it to the end, so the world runs again
		if game.dialogue.visible:
			game.dialogue._finish(0)
		elif game.card.visible:
			game.card._done.emit()
		elif game.morning_panel.visible:
			game.morning_panel.close()
		elif game.shop_panel.visible:   # (a stall opens after its keeper's greeting)
			game.shop_panel.close()
		elif not game.is_busy():
			break
		await get_tree().process_frame
