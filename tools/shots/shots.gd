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
	"lake": [false, 88, 18, 16 * 60, 1.0, false, false],
	"town": [true, 72, 22, 10 * 60, 1.0, false, true],
	"town_night": [true, 72, 22, 20 * 60, 1.0, false, false],
	"fishing": [false, 24, 7.4, 16 * 60, 1.5, false, true],
}

var out_dir := ""
var sv: SubViewport
var game: Game


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	out_dir = args[0] if args.size() > 0 else OS.get_user_data_dir().path_join("shots")
	var only := args.slice(1)
	DirAccess.make_dir_recursive_absolute(out_dir)
	sv = SubViewport.new()
	sv.size = SIZE
	sv.size_2d_override = BASE
	sv.size_2d_override_stretch = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sv.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(sv)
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
	Weather.rain_today = s[5]
	Weather.storm_today = name == "storm"
	GameClock.minutes = s[3]
	game.world.player.position = MapData.cell_bottom(s[1], s[2])
	game.world.player.reset_physics_interpolation()
	game.world.player.camera.zoom = Vector2.ONE * float(s[4])
	game.world.player.camera.reset_smoothing()
	game.hud.visible = s[6]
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
	for i in 45:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	sv.get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
