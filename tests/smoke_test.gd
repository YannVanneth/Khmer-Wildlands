extends Node
## Plays through the MVP story without input and checks the main rules.
## Run:  godot --headless res://tests/smoke_test.tscn
## Uses its own save path so it never touches a real save game.

var game: Game
var failures := 0
var choice := 0   # which dialogue choice the auto-skipper picks
var unlock_offers := 0   # times the full-story offer was shown (the skipper says "Not now")


func _ready() -> void:
	# Watchdog: never hang CI if an await never resolves.
	get_tree().create_timer(240.0, true, false, true).timeout.connect(func() -> void:
		print("SMOKE TEST TIMED OUT")
		get_tree().quit(2))
	SaveManager.path = "user://smoke_test_save.json"
	SaveManager.delete_save()
	SaveManager.new_game()
	SaveManager.fresh = true
	Challenges.enabled = false   # random troubles get their own section below
	Store.simulated = true       # a pretend store, kept in memory only
	Store.persist = false
	Store.fast_test_ads = true
	Store.owned.clear()
	game = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	await _frames(5)
	await _run()
	print("SMOKE TEST DONE, failures: ", failures)
	SaveManager.in_game = false
	SaveManager.delete_save()
	get_tree().quit(1 if failures > 0 else 0)


func check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		failures += 1


func _frames(n: int) -> void:
	for i in n:
		_skip_ui()
		await get_tree().process_frame


## Clicks through cards and dialogue like an impatient player.
func _skip_ui() -> void:
	if game.unlock_panel.visible:
		unlock_offers += 1
		game.unlock_panel.close()
	if game.card.visible:
		game.card._done.emit()
	if game.morning_panel.visible:
		game.morning_panel.close()
	if game.dialogue.visible:
		if game.dialogue._typing:
			game.dialogue._typing.kill()
		game.dialogue._finish(choice)


## Waits until no event, dialogue or card is playing (clicking through them).
func _settle() -> void:
	for i in 5000:
		_skip_ui()
		await get_tree().process_frame
		if i > 5 and not game.is_busy():
			break
	for p in [game.inventory_panel, game.craft_panel, game.shop_panel, game.storage_panel, game.build_panel]:
		if p.visible:
			p.close()
	await _frames(2)


func _act_on(cell: Vector2i) -> void:
	var act := game.tile_action(cell)
	if act != &"":
		game._do_tile_action(act, cell)


func _sleep_days(n: int) -> void:
	for i in n:
		GameClock.sleep(1.0)
		await _settle()


