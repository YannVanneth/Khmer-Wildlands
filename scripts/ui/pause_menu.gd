extends Modal
## Pause menu pages: main, settings, history notes, and the district map with goals.

enum Page { MAIN, SETTINGS, NOTES, MAP, FISH, FRIENDS, CALENDAR, GUIDE, SUPPORT }
## The field guide: what there is to do, and how (icon, GUIDE_<KEY> title, GUIDE_<KEY>_DESC).
const GUIDE := [["icons/rice", "RICE"], ["icons/fishing_rod", "FISHING"], ["icons/fish_trap", "TRAPS"],
	["icons/palm_sugar", "SUGAR"], ["icons/wild_honey", "HONEY"], ["icons/mushroom", "MUSHROOMS"],
	["ui/icon_gift", "FRIENDS"], ["ui/icon_board", "REQUESTS"], ["ui/moon_4", "SEL"],
	["icons/pratip", "FESTIVALS"], ["icons/silk_krama", "PEDDLER"], ["icons/ox_cart", "CARTS"], ["icons/frog", "FROGS"]]

## Map colours per tile type (MapData.T order).
const MAP_COLORS := ["8cbf63", "dcbc8c", "6fb3d9", "8cc2a6", "a8794e", "5f9a4e", "9fc56a", "356438",
	"ead5a6", "a8714a", "b3aea4", "c9b99c"]
const MAP_SCALE := 2

var _page := Page.MAIN


func _ready() -> void:
	Store.changed.connect(refresh)   # a purchase went through, an ad was watched


func open() -> void:
	_page = Page.MAIN
	super()


func rebuild() -> void:
	UI.clear(body)
	match _page:
		Page.MAIN: _build_main()
		Page.SETTINGS: _build_settings()
		Page.NOTES: _build_notes()
		Page.MAP: _build_map()
		Page.FISH: _build_fish()
		Page.FRIENDS: _build_friends()
		Page.GUIDE: _build_guide()
		Page.CALENDAR: _build_calendar()
		Page.SUPPORT: _build_support()


func _go(p: Page) -> void:
	_page = p
	rebuild()


func _build_main() -> void:
	title_label.text = tr("UI_PAUSED")
	var v := _column()
	v.add_child(UI.button(tr("UI_RESUME"), close))
	v.add_child(UI.button(tr("UI_SAVE"), func() -> void:
		if SaveManager.save():
			Game.current.toast(tr("MSG_SAVED"))))
	v.add_child(UI.icon_button("ui/icon_map", tr("UI_MAP"), _go.bind(Page.MAP)))
	v.add_child(UI.icon_button("ui/icon_scroll", tr("UI_NOTES") + " (%d)" % Progress.notes.size(), _go.bind(Page.NOTES)))
	v.add_child(UI.icon_button("icons/trey_ros", tr("UI_FISH_JOURNAL") + " (%d/%d)" % [_fish_caught(), Db.fish.size()], _go.bind(Page.FISH)))
	v.add_child(UI.icon_button("ui/icon_heart", tr("UI_FRIENDS"), _go.bind(Page.FRIENDS)))
	v.add_child(UI.icon_button("ui/icon_calendar", tr("UI_CALENDAR"), _go.bind(Page.CALENDAR)))
	v.add_child(UI.icon_button("ui/icon_book", tr("UI_GUIDE"), _go.bind(Page.GUIDE)))
	v.add_child(UI.icon_button("ui/icon_camera", tr("UI_PHOTO"), func() -> void:
		close()
		Game.current.take_photo()))
	v.add_child(UI.icon_button("ui/icon_gear", tr("UI_SETTINGS"), _go.bind(Page.SETTINGS)))
	if Store.can_buy():
		v.add_child(UI.icon_button("ui/icon_gift", tr("UI_SUPPORT"), _go.bind(Page.SUPPORT)))
	if Game.current.has_method("open_bug_report"):
		v.add_child(UI.button(tr("UI_REPORT"), func() -> void:
			close()
			Game.current.open_bug_report()))
	v.add_child(UI.button(tr("UI_QUIT_TITLE"), func() -> void: Game.current.quit_to_title()))


