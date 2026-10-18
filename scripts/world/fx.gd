class_name Fx
extends Node2D
## Tiny pixel-particle bursts ("juice"): dust, droplets, wood chips, harvest pops.
## Usage: Fx.burst(parent, position, [colors], count, speed)

const GRAVITY := 160.0

var _parts: Array[Dictionary] = []
var _life := 0.0
var _label := ""
var _icon: Texture2D
var _floaty := false   # particles drift up instead of falling


static func burst(parent: Node, at: Vector2, colors: Array, count := 8, speed := 40.0,
		up := 30.0, life := 0.5, size := 1.0) -> void:
	var fx := Fx.new()
	fx.position = at
	fx.z_index = 5
	for i in count:
		var a := randf_range(-PI, 0.0) if up > 0.0 else randf() * TAU
		fx._parts.append({
			"p": Vector2.ZERO,
			"v": Vector2(cos(a), sin(a)) * randf_range(speed * 0.4, speed) + Vector2(0, -up * randf()),
			"c": colors.pick_random(),
			"s": size * (1.0 if randf() < 0.7 else 2.0),
		})
	fx._life = life
	parent.add_child(fx)


## "+3 Wood" with the item's icon, rising above Dara and fading out.
static func pickup(parent: Node, at: Vector2, item_id: StringName, amount: int) -> void:
	var fx := Fx.new()
	fx.position = at + Vector2(0, -30)
	fx.z_index = 30
	fx._label = UI.num("+%d" % amount)
	fx._icon = Px.tex("icons/" + String(item_id))
	fx._life = 1.2
	parent.add_child(fx)


## Little hearts rising over someone who liked a gift.
static func hearts(parent: Node, at: Vector2, count := 3) -> void:
	var fx := Fx.new()
	fx.position = at
	fx.z_index = 30
	fx._floaty = true
	for i in count:
		fx._parts.append({"p": Vector2(randf_range(-7, 7), randf_range(-2, 2)),
			"v": Vector2(randf_range(-5, 5), randf_range(-20, -12)), "c": Color("d0584f"), "s": 1.0, "heart": true})
	fx._life = 1.3
	parent.add_child(fx)


## Presets used around the game.
static func dust(parent: Node, at: Vector2) -> void:
	burst(parent, at, [Color("dcbc8c"), Color("c6a273"), Color("ebd3a8")], 3, 14.0, 6.0, 0.35)


## A ring of ripples spreading where Dara wades through the flooded paddy.
static func ripple(parent: Node, at: Vector2) -> void:
	var fx := Fx.new()
	fx.position = at
	fx.z_index = 1
	fx._floaty = true
	for i in 10:
		var a := TAU * i / 10.0
		fx._parts.append({"p": Vector2(cos(a), sin(a) * 0.5) * 2.0, "v": Vector2(cos(a), sin(a) * 0.5) * 14.0,
			"c": Color(0.9, 0.97, 1.0, 0.6), "s": 1.0})
	fx._life = 0.45
	parent.add_child(fx)


static func splash(parent: Node, at: Vector2) -> void:
	burst(parent, at, [Color("a7dcef"), Color("6cb2d4"), Color("f7f1e3")], 10, 38.0, 40.0, 0.5)


static func chips(parent: Node, at: Vector2) -> void:
	burst(parent, at, [Color("c48d5e"), Color("a8714a"), Color("8dc06a")], 7, 45.0, 30.0, 0.45)


static func harvest(parent: Node, at: Vector2, crop_color: Color) -> void:
	burst(parent, at, [crop_color, crop_color.lightened(0.4), Color("f4d265")], 12, 50.0, 55.0, 0.6)


static func soil(parent: Node, at: Vector2) -> void:
	burst(parent, at, [Color("8a603d"), Color("a8794e"), Color("74503a")], 8, 30.0, 25.0, 0.4)


static func build(parent: Node, at: Vector2) -> void:
	burst(parent, at, [Color("ebd3a8"), Color("dcbc8c"), Color(1, 1, 1, 0.8)], 16, 60.0, 20.0, 0.7, 2.0)


func _process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return
	for p in _parts:
		if not _floaty:
			p.v.y += GRAVITY * delta
		p.p += p.v * delta
	if _label != "":
		position.y -= 14.0 * delta
	queue_redraw()


func _draw() -> void:
	var a := clampf(_life * 3.0, 0.0, 1.0)
	if _label != "":
		var font := UI.theme().default_font
		if _icon:
			draw_texture_rect(_icon, Rect2(-14, -8, 10, 10), false, Color(1, 1, 1, a))
		draw_string_outline(font, Vector2(-2, 1), _label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 3, Color(0.16, 0.1, 0.1, a))
		draw_string(font, Vector2(-2, 1), _label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 0.95, 0.75, a))
	for p in _parts:
		var c: Color = p.c
		if p.get("heart", false):   # a 5x4 pixel heart
			var o: Vector2 = p.p.round()
			for r in [[0, 1], [0, 3], [1, 0], [1, 1], [1, 2], [1, 3], [1, 4], [2, 1], [2, 2], [2, 3], [3, 2]]:
				draw_rect(Rect2(o + Vector2(r[1], r[0]), Vector2.ONE), Color(c, c.a * a))
			continue
		draw_rect(Rect2(p.p.round(), Vector2(p.s, p.s)), Color(c, c.a * a))
