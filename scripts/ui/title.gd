extends Control
## Title screen: continue the latest save, pick a save slot, change language.

var _menu: VBoxContainer
var _menu_box: CenterContainer
var _backing: PanelContainer
var _logo: VBoxContainer
var _footer: Label
var _page := &"main"          # main | slots | name
var _name_slot := 0           # the slot a new game is being named for
var _confirm_delete := 0      # slot waiting for a second tap to delete
var _t := 0.0
var _flies: Array[Vector3] = []   # fireflies over the paddy: x, y, phase


func _ready() -> void:
	SaveManager.in_game = false
	Music.refresh()
	theme = UI.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# the name of the game in the evening sky
	_logo = UI.vbox(0)
	_logo.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_logo.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_logo.offset_top = 10
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_logo)
	# the menu over the paddy fields
	_menu_box = CenterContainer.new()
	_menu_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_menu_box)
	_backing = PanelContainer.new()
	_menu_box.add_child(_backing)
	_menu = UI.vbox(3)
	_menu.custom_minimum_size = Vector2(150, 0)
	_backing.add_child(_menu)
	_footer = UI.label("", UI.MUTED, 7)
	_footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_footer.offset_top = -12
	_footer.offset_bottom = -2
	_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_footer.add_theme_color_override("font_outline_color", Color("1b1510"))
	_footer.add_theme_constant_override("outline_size", 3)
	add_child(_footer)
	for i in 18:
		_flies.append(Vector3(randf(), randf_range(0.66, 0.95), randf() * TAU))
	_build()


## The title in both scripts, the Khmer one large, with a dark outline over the sky.
func _build_logo() -> void:
	UI.clear(_logo)
	var km := TranslationServer.get_locale().begins_with("km")
	var big := UI.label("ព្រៃខ្មែរ" if km else tr("UI_GAME_TITLE"), UI.GOLD, 30)
	var small := UI.label("Khmer Wildlands" if km else "ព្រៃខ្មែរ", UI.CREAM, 12)
	var sub := UI.label(tr("UI_GAME_SUBTITLE"), Color("f4e8cc"), 8)
	for l: Label in [big, small, sub]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_outline_color", Color("2a1816"))
		l.add_theme_constant_override("outline_size", 6 if l == big else 4)
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.35))
		l.add_theme_constant_override("shadow_offset_y", 2)
		_logo.add_child(l)


func _build() -> void:
	UI.clear(_menu)
	_build_logo()
	_footer.text = UI.num(tr("UI_VERSION") % ProjectSettings.get_setting("application/config/version", "0.1.0")) \
		+ "  ·  " + tr("UI_FICTION_NOTE")
	_logo.visible = _page == &"main"
	# the main menu: a slim column over the paddy, leaving the sunset in view; the save
	# slots get a panel of their own
	_menu_box.offset_top = 150 if _page == &"main" else 0
	_menu_box.offset_bottom = -14 if _page == &"main" else 0
	_backing.self_modulate = Color(1, 1, 1, 0.0 if _page == &"main" else 0.94)
	_menu.custom_minimum_size = Vector2(128 if _page == &"main" else 150, 0)
	if _page == &"slots":
		_build_slots()
		return
	if _page == &"name":
		_build_name()
		return
	var latest := SaveManager.latest_slot()
	if latest > 0:
		_menu.add_child(UI.button(tr("UI_CONTINUE"), _play.bind(latest)))
	_menu.add_child(UI.button(tr("UI_PLAY_SLOTS"), func() -> void:
		_page = &"slots"
		_build()))
	_menu.add_child(UI.button(tr("UI_LANGUAGE"), func() -> void:
		Settings.toggle_locale()
		_build()))
	if not OS.has_feature("mobile") and not OS.has_feature("web"):
		_menu.add_child(UI.button(tr("UI_QUIT"), func() -> void: get_tree().quit()))


