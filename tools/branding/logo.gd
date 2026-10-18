extends Node
## Renders the Hexanine Team logo (the same mark the splash screen animates: a gold hexagon
## with nine honeycomb cells — "hexa-nine") as SVG and PNGs for social media profiles.
## Run:  godot --path . res://tools/branding/logo.tscn
## Output: docs/branding/

const OUT := "res://docs/branding"
const BG := Color("1b1510")
const GOLD := "#e6bd6a"
const GOLD_DK := "#a67a38"
const RED := "#c4534a"
const CREAM := Color("f4e8cc")
const MUTED := Color("b3a58a")


## The mark as SVG, centred on (0, 0) in a 100x100 box (outer hexagon radius 30, like the splash).
static func mark_svg(background := "") -> String:
	var s := '<svg xmlns="http://www.w3.org/2000/svg" viewBox="-50 -50 100 100" width="1024" height="1024">\n'
	if background != "":
		s += '<rect x="-50" y="-50" width="100" height="100" fill="%s"/>\n' % background
	s += '<polygon points="%s" fill="none" stroke="%s" stroke-width="3.2" stroke-linejoin="round" transform="translate(1 1)"/>\n' % [_hex(Vector2.ZERO, 30), GOLD_DK]
	s += '<polygon points="%s" fill="none" stroke="%s" stroke-width="3.2" stroke-linejoin="round"/>\n' % [_hex(Vector2.ZERO, 30), GOLD]
	var cells := [Vector2(-1, -1), Vector2(0, -1.15), Vector2(1, -1), Vector2(-1, 0), Vector2(0, 0),
		Vector2(1, 0), Vector2(-1, 1), Vector2(0, 1.15), Vector2(1, 1)]
	for i in cells.size():
		var c: Vector2 = cells[i] * Vector2(13, 11)
		s += '<polygon points="%s" fill="%s"/>\n' % [_hex(c, 5.5), GOLD if i % 2 == 0 else RED]
		s += '<polygon points="%s" fill="#ffffff" fill-opacity="0.35"/>\n' % _hex(c + Vector2(-1, -1), 2.0)
	return s + "</svg>\n"


static func _hex(c: Vector2, r: float) -> String:
	var pts := PackedStringArray()
	for i in 6:
		var a := deg_to_rad(60.0 * i - 90.0)
		pts.append("%.2f,%.2f" % [c.x + cos(a) * r, c.y + sin(a) * r])
	return " ".join(pts)


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var svg := mark_svg()
	var f := FileAccess.open(OUT.path_join("hexanine_logo.svg"), FileAccess.WRITE)
	f.store_string(svg)
	f.close()
	var mark := Image.new()
	mark.load_svg_from_string(svg, 1.0)
	mark.save_png(OUT.path_join("hexanine_logo_transparent.png"))
	# raw logo: transparent, no glow, cropped tight to the artwork, 2048 px wide
	var big := Image.new()
	big.load_svg_from_string(svg, 2.6)
	big = _tight(big)
	big.resize(2048, roundi(2048.0 * big.get_height() / big.get_width()), Image.INTERPOLATE_LANCZOS)
	big.save_png(OUT.path_join("hexanine_logo_raw.png"))
	await _compose(mark, "hexanine_tiktok_profile.png", true)
	await _compose(mark, "hexanine_icon_mark_only.png", false)
	await _compose(mark, "hexanine_logo_raw_with_name.png", true, true)
	print("BRANDING DONE")
	get_tree().quit()


## 1080x1080 profile picture: dark background with a warm glow, the mark, the team name.
## Everything stays inside the centre circle that TikTok/Instagram/Facebook crop to.
func _compose(mark: Image, file: String, with_name: bool, raw := false) -> void:
	var sv := SubViewport.new()
	sv.size = Vector2i(1080, 1080) * (3 if raw else 1)   # the raw logo renders at 3x for print/banners
	sv.size_2d_override = Vector2i(1080, 1080)
	sv.size_2d_override_stretch = true
	sv.transparent_bg = raw
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	var root := Control.new()
	root.size = Vector2(1080, 1080)
	root.theme = UI.theme()
	sv.add_child(root)
	var bg := ColorRect.new()
	bg.color = BG
	bg.size = root.size
	bg.visible = not raw
	root.add_child(bg)
	var glow := TextureRect.new()   # soft lamplight behind the mark
	var grad := GradientTexture2D.new()
	grad.fill = GradientTexture2D.FILL_RADIAL
	grad.fill_from = Vector2(0.5, 0.5)
	grad.fill_to = Vector2(0.5, 0.0)
	grad.width = 1080
	grad.height = 1080
	var g := Gradient.new()
	g.set_color(0, Color(0.9, 0.62, 0.3, 0.30))
	g.set_color(1, Color(0.9, 0.62, 0.3, 0.0))
	grad.gradient = g
	glow.texture = grad
	glow.size = root.size
	glow.visible = not raw
	root.add_child(glow)
	var tex := TextureRect.new()
	tex.texture = ImageTexture.create_from_image(mark)
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var side := 760.0 if with_name else 1000.0
	tex.size = Vector2(side, side)
	tex.position = Vector2((1080 - side) / 2.0, 110.0 if with_name else 40.0)
	root.add_child(tex)
	if with_name:
		var name_lbl := Label.new()
		name_lbl.text = "H E X A N I N E"
		name_lbl.add_theme_font_size_override("font_size", 92)
		name_lbl.add_theme_color_override("font_color", Color(GOLD))
		name_lbl.add_theme_color_override("font_shadow_color", Color(GOLD_DK))
		name_lbl.add_theme_constant_override("shadow_offset_x", 4)
		name_lbl.add_theme_constant_override("shadow_offset_y", 4)
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.size = Vector2(1080, 120)
		name_lbl.position = Vector2(0, 760)
		root.add_child(name_lbl)
		var team := Label.new()
		team.text = "T E A M"
		team.add_theme_font_size_override("font_size", 44)
		team.add_theme_color_override("font_color", Color(GOLD_DK) if raw else CREAM)   # raw: readable on light and dark
		team.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		team.size = Vector2(1080, 60)
		team.position = Vector2(0, 878)
		root.add_child(team)
	for i in 3:
		await RenderingServer.frame_post_draw
	var img := sv.get_texture().get_image()
	if raw:
		img = _tight(img)
	img.save_png(OUT.path_join(file))
	sv.queue_free()


## Crops to the visible artwork with a small even margin.
static func _tight(img: Image) -> Image:
	var r := img.get_used_rect().grow(8).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	return img.get_region(r)
