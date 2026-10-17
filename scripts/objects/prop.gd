class_name Prop
extends Interactable
## Small story objects: chicken coop, water jar, the tax table under the village tree.

var kind: StringName
var field: Array = []   # land_sign: the MapData.FIELDS entry it advertises
var index := 0          # sand_stupa: which of the New Year mounds; yard_spot: which spot

## Decorations for the yard spots (items sold at the market).
const DECORATIONS: Array[StringName] = [&"flower_pots", &"hanging_lantern", &"bench", &"lotus_jar", &"bougainvillea"]


func setup(k: StringName, at: Vector2) -> void:
	kind = k
	position = at
	match k:
		&"coop":
			add_hitbox(Vector2(24, 18))
			add_solid(Vector2(18, 6))
			animated = true
		&"water_jar":
			add_hitbox(Vector2(14, 14))
			add_solid(Vector2(10, 4))
		&"tax_table":
			add_hitbox(Vector2(28, 14), Vector2(15, 0))
		&"stele", &"stele_ekphnom":
			add_hitbox(Vector2(16, 26))
			add_solid(Vector2(14, 5))
		&"land_sign":
			add_hitbox(Vector2(18, 24))
			add_solid(Vector2(4, 3))
		&"province_sign":
			add_hitbox(Vector2(20, 26))
			add_solid(Vector2(12, 5))
		&"notice_board":
			add_hitbox(Vector2(28, 30))
			add_solid(Vector2(22, 5))
		&"race_drum":
			add_hitbox(Vector2(20, 20))
			add_solid(Vector2(14, 5))
			animated = true   # the race flag flutters
		&"float_spot":
			add_hitbox(Vector2(20, 14))
		&"sand_stupa":
			add_hitbox(Vector2(18, 18))
			add_solid(Vector2(12, 4))
		&"fish_trap":
			add_hitbox(Vector2(16, 14))
		&"lost_page":
			add_hitbox(Vector2(18, 14))
			animated = true   # it glints in the grass
		&"yard_spot":
			add_hitbox(Vector2(18, 16))
			add_to_group(&"night_lights")   # a hanging lantern glows at night
			animated = true
		&"family_buffalo":
			add_hitbox(Vector2(30, 20))
			add_solid(Vector2(24, 6))
			animated = true
		&"sugar_palm":
			add_hitbox(Vector2(16, 20))
			add_solid(Vector2(5, 4))
			material = Atmosphere.sway_material()
		&"sugar_stove":
			add_hitbox(Vector2(30, 18))
			add_solid(Vector2(24, 6))
			animated = true   # the sap bubbles, steam rises
		&"cart_stop":
			add_hitbox(Vector2(56, 24), Vector2(6, 0))
			add_solid(Vector2(60, 6), Vector2(6, 0))
			animated = true   # the ox chews and flicks its tail


func prompt() -> String:
	match kind:
		&"coop":
			if Progress.count(&"coop_eggs") > 0:
				return tr("PROMPT_COLLECT_EGGS")
			if Progress.count(&"coop_fed_day") == GameClock.day:
				return tr("PROMPT_COOP_FED")
			return tr("PROMPT_FEED_CHICKENS")
		&"water_jar":
			return tr("PROMPT_WATER_JAR_FULL") if Progress.has_flag(&"water_jar_filled") else tr("PROMPT_WATER_JAR")
		&"tax_table":
			return tr("PROMPT_TAX_TABLE")
		&"stele", &"stele_ekphnom":
			return tr("PROMPT_STELE")
		&"land_sign":
			return tr("PROMPT_FIELD_OWNED") if Progress.has_flag(field[0]) else tr("PROMPT_FIELD_FOR_SALE") % field[5]
		&"province_sign":
			return tr("PROMPT_PROVINCE_ROAD")
		&"notice_board":
			var n := Village.requests.size()
			return tr("PROMPT_BOARD") + (" (%d)" % n if n > 0 and Village.board_open() else "")
		&"race_drum":
			return tr("PROMPT_RACE_DRUM")
		&"float_spot":
			return tr("PROMPT_FLOAT_LANTERN") if Game.current.world.festival.lantern_night() else ""
		&"sand_stupa":
			return "" if stupa_built() else tr("PROMPT_STUPA")
		&"cart_stop":
			return tr("PROMPT_CART")
		&"family_buffalo":
			return tr("PROMPT_BUFFALO")
		&"fish_trap":
			return tr("PROMPT_TRAP_READY") if trap_ready() else tr("PROMPT_TRAP_SET")
		&"lost_page":
			return tr("PROMPT_PAGE")
		&"sugar_palm":
			if sap_day() == 0:
				return tr("PROMPT_TAP_PALM")
			return tr("PROMPT_SAP_READY") if sap_ready() else tr("PROMPT_SAP_WAIT")
		&"sugar_stove":
			return tr("PROMPT_BOIL_SAP")
		&"yard_spot":
			if decoration() != &"":
				return Db.item_name(decoration())
			return tr("PROMPT_YARD_EMPTY") if owned_decorations().size() > 0 else ""
	return ""