func _build_slots() -> void:
	var head := UI.label(tr("UI_SLOTS_TITLE"), UI.GOLD, 14)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_menu.add_child(head)
	for n in range(1, SaveManager.SLOTS + 1):
		var info := SaveManager.slot_info(n)
		var row := UI.hbox(4)
		var text := UI.label("", UI.CREAM, 8)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.custom_minimum_size = Vector2(170, 0)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(text)
		if not info.exists:
			text.text = UI.num(tr("UI_SLOT_EMPTY") % n)
			row.add_child(UI.button(tr("UI_NEW_GAME"), _ask_name.bind(n), 70))
		elif info.get("damaged", false):
			text.text = UI.num(tr("UI_SLOT_DAMAGED") % n)
			row.add_child(_delete_button(n))
		else:
			text.text = String(info.name) + " · " + UI.num(tr("UI_SLOT_INFO") % [n, info.day, info.year,
				String(info.saved_at).replace("T", " ").left(16)])
			row.add_child(UI.button(tr("UI_PLAY"), _play.bind(n), 46))
			row.add_child(_delete_button(n))
		_menu.add_child(row)
	_menu.add_child(UI.button(tr("UI_BACK"), func() -> void:
		_page = &"main"
		_confirm_delete = 0
		_build()))


## Deleting asks twice: the first tap turns the button into "Sure?".
func _delete_button(n: int) -> Button:
	var sure := _confirm_delete == n
	return UI.button(tr("UI_DELETE_SURE") if sure else tr("UI_DELETE"), func() -> void:
		if sure:
			SaveManager.delete_slot(n)
			_confirm_delete = 0
		else:
			_confirm_delete = n
		_build(), 46)


func _play(n: int) -> void:
	SaveManager.set_slot(n)
	if SaveManager.load_game():
		get_tree().change_scene_to_file("res://scenes/main.tscn")
	else:
		_build()


## A new game first asks what the main character is called (Dara unless changed).
func _ask_name(n: int) -> void:
	_name_slot = n
	_page = &"name"
	_build()


func _build_name() -> void:
	var head := UI.label(tr("UI_NAME_TITLE"), UI.GOLD, 14)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_menu.add_child(head)
	var hint := UI.label(tr("UI_NAME_TEXT"), UI.MUTED, 8)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_menu.add_child(hint)
	var edit := LineEdit.new()
	edit.text = PlayerName.DEFAULT_KM if TranslationServer.get_locale().begins_with("km") else PlayerName.DEFAULT
	edit.max_length = PlayerName.MAX_LENGTH
	edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	edit.custom_minimum_size = Vector2(0, 22)
	edit.select_all_on_focus = true
	_menu.add_child(edit)
	var start := func(_t := "") -> void: _new_game(_name_slot, edit.text)
	edit.text_submitted.connect(start)
	var row := UI.hbox(UI.GAP)
	var back := UI.button(tr("UI_BACK"), func() -> void:
		_page = &"slots"
		_build(), 50)
	row.add_child(back)
	var go := UI.button(tr("UI_NAME_START"), start)
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(go)
	_menu.add_child(row)
	if not DisplayServer.is_touchscreen_available():   # on phones the keyboard opens on a tap
		edit.grab_focus.call_deferred()


func _new_game(n: int, player_name := PlayerName.DEFAULT) -> void:
	SaveManager.set_slot(n)
	SaveManager.new_game()
	Progress.set_player_name(player_name)
	SaveManager.fresh = true
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


