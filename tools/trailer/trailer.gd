extends Node
## A ~33-second vertical (1080x1920) promo trailer for TikTok / Reels / Shorts, played by
## script with the real game. Every frame is saved as a PNG; tools/trailer/render.sh joins
## them with music into an MP4. Run:  tools/trailer/render.sh
##
## The game renders inside a SubViewport (so the window manager can't resize the capture),
## at the game's 480-wide base size stretched to 1080x1920, like on a phone held upright.

const SIZE := Vector2i(1080, 1920)
const BASE := Vector2i(480, 853)
const BG := Color("1b1510")
const GOLD := Color("e6bd6a")
const CREAM := Color("f4e8cc")

var out_dir := ""
var sv: SubViewport
var game: Game
var overlay: CanvasLayer
var _fade: ColorRect
var _caption: PanelContainer
var _cap_km: Label
var _cap_en: Label
var _frame := 0
var _recording := false
var _cues: PackedStringArray = []   # "sound seconds" for render.sh


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	out_dir = args[0] if args.size() > 0 else OS.get_user_data_dir().path_join("trailer")
	DirAccess.make_dir_recursive_absolute(out_dir)
	sv = SubViewport.new()
	sv.size = SIZE
	sv.size_2d_override = BASE
	sv.size_2d_override_stretch = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sv.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(sv)
	_build_overlay()
	RenderingServer.frame_post_draw.connect(_grab)
	_play()


# --- capture -----------------------------------------------------------------------

func _grab() -> void:
	if not _recording:
		return
	var img := sv.get_texture().get_image()
	img.save_png(out_dir.path_join("frame_%05d.png" % _frame))
	_frame += 1


func _wait(secs: float) -> void:
	for i in roundi(secs * 30.0):   # run with --fixed-fps 30: one frame = 1/30 s of video
		await get_tree().process_frame


# --- overlay: captions, fades, end card ------------------------------------------------

func _build_overlay() -> void:
	overlay = CanvasLayer.new()
	overlay.layer = 60
	sv.add_child(overlay)
	var root := Control.new()
	root.theme = UI.theme()
	root.size = Vector2(BASE)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(root)
	_caption = PanelContainer.new()
	_caption.add_theme_stylebox_override("panel", UI.box(Color(0.1, 0.07, 0.06, 0.86), GOLD, 10))
	_caption.position = Vector2(30, 140)
	_caption.custom_minimum_size = Vector2(BASE.x - 60, 0)
	_caption.modulate.a = 0.0
	root.add_child(_caption)
	var v := UI.vbox(2)
	_caption.add_child(v)
	_cap_km = UI.label("", GOLD, 24)
	_cap_en = UI.label("", CREAM, 15)
	for l in [_cap_km, _cap_en]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.size = Vector2(BASE)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_fade)


