class_name Prop
extends Interactable
## Small story objects: chicken coop, water jar, the tax table under the village tree.

var kind: StringName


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


func prompt() -> String:
	match kind:
		&"coop":
			if Progress.count(&"coop_eggs") > 0:
				return tr("PROMPT_COLLECT_EGGS")
			return tr("PROMPT_FEED_CHICKENS")
		&"water_jar":
			return tr("PROMPT_WATER_JAR")
		&"tax_table":
			return tr("PROMPT_TAX_TABLE")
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