## The decoration set out on this yard spot, or &"".
func decoration() -> StringName:
	return Progress.yard.get(index, &"")


static func owned_decorations() -> Array[StringName]:
	var out: Array[StringName] = []
	for id in DECORATIONS:
		if Inventory.has(id):
			out.append(id)
	return out


func draw_windows(ci: CanvasItem, lamps: float) -> void:
	if kind == &"yard_spot" and decoration() == &"hanging_lantern":
		ci.draw_set_transform(global_position)
		ci.draw_rect(Rect2(3, -24, 3, 5), Color(1.0, 0.55, 0.35, lamps))
		ci.draw_rect(Rect2(4, -23, 1, 3), Color(1.0, 0.9, 0.55, lamps))


func draw_halos(ci: CanvasItem, lamps: float, _dark: float, halo: Texture2D) -> void:
	if kind == &"yard_spot" and decoration() == &"hanging_lantern":
		ci.draw_set_transform(global_position)
		ci.draw_texture_rect(halo, Rect2(-8, -34, 24, 24), false, Color(1.0, 0.45, 0.25, 0.6 * lamps))


## The Progress.traps entry for this fish trap.
func trap() -> Dictionary:
	for t in Progress.traps:
		if t.x == index % 1000 and t.y == index / 1000:
			return t
	return {}


## A trap left overnight has fish in it.
func trap_ready() -> bool:
	var t := trap()
	return not t.is_empty() and t.day < GameClock.day


## Sugar palms: the day the tubes were last hung or emptied (0 = no tubes on this palm).
func sap_key() -> StringName:
	return StringName("sap_%d_%d" % [roundi(position.x), roundi(position.y)])


func sap_day() -> int:
	return Progress.count(sap_key())


## The sap has dripped into the tubes overnight.
func sap_ready() -> bool:
	return sap_day() > 0 and sap_day() < GameClock.day


## The family buffalo is at home from Chapter 2 on, unless the mekhum holds it for a debt.
func buffalo_home() -> bool:
	return Story.chapter >= Story.Chapter.BUFFALO_NIGHT and not Progress.has_flag(&"buffalo_held")


## A New Year sand mound already shaped into a stupa today.
func stupa_built() -> bool:
	return Progress.count(StringName("stupa_%d" % index)) == GameClock.day


func interact(_player: Node) -> void:
	Game.current.use_prop(self)


## Only animated props need to process (World switches them off while out of view).
func wants_process() -> bool:
	return animated


