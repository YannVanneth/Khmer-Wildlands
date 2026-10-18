extends Node
## A long run of the real game with the clock racing: a month of days (seasons, storms,
## both festivals, the peddler, night lights) while Dara wanders about. Any script error
## shows in the output. Not part of CI (it takes a minute or two):
##   godot --path . res://tests/soak_test.tscn            (with rendering)
##   godot --headless res://tests/soak_test.tscn

const DAYS := 30

var game: Game


func _ready() -> void:
	SaveManager.path = "user://soak_test_save.json"
	SaveManager.new_game()
	SaveManager.fresh = false
	Story.chapter = Story.Chapter.FREE_PLAY
	Progress.set_flag(&"tax_resolved")
	Inventory.add(&"fishing_rod")
	Inventory.add_money(300)
	game = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	var moves := [&"move_left", &"move_right", &"move_up", &"move_down"]
	for d in DAYS:
		for step in 120:   # a day in 120 frames: the clock jumps 9 minutes a frame
			_skip_ui()
			GameClock.minutes = mini(GameClock.minutes + 9, GameClock.MIDNIGHT - 1)
			if step % 15 == 0:
				for m in moves:
					Input.action_release(m)
				Input.action_press(moves.pick_random())
			await get_tree().process_frame
		for m in moves:
			Input.action_release(m)
		GameClock.sleep(1.0)
		for i in 3:
			_skip_ui()
			await get_tree().process_frame
		print("day %d  %s  festival=%s  peddler=%s  storm=%s  requests=%d" % [GameClock.day,
			Weather.season_name(), Village.festival(), Village.peddler_day(), Weather.stormy(), Village.requests.size()])
	print("SOAK DONE")
	SaveManager.in_game = false
	SaveManager.delete_save()
	get_tree().quit()


func _skip_ui() -> void:
	if game.card.visible:
		game.card._done.emit()
	if game.morning_panel.visible:
		game.morning_panel.close()
	if game.dialogue.visible:
		if game.dialogue._typing:
			game.dialogue._typing.kill()
		game.dialogue._finish(0)
	for p in [game.inventory_panel, game.craft_panel, game.shop_panel, game.storage_panel, game.build_panel,
			game.requests_panel, game.gift_panel, game.pause_menu]:
		if p.visible:
			p.close()
