class_name Prop
extends Interactable
## Small story objects: chicken coop, water jar, the tax table under the village tree.

var kind: StringName
var field: Array = []   # land_sign: the MapData.FIELDS entry it advertises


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
	return ""


func interact(_player: Node) -> void:
	Game.current.use_prop(self)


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