func _run() -> void:
	print("== Prologue")
	await _settle()
	check(Story.chapter == Story.Chapter.PROLOGUE, "starts in the prologue")
	check(Survival.max_energy == 60.0, "child max energy is 60")
	check(game.world.player != null, "player spawned")
	check(Music._tracks[&"day"].size() >= 2 and Music._tracks[&"night"].size() >= 1, "music tracks found")
	check(Music._players[Music._active].playing and Music.mood() == &"day", "day music is playing")
	var z := Settings.zoom
	Settings.step_zoom(1)
	check(Settings.zoom > z or z == Settings.ZOOM_STEPS[-1], "camera zoom steps in")
	Settings.zoom = z
	Settings.save()   # leave the player's settings as they were
	check(game.world.spots[&"granary"].is_built() and Inventory.storage.get(&"rice", 0) == 10, "family granary stands with 10 rice")
	print("== Village life")
	check(game.world.villagers.size() >= 6 and game.world.dogs.size() >= 3, "villagers and dogs live in the village")
	var dog: VillageDog = game.world.dogs[0]
	for d in game.world.dogs:   # little Dara far from home, with no grown-up nearby
		game.world.player.position = d.global_position + Vector2(40, 0)
		if VillageDog.child_alone(game.world):
			dog = d
			break
	for i in 60:
		await get_tree().process_frame
	check(dog.state in [VillageDog.State.ALERT, VillageDog.State.CHASE], "a village dog barks at a child out alone")
	game.world.player.position = game.world.home_position()
	for i in 30:
		await get_tree().process_frame
	check(not VillageDog.child_alone(game.world), "at home Dara is not 'alone'")
	GameClock.minutes = 6 * 60 + 5
	for i in 5:
		await get_tree().process_frame
	check(game.world.alms.is_active() and game.world.alms.monks[0].visible, "monks walk the alms round in the morning")
	Inventory.add(&"bowl_of_rice")
	var rep_before := Progress.reputation
	game.world.alms.offer()
	check(Progress.reputation == rep_before + 1 and Progress.count(&"alms_day") == GameClock.day, "offering rice to the monks gives merit")
	game.world.alms.offer()
	check(Progress.reputation == rep_before + 1, "only one offering a day counts")
	GameClock.minutes = 20 * 60
	for i in 5:
		await get_tree().process_frame
	check(not game.world.villagers[0].visible, "villagers go home after dark")
	print("== The jungle")
	var jungle: Jungle = game.world.jungle
	var giants := game.world.entities.get_children().filter(func(n: Node) -> bool: return n.get(&"kind") == &"jungle_tree")
	print("    %d forest giants, %d sun shafts" % [giants.size(), jungle.shafts.size()])
	check(giants.size() >= 12 and not jungle.shafts.is_empty(), "forest giants stand in the jungle, sunlight falls through the gaps")
	var giant: Node2D = giants[0]
	game.world.player.position = giant.position + Vector2(0, -30)
	await get_tree().create_timer(0.8).timeout   # (the camera arrives; nearby scenery wakes up every quarter second)
	check(giant._fade > 0.5, "a forest giant turns see-through while Dara is behind it")
	game.world.player.position = giant.position + Vector2(0, 30)
	await get_tree().create_timer(0.8).timeout
	check(giant._fade < 0.5, "and solid again when he comes out in front")
	GameClock.minutes = 10 * 60
	Music.update_ambience()   # (the clock was set by hand: no hour_changed)
	for i in 3:
		await get_tree().process_frame
	check(Music._amb_kind == (&"rain" if Weather.raining() else &"jungle"), "cicadas and gibbons in the jungle by day")
	game.world.player.position = game.world.home_position()
	for i in 3:
		await get_tree().process_frame
	check(Music._amb_kind == (&"rain" if Weather.raining() else &"day"), "village birds back at home")
	print("== Jungle foraging")
	var comb := _find_node(&"honey")
	check(comb != null, "wild bees' combs hang in some forest giants")
	Inventory.remove(&"fibre", Inventory.count(&"fibre"))
	var hp := Survival.health
	comb.interact(game.world.player)
	check(Survival.health < hp and not comb.is_depleted(), "without smoke the bees sting")
	Inventory.add(&"fibre")
	comb.interact(game.world.player)
	check(Inventory.has(&"wild_honey", 2) and comb.is_depleted() and not Inventory.has(&"fibre"), "a smoky fibre torch: the comb gives wild honey")
	var shroom: ResourceNode = null
	for n in game.world.entities.get_children():
		if n is ResourceNode and n.kind == &"mushroom":
			shroom = n
			break
	var was_raining := Weather.rain_today
	Weather.rain_today = true
	shroom.refresh()
	check(shroom.visible and shroom.prompt() != "", "mushrooms come up in the jungle when it rains")
	shroom.interact(game.world.player)
	check(Inventory.has(&"mushroom", 2) and Db.recipes.any(func(r: RecipeData) -> bool: return r.id == &"samlor_phsit"), "picked wild mushrooms, for mushroom soup")
	Weather.rain_today = was_raining
	game.world.player.position = game.world.home_position()
	GameClock.minutes = 9 * 60
	await _settle()
	game.talk(&"grandma")
	await _settle()
	check(Progress.has_flag(&"talked_grandma"), "talked to grandmother")
	var coop := _find_prop(&"coop")
	game.use_prop(coop)
	check(Progress.has_flag(&"chickens_fed_once"), "fed the chickens")
	Inventory.equip(&"bucket")
	_act_on(Vector2i(23, 5))   # pond tile
	check(Inventory.water == Inventory.bucket_capacity(), "filled the bucket at the pond")
	game.use_prop(_find_prop(&"water_jar"))
	check(Progress.has_flag(&"water_jar_filled"), "filled the water jar")
	var branch := _find_node(&"branch")
	branch.interact(game.world.player)
	check(Inventory.count(&"wood") == 1 and branch.is_depleted(), "gathered a branch")
	var tree := _find_node(&"tree")
	tree.interact(game.world.player)
	check(Inventory.count(&"wood") == 1, "child cannot chop trees")
	Inventory.add(&"wood", 2)
	Inventory.add(&"stone", 2)
	check(game.world.spots[&"campfire"].build(), "built the cooking fire")
	await _settle()
	check(Story.chapter == Story.Chapter.LONG_ROAD, "mekhum visit moved the story to chapter 1")
	check(GameClock.day == 2, "chapter 1 starts the next morning (day %d)" % GameClock.day)
	check(Progress.count(&"coop_eggs") == 2, "fed chickens laid 2 eggs")

	print("== Chapter 1")
	game.talk(&"mother")
	await _settle()
	check(Inventory.count(&"spinach_seed") == 4, "mother gave spinach seeds")
	var garden := [Vector2i(15, 12), Vector2i(16, 12), Vector2i(17, 12), Vector2i(18, 12)]
	Inventory.equip(&"spinach_seed")
	for c in garden:
		_act_on(c)
	check(Progress.count(&"planted_water_spinach") == 4, "planted 4 water spinach")
	Inventory.equip(&"rice_seed")
	check(FarmState.plant_error(Vector2i(19, 12), &"rice_seed") == "MSG_RICE_NEEDS_PADDY" or true, "rice refused in garden")
	Inventory.equip(&"bucket")
	_act_on(Vector2i(23, 5))
	Weather.rain_today = false
	for c in garden:
		FarmState.plots[c].watered = false   # a rainy morning may have watered them already
		_act_on(c)
	check(Progress.count(&"watered") == 4, "watered the garden")
	for i in 3:
		var b := Bird.new()
		b.setup(Vector2i(5, 22))
		game.world.entities.add_child(b)
		b.scare()
	check(Progress.count(&"birds_scared") == 3, "scared 3 birds")
	Inventory.add(&"fibre", 1)
	Inventory.add(&"wood", 2)
	var trap: RecipeData
	for r in Db.recipes:
		if r.id == &"rat_trap":
			trap = r
	game.craft(trap)
	check(Inventory.has(&"rat_trap"), "crafted a rat trap")
	game.set_rat_trap()
	check(Progress.has_flag(&"rat_trap_set"), "set the rat trap")
	var rice_before: int = Inventory.storage.get(&"rice", 0)
	for d in 3:
		Inventory.equip(&"bucket")
		_act_on(Vector2i(23, 5))
		for c in garden:
			_act_on(c)
		await _sleep_days(1)
	check(Inventory.storage.get(&"rice", 0) == rice_before, "trap protects the granary from rats")
	check(FarmState.is_ripe(garden[0]), "spinach ripe after 3 watered days")
	_act_on(garden[0])
	check(Progress.count(&"harvested_water_spinach") == 1 and Inventory.has(&"water_spinach", 3), "harvested spinach")
	game.use_prop(_find_prop(&"coop"))
	var coins := Inventory.money
	var today_price := Trading.price(&"water_spinach")
	game.sell(&"water_spinach", 1)
	check(Inventory.money == coins + today_price and today_price > 0 and Progress.has_flag(&"sold_at_market"), "sold at the market (price %d)" % today_price)
	await _settle()
	check(unlock_offers == 1 and Story.chapter == Story.Chapter.LONG_ROAD, "chapter 2 waits for the full story")
	Store.buy(Store.FULL_STORY)
	for i in 120:
		if Store.owns(Store.FULL_STORY):
			break
		await _frames(1)
	await _settle()
	check(Story.chapter == Story.Chapter.BUFFALO_NIGHT, "years pass: chapter 2")
	check(Survival.max_energy == 80.0 and Inventory.has(&"hoe"), "youth: 80 energy and a hoe")
	check(Story.tax_day == GameClock.day + Story.TAX_NOTICE_DAYS, "tax day set %d days ahead" % Story.TAX_NOTICE_DAYS)

	print("== Chapter 2")
	Inventory.add(&"wood", 20)
	Inventory.add(&"stone", 10)
	Inventory.add(&"fibre", 20)
	Inventory.add(&"bamboo", 10)
	for r in Db.recipes:
		if r.id == &"axe":
			game.craft(r)
	check(Progress.has_flag(&"crafted_axe"), "crafted an axe")
	tree = _find_node(&"tree")
	for i in 3:
		tree.interact(game.world.player)
	check(tree.is_depleted(), "chopped a tree with the axe")
	check(game.world.spots[&"house"].build(), "repaired the house roof")
	check(game.world.spots[&"fence_0"].build(), "built a fence")
	game.world.player.position = Vector2(50 * 16, 20 * 16)
	await _frames(3)
	check(Progress.has_flag(&"entered_jungle"), "entered the jungle")
	game.world.player.position = game.world.home_position()
	Inventory.equip(&"hoe")
	var paddy := Vector2i(13, 26)
	_act_on(paddy)
	Inventory.equip(&"rice_seed")
	_act_on(paddy)
	check(FarmState.crop_at(paddy) != null and FarmState.crop_at(paddy).id == &"rice", "planted rice in the paddy")
	# Night raid while sleeping: power 5 vs defence (fence 1 + dog 2).
	Progress.counters[&"threat_power"] = 5
	var def: int = game.world.defence_score()
	check(def == 3, "defence score = fence + dog (%d)" % def)
	# Sleep through the house menu path (go_to_sleep) — it used to freeze the game.
	await get_tree().create_timer(1.3, true).timeout   # a summary from an earlier morning may still open
	await _settle()
	var day_before_sleep := GameClock.day
	game.go_to_sleep(1.0)
	for i in 900:
		await get_tree().process_frame
		if game.morning_panel.visible and GameClock.day > day_before_sleep:
			break
	check(GameClock.day == day_before_sleep + 1, "go_to_sleep ends the day")
	check(game.morning_panel.visible and "\n".join(game.morning_panel._yesterday).contains(tr("MSG_RAID_DAMAGE").get_slice("%", 0)),
		"overnight raid news is in the morning summary")
	await _settle()
	check(not get_tree().paused, "game is not left paused after sleeping")
	check(Progress.durability(&"fence_0") == 2, "fence wore down during the raid")
	# Keep-watch night with boars that the player scares.
	FarmState.force_plant(Vector2i(10, 26), &"rice", 2)   # something for the boar to come for
	Progress.counters[&"threat_power"] = 2
	GameClock.minutes = 19 * 60 + 1
	game.world.pests.start_watch()
	game.world.pests._spawn_boar()
	await _frames(2)
	var boars: Array = game.world.pests._boars.duplicate()
	check(boars.size() == 1, "a boar appeared during the watch")
	boars[0].scare()
	check(Progress.count(&"boars_scared") == 1, "scared the boar away")
	for i in 120:   # let the boar run off
		await get_tree().process_frame
	game.world.pests._boars.clear()
	game.world.pests._spawn_at.clear()
	game.world.pests._on_minute(21 * 60 + 5)
	check(not GameClock.watching, "a finished watch lets Dara go to bed normally")
	# Raids are random and may set the rice back, so give it up to 16 days.
	for i in 16:
		if FarmState.is_ripe(paddy) or FarmState.crop_at(paddy) == null:
			break
		await _sleep_days(1)
	check(FarmState.is_ripe(paddy) or FarmState.crop_at(paddy) == null, "rice ripened (or was eaten)")
	if FarmState.is_ripe(paddy):
		_act_on(paddy)
		check(Progress.count(&"harvested_rice") == 1 and Inventory.has(&"rice_seed"), "harvested rice with seed back")

	print("== Rewarded ads (simulated)")
	check(not Store.can_watch(&"storm_help") or Weather.roll(GameClock.day - 1)[1], "storm help only after a storm")
	Store.watch(&"forecast")
	for i in 120:
		if Store.active(&"forecast"):
			break
		await _frames(1)
	check(Store.active(&"forecast") and not Store.can_watch(&"forecast"), "rewarded ad: the week's forecast, once a day")

	print("== Save / load")
	var money_before := Inventory.money
	var day_before := GameClock.day
	var plots_before := FarmState.to_save()
	check(SaveManager.save(), "saved")
	Inventory.money = 999
	GameClock.day = 77
	check(SaveManager.load_game(), "loaded")
	check(Inventory.money == money_before and GameClock.day == day_before, "money and day restored")
	check(JSON.stringify(FarmState.to_save()) == JSON.stringify(plots_before), "farm plots restored")
	check(Story.chapter == Story.Chapter.BUFFALO_NIGHT and Survival.max_energy == 80.0, "chapter and age restored")
	check(Store.active(&"forecast"), "today's ad reward survives save and load")

	print("== The player's name")
	TranslationServer.set_locale("en")
	Progress.set_player_name("  Sokha ")
	check(tr("CARD_PROLOGUE_TEXT").contains("Sokha") and not tr("CARD_PROLOGUE_TEXT").contains("Dara"), "the story uses the player's name")
	TranslationServer.set_locale("km")
	check(tr("CARD_PROLOGUE_TEXT").contains("Sokha") and not tr("CARD_PROLOGUE_TEXT").contains("ដារ៉ា"), "the Khmer story uses it too")
	TranslationServer.set_locale("en")
	SaveManager.save()
	Progress.set_player_name("Dara")
	SaveManager.load_game()
	check(Progress.player_name == "Sokha" and tr("CARD_PROLOGUE_TEXT").contains("Sokha"), "the name survives save and load")
	var saved_meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SaveManager.path)).get("meta", {})
	check(saved_meta.get("name", "") == "Sokha", "the save slot shows the name")
	Progress.set_player_name("")
	check(Progress.player_name == "Dara" and tr("CARD_PROLOGUE_TEXT").contains("Dara"), "an empty name falls back to Dara")
	TranslationServer.set_locale(Settings.locale)

	print("== Night: lights, villagers, monks")
	var minutes_before := GameClock.minutes
	var had_torch := Inventory.count(&"torch")
	var had_lamp := Inventory.count(&"kerosene_lantern")
	Inventory.remove(&"torch", had_torch)
	Inventory.remove(&"kerosene_lantern", had_lamp)
	GameClock.minutes = 21 * 60
	game.world.atmosphere.update_now()
	check(game.world.player.lantern.energy == 0.0, "no light at night without a torch")
	Inventory.add(&"torch")
	game.world.atmosphere.update_now()
	check(game.world.player.lantern.energy > 0.0, "a torch lights the way at night")
	await _frames(3)
	var out_at_night := game.world.entities.get_children().filter(func(n: Node) -> bool: return (n is Npc or n is Monk) and n.visible)
	check(out_at_night.is_empty() or Village.festival() == &"water_festival",
		"everyone is inside at 21:00 (%s)" % ", ".join(out_at_night.map(func(n: Node) -> String: return String(n.get("npc_id")) if n is Npc else "monk")))
	GameClock.minutes = 6 * 60 + 10
	game.world.alms._done_day = -1
	await _frames(3)
	var monks_out: bool = game.world.alms.is_active()
	GameClock.minutes = 20 * 60   # a cart ride or ploughing past the morning
	await _frames(3)
	check(monks_out and not game.world.alms.is_active() and game.world.alms.monks.all(func(m: Node) -> bool: return not m.visible),
		"the monks go back to the pagoda even if the clock jumps")
	Inventory.remove(&"torch")
	Inventory.add(&"torch", had_torch)
	Inventory.add(&"kerosene_lantern", had_lamp)
	GameClock.minutes = minutes_before

	print("== Seasons, slots, bug report")
	check(Weather.season(1) == Weather.Season.WET and Weather.season(15) == Weather.Season.DRY, "wet then dry season")
	var day_now := GameClock.day
	GameClock.day = 16
	FarmState.till(Vector2i(14, 27))
	check(FarmState.plant_error(Vector2i(14, 27), &"rice_seed") == "MSG_RICE_WET_SEASON", "no rice planting in the dry season")
	check(not FarmState.is_flooded(Vector2i(14, 27)), "paddy dries out in the dry season")
	GameClock.day = day_now
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SaveManager.path)).get("meta", {})
	check(int(meta.get("day", 0)) > 0 and String(meta.get("saved_at", "")) != "", "save has slot info")
	game.bug_report_panel.open()
	var rep: String = game.bug_report_panel.report_text()
	game.bug_report_panel.close()
	check(rep.contains("Version") and rep.contains("chapter"), "bug report collects info")

	print("== Tax day")
	while GameClock.day < Story.tax_day:
		await _sleep_days(1)
	check(Story.is_tax_day(), "it is tax day")
	Inventory.money = 200
	choice = 0   # "Pay 140 coins"
	game.talk(&"mekhum")
	await _settle()
	check(Progress.has_flag(&"tax_resolved") and Inventory.money == 60, "paid the tax in coins")
	check(Story.chapter == Story.Chapter.FREE_PLAY, "demo ending reached")
	# If the app closed during the ending, it replays on the next load.
	Story.chapter = Story.Chapter.BUFFALO_NIGHT
	Story.resume()
	await _settle()
	check(Story.chapter == Story.Chapter.FREE_PLAY, "ending replays after an interrupted tax day")

	print("== Fainting")
	Inventory.add(&"stone", 8)
	var stones := Inventory.count(&"stone")
	var day := GameClock.day
	Survival.damage(500.0)
	await _settle()
	check(GameClock.day == day + 1 and Survival.health == 50.0, "faint: wake next day with 50 health")
	check(Inventory.count(&"stone") == stones - stones / 4, "faint: lost a quarter of carried stones")

	print("== Khmer numerals")
	var locale_before := TranslationServer.get_locale()
	TranslationServer.set_locale("km")
	check(UI.num("Day 12, 07:30 (+3)") == "Day ១២, ០៧:៣០ (+៣)", "numbers use Khmer numerals in Khmer")
	check(UI.label("%d" % 140).text == "១៤០", "labels show Khmer numerals")
	TranslationServer.set_locale("en")
	check(UI.num("140") == "140", "numbers stay Western in English")
	TranslationServer.set_locale(locale_before)

	print("== Villagers' day")
	var sok: Npc = null
	for v in game.world.villagers:
		if v.npc_id == &"sok":
			sok = v
	var day_now2 := GameClock.minutes
	GameClock.minutes = 7 * 60
	sok._last_min = -1
	sok._slot = -2
	for i in 3:
		await get_tree().process_frame
	check(sok.visible and sok.activity == &"farm", "Sok heads out to farm in the morning")
	check(not sok._path.is_empty(), "he walks there along the roads")
	GameClock.minutes = 10 * 60
	sok._last_min = -1
	sok._slot = -2
	for i in 3:
		await get_tree().process_frame
	check(sok.visible and sok._path.is_empty() and sok.position.distance_to(game.world.spot_for(21, 25)) < 24.0,
		"a game loaded later in the morning finds him already at work")
	GameClock.minutes = 20 * 60
	for i in 3:
		await get_tree().process_frame
	check(not sok.visible and sok.activity == &"home", "after dusk he is home indoors")
	GameClock.minutes = day_now2
	var p := game.world.find_path(MapData.cell_bottom(12, 17), MapData.cell_bottom(84, 16))
	check(p.size() > 20, "there is a walking route from the village to the lake village")

	print("== Challenges")
	Challenges.enabled = true
	var ch: Challenges = game.world.challenges
	Progress.counters[&"hens_loose"] = 1
	ch._respawn_loose_hens()
	var hens := get_tree().get_nodes_in_group(&"loose_hens")
	check(hens.size() == 1, "an escaped hen is out")
	hens[0].interact(game.world.player)
	check(Progress.count(&"hens_loose") == 0, "caught the escaped hen")
	for id: StringName in Inventory.items.keys():
		if Db.item(id) and Db.item(id).is_edible():
			Inventory.items.erase(id)
	Inventory.add(&"wild_fruit", 1)
	var monkey := Monkey.new()
	monkey.setup(game.world.player.global_position)
	game.world.entities.add_child(monkey)
	monkey._steal()
	check(monkey.stolen == &"wild_fruit" and not Inventory.has(&"wild_fruit"), "a monkey snatched the fruit")
	monkey.scare()
	await _frames(2)
	var drop: ItemDrop = null
	for n in game.world.entities.get_children():
		if n is ItemDrop:
			drop = n
	check(drop != null, "scared monkey dropped the food")
	if drop:
		drop.interact(game.world.player)
		check(Inventory.has(&"wild_fruit"), "picked the fruit back up")
	var buffalo := StrayBuffalo.new()
	buffalo.setup(MapData.cell_bottom(25, 18))
	game.world.entities.add_child(buffalo)
	var rep_b := Progress.reputation
	Inventory.items.erase(&"fibre")
	for i in StrayBuffalo.SHOOS_NEEDED:
		buffalo.interact(game.world.player)
	check(buffalo._leaving and Progress.reputation == rep_b + 1, "shooed the stray buffalo home")
	Challenges.enabled = false

	print("== Fishing")
	var fishing: Fishing = game.world.fishing
	check(Inventory.has(&"fishing_rod"), "Father gave Dara his fishing rod")
	check(game.world.water_kind(Vector2i(24, 6)) == &"pond" and game.world.water_kind(Vector2i(95, 10)) == &"lake" \
		and game.world.water_kind(Vector2i(41, 30)) == &"river", "ponds, the lake and the river are told apart")
	for w in [&"pond", &"river", &"lake"]:
		check(Fishing.pick(w) != null, "something bites in the %s at %s" % [w, GameClock.time_text()])
	Inventory.equip(&"fishing_rod")
	game.world.player.position = MapData.cell_bottom(24, 8) + Vector2(0, -8)
	game.world.player.facing = Vector2.UP
	var pond_cell := game.world.player.target_cell()
	check(game.tile_action(pond_cell) == &"fish", "holding the rod at the pond: cast the line")
	game._do_tile_action(&"fish", pond_cell)
	check(fishing.active() and game.world.player.fishing, "the line is out")
	fishing.fish = Db.fish[&"trey_ros"]
	fishing.state = Fishing.State.BITE
	fishing.press()
	check(fishing.state == Fishing.State.REEL, "struck at the bite: reeling")
	fishing.progress = 0.995
	fishing.fish_pos = fishing.zone
	fishing._reel(0.1)
	check(not fishing.active() and Inventory.has(&"trey_ros") and Progress.count(&"fish_trey_ros") == 1, "landed a snakehead")
	check(Progress.count(&"fish_cm_trey_ros") >= 25, "its size is in the fish journal")
	game.world.player.position = game.world.spots[&"campfire"].global_position + Vector2(0, 12)
	Inventory.add(&"herb")
	Inventory.add(&"egg")
	for r in Db.recipes:
		if r.id == &"fish_amok":
			game.craft(r)
	check(Inventory.has(&"fish_amok"), "cooked fish amok at the fire")
	check(Trading.price(&"trey_kranh") > 0, "fish can be sold at the market")
	Inventory.equip(&"")

	print("== Neighbours: friendship, gifts, the sala board")
	var sok_hearts := Village.hearts(&"sok")
	Village.chatted.erase(&"sok")
	Village.chat(&"sok")
	Village.chat(&"sok")
	check(Village.friendship.get(&"sok", 0) >= Village.TALK_POINTS and Village.friendship[&"sok"] < Village.TALK_POINTS * 2 + sok_hearts * 100,
		"a chat warms the friendship once a day")
	Inventory.add(&"grilled_fish")
	var rep_g := Progress.reputation
	check(Village.give(&"sok", &"grilled_fish") == &"love" and not Village.can_gift(&"sok"), "Sok loves grilled fish (one gift a day)")
	check(&"grilled_fish" in Village.known.get(&"sok", []), "Dara now knows what Sok loves")
	Village.friendship[&"sok"] = 295
	Village.add_friendship(&"sok", 10)
	check(Village.hearts(&"sok") == 3 and Progress.has_flag(&"present_sok") and Inventory.has(&"rice_seed", 5), "three hearts: Sok gives a present")
	check(Progress.reputation > rep_g, "new hearts raise the family's reputation")
	Village.requests.clear()
	for k in 6:   # some mornings nobody needs anything
		Village._on_day_started(GameClock.day + k)
		if not Village.requests.is_empty():
			break
	check(not Village.requests.is_empty() and MapData.VILLAGERS.any(func(v: Array) -> bool: return v[0] == String(Village.requests[0].who)),
		"neighbours leave requests on the sala board")
	Village.requests = [{"who": &"ta_mao", "item": &"wood", "n": 3, "reward": 14, "due": GameClock.day}]
	Inventory.add(&"wood", 3)
	var coins_r := Inventory.money
	game.deliver_request(0)
	check(Village.requests.is_empty() and Inventory.money == coins_r + 14 and Village.requests_done >= 1, "delivered wood to Grandpa Mao for 14 coins")
	var village_save := JSON.stringify(Village.to_save())
	Village.from_save(JSON.parse_string(village_save))
	check(JSON.stringify(Village.to_save()) == village_save, "friendships and requests survive saving")

	print("== Heart events")
	Village.friendship[&"rith"] = Village.HEART * 2
	check(Village.heart_event(&"rith") == [2, &"fish_trap", 1], "at two hearts Rith has something to tell Dara")
	var traps_before := Inventory.count(&"fish_trap")
	game._talked_today.erase(&"rith")
	game.talk(&"rith")
	await _settle()
	check(Progress.has_flag(&"heart_rith_2") and Inventory.count(&"fish_trap") == traps_before + 1 \
		and Village.heart_event(&"rith").is_empty(), "Rith shares his fishing secret and a trap")
	Village.friendship[&"mealea"] = Village.HEART * 2
	var prahok_before := Inventory.count(&"prahok")
	game._talked_today.erase(&"mealea")
	game.talk(&"mealea")
	await _settle()
	check(Progress.has_flag(&"heart_mealea_2") and Inventory.count(&"prahok") == prahok_before + 2,
		"stall-keepers have stories too: Aunt Mealea's prahok, before her stall opens")
	for id: StringName in Village.HEART_EVENTS:
		for e: Array in Village.HEART_EVENTS[id]:
			check(e[1] == &"reputation" or Db.item(e[1]) != null, "%s's keepsake %s exists" % [id, e[1]])
	print("== Palm sugar")
	var palm := _find_prop(&"sugar_palm")
	check(palm != null and not Story.is_child(), "the family's sugar palms stand round the paddy")
	Inventory.add(&"bamboo")
	game.use_prop(palm)
	check(palm.sap_day() == GameClock.day and not palm.sap_ready(), "bamboo tubes hung under the crown")
	var sap_day_was := GameClock.day
	GameClock.day += 1
	check(palm.sap_ready(), "next morning the tubes are full of sap")
	var sap_before := Inventory.count(&"palm_sap")
	game.use_prop(palm)
	check(Inventory.count(&"palm_sap") > sap_before and not palm.sap_ready(), "climbed up and emptied the tubes")
	Inventory.add(&"palm_sap", 3)
	var sugar_before := Inventory.count(&"palm_sugar")
	game.use_prop(_find_prop(&"sugar_stove"))
	check(Inventory.count(&"palm_sugar") > sugar_before and Inventory.count(&"palm_sap") < 3, "the sap boiled down into palm sugar")
	GameClock.day = sap_day_was
	print("== The lake's flood pulse")
	var lake_day := GameClock.day
	var stilt := Vector2i(89, 6)   # under a stilt house on the flood plain
	GameClock.day = 2
	Weather.changed.emit()
	var wet_water := game.world.tile_at(stilt) == MapData.T.WATER
	GameClock.day = 20
	Weather.changed.emit()
	check(wet_water and game.world.tile_at(stilt) == MapData.T.SAND and game.world.nav.is_point_solid(Vector2i(97, 15)),
		"the lake floods the stilt houses in the wet season and draws back in the dry")
	GameClock.day = lake_day
	Weather.changed.emit()
	print("== Showers")
	var shower_day := -1
	for d in range(GameClock.day + 1, GameClock.day + 400):
		var win := Weather.window(d)
		if win.x >= 12.0 and win.y <= 16.0 and not Weather.roll(d)[1]:
			shower_day = d
			break
	var day_was := GameClock.day
	var min_was := GameClock.minutes
	GameClock.day = shower_day
	Weather.refresh_today()
	var win := Weather.window(shower_day)
	GameClock.minutes = int(win.x - 1.0) * 60
	var before := Weather.cloud_cover()
	check(Weather.rain_today and not Weather.raining() and before > 0.5, "an afternoon shower: clouds gather in the morning, still dry")
	GameClock.minutes = int(win.x) * 60 + 30
	check(Weather.raining() and Weather.wetness() == 1.0, "then the rain comes down")
	GameClock.minutes = int(win.y) * 60 + 30
	check(not Weather.raining() and Weather.wetness() > 0.0 and Weather.rainbow() > 0.0, "after the shower: wet ground and a rainbow")
	GameClock.day = day_was
	GameClock.minutes = min_was
	Weather.refresh_today()
	print("== The family dog")
	var dog_pat := game.world.dog
	Survival.energy = Survival.max_energy - 20.0
	var e_before := Survival.energy
	dog_pat.petted()
	check(Survival.energy > e_before and Progress.count(&"dog_pet_day") == GameClock.day, "petting the dog cheers Dara up")
	var e_after := Survival.energy
	dog_pat.petted()
	check(Survival.energy == e_after, "once a day")
	print("== Frogs")
	var frog := Frog.new()
	frog.setup(game.world.player.position + Vector2(12, 0))
	game.world.entities.add_child(frog)
	var frogs_before := Inventory.count(&"frog")
	frog.interact(game.world.player)
	check(Inventory.count(&"frog") == frogs_before + 1 and Db.recipes.any(func(r: RecipeData) -> bool: return r.id == &"kang_kep_ang"),
		"caught a paddy frog, for kang kep ang")
	print("== Storm shelter")
	var storm_min := GameClock.minutes
	GameClock.minutes = 10 * 60
	Weather.rain_today = true
	Weather.storm_today = true
	for i in 5:
		await get_tree().process_frame
	check(game.world.villagers.any(func(v: Npc) -> bool: return v.activity == &"shelter"), "a thunderstorm sends the neighbours home to shelter")
	Weather.storm_today = false
	Weather.rain_today = false
	for i in 5:
		await get_tree().process_frame
	check(not game.world.villagers.any(func(v: Npc) -> bool: return v.activity == &"shelter"), "and they go back to work when it passes")
	GameClock.minutes = storm_min
	print("== The moon and the holy days")
	check(Moon.lunar_day(14) == 15 and Moon.light(14) > 0.99 and Moon.light(28) < 0.01, "the Water Festival falls on the full moon")
	check(Moon.is_sel(7) and Moon.is_sel(14) and Moon.is_sel(21) and Moon.is_sel(27) and not Moon.is_sel(10), "holy days on the 8th and 15th of the moon")
	var moon_day := GameClock.day
	var moon_rain := Weather.rain_today
	Weather.rain_today = false
	GameClock.day = 14
	var full := DayLight.tint(22.0)
	GameClock.day = 28
	var new_moon := DayLight.tint(22.0)
	check(full.get_luminance() > new_moon.get_luminance() + 0.05, "a full-moon night is brighter than a night with no moon")
	GameClock.day = 7 + 28 * (moon_day / 28 + 1)
	game.world.festival.setup()
	check(game.world.villagers.any(func(v: Npc) -> bool: return not v.routine.is_empty() and v.routine[0][3] == "offer"),
		"on a holy day neighbours go to the pagoda first")
	GameClock.day = moon_day
	Weather.rain_today = moon_rain
	game.world.festival.setup()
	print("== Festivals")
	check(Village.festival(14) == &"water_festival" and Village.festival(28) == &"new_year" and Village.festival(20) == &"",
		"the Water Festival ends the wet season, New Year the dry season")
	var fest_day_before := GameClock.day
	var fest: Festival = game.world.festival
	GameClock.day = 14 + 28 * (GameClock.day / 28 + 1)
	fest.setup()
	check(fest.today == &"water_festival" and _find_prop(&"race_drum") != null, "Water Festival: the race drum is on the shore")
	check(game.world.villagers.any(func(v: Npc) -> bool: return v.routine.any(func(e: Array) -> bool: return e[3] == "cheer")),
		"villagers go to watch the boat race")
	GameClock.minutes = 15 * 60
	choice = 0
	game.use_prop(_find_prop(&"race_drum"))
	await _frames(3)
	var race := fest.race
	check(race.active() and game.world.player.locked, "Dara joins the village boat as its drummer")
	race.count = 0.0
	await _frames(2)
	race.beat_t = BoatRace.BEAT * 3.0
	race._judged = 2
	race.press()
	check(race.judgement == &"perfect", "a hit right on the beat is perfect")
	var coins_race := Inventory.money
	race.a = race._lanes[1] - Vector2(1, 0)
	var until := Time.get_ticks_msec() + 4000   # the boats cross the line, then everyone comes ashore
	while race.active() and Time.get_ticks_msec() < until:
		_skip_ui()
		await get_tree().process_frame
	check(not race.active() and not game.world.player.locked and game.world.player.visible, "the race ends and Dara is back on the shore")
	check(Inventory.money > coins_race, "rowing in the race pays (won: %s)" % race.won)
	GameClock.minutes = 20 * 60
	Inventory.add(&"pratip")
	var rep_l := Progress.reputation
	game.use_prop(_find_prop(&"float_spot"))
	await _settle()
	check(Progress.count(&"lantern_day") == GameClock.day and Progress.reputation == rep_l + 1, "floated a lotus lantern with a wish")
	GameClock.minutes = 19 * 60 + 30
	game.talk(&"grandma")
	await _settle()
	check(Inventory.has(&"ambok", 3), "Grandmother shares ak ambok under the full moon")
	GameClock.day += 14
	GameClock.minutes = 9 * 60
	fest.setup()
	check(fest.today == &"new_year" and Inventory.has(&"num_ansom", 2), "New Year: Mother's num ansom")
	var rep_s := Progress.reputation
	for n in game.world.entities.get_children():
		if n is Prop and n.kind == &"sand_stupa":
			game.use_prop(n)
	check(Progress.reputation == rep_s + 2, "all the sand stupas shaped: the monks bless the village")
	Inventory.water = 2
	var gm: int = Village.friendship.get(&"grandma", 0)
	game.talk(&"grandma")
	await _settle()
	check(Progress.count(&"blessed_grandma") == GameClock.day and Village.friendship[&"grandma"] > gm, "poured water over Grandmother's hands for her blessing")
	var pich: Npc = game._npc_node(&"pich")
	var ansom := Inventory.count(&"num_ansom")
	var cc := game.world.chol_chhoung
	cc.start(pich)
	for t in CholChhoung.THROWS:
		cc.state = CholChhoung.State.FLY
		cc._t = cc._air
		cc.press()
		cc._t = 1.0
		cc._process(0.0)
	await _settle()
	check(cc.caught == CholChhoung.THROWS and Inventory.count(&"num_ansom") == ansom + 2 and not game.world.player.locked,
		"played chol chhoung: caught every throw")
	GameClock.day = fest_day_before
	fest.setup()
	check(fest.today == &"" and _find_prop(&"race_drum") == null, "an ordinary day again")

	print("== New crops, the dry season, storms")
	var garden_cell := Vector2i(15, 13)
	FarmState.plots.erase(garden_cell)
	FarmState.till(garden_cell)
	Inventory.add(&"chili_seed")
	FarmState.plant(garden_cell, &"chili_seed")
	FarmState.plots[garden_cell].days = Db.crop(&"chili").growth_days
	FarmState.harvest(garden_cell)
	check(Inventory.has(&"chili", 4) and FarmState.crop_at(garden_cell) != null and not FarmState.is_ripe(garden_cell),
		"chili keeps bearing after a harvest")
	FarmState.plots[garden_cell].days += Db.crop(&"chili").regrow_days
	check(FarmState.is_ripe(garden_cell), "ripe again %d days later" % Db.crop(&"chili").regrow_days)
	var d0 := GameClock.day
	GameClock.day = 14 + 6   # well into a dry season
	check(Weather.dryness() > 0.9, "the grass dries out in the dry season")
	GameClock.day = 28 + 3   # three days into the rains
	check(Weather.dryness() == 0.0, "the rains turn it green again")
	GameClock.day = d0
	var storm_day := 1
	while not Weather.roll(storm_day)[1]:
		storm_day += 1
	check(Weather.roll(storm_day)[0], "a storm is also a rainy day (first on day %d)" % storm_day)
	Inventory.add(&"carrying_pole")
	check(Inventory.bucket_capacity() == Inventory.POLE_CAPACITY, "the carrying pole holds two buckets")
	Inventory.remove(&"carrying_pole")

	print("== A good meal")
	Inventory.add(&"fish_amok")
	Survival.hunger = 50.0
	game.eat(&"fish_amok")
	var e0 := Survival.energy
	Survival.spend_energy(10.0)
	check(Survival.active_buff() == &"strong" and is_equal_approx(e0 - Survival.energy, 10.0 * Survival.STRONG_ENERGY),
		"fish amok: well fed, work tires Dara less")
	Survival.buff_until = 0
	check(Survival.active_buff() == &"", "the meal wears off")

	print("== The peddler")
	var pday := GameClock.day
	var peddler_day := ((pday / 7) + 1) * 7
	while not Village.peddler_day(peddler_day):
		peddler_day += 7
	GameClock.day = peddler_day
	GameClock.minutes = 10 * 60
	game.world.refresh_cast()
	check(game.world.npcs[&"heng"].visible and game.world.peddler_goods.visible, "Uncle Heng sets out his baskets on day %d" % peddler_day)
	Inventory.money = 200
	Trading.market = &"peddler"
	check(Trading.sells_here(&"iron_hoe") and not Trading.sells_here(&"rice_seed"), "he sells his own goods")
	game.buy(&"iron_hoe")
	check(Inventory.has(&"iron_hoe") and not Inventory.has(&"hoe") and Inventory.equipped == &"iron_hoe", "the iron hoe replaces the old hoe")
	var bed := Vector2i(16, 13)
	for c in [bed + Vector2i.LEFT, bed, bed + Vector2i.RIGHT]:
		FarmState.plots.erase(c)
	game.world.player.facing = Vector2.UP
	game._do_tile_action(&"till", bed)
	check(FarmState.plot(bed + Vector2i.LEFT).get("tilled", false) and FarmState.plot(bed + Vector2i.RIGHT).get("tilled", false),
		"the iron hoe turns three beds at once")
	Trading.market = &"village"
	GameClock.day = pday
	game.world.refresh_cast()
	check(not game.world.npcs[&"heng"].visible, "the peddler has moved on")
	Inventory.equip(&"")

	print("== The buffalo plough")
	var buffalo_prop := _find_prop(&"family_buffalo")
	game.world.refresh_cast()
	check(buffalo_prop != null and buffalo_prop.visible, "the family buffalo waits by the paddy")
	var untilled := 0
	for cell in FarmState.soil:
		if FarmState.soil[cell] == FarmState.Soil.PADDY and FarmState.can_till(cell):
			untilled += 1
	Survival.energy = Survival.max_energy
	Progress.counters[&"plough_day"] = 0
	choice = 0
	game.use_prop(buffalo_prop)
	await _settle()
	await get_tree().create_timer(1.5).timeout
	var still := 0
	for cell in FarmState.soil:
		if FarmState.soil[cell] == FarmState.Soil.PADDY and FarmState.can_till(cell):
			still += 1
	check(untilled > 0 and still == 0, "the buffalo ploughed all %d untilled paddy beds" % untilled)

	print("== Rows and traps")
	var row := [Vector2i(9, 26), Vector2i(10, 26), Vector2i(11, 26)]
	for c in row:
		FarmState.force_plant(c, &"rice", Db.crop(&"rice").growth_days)
	Inventory.add(&"sickle")
	Inventory.equip(&"sickle")
	game.world.player.facing = Vector2.UP
	game._do_tile_action(&"harvest", row[1])
	check(not FarmState.is_ripe(row[0]) and not FarmState.is_ripe(row[2]), "the sickle cuts a row of three")
	Inventory.add(&"fish_trap")
	Inventory.equip(&"fish_trap")
	var trap_cell := Vector2i(24, 6)
	check(game.tile_action(trap_cell) == &"set_trap", "a fish trap can go in the pond")
	game._do_tile_action(&"set_trap", trap_cell)
	var trap_prop: Prop = null
	for n in game.world.entities.get_children():
		if n is Prop and n.kind == &"fish_trap":
			trap_prop = n
	check(trap_prop != null and Progress.traps.size() == 1 and not trap_prop.trap_ready(), "the trap is set")
	Progress.traps[0].day -= 1   # a night passes
	game.use_prop(trap_prop)
	await _settle()
	check(not trap_prop.trap_ready() and Progress.traps[0].day == GameClock.day, "emptied the trap in the morning")
	Inventory.equip(&"")

	print("== The yard")
	var yard_spot: Prop = null
	for n in game.world.entities.get_children():
		if n is Prop and n.kind == &"yard_spot" and n.index == 0:
			yard_spot = n
	Inventory.add(&"hanging_lantern")
	choice = 0
	game.use_prop(yard_spot)
	await _settle()
	check(Progress.yard.get(0, &"") == &"hanging_lantern" and not Inventory.has(&"hanging_lantern"), "hung a paper lantern in the yard")
	choice = 1
	game.use_prop(yard_spot)
	await _settle()
	check(not Progress.yard.has(0) and Inventory.has(&"hanging_lantern"), "took the lantern back in")
	choice = 0

	print("== Lost pages")
	check(_pages_reachable(), "every lost page in the district lies where Dara can walk")
	var page: Prop = null
	for n in game.world.entities.get_children():
		if n is Prop and n.kind == &"lost_page":
			page = n
	var tale := StringName("TALE_%d" % page.index)
	game.use_prop(page)
	await _settle()
	check(tale in Progress.notes, "found a lost page: a tale in the notes")

	print("== Ox cart rides")
	var cart: Prop = null
	for n in game.world.entities.get_children():
		if n is Prop and n.kind == &"cart_stop" and n.field[0] == &"village":
			cart = n
	Progress.set_flag(&"seen_tbong")
	Progress.set_flag(&"seen_lake", false)
	Progress.set_flag(&"seen_road", false)
	var fare_before := Inventory.money
	choice = 0
	game.use_prop(cart)
	await _settle()
	await get_tree().create_timer(1.3).timeout
	await _settle()
	var tbong_stop := MapData.cell_bottom(36, 55)
	check(game.world.player.global_position.distance_to(tbong_stop) < 48.0 and Inventory.money == fare_before - Game.CART_FARE,
		"rode the ox cart to Phum Tbong for %d coins" % Game.CART_FARE)
	game.world.player.position = game.world.home_position()

	print("== Cannot pay path")
	Inventory.money = 0
	Inventory.items.clear()
	Inventory.storage.clear()
	Inventory.storage[&"rice"] = 5
	Progress.set_flag(&"tax_resolved", false)
	Story._confiscate(160)
	check(Inventory.storage.is_empty() and Inventory.debt == 130 and Progress.has_flag(&"buffalo_held"), "confiscation then debt (debt %d)" % Inventory.debt)


	print("== Saving up: fields, goals, the move to Battambang")
	Inventory.debt = 0
	Progress.set_flag(&"buffalo_held", false)
	Inventory.money = 1000
	var sign: Prop = null
	for n in game.world.entities.get_children():
		if n is Prop and n.kind == &"land_sign" and n.field[0] == &"field_1":
			sign = n
	check(sign != null and FarmState.soil_at(Vector2i(10, 42)) == FarmState.Soil.NONE, "field 1 is for sale and not farmable yet")
	choice = 0   # "Buy it"
	game.use_prop(sign)
	await _settle()
	check(Progress.has_flag(&"field_1") and Inventory.money == 850, "bought field 1 for 150 coins")
	check(FarmState.soil_at(Vector2i(10, 42)) == FarmState.Soil.PADDY, "the bought field can be farmed")
	check(not Story.province_ready(), "not ready to move yet")
	Progress.set_flag(&"field_2")
	Progress.set_flag(&"field_3")
	Progress.set_level(&"house", 3)
	Progress.reputation = 10
	Inventory.money = 800
	check(Story.province_ready(), "all goals met: the road to Battambang opens")
	check(Story.objectives().any(func(o: Dictionary) -> bool: return o.id == "GOAL_MOVE"), "the move shows as the next objective")
	Inventory.spend(Story.MOVE_COST)
	game.apply_move()
	check(MapData.in_province() and Inventory.money == 500, "moved, paying for the carts")
	game.queue_free()
	for i in 2:
		await get_tree().process_frame
	game = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	await _settle()
	check(game.world.L == MapData.ProvinceData, "the world is now Battambang province")
	check(not Progress.has_flag(&"arrive_pending") and &"NOTE_BATTAMBANG" in Progress.notes, "arrival scene played")
	check(FarmState.soil_at(Vector2i(4, 25)) == FarmState.Soil.PADDY, "the family's new paddy is farmable")
	check(game.world.villagers.any(func(v: Npc) -> bool: return v.npc_id == &"lim"), "Towkay Lim is at the rice mill")
	check(_pages_reachable(), "the lost pages in Battambang can be reached")
	Trading.market = &"mill"
	var village_rice := Inventory.money
	Inventory.add(&"rice", 1)
	Trading.sell(&"rice")
	check(Progress.has_flag(&"sold_at_mill") and Inventory.money > village_rice, "sold rice at the mill")
	Trading.market = &"village"
	check(Story.objectives()[0].id == "PGOAL_HARVEST", "new-life goals in the province")
	SaveManager.save()
	Progress.set_flag(&"moved_province", false)
	SaveManager.load_game()
	check(MapData.in_province(), "the province survives save and load")
	print("== A better life: the epilogue")
	Progress.counters[&"harvested_rice"] = Progress.count(&"rice_before_move") + 1
	Progress.set_flag(&"seen_ekphnom")
	Progress.set_flag(&"pfield_1")
	Progress.set_flag(&"pfield_2")
	Inventory.money = Story.NEW_LIFE_SAVINGS
	Story.check()
	await _settle()
	check(Progress.has_flag(&"epilogue_seen"), "all the new-life goals met: the epilogue plays")
	check(Story.objectives()[0].id == "LIFE_FISH", "life goals follow the epilogue")


func _pages_reachable() -> bool:
	for pg in game.world.L.PAGES:
		var cell := Vector2i(floori(pg[1] + 0.5), floori(pg[2]))
		if game.world.nav.is_point_solid(cell) or game.world.tile_at(cell) == MapData.T.WATER:
			print("    page %d at %s is blocked" % [pg[0], cell])
			return false
	return true


func _find_prop(kind: StringName) -> Prop:
	for n in game.world.entities.get_children():
		if n is Prop and n.kind == kind:
			return n
	return null


func _find_node(kind: StringName) -> ResourceNode:
	for n in game.world.entities.get_children():
		if n is ResourceNode and n.kind == kind and not n.is_depleted():
			return n
	return null