func _build_settings() -> void:
	title_label.text = tr("UI_SETTINGS")
	var v := _column()
	var pct := func(x: float) -> String: return tr("UI_OFF") if x <= 0.0 else "%d%%" % roundi(x * 100)
	v.add_child(UI.button(tr("UI_LANGUAGE"), func() -> void:
		Settings.toggle_locale()
		rebuild()))
	v.add_child(UI.button(tr("UI_ZOOM") % ("%.1f×" % Settings.zoom), func() -> void:
		Settings.cycle_zoom()
		rebuild()))
	v.add_child(UI.button(tr("UI_MUSIC") % pct.call(Settings.music_volume), func() -> void:
		Settings.cycle_music()
		rebuild()))
	v.add_child(UI.button(tr("UI_SOUNDS") % pct.call(Settings.sfx_volume), func() -> void:
		Settings.cycle_sfx()
		rebuild()))
	v.add_child(UI.button(tr("UI_HINTS") % (tr("UI_ON") if Settings.hints else tr("UI_OFF")), func() -> void:
		Settings.toggle_hints()
		rebuild()))
	v.add_child(UI.button(tr("UI_EFFECTS") % (tr("UI_EFFECTS_RICH") if Settings.effects else tr("UI_EFFECTS_SIMPLE")), func() -> void:
		Settings.toggle_effects()
		rebuild()))
	v.add_child(UI.button(tr("UI_TOUCH") % (tr("UI_ON") if Settings.touch_controls else tr("UI_OFF")), func() -> void:
		Settings.set_touch_controls(not Settings.touch_controls)
		Game.current.touch.visible = Settings.touch_controls
		rebuild()))
	v.add_child(UI.button(tr("UI_BACK"), _go.bind(Page.MAIN)))


## The map of the region: places Dara has found are named, the rest is in mist.
## The family's goals are listed beside it.
func _build_map() -> void:
	title_label.text = tr("AREA_TOWN") if MapData.in_province() else tr("UI_MAP")
	var row := UI.hbox(UI.GAP_L)
	body.add_child(row)
	var L: Script = MapData.layout()
	var tiles := MapData.paint()
	var img := Image.create(MapData.W, MapData.H, false, Image.FORMAT_RGBA8)
	var seen: Array[Rect2i] = []
	for a in L.AREAS:
		if Progress.has_flag(StringName("seen_" + String(a[0]))):
			seen.append(Rect2i(a[1], a[2], a[3], a[4]).grow(3))
	for y in MapData.H:
		for x in MapData.W:
			var c := Color(MAP_COLORS[tiles[y * MapData.W + x]])
			if not seen.any(func(r: Rect2i) -> bool: return r.has_point(Vector2i(x, y))):
				c = c.lerp(Color("d9cdb5"), 0.72)   # not explored yet
			img.set_pixel(x, y, c)
	var map := TextureRect.new()
	map.texture = ImageTexture.create_from_image(img)
	map.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	map.custom_minimum_size = Vector2(MapData.W, MapData.H) * MAP_SCALE
	map.stretch_mode = TextureRect.STRETCH_SCALE
	row.add_child(map)
	for a in L.AREAS:
		if Progress.has_flag(StringName("seen_" + String(a[0]))):
			var lbl := UI.label(tr("AREA_" + String(a[0]).to_upper()), UI.CREAM, UI.SMALL_SIZE)
			lbl.add_theme_color_override("font_outline_color", Color("3b2420"))
			lbl.add_theme_constant_override("outline_size", 3)
			lbl.position = Vector2(a[1] + 1, a[2] + 1) * MAP_SCALE
			map.add_child(lbl)
	for o in Story.objectives():   # the next goal, where the guiding arrow points
		if not o.done:
			var at: Vector2 = Game.current._objective_target(o.get("id", ""))
			if at != Vector2.INF:
				var goal := MapMarker.new()
				goal.gold = true
				goal.position = at / MapData.TILE * MAP_SCALE
				map.add_child(goal)
				break
	var you := MapMarker.new()   # Dara
	you.position = Game.current.world.player.global_position / MapData.TILE * MAP_SCALE
	map.add_child(you)
	var goals := UI.vbox(UI.GAP_S)
	goals.custom_minimum_size = Vector2(120, 0)
	goals.add_child(UI.label(tr("UI_GOALS"), UI.GOLD, UI.FONT_SIZE))
	for o in Story.objectives():
		var l := UI.label("• " + o.text, UI.MUTED if o.done else UI.CREAM, UI.SMALL_SIZE)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(120, 0)
		goals.add_child(l)
	goals.add_child(UI.button(tr("UI_BACK"), _go.bind(Page.MAIN)))
	row.add_child(goals)


