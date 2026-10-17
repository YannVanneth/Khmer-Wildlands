extends Control
## Title screen: continue the latest save, pick a save slot, change language.

var _menu: VBoxContainer
var _page := &"main"          # main | slots
var _confirm_delete := 0      # slot waiting for a second tap to delete
var _t := 0.0


func _ready() -> void:
	SaveManager.in_game = false
	Music.refresh()
	theme = UI.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var backing := PanelContainer.new()
	backing.self_modulate = Color(1, 1, 1, 0.94)
	center.add_child(backing)
	_menu = UI.vbox(4)
	_menu.custom_minimum_size = Vector2(220, 0)
	backing.add_child(_menu)
	_build()


func _build() -> void:
	UI.clear(_menu)
	if _page == &"slots":
		_build_slots()
		return
	var title := UI.label(tr("UI_GAME_TITLE"), UI.GOLD, 22)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_menu.add_child(title)
	var khmer := UI.label("ព្រៃខ្មែរ", UI.CREAM, 14)
	khmer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_menu.add_child(khmer)
	_menu.add_child(UI.divider(180))
	var sub := UI.label(tr("UI_GAME_SUBTITLE"), UI.MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_menu.add_child(sub)
	_menu.add_child(Control.new())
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
	var version := UI.label(tr("UI_VERSION") % ProjectSettings.get_setting("application/config/version", "0.1.0"), UI.MUTED, 7)
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_menu.add_child(version)
	var note := UI.label(tr("UI_FICTION_NOTE"), UI.MUTED, 7)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_menu.add_child(note)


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
			row.add_child(UI.button(tr("UI_NEW_GAME"), _new_game.bind(n), 70))
		elif info.get("damaged", false):
			text.text = UI.num(tr("UI_SLOT_DAMAGED") % n)
			row.add_child(_delete_button(n))
		else:
			text.text = UI.num(tr("UI_SLOT_INFO") % [n, info.day, info.year, String(info.saved_at).replace("T", " ").left(16)])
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


func _new_game(n: int) -> void:
	SaveManager.set_slot(n)
	SaveManager.new_game()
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
	draw_set_transform(Vector2.ZERO)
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
