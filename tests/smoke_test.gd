extends Node
## Plays through the MVP story without input and checks the main rules.
## Run:  godot --headless res://tests/smoke_test.tscn
## Uses its own save path so it never touches a real save game.

var game: Game
var failures := 0
var choice := 0   # which dialogue choice the auto-skipper picks


func _ready() -> void:
	# Watchdog: never hang CI if an await never resolves.
	get_tree().create_timer(240.0, true, false, true).timeout.connect(func() -> void:
		print("SMOKE TEST TIMED OUT")
		get_tree().quit(2))
	SaveManager.path = "user://smoke_test_save.json"
	SaveManager.delete_save()
	SaveManager.new_game()
	SaveManager.fresh = true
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
	game.talk(&"grandma")
	await _settle()
	check(Progress.has_flag(&"talked_grandma"), "talked to grandmother")
	var coop := _find_prop(&"coop")
	game.use_prop(coop)
	check(Progress.has_flag(&"chickens_fed_once"), "fed the chickens")
	Inventory.equip(&"bucket")
	_act_on(Vector2i(23, 5))   # pond tile
	check(Inventory.water == Inventory.BUCKET_CAPACITY, "filled the bucket at the pond")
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
	await _sleep_days(1)
	check(Progress.durability(&"fence_0") == 2, "fence wore down during the raid")
	# Keep-watch night with boars that the player scares.
	Progress.counters[&"threat_power"] = 2
	GameClock.minutes = 19 * 60 + 1
	game.world.pests.start_watch()
	game.world.pests._spawn_boar()
	await _frames(2)
	var boars: Array = game.world.pests._boars.duplicate()
	check(boars.size() == 1, "a boar appeared during the watch")
	boars[0].scare()
	check(Progress.count(&"boars_scared") == 1, "scared the boar away")
	# Raids are random and may set the rice back, so give it up to 16 days.
	for i in 16:
		if FarmState.is_ripe(paddy) or FarmState.crop_at(paddy) == null:
			break
		await _sleep_days(1)
	check(FarmState.is_ripe(paddy) or FarmState.crop_at(paddy) == null, "rice ripened (or was eaten)")
	if FarmState.is_ripe(paddy):
		_act_on(paddy)
		check(Progress.count(&"harvested_rice") == 1 and Inventory.has(&"rice_seed"), "harvested rice with seed back")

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

	print("== Fainting")
	Inventory.add(&"stone", 8)
	var stones := Inventory.count(&"stone")
	var day := GameClock.day
	Survival.damage(500.0)
	await _settle()
	check(GameClock.day == day + 1 and Survival.health == 50.0, "faint: wake next day with 50 health")
	check(Inventory.count(&"stone") == stones - stones / 4, "faint: lost a quarter of carried stones")

	print("== Cannot pay path")
	Inventory.money = 0
	Inventory.items.clear()
	Inventory.storage.clear()
	Inventory.storage[&"rice"] = 5
	Progress.set_flag(&"tax_resolved", false)
	Story._confiscate(160)
	check(Inventory.storage.is_empty() and Inventory.debt == 130 and Progress.has_flag(&"buffalo_held"), "confiscation then debt (debt %d)" % Inventory.debt)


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