## Dusk over Trapeang Chhuk: setting sun, the pagoda and sugar palms against the
## sky, the family house, paddies reflecting the light, lotuses in front.
func _draw() -> void:
	var r := get_viewport_rect()
	var w := r.size.x
	var h := r.size.y
	var bands := [Color("2f2f5c"), Color("54406e"), Color("8f4f72"), Color("c8676f"), Color("e9925f"), Color("f4bf78")]
	var bh := h * 0.58 / bands.size()
	for i in bands.size():
		draw_rect(Rect2(0, i * bh, w, bh + 1), bands[i])
	var horizon := h * 0.58
	for i in 40:   # the first stars
		var sx := fmod(i * 131.7, w)
		var sy := fmod(i * 47.3, h * 0.22)
		var tw := 0.4 + 0.6 * absf(sin(_t * 0.8 + i))
		draw_rect(Rect2(sx, sy, 1, 1), Color(1, 0.95, 0.85, tw * (1.0 - sy / (h * 0.22))))
	# setting sun, slowly sinking
	var sun := Vector2(w * 0.66, horizon - 18 + sin(_t * 0.2) * 2)
	draw_circle(sun, 26, Color(1, 0.85, 0.55, 0.25))
	draw_circle(sun, 18, Color("ffd98a"))
	# far tree line and silhouettes
	draw_rect(Rect2(0, horizon - 10, w, 12), Color("3b3048"))
	for x in range(0, int(w), 14):
		draw_circle(Vector2(x + 7, horizon - 10), 8 + (x * 13 % 5), Color("3b3048"))
	draw_set_transform(Vector2(w * 0.28, horizon + 1), 0, Vector2(0.9, 0.9))
	Px.sprite(self, "objects/pagoda")
	draw_set_transform(Vector2.ZERO)
	for i in 5:
		draw_set_transform(Vector2(w * (0.05 + i * 0.11) + (i % 2) * 9, horizon + 4 - (i % 2) * 3))
		Px.sugar_palm(self)
	draw_set_transform(Vector2.ZERO)
	# paddies with the sky reflected in the water
	draw_rect(Rect2(0, horizon, w, h - horizon), Color("3e5a4a"))
	for k in 6:
		var y := horizon + 6 + k * 13
		draw_rect(Rect2(0, y, w, 9), Color("c8676f").lerp(Color("3e5a4a"), 0.45 + k * 0.08))
		draw_rect(Rect2(0, y + 9, w, 1), Color("8a7a52"))
	var ref := Vector2(sun.x, horizon + 12)
	for k in 5:
		var ww := 30.0 - k * 4 + sin(_t * 2 + k) * 3
		draw_rect(Rect2(ref.x - ww / 2, ref.y + k * 6, ww, 2), Color(1, 0.85, 0.55, 0.5 - k * 0.08))
	draw_set_transform(Vector2(w * 0.86, horizon + 30))
	Px.stilt_house(self, 3, 64)
	Px.sprite(self, "objects/house_lit", 3, 4)   # the lamps are lit at home
	draw_set_transform(Vector2.ZERO)
	var home := Vector2(w * 0.86, horizon + 30)
	for p in Px.lit_spots("objects/house_lit", 4):
		draw_circle(home + p, 7, Color(1, 0.7, 0.35, 0.18))
	for f in _flies:   # fireflies over the paddy
		var fp := Vector2(f.x * w + sin(_t * 0.4 + f.z) * 12.0, f.y * h + cos(_t * 0.6 + f.z) * 5.0)
		var a := clampf(sin(_t * 1.7 + f.z * 3.0) * 1.5, 0.0, 1.0)
		draw_circle(fp, 2.5, Color(0.7, 0.9, 0.3, 0.2 * a))
		draw_rect(Rect2(fp.round(), Vector2.ONE), Color(0.95, 1.0, 0.55, a))
	# lotuses in the foreground
	for i in 7:
		var lx := fmod(i * 97.0 + 20.0, w)
		var ly := h - 18 + (i % 3) * 5
		draw_circle(Vector2(lx, ly), 6, Color("3f7a45"))
		draw_circle(Vector2(lx + 1, ly - 4 + sin(_t + i) * 0.6), 2.5, Color("f2a7bd"))
	# birds flying home
	for i in 4:
		var bx := fmod(_t * 14.0 + i * 61.0, w + 40.0) - 20.0
		draw_set_transform(Vector2(bx, h * 0.16 + i * 8 + sin(_t * 3 + i) * 2))
		Px.bird(self, int(_t * 5.0) + i)
	draw_set_transform(Vector2.ZERO)
