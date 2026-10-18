extends "res://tools/shots/shots.gd"
## Store-page screenshots: chosen scenes of the real game under a caption banner, in English
## and Khmer, at the sizes Google Play and the App Store ask for (landscape).
## Run:  godot --path . res://tools/shots/store.tscn      Output: export/store/<locale>/<format>/

## format: [image size, the game's base size at that aspect]
const FORMATS := {
	"google_play": [Vector2i(1920, 1080), Vector2i(480, 270)],
	"iphone_6.7": [Vector2i(2796, 1290), Vector2i(585, 270)],
	"ipad_13": [Vector2i(2732, 2048), Vector2i(360, 270)],
}
## [shot (see SHOTS), English caption, Khmer caption]
const STORE := [
	["dawn_mist", "A cozy farming life in 1920s Cambodia", "ជីវិតកសិករដ៏កក់ក្ដៅ នៅកម្ពុជាឆ្នាំ ១៩២០"],
	["paddy_evening", "Grow rice through the wet and dry seasons", "ដាំស្រូវឆ្លងកាត់រដូវវស្សា និងរដូវប្រាំង"],
	["fishing", "Fish twelve kinds of Cambodian fish", "ស្ទូចត្រីខ្មែរ ១២ ប្រភេទ"],
	["night_village", "Lamplight and fireflies when night falls", "ពន្លឺចង្កៀង និងអំពិលអំពែកពេលយប់"],
	["race", "Race the boats at the Water Festival", "ប្រណាំងទូកក្នុងបុណ្យអុំទូក"],
	["yard", "Make friends and make a home", "រាប់អានអ្នកជិតខាង ហើយកសាងផ្ទះ"],
	["jungle", "Forage honey and mushrooms in a living jungle", "បេះផ្សិត និងយកទឹកឃ្មុំក្នុងព្រៃដ៏រស់រវើក"],
	["town_night", "Save up for a new life in Battambang", "សន្សំប្រាក់ ដើម្បីជីវិតថ្មីនៅបាត់ដំបង"],
]

var _banner: PanelContainer
var _caption: Label


func _ready() -> void:
	out_dir = ProjectSettings.globalize_path("res://export/store")
	sv = SubViewport.new()
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sv.size_2d_override_stretch = true
	sv.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(sv)
	_build_banner()
	for locale in ["en", "km"]:
		TranslationServer.set_locale(locale)
		for format: String in FORMATS:
			sv.size = FORMATS[format][0]
			sv.size_2d_override = FORMATS[format][1]
			var dir := out_dir.path_join(locale).path_join(format)
			DirAccess.make_dir_recursive_absolute(dir)
			var province := -1
			for i in STORE.size():
				var name: String = STORE[i][0]
				var s: Array = SHOTS[name]
				if int(s[0]) != province:
					province = int(s[0])
					await _new_game(s[0])
				_caption.text = STORE[i][1] if locale == "en" else STORE[i][2]
				await _stage(name, s)
				UI.clear(game.hud._toasts)   # no stray messages on a store page
				await get_tree().process_frame
				await RenderingServer.frame_post_draw
				sv.get_texture().get_image().save_png(dir.path_join("%d_%s.png" % [i + 1, name]))
				await _unstage()
			game.queue_free()
			game = null
			await get_tree().process_frame
	print("STORE SCREENSHOTS: ", out_dir)
	get_tree().quit()


## The caption banner across the top, above the game and its HUD.
func _build_banner() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	sv.add_child(layer)
	var root := Control.new()
	root.theme = UI.theme()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	var box := CenterContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	box.offset_top = 66
	box.offset_bottom = 100
	root.add_child(box)
	_banner = PanelContainer.new()
	_banner.add_theme_stylebox_override("panel", UI.box(Color(0.1, 0.07, 0.06, 0.88), Color("e6bd6a"), 8))
	box.add_child(_banner)
	_caption = UI.label("", Color("f4e8cc"), 16)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.add_theme_color_override("font_outline_color", Color("1b1510"))
	_caption.add_theme_constant_override("outline_size", 4)
	_banner.add_child(_caption)
