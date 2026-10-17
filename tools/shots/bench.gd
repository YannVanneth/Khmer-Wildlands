extends Node
## A rough frame-time check of the real game in busy scenes (night lights, rain, a
## festival), with rich and simple effects. Run:  godot --path . res://tools/shots/bench.tscn

const SCENES := [["village day", 26, 20, 10 * 60, false, 2], ["village night", 28, 16, 20 * 60 + 30, false, 2],
	["storm", 26, 20, 14 * 60, true, 2], ["lake festival night", 88, 15, 20 * 60 + 30, false, 14],
	["jungle day", 60, 22, 11 * 60, false, 2]]

var game: Game


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	SaveManager.path = "user://bench_save.json"
	SaveManager.new_game()
	SaveManager.fresh = false
	Story.chapter = Story.Chapter.FREE_PLAY
	Progress.set_flag(&"tax_resolved")
	Progress.set_level(&"house", 3)
	game = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	for i in 30:
		if game.dialogue.visible: game.dialogue._finish(0)
		if game.card.visible: game.card._done.emit()
		if game.morning_panel.visible: game.morning_panel.close()
		await get_tree().process_frame
	for rich in [true, false]:
		Settings.effects = rich
		for s in SCENES:
			GameClock.day = s[5]
			game.world.festival.setup()
			Weather.rain_today = s[4]
			Weather.storm_today = s[4]
			GameClock.minutes = s[3]
			game.world.player.position = MapData.cell_bottom(s[1], s[2])
			for i in 60:
				await get_tree().process_frame
			var t0 := Time.get_ticks_usec()
			var n := 300
			for i in n:
				await get_tree().process_frame
			var ms := (Time.get_ticks_usec() - t0) / 1000.0 / n
			print("%-22s %-6s %6.2f ms/frame  (%d fps)" % [s[0], "rich" if rich else "simple", ms, roundi(1000.0 / ms)])
	Settings.effects = true
	get_tree().quit()