func _draw() -> void:
	match kind:
		&"coop":
			Px.coop(self)
			var f := int(_time * 3.0)
			draw_set_transform(Vector2(-14, 4))
			Px.chicken(self, f, true)
			draw_set_transform(Vector2(13, 6))
			Px.chicken(self, f + 1, false)
			draw_set_transform(Vector2.ZERO)
		&"water_jar":
			Px.water_jar(self, Progress.has_flag(&"water_jar_filled"))
		&"tax_table":
			Px.big_tree_table(self)
		&"stele", &"stele_ekphnom":
			Px.sprite(self, "objects/stele")
		&"land_sign":
			Px.sprite(self, "objects/land_sign")
			if Progress.has_flag(field[0]):   # sold: a krama tied on the post
				draw_rect(Rect2(-3, -12, 6, 2), Color("4f6fa0"))
		&"province_sign":
			Px.sprite(self, "objects/milestone")
		&"notice_board":
			Px.sprite(self, "objects/notice_board")
		&"race_drum":   # the skor drum on a stand, a race flag beside it
			Px.shadow(self, 16)
			draw_rect(Rect2(-6, -14, 12, 9), Color("845537"))
			draw_rect(Rect2(-6, -15, 12, 2), Color("f4e8cc"))
			draw_rect(Rect2(-5, -5, 2, 5), Color("5f3d2b"))
			draw_rect(Rect2(3, -5, 2, 5), Color("5f3d2b"))
			draw_rect(Rect2(-6, -11, 12, 1), Color("d0584f"))
			draw_rect(Rect2(9, -26, 1, 26), Color("82a046"))
			var wave := sin(_time * 4.0)
			draw_colored_polygon(PackedVector2Array([Vector2(10, -26), Vector2(18, -23 + wave), Vector2(10, -20)]), Color("d0584f"))
		&"sand_stupa":
			Px.sprite(self, "objects/sand_stupa", 1 if stupa_built() else 0, 2)
		&"fish_trap":
			Px.sprite(self, "objects/fish_trap", 1 if trap_ready() else 0, 2, false, Vector2(0, 4))
		&"lost_page":
			Px.sprite(self, "objects/lost_page", 0, 1, false, Vector2(0, -1))
			var glint := fmod(_time, 2.4)
			if glint < 0.5:   # a little sparkle catching the eye
				var a := sin(glint / 0.5 * PI)
				draw_rect(Rect2(3, -12, 1, 5), Color(1, 1, 0.8, a))
				draw_rect(Rect2(1, -10, 5, 1), Color(1, 1, 0.8, a))
		&"yard_spot":
			var d := decoration()
			if d != &"":
				Px.shadow(self, 16, 4.0, 2 if d in [&"bougainvillea", &"hanging_lantern"] else 0)
				Px.sprite(self, "objects/" + String(d))
			elif owned_decorations().size() > 0 and Game.current and Game.current.world \
					and Game.current.world.player.global_position.distance_to(global_position) < 40.0:
				Px.build_marker(self, Vector2(16, 12), _time)   # "something could go here"
		&"family_buffalo":   # the family's buffalo, tied by the paddy with the wooden plough beside it
			Px.shadow(self, 26)
			draw_line(Vector2(-18, -2), Vector2(-9, -9), Color("845537"), 1.0)
			draw_line(Vector2(-18, -2), Vector2(-24, -1), Color("5f3d2b"), 1.0)
			draw_rect(Rect2(-20, -2, 3, 2), Color("928c84"))
			Px.sprite(self, "objects/buffalo", int(_time / 1.6) % 2, 2)
		&"sugar_palm":   # the climber's ladder; bamboo tubes hang under the crown once tapped
			Px.shadow(self, 12, 4.0, 2)
			Px.sprite(self, "objects/palm_ladder")
			if sap_day() > 0:
				for t in [Vector2(-4, -33), Vector2(3, -32)]:
					draw_rect(Rect2(t, Vector2(2, 5)), Color("a9c55e"))
					draw_rect(Rect2(t + Vector2(1, 0), Vector2(1, 5)), Color("82a046"))
					if sap_ready():   # full: frothing at the top
						draw_rect(Rect2(t + Vector2(0, -1), Vector2(2, 1)), Color("f4e8cc"))
		&"sugar_stove":   # a wok of sap over a clay stove
			Px.sprite(self, "objects/sugar_stove")
			if Progress.count(&"sugar_boiled_day") == GameClock.day:
				for k in 3:   # steam
					var q := fmod(_time * 0.5 + k * 0.33, 1.0)
					draw_rect(Rect2(Vector2(-4 + k * 4 + sin(_time + k) * 2.0, -12 - q * 14.0).round(), Vector2(2, 2)),
						Color(1, 1, 1, 0.45 * (1.0 - q)))
		&"cart_stop":   # an ox cart waiting for travellers, the ox yoked in front
			Px.shadow(self, 40)
			Px.sprite(self, "objects/ox_cart")
			draw_set_transform(Vector2(34, 0))
			Px.shadow(self, 24)
			draw_set_transform(Vector2.ZERO)
			Px.sprite(self, "objects/buffalo", int(_time / 1.4) % 2, 2, false, Vector2(34, 0))