func _say(km: String, en: String) -> void:
	_cap_km.text = UI.num(km)
	_cap_en.text = en
	_caption.position.y = 150
	var t := create_tween().set_parallel()
	t.tween_property(_caption, "modulate:a", 1.0, 0.3)
	t.tween_property(_caption, "position:y", 130.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _unsay() -> void:
	create_tween().tween_property(_caption, "modulate:a", 0.0, 0.25)


func _fade_to(a: float, secs := 0.25) -> void:
	var t := create_tween()
	t.tween_property(_fade, "color:a", a, secs)
	await t.finished


# --- the game --------------------------------------------------------------------------

func _new_game(province: bool) -> void:
	if game:
		game.queue_free()
		await get_tree().process_frame
	SaveManager.path = "user://trailer_save.json"
	SaveManager.new_game()
	SaveManager.fresh = false
	TranslationServer.set_locale("km")
	Settings.set_zoom(1.5, false)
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
	GameClock.day = 2
	GameClock.minutes = 6 * 60
	Weather.rain_today = false
	game = load("res://scenes/main.tscn").instantiate()
	sv.add_child(game)
	await get_tree().process_frame
	await get_tree().process_frame
	game.touch.visible = false
	for i in 30:   # click away anything the game shows on start
		if game.dialogue.visible: game.dialogue._finish(0)
		if game.card.visible: game.card._done.emit()
		if game.morning_panel.visible: game.morning_panel.close()
		await get_tree().process_frame
	Weather.rain_today = false


func _at(x: float, y: float, minutes: int, hud := false, zoom := 2.5) -> void:
	GameClock.minutes = minutes
	game.world.player.camera.zoom = Vector2.ONE * zoom   # close enough to read on a phone
	game.world.player.position = MapData.cell_bottom(x, y)
	game.world.player.reset_physics_interpolation()
	game.hud.visible = hud
	game.world.player.facing = Vector2.DOWN


func _walk(action: StringName, secs: float) -> void:
	Input.action_press(action)
	await _wait(secs)
	Input.action_release(action)


## A sound for the video at this moment (render.sh mixes them in at these times).
func _cue(sound: String, delay := 0.0) -> void:
	_cues.append("%s %.2f" % [sound, _frame / 30.0 + delay])


func _play() -> void:
	await _new_game(false)
	# ripe rice along the paddy for the harvest shot
	for x in range(4, 16):
		for y in range(22, 25):
			FarmState.force_plant(Vector2i(x, y), &"rice", 8)
	Inventory.add(&"fishing_rod")
	_recording = true

	# 1 — dawn: mist on the paddy, egrets wading, the village waking up
	_at(11, 23, 5 * 60 + 55, false, 2.0)
	for p in [Vector2(6, 26), Vector2(9, 27.5), Vector2(14, 26.5)]:
		var e := Egret.new()
		e.setup(MapData.cell_bottom(p.x, p.y))
		e.add_to_group(&"egrets")
		game.world.entities.add_child(e)
	await _fade_to(0.0, 0.6)
	_cue("rooster")
	_say("កម្ពុជា ឆ្នាំ ១៩២០", "Cambodia, 1920s")
	await _wait(1.0)
	await _walk(&"move_down", 0.7)   # the egrets take off as Dara comes
	await _wait(1.2)
	_unsay()
	await _fade_to(1.0)

	# 2 — harvest rice
	_at(4, 25, 8 * 60 + 10, true)
	await _fade_to(0.0)
	_say("ដាំស្រូវ ច្រូតស្រូវ ចិញ្ចឹមគ្រួសារ", "Plant, grow and harvest rice for your family")
	_cue("harvest", 0.4)
	Input.action_press(&"move_right")
	for i in 9:
		await _wait(0.33)
		var feet: Vector2 = game.world.player.global_position - Vector2(0, 2)   # feet sit on the cell's bottom edge
		var cell := Vector2i((feet / MapData.TILE).floor()) + Vector2i(0, -1)
		if FarmState.is_ripe(cell):
			game._do_tile_action(&"harvest", cell)
	Input.action_release(&"move_right")
	_unsay()
	await _fade_to(1.0)

	# 3 — fishing at the lotus pond: a snakehead on the line
	_at(24, 8.2, 16 * 60 + 30, true, 2.3)
	game.world.player.facing = Vector2.UP
	Inventory.equip(&"fishing_rod")
	await _fade_to(0.0)
	_say("ស្ទូចត្រីក្នុងត្រពាំង ទន្លេ និងបឹង", "Fish the ponds, rivers and the great lake")
	var fishing: Fishing = game.world.fishing
	fishing.start()
	_cue("cast")
	await _wait(1.0)
	fishing.fish = Db.fish[&"trey_ros"]
	fishing.state = Fishing.State.BITE
	_cue("bite")
	await _wait(0.35)
	fishing.press()
	for i in 150:
		if not fishing.active():
			break
		fishing.fish_pos = fishing.zone + sin(i * 0.15) * 0.05   # Dara keeps the fish in the zone
		await get_tree().process_frame
	_cue("catch")
	await _wait(1.6)
	Inventory.equip(&"")
	_unsay()
	await _fade_to(1.0)

	# 4 — neighbours: a gift for Pich, hearts rising
	GameClock.minutes = 9 * 60 + 30
	var pich: Npc = game._npc_node(&"pich")
	_at(pich.global_position.x / MapData.TILE + 1.2, pich.global_position.y / MapData.TILE - 1.0, 9 * 60 + 30, true, 2.5)
	await _wait(0.1)
	await _fade_to(0.0)
	_say("រាប់អានអ្នកជិតខាង", "Make friends with your neighbours")
	await _wait(0.6)
	pich.facing = (game.world.player.global_position - pich.global_position).normalized()
	pich.bubble(tr("GIFT_LOVE_1"), 2.2)
	Fx.hearts(game.world.entities, pich.global_position + Vector2(0, -24), 5)
	_cue("gift")
	await _wait(2.0)
	_unsay()
	await _fade_to(1.0)

	# 5 — a monsoon storm
	Weather.rain_today = true
	Weather.storm_today = true
	_at(27, 20, 14 * 60, false, 2.0)
	await _fade_to(0.0)
	_say("ខ្យល់ព្យុះរដូវវស្សា", "Monsoon storms roll in")
	await _wait(0.5)
	game.world.atmosphere._strike()
	_cue("thunder", 0.7)
	await _wait(2.0)
	_unsay()
	await _fade_to(1.0)
	Weather.storm_today = false

	# 5b — the shower passes: a rainbow over the paddy
	Weather.rain_from = 12.0
	Weather.rain_to = 14.5
	_at(10, 21, 15 * 60 + 5, false, 1.6)
	await _wait(0.2)
	await _fade_to(0.0)
	_say("ហើយឥន្ទធនូក្រោយភ្លៀង", "…and rainbows after the rain")
	await _walk(&"move_right", 1.4)
	await _wait(0.6)
	_unsay()
	await _fade_to(1.0)
	Weather.rain_today = false

	# 5c — the jungle: forest giants, ferns, a hornbill whooshing over
	_at(49, 24.4, 10 * 60, false, 2.0)
	await _wait(0.2)
	var jungle := game.world.jungle
	jungle.hornbill = {"pos": game.world.player.global_position + Vector2(-150, -70), "vel": Vector2(48, 6), "t": 0.0, "heard": true}
	await _fade_to(0.0)
	_say("ស្វែងរកអាហារក្នុងព្រៃដ៏រស់រវើក", "Forage in a living jungle")
	_cue("wings", 1.2)
	await _walk(&"move_right", 2.2)
	await _wait(0.4)
	_unsay()
	await _fade_to(1.0)

	# 6 — night falls: lamplight in the windows, fireflies
	_at(28, 17, 20 * 60 + 40, false, 2.0)
	await _wait(0.6)
	await _fade_to(0.0)
	_say("ពន្លឺចង្កៀងពេលយប់", "Lamplight and fireflies when night falls")
	await _walk(&"move_left", 1.6)
	await _wait(0.8)
	_unsay()
	await _fade_to(1.0)

	# 7 — the Water Festival boat race
	GameClock.day = 14
	game.world.festival.setup()
	_at(96, 14, 15 * 60, true, 2.2)
	await _wait(0.2)
	var race := game.world.festival.race
	race.start()
	race.count = 0.0
	await _fade_to(0.0)
	_say("ប្រណាំងទូកក្នុងបុណ្យអុំទូក", "Race the boats at the Water Festival")
	var hit := 1
	for i in 120:   # Dara beats the drum right on every beat
		if race.state == BoatRace.State.RACE and race.beat_t >= hit * BoatRace.BEAT:
			race.press()
			hit += 1
		await get_tree().process_frame
	_unsay()
	await _fade_to(1.0)
	race.abort()

	# 8 — lotus lanterns on the lake at night
	_at(89, 14.4, 20 * 60 + 40, false, 2.0)   # at the end of the pier
	game.world.player.facing = Vector2.UP
	game.world.festival.float_lantern(game.world.player.global_position + Vector2(0, -22))
	await _wait(1.0)
	await _fade_to(0.0)
	_say("បណ្ដែតប្រទីបលើទឹក", "Float lotus lanterns on the water")
	await _wait(2.4)
	_unsay()
	await _fade_to(1.0)

	# 9 — the move to Battambang: the town in the evening
	_recording = false
	await _new_game(true)
	_at(64, 22, 18 * 60 + 50, false, 2.2)
	await _wait(0.2)
	_recording = true
	await _fade_to(0.0)
	_say("សន្សំប្រាក់ ហើយផ្លាស់ទៅបាត់ដំបង", "Save up… and start a new life in Battambang")
	await _walk(&"move_right", 2.4)
	await _wait(0.5)
	_unsay()
	await _fade_to(1.0)

	# 10 — end card
	game.queue_free()
	game = null
	await _end_card()
	_recording = false
	SaveManager.delete_save()
	var f := FileAccess.open(out_dir.path_join("cues.txt"), FileAccess.WRITE)
	f.store_string("\n".join(_cues) + "\n")
	f.close()
	print("TRAILER FRAMES: ", _frame)
	get_tree().quit()


func _end_card() -> void:
	var card := Control.new()
	card.theme = UI.theme()
	card.size = Vector2(BASE)
	overlay.add_child(card)
	overlay.move_child(card, 0)   # under the fade
	var bg := ColorRect.new()
	bg.color = BG
	bg.size = Vector2(BASE)
	card.add_child(bg)
	var v := UI.vbox(8)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size = Vector2(BASE)
	card.add_child(v)
	var icon := TextureRect.new()
	icon.texture = load("res://icon.png")
	icon.custom_minimum_size = Vector2(150, 150)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	v.add_child(icon)
	for row in [["ព្រៃខ្មែរ", GOLD, 40], ["Khmer Wildlands", CREAM, 26], ["", CREAM, 6],
			["ហ្គេមធ្វើស្រែ ក្នុងកម្ពុជាឆ្នាំ ១៩២០", GOLD, 15], ["A cozy farming adventure in 1920s Cambodia", CREAM, 12],
			["", CREAM, 6], ["មកដល់ឆាប់ៗ · Coming soon on", CREAM, 14], ["BADGES", CREAM, 0], ["", CREAM, 4],
			["by Hexanine Team", UI.MUTED, 12]]:
		if row[0] == "BADGES":
			v.add_child(_store_badges())
			continue
		var l := UI.label(row[0], row[1], row[2])
		l.text = row[0]   # as written: Khmer lines already use Khmer numerals, English keeps 1920s
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if row[0] == "by Hexanine Team":   # the studio mark above the credit, as on the TikTok profile
			var mark := TextureRect.new()
			mark.texture = load("res://docs/branding/hexanine_logo_transparent.png")
			mark.custom_minimum_size = Vector2(56, 56)
			mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			v.add_child(mark)
		v.add_child(l)
	icon.pivot_offset = Vector2(75, 75)
	icon.scale = Vector2(0.6, 0.6)
	create_tween().tween_property(icon, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# keep everything inside TikTok's safe area (its caption covers the bottom, buttons the right)
	v.position.y = -70
	await _fade_to(0.0, 0.4)
	await _wait(4.4)


## The official "Get it on Google Play" and "Download on the App Store" badges, unmodified,
## side by side at the same visible height (as both stores' badge guidelines ask).
func _store_badges() -> HBoxContainer:
	const H := 44.0   # visible badge height in base pixels (≈ 99 px in the 1080-wide video)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)   # clear space between the badges
	var gp := Image.load_from_file(ProjectSettings.globalize_path("res://tools/trailer/badges/google_play_en.png"))
	gp = gp.get_region(gp.get_used_rect())   # the PNG ships with transparent padding; keep the badge itself
	var ap := Image.new()
	ap.load_svg_from_string(FileAccess.get_file_as_string("res://tools/trailer/badges/app_store_black_en.svg"), 8.0)
	for img in [gp, ap]:
		var t := TextureRect.new()
		t.texture = ImageTexture.create_from_image(img)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR   # smooth vector-like edges, not pixel art
		t.custom_minimum_size = Vector2(H * img.get_width() / float(img.get_height()), H)
		row.add_child(t)
	return row
