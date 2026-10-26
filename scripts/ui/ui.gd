class_name UI
## Shared theme and small widget builders. All visible text goes through tr().

const BG := Color("2b2118")
const BG_LIGHT := Color("3d3024")
const GOLD := Color("c9a25b")
const CREAM := Color("f1e7cf")
const MUTED := Color("b3a58a")
const GOOD := Color("9fd67a")
const BAD := Color("e08a6a")
const FONT_SIZE := 9

## One spacing scale for the whole UI, so gaps are consistent everywhere.
const GAP_S := 2      # inside a row (icon + text)
const GAP := 4        # between rows / buttons
const GAP_L := 8      # between sections and columns
const TITLE_SIZE := 10
const SMALL_SIZE := 8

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
	t.set_stylebox("panel", "PanelContainer", art_box("ui/panel", 11, 8))
	t.set_stylebox("panel", "Panel", art_box("ui/panel", 11, 8))
	t.set_stylebox("normal", "Button", art_box("ui/button_normal", 5, 6))
	t.set_stylebox("hover", "Button", art_box("ui/button_hover", 5, 6))
	t.set_stylebox("pressed", "Button", art_box("ui/button_pressed", 5, 6))
	t.set_stylebox("disabled", "Button", art_box("ui/button_disabled", 5, 6))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "TextEdit", CREAM)
	t.set_stylebox("normal", "TextEdit", box(Color("1a120f"), GOLD))
	t.set_color("font_color", "LineEdit", CREAM)
	t.set_color("caret_color", "LineEdit", GOLD)
	t.set_color("selection_color", "LineEdit", Color(GOLD, 0.35))
	t.set_stylebox("normal", "LineEdit", box(Color("1a120f"), Color("8a6a3a")))
	t.set_stylebox("focus", "LineEdit", box(Color("1a120f"), GOLD))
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


## A round lacquer button with an icon (touch controls, HUD shortcuts).
static func round_button(icon_path: String, size: float, on_press: Callable, tip := "") -> TextureButton:
	var b := TextureButton.new()
	b.texture_normal = Px.tex("ui/round")
	b.texture_pressed = Px.tex("ui/round_pressed")
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	b.custom_minimum_size = Vector2(size, size)
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = tip
	var ic := picture(icon_path, Vector2.ZERO)
	ic.set_anchors_preset(Control.PRESET_FULL_RECT)   # fills the button, inset below
	var inset := size * 0.24
	ic.offset_left = inset
	ic.offset_top = inset
	ic.offset_right = -inset
	ic.offset_bottom = -inset
	b.add_child(ic)
	if on_press.is_valid():
		b.pressed.connect(on_press)
		b.pressed.connect(func() -> void:
			if Game.current:
				Game.current.sfx(&"ui", -8.0))
	return b


## An item slot button: icon, count in the corner, optional caption (price) below.
static func item_slot(id: StringName, count: int, on_press: Callable, selected := false, caption := "", size := 26.0) -> Control:
	var box := vbox(0)
	var b := Button.new()
	b.custom_minimum_size = Vector2(size, size)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", art_box("ui/slot_selected" if selected else "ui/slot", 4, 2))
	b.add_theme_stylebox_override("hover", art_box("ui/slot_selected", 4, 2))
	b.add_theme_stylebox_override("pressed", art_box("ui/slot_selected", 4, 2))
	b.add_theme_stylebox_override("disabled", art_box("ui/slot", 4, 2))
	if id != &"":
		b.icon = Px.tex("icons/" + String(id))
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.tooltip_text = Db.item_name(id)
		if on_press.is_valid():
			b.pressed.connect(on_press)
			b.pressed.connect(func() -> void:
				if Game.current:
					Game.current.sfx(&"ui", -10.0))
		if count > 1:
			var n := label(str(count), Color.WHITE, 7)
			n.add_theme_color_override("font_outline_color", Color("2a1816"))
			n.add_theme_constant_override("outline_size", 3)
			n.position = Vector2(size - 10, size - 11)
			b.add_child(n)
	else:
		b.disabled = true
	box.add_child(b)
	if caption != "":
		var c := label(caption, GOLD, 7)
		c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.custom_minimum_size = Vector2(size, 0)
		box.add_child(c)
	return box


## Wraps `content` in a vertical scroll area of at most `max_h` (items lists grow long).
static func scroll(content: Control, max_h: float) -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(content.get_combined_minimum_size().x + 6, minf(content.get_combined_minimum_size().y, max_h))
	sc.add_child(content)
	return sc


## A grid container with tight spacing.
static func grid(columns: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columns
	g.add_theme_constant_override("h_separation", 2)
	g.add_theme_constant_override("v_separation", 2)
	return g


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


const KHMER_DIGITS := "០១២៣៤៥៦៧៨៩"


## Shows numbers the way the player reads them: Khmer numerals (០–៩) when the game is in
## Khmer, Western digits otherwise. Use it on any text with numbers in it that is set
## directly on a Label/Button (UI.label and UI.button already call it).
static func num(text: String) -> String:
	if not TranslationServer.get_locale().begins_with("km"):
		return text
	var out := ""
	for ch in text:
		var c := ch.unicode_at(0)
		out += KHMER_DIGITS[c - 48] if c >= 48 and c <= 57 else ch
	return out


static func label(text: String, color := CREAM, size := 0) -> Label:
	var l := Label.new()
	l.text = num(text)
	l.add_theme_color_override("font_color", color)
	if size > 0:
		l.add_theme_font_size_override("font_size", size)
	return l


static func button(text: String, on_press: Callable, min_w := 0.0) -> Button:
	var b := Button.new()
	b.text = num(text)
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