## A pulsing marker on the map: Dara (red) or the next goal (a gold diamond).
class MapMarker extends Control:
	var gold := false
	var _t := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var k := fmod(_t * 0.8, 1.0)
		var c := Color("e3b04b") if gold else Color("d0584f")
		draw_arc(Vector2.ZERO, 2.0 + k * 6.0, 0.0, TAU, 16, Color(c, 1.0 - k), 1.0)
		if gold:
			draw_colored_polygon(PackedVector2Array([Vector2(0, -3), Vector2(3, 0), Vector2(0, 3), Vector2(-3, 0)]), c)
		else:
			draw_rect(Rect2(-2, -2, 4, 4), Color("3b2420"))
			draw_rect(Rect2(-1.5, -1.5, 3, 3), c)


## Buttons laid out two per row (equal widths) so the menu fits a landscape phone.
func _column() -> GridContainer:
	var g := UI.grid(2)
	g.add_theme_constant_override("h_separation", UI.GAP)
	g.add_theme_constant_override("v_separation", UI.GAP)
	g.custom_minimum_size = Vector2(240, 0)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.child_entered_tree.connect(func(n: Node) -> void:
		if n is Control:
			n.size_flags_horizontal = Control.SIZE_EXPAND_FILL)
	body.add_child(g)
	return g


## The village year at a glance: 28 days, the wet season then the dry; festivals on the
## last day of each, Uncle Heng every seventh day, and tax day while it is still to come.
func _build_calendar() -> void:
	title_label.text = tr("UI_CALENDAR")
	var first := ((GameClock.day - 1) / (Weather.SEASON_DAYS * 2)) * Weather.SEASON_DAYS * 2 + 1
	var g := UI.grid(7)
	g.add_theme_constant_override("h_separation", 2)
	g.add_theme_constant_override("v_separation", 2)
	body.add_child(g)
	for d in range(first, first + Weather.SEASON_DAYS * 2):
		var wet := Weather.is_wet(d)
		var cell := PanelContainer.new()
		var border := Color("e3b04b") if d == GameClock.day else Color(0, 0, 0, 0)
		cell.add_theme_stylebox_override("panel", UI.box(Color("3a5a6a") if wet else Color("6a5a3a"), border, 1))
		cell.custom_minimum_size = Vector2(46, 24)
		if d < GameClock.day:
			cell.modulate = Color(1, 1, 1, 0.45)
		var row := UI.hbox(1)
		cell.add_child(row)
		row.add_child(UI.label(str(d), UI.CREAM if d != GameClock.day else UI.GOLD, 8))
		var icon := ""
		if Village.festival(d) == &"water_festival":
			icon = "icons/pratip"
		elif Village.festival(d) == &"new_year":
			icon = "icons/num_ansom"
		elif Village.peddler_day(d):
			icon = "icons/silk_krama"
		if Story.chapter == Story.Chapter.BUFFALO_NIGHT and d == Story.tax_day and not Progress.has_flag(&"tax_resolved"):
			icon = "ui/icon_coin"
		if icon != "":
			row.add_child(UI.picture(icon, Vector2(12, 12)))
		if Moon.is_sel(d):   # a holy day: the moon's phase
			row.add_child(UI.picture("ui/moon_%d" % Moon.phase(d), Vector2(9, 9)))
		if Store.active(&"forecast") and d >= GameClock.day and d < GameClock.day + Store.DATA.forecast_days:
			var w := Weather.roll(d)
			if w[0]:
				var drop := UI.picture("ui/icon_rain", Vector2(9, 9))
				if w[1]:
					drop.modulate = Color("c9a0ff")   # a thunderstorm
				row.add_child(drop)
		g.add_child(cell)
	var legend := UI.hbox(UI.GAP)
	for e in [["icons/pratip", "FESTIVAL_WATER_FESTIVAL"], ["icons/num_ansom", "FESTIVAL_NEW_YEAR"],
			["icons/silk_krama", "UI_CAL_PEDDLER"], ["ui/icon_coin", "UI_CAL_TAX"], ["ui/moon_4", "UI_CAL_SEL"]]:
		legend.add_child(UI.picture(e[0], Vector2(9, 9)))
		legend.add_child(UI.label(tr(e[1]), UI.MUTED, 7))
	body.add_child(legend)
	body.add_child(UI.label(tr("UI_CAL_SEASONS"), UI.MUTED, 7))
	if Store.active(&"forecast"):
		var key := UI.hbox(UI.GAP)
		key.add_child(UI.picture("ui/icon_rain", Vector2(9, 9)))
		key.add_child(UI.label(tr("UI_CAL_RAIN"), UI.MUTED, 7))
		var storm := UI.picture("ui/icon_rain", Vector2(9, 9))
		storm.modulate = Color("c9a0ff")
		key.add_child(storm)
		key.add_child(UI.label(tr("UI_CAL_STORM"), UI.MUTED, 7))
		body.add_child(key)
	body.add_child(_back_row("AD_FORECAST", &"forecast"))


