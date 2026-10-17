class_name UI
## Shared theme and small widget builders. All visible text goes through tr().

const BG := Color("2b2118")
const BG_LIGHT := Color("3d3024")
const GOLD := Color("c9a25b")
const CREAM := Color("f1e7cf")
const MUTED := Color("b3a58a")
const GOOD := Color("9fd67a")
const BAD := Color("e08a6a")
const FONT_SIZE := 10

static var _theme: Theme


static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	var latin: FontFile = load("res://fonts/NotoSans-Regular.ttf")
	var khmer: FontFile = load("res://fonts/NotoSansKhmer-Regular.ttf")
	latin.fallbacks = [khmer]
	t.default_font = latin
	t.default_font_size = FONT_SIZE
	t.set_color("font_color", "Label", CREAM)
	t.set_constant("line_spacing", "Label", 1)
	# Lacquer-and-gold panels with kbach corner spirals; carved-wood buttons.
	t.set_stylebox("panel", "PanelContainer", art_box("ui/panel", 11, 9))
	t.set_stylebox("panel", "Panel", art_box("ui/panel", 11, 9))
	t.set_stylebox("normal", "Button", art_box("ui/button_normal", 5, 6))
	t.set_stylebox("hover", "Button", art_box("ui/button_hover", 5, 6))
	t.set_stylebox("pressed", "Button", art_box("ui/button_pressed", 5, 6))
	t.set_stylebox("disabled", "Button", art_box("ui/button_disabled", 5, 6))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "TextEdit", CREAM)
	t.set_stylebox("normal", "TextEdit", box(Color("1a120f"), GOLD))
	t.set_color("font_outline_color", "Button", Color("2a1816"))
	t.set_constant("outline_size", "Button", 2)
	t.set_color("font_color", "Button", CREAM)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", GOLD)
	t.set_color("font_disabled_color", "Button", Color("7d7263"))
	t.set_stylebox("background", "ProgressBar", box(Color("1a140f"), Color("1a140f"), 0))
	t.set_stylebox("panel", "TabContainer", box(BG, GOLD))
	var grabber := StyleBoxFlat.new()
	grabber.bg_color = GOLD
	t.set_stylebox("grabber", "VScrollBar", grabber)
	t.set_stylebox("grabber_highlight", "VScrollBar", grabber)
	t.set_stylebox("scroll", "VScrollBar", box(Color("1a140f"), Color("1a140f"), 0))
	_theme = t
	return t


## A nine-slice StyleBox from a UI texture (texture margin m, content margin pad).
static func art_box(path: String, m: int, pad: int) -> StyleBox:
	var tex := Px.tex(path)
	if tex == null:
		return box(BG, GOLD)
	var s := StyleBoxTexture.new()
	s.texture = tex
	s.set_texture_margin_all(m)
	s.set_content_margin_all(pad)
	s.content_margin_top = pad - 1
	s.content_margin_bottom = pad - 1
	return s


## A small fixed-size picture (icons, portraits) from res://art.
static func picture(path: String, size: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = Px.tex(path)
	r.custom_minimum_size = size
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## A button with an icon on the left of its text.
static func icon_button(icon_path: String, text: String, on_press: Callable, min_w := 0.0) -> Button:
	var b := button(text, on_press, min_w)
	b.icon = Px.tex(icon_path)
	b.expand_icon = false
	return b


## The kbach ornament divider line.
static func divider(width := 120.0) -> TextureRect:
	var d := picture("ui/divider", Vector2(width, 9))
	d.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	return d


static func box(bg: Color, border: Color, margin := 4) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(2)
	s.content_margin_left = margin + 2
	s.content_margin_right = margin + 2
	s.content_margin_top = margin
	s.content_margin_bottom = margin
	return s


static func label(text: String, color := CREAM, size := 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", color)
	if size > 0:
		l.add_theme_font_size_override("font_size", size)
	return l


static func button(text: String, on_press: Callable, min_w := 0.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, 22)   # comfortable for thumbs on phones
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(on_press)
	b.pressed.connect(func() -> void:
		if Game.current:
			Game.current.sfx(&"ui", -8.0))
	return b


static func vbox(sep := 3) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


static func hbox(sep := 4) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


static func clear(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()


## A small Control that draws an item's placeholder icon.
static func icon(id: StringName, scale := 1.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(16, 16) * scale
	c.draw.connect(func() -> void: Px.item_icon(c, id, c.size / 2.0, scale))
	return c


static func cost_text(cost: Dictionary, money := 0) -> String:
	var parts: PackedStringArray = []
	for id in cost:
		parts.append("%s %d/%d" % [Db.item_name(id), Inventory.count(id), cost[id]])
	if money > 0:
		parts.append("%s %d/%d" % [TranslationServer.translate("UI_COINS"), Inventory.money, money])
	return ", ".join(parts)