## The Back button, with the page's rewarded ad beside it when one is on offer (always
## optional; the label says it is a video). One row, so tall pages still fit a phone.
func _back_row(ad_key: String, reward: StringName) -> HBoxContainer:
	var row := UI.hbox(UI.GAP)
	if Store.can_watch(reward):
		var ad := UI.button(tr(ad_key), func() -> void: Store.watch(reward))
		ad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(ad)
	var back := UI.button(tr("UI_BACK"), _go.bind(Page.MAIN), 70)
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL if row.get_child_count() == 0 else Control.SIZE_FILL
	row.add_child(back)
	return row


## Supporting the game: the full story, the supporter pack and its perks, restoring
## purchases on a new phone.
func _build_support() -> void:
	title_label.text = tr("UI_SUPPORT")
	var v := UI.vbox(UI.GAP)
	v.custom_minimum_size = Vector2(260, 0)
	body.add_child(v)
	for e in [[Store.FULL_STORY, "UI_STORE_FULL"], [Store.SUPPORTER, "UI_STORE_SUPPORTER"]]:
		var product: StringName = e[0]
		var name_label := UI.label(tr(e[1]), UI.GOLD, UI.TITLE_SIZE)
		v.add_child(name_label)
		var desc := UI.label(tr(e[1] + "_DESC"), UI.CREAM, UI.SMALL_SIZE)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.custom_minimum_size = Vector2(260, 0)
		v.add_child(desc)
		if Store.owns(product):
			v.add_child(UI.label(tr("UI_STORE_OWNED"), UI.GOOD, UI.SMALL_SIZE))
		else:
			var p := Store.price(product)
			v.add_child(UI.button(tr("UI_STORE_BUY") + (" — " + p if p != "" else ""), func() -> void: Store.buy(product)))
	if Store.supporter():
		var perks := UI.hbox(UI.GAP)
		for b in [UI.button(tr("UI_PERK_KRAMA") % (tr("UI_ON") if Store.silk_krama else tr("UI_OFF")), Store.toggle_silk_krama),
				UI.button(tr("UI_PERK_FRAME") % (tr("UI_ON") if Store.photo_frame else tr("UI_OFF")), Store.toggle_photo_frame)]:
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			perks.add_child(b)
		v.add_child(perks)
	var row := UI.hbox(UI.GAP)
	row.add_child(UI.button(tr("UI_STORE_RESTORE"), Store.restore))
	if Store.simulated:
		row.add_child(UI.button(tr("UI_STORE_RESET_TEST"), Store.reset_simulated))
	var back := UI.button(tr("UI_BACK"), _go.bind(Page.MAIN))
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(back)
	v.add_child(row)


## What there is to do through the year, and how.
func _build_guide() -> void:
	title_label.text = tr("UI_GUIDE")
	var list := scroll_list(Vector2(352, 168))
	for e in GUIDE:
		var row := UI.hbox(UI.GAP)
		row.add_child(UI.picture(e[0], Vector2(16, 16)))
		var v := UI.vbox(0)
		v.add_child(UI.label(tr("GUIDE_" + e[1]), UI.GOLD, 8))
		var d := UI.label(tr("GUIDE_" + e[1] + "_DESC"), UI.CREAM, 7)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(318, 0)
		v.add_child(d)
		row.add_child(v)
		list.add_child(row)
	body.add_child(UI.button(tr("UI_BACK"), _go.bind(Page.MAIN)))


## Neighbours Dara knows: hearts of friendship, and the gifts found to please them.
func _build_friends() -> void:
	title_label.text = tr("UI_FRIENDS")
	var list := scroll_list(Vector2(352, 168))
	var hint := UI.label(tr("UI_FRIENDS_HINT"), UI.MUTED, 7)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(340, 0)
	list.add_child(hint)
	var ids: Array = Village.friendship.keys()
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return Village.friendship[a] > Village.friendship[b])
	if ids.is_empty():
		list.add_child(UI.label(tr("UI_FRIENDS_NONE"), UI.MUTED, 8))
	var g := UI.grid(2)
	g.add_theme_constant_override("h_separation", 3)
	g.add_theme_constant_override("v_separation", 3)
	list.add_child(g)
	for id: StringName in ids:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UI.box(Color("2a1816"), Color("8a6a3a"), 3))
		card.custom_minimum_size = Vector2(170, 0)
		var row := UI.hbox(UI.GAP)
		card.add_child(row)
		row.add_child(UI.picture("ui/portrait_" + String(id), Vector2(22, 22)))
		var v := UI.vbox(1)
		row.add_child(v)
		v.add_child(UI.label(tr("NPC_" + String(id).to_upper()), UI.CREAM, 8))
		var hearts := UI.hbox(1)
		for i in Village.MAX_HEARTS:
			hearts.add_child(UI.picture("ui/icon_heart" if i < Village.hearts(id) else "ui/icon_heart_empty", Vector2(8, 8)))
		if not Village.can_gift(id) and Db.villagers.has(id):
			hearts.add_child(UI.picture("ui/icon_gift", Vector2(8, 8)))
		v.add_child(hearts)
		var stories: Array = Village.HEART_EVENTS.get(id, [])
		if not stories.is_empty():   # how many of their stories Dara has heard
			var heard := stories.filter(func(e: Array) -> bool: return Progress.has_flag(StringName("heart_%s_%d" % [id, e[0]]))).size()
			v.add_child(UI.label(UI.num(tr("UI_FRIENDS_STORIES") % [heard, stories.size()]), UI.MUTED, 7))
		var loves: Array = Village.known.get(id, [])
		if not loves.is_empty():
			var l := UI.hbox(1)
			l.add_child(UI.label(tr("UI_FRIENDS_LOVES"), UI.MUTED, 7))
			for item in loves.slice(0, 6):
				l.add_child(UI.picture("icons/" + String(item), Vector2(9, 9)))
			v.add_child(l)
		g.add_child(card)
	body.add_child(UI.button(tr("UI_BACK"), _go.bind(Page.MAIN)))


func _fish_caught() -> int:
	var n := 0
	for id in Db.fish:
		if Progress.count(StringName("fish_" + String(id))) > 0:
			n += 1
	return n


## The fish journal: every kind Dara has caught with the biggest one, and for the
## others a hint of where and when they bite.
func _build_fish() -> void:
	title_label.text = UI.num(tr("UI_FISH_JOURNAL") + "  %d/%d" % [_fish_caught(), Db.fish.size()])
	var list := scroll_list(Vector2(352, 176))
	var g := UI.grid(3)
	g.add_theme_constant_override("h_separation", 3)
	g.add_theme_constant_override("v_separation", 3)
	list.add_child(g)
	var ids := Db.fish.keys()
	ids.sort_custom(func(a: StringName, b: StringName) -> bool:   # common fish first, the giants last
		var fa: FishData = Db.fish[a]
		var fb: FishData = Db.fish[b]
		if fa.legendary != fb.legendary:
			return fb.legendary
		return fa.weight > fb.weight)
	for id: StringName in ids:
		g.add_child(_fish_card(Db.fish[id]))
	if Store.active(&"fishing_luck"):
		body.add_child(UI.label(tr("UI_FISHING_LUCK_ON"), UI.GOOD, UI.SMALL_SIZE))
	body.add_child(_back_row("AD_FISHING_LUCK", &"fishing_luck"))


func _fish_card(f: FishData) -> Control:
	var n := Progress.count(StringName("fish_" + String(f.id)))
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UI.box(Color("2a1816"), Color("e3b04b") if f.legendary else Color("8a6a3a"), 3))
	card.custom_minimum_size = Vector2(112, 0)
	var row := UI.hbox(3)
	card.add_child(row)
	var pic := UI.picture("icons/" + String(f.id), Vector2(20, 20))
	if n == 0:
		pic.modulate = Color(0.1, 0.07, 0.08, 0.85)   # not caught yet: a dark shape
	row.add_child(pic)
	var v := UI.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	v.add_child(UI.label(Db.item_name(f.id) if n > 0 else "? ? ?", UI.GOLD if f.legendary else UI.CREAM, 8))
	var info := tr("UI_FISH_BEST") % [Progress.count(StringName("fish_cm_" + String(f.id))), n] if n > 0 else _where(f)
	var l := UI.label(info, UI.GOOD if n > 0 else UI.MUTED, 7)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(84, 0)
	v.add_child(l)
	if n > 0:
		card.tooltip_text = tr("FISH_" + String(f.id).to_upper() + "_DESC")
	return card


## "Lake · 04:00–07:30 · wet season"
func _where(f: FishData) -> String:
	var parts: PackedStringArray = []
	var w: PackedStringArray = []
	for k in f.waters:
		w.append(tr("WATER_" + String(k).to_upper()))
	parts.append(", ".join(w))
	if f.from_hour == 0.0 and f.to_hour == 24.0:
		parts.append(tr("UI_ANY_TIME"))
	else:
		parts.append("%02d:%02d–%02d:%02d" % [int(f.from_hour), int(fmod(f.from_hour, 1.0) * 60), int(f.to_hour) % 24, int(fmod(f.to_hour, 1.0) * 60)])
	if f.season >= 0:
		parts.append(tr("SEASON_WET") if f.season == Weather.Season.WET else tr("SEASON_DRY"))
	return " · ".join(parts)


## The in-game History Notes page: separates real history from the game's fiction.
func _build_notes() -> void:
	title_label.text = tr("UI_NOTES")
	var list := scroll_list(Vector2(340, 180))
	if Progress.notes.is_empty():
		var l := UI.label(tr("UI_NOTES_EMPTY"), UI.MUTED)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(330, 0)
		list.add_child(l)
	for n in Progress.notes:
		var fact := n in Story.NOTE_FACTS
		list.add_child(UI.label(tr(String(n) + "_TITLE"), UI.GOLD))
		var kind := "NOTE_KIND_TALE" if String(n).begins_with("TALE_") else ("NOTE_KIND_FACT" if fact else "NOTE_KIND_FICTION")
		list.add_child(UI.label(tr(kind), UI.GOOD if fact else UI.MUTED, 8))
		var body_l := UI.label(tr(String(n) + "_BODY"))
		body_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body_l.custom_minimum_size = Vector2(330, 0)
		list.add_child(body_l)
	body.add_child(UI.button(tr("UI_BACK"), _go.bind(Page.MAIN)))


func _unhandled_input(event: InputEvent) -> void:
	if not visible and event.is_action_pressed("pause") and not get_tree().paused:
		get_viewport().set_input_as_handled()
		open()
		return
	super(event)
