class_name Atmosphere
extends Node2D
## The sky over the world: the day/night tint, lamp-lit windows, fires and fireflies
## glowing in the dark (on a layer the night tint does not darken), drifting cloud
## shadows, morning mist over the water, wind in the plants, rain and its splashes,
## storm lightning and a soft vignette. "Simple effects" in the settings switches the
## costly parts off for older phones.

const NightGlow := preload("res://scripts/world/night_glow.gd")
const RainFx := preload("res://scripts/world/rain_fx.gd")
const Rain := preload("res://scripts/world/rain.gd")

static var _sway: ShaderMaterial
static var _water: ShaderMaterial
static var _season: ShaderMaterial
static var _light_tex: Texture2D

var world: World
var tint: CanvasModulate
var glow: Node2D
var _clouds: Node2D
var _mist: Node2D
var _flash: ColorRect
var _vignette: TextureRect
var _rainbow: Control
var _bolt_t := 5.0
var _t := 0.0
var _fps_sum := 0.0      # the first seconds of play on a phone: is it keeping up?
var _fps_n := 0

const FPS_CHECK_FROM := 5.0
const FPS_CHECK_TO := 13.0
const FPS_MIN := 40.0


## The material every swaying plant shares; its strength follows the wind.
static func sway_material() -> ShaderMaterial:
	if _sway == null:
		_sway = ShaderMaterial.new()
		_sway.shader = preload("res://shaders/wind_sway.gdshader")
	return _sway


## Glints on the water tiles (set on the animated ground layers).
static func water_material() -> ShaderMaterial:
	if _water == null:
		_water = ShaderMaterial.new()
		_water.shader = preload("res://shaders/water.gdshader")
	return _water


## Grass yellowing in the dry season (set on the still ground layers).
static func season_material() -> ShaderMaterial:
	if _season == null:
		_season = ShaderMaterial.new()
		_season.shader = preload("res://shaders/season.gdshader")
	return _season


## Soft round light for lamps and fires (PointLight2D texture).
static func light_texture() -> Texture2D:
	if _light_tex == null:
		_light_tex = soft_circle(128, Color(1, 1, 1, 1))
	return _light_tex


static func soft_circle(size: int, center: Color) -> GradientTexture2D:
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	g.width = size
	g.height = size
	var grad := Gradient.new()
	grad.set_color(0, center)
	grad.set_color(1, Color(center, 0.0))
	grad.add_point(0.45, Color(center, center.a * 0.35))
	g.gradient = grad
	return g


## The part of the world the camera shows, in world coordinates.
static func view_rect(ci: CanvasItem) -> Rect2:
	var vp := ci.get_viewport()
	return vp.get_canvas_transform().affine_inverse() * vp.get_visible_rect()


func _ready() -> void:
	tint = CanvasModulate.new()
	add_child(tint)
	GameClock.hour_changed.connect(func(_h: int) -> void: _move_sun())
	_move_sun()
	var glow_layer := CanvasLayer.new()   # above the world, untouched by its night tint
	glow_layer.layer = 1
	glow_layer.follow_viewport_enabled = true
	add_child(glow_layer)
	glow = NightGlow.new()
	glow.world = world
	glow_layer.add_child(glow)
	var splashes := RainFx.new()
	splashes.world = world
	splashes.z_index = 3
	add_child(splashes)
	_clouds = _sky_quad(preload("res://shaders/clouds.gdshader"), 4)
	_clouds.material.set_shader_parameter("noise", _noise(0.011, 7))
	_mist = _sky_quad(preload("res://shaders/mist.gdshader"), 4)
	_mist.material.set_shader_parameter("noise", _noise(0.016, 21))
	_mist.material.set_shader_parameter("mask", _water_mask())
	_mist.material.set_shader_parameter("map_size", Vector2(MapData.W, MapData.H) * MapData.TILE)
	var over := CanvasLayer.new()   # screen-space: vignette and lightning, under the rain
	over.layer = 4
	add_child(over)
	_rainbow = Control.new()   # after a daytime shower, while the sun comes out
	_rainbow.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rainbow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_rainbow.material = add
	_rainbow.draw.connect(_draw_rainbow)
	over.add_child(_rainbow)
	_vignette = TextureRect.new()
	_vignette.texture = _vignette_texture()
	_vignette.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vignette.stretch_mode = TextureRect.STRETCH_SCALE
	_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.add_child(_vignette)
	_flash = ColorRect.new()
	_flash.color = Color(0.92, 0.95, 1.0, 0.0)
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.add_child(_flash)
	var rain_layer := CanvasLayer.new()
	rain_layer.layer = 5
	rain_layer.add_child(Rain.new())
	add_child(rain_layer)
	update_now()


## The sun has moved: shadows fall west in the morning, east in the afternoon, and stretch
## when it is low. Redraws the scenery once an hour (cheap).
func _move_sun() -> void:
	var h := clampf(DayLight.hours(), 6.0, 18.0)
	var k := (h - 12.0) / 6.0
	Px.sun = Vector2(roundf(k * 3.0), 1.0 + absf(k) * 0.6)
	if world.entities:
		for n in world.entities.get_children():
			if n is CanvasItem:
				n.queue_redraw()


## A quad that always covers the camera view, drawn with `shader` at depth `z`.
func _sky_quad(shader: Shader, z: int) -> Node2D:
	var q := Node2D.new()
	q.z_index = z
	var m := ShaderMaterial.new()
	m.shader = shader
	q.material = m
	q.draw.connect(func() -> void: q.draw_rect(view_rect(q).grow(8), Color.WHITE))
	add_child(q)
	return q


static func _noise(freq: float, noise_seed: int) -> NoiseTexture2D:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	n.fractal_octaves = 3
	n.seed = noise_seed
	var t := NoiseTexture2D.new()
	t.width = 256
	t.height = 256
	t.seamless = true
	t.noise = n
	return t


## The map's water changed (the lake rose or fell): the mist follows it.
func refresh_masks() -> void:
	_mist.material.set_shader_parameter("mask", _water_mask())


## One texel per tile, white over open water and the paddy: where the mist lies.
func _water_mask() -> ImageTexture:
	var img := Image.create(MapData.W, MapData.H, false, Image.FORMAT_L8)
	for y in MapData.H:
		for x in MapData.W:
			var t := world.tile_at(Vector2i(x, y))
			img.set_pixel(x, y, Color.WHITE if t == MapData.T.WATER or t == MapData.T.PADDY else Color.BLACK)
	return ImageTexture.create_from_image(img)


static func _vignette_texture() -> GradientTexture2D:
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.08, 1.08)
	g.width = 96
	g.height = 96
	var grad := Gradient.new()
	grad.set_color(0, Color(0.1, 0.06, 0.12, 0.0))
	grad.set_color(1, Color(0.1, 0.06, 0.12, 0.42))
	grad.add_point(0.55, Color(0.1, 0.06, 0.12, 0.0))
	g.gradient = grad
	return g


func _process(delta: float) -> void:
	_t += delta
	update_now()
	_check_speed()
	if Weather.stormy():
		_bolt_t -= delta
		if _bolt_t <= 0.0:
			_bolt_t = randf_range(9.0, 22.0)
			_strike()


## Applies the light and weather of this moment (also called once when the map is built,
## so the first frame is already right).
func update_now() -> void:
	var dark := DayLight.darkness()
	var rich := Settings.effects
	tint.color = DayLight.tint()
	if world.player:   # light only from a torch, or the peddler's kerosene lantern (a wider circle)
		var kerosene := Inventory.has(&"kerosene_lantern")
		var lit := kerosene or Inventory.has(&"torch")
		world.player.lantern.energy = dark * (1.05 if kerosene else 0.9) if lit else 0.0
		world.player.lantern.texture_scale = 1.7 if kerosene else 1.0
	var wind := Weather.wind()
	sway_material().set_shader_parameter("strength", wind * 0.9 if rich else 0.0)
	sway_material().set_shader_parameter("speed", 1.1 + wind * 0.6)
	water_material().set_shader_parameter("glint", maxf((1.0 - dark) * (0.3 if Weather.raining() else 1.0), Moon.shine() * 0.6))
	season_material().set_shader_parameter("dry", Weather.dryness())
	season_material().set_shader_parameter("wet", Weather.wetness())
	var day := 1.0 - dark
	_clouds.visible = rich and day > 0.05
	if _clouds.visible:
		var m: ShaderMaterial = _clouds.material
		m.set_shader_parameter("cover", Weather.cloud_cover())
		m.set_shader_parameter("strength", 0.15 * day * (0.5 if Weather.raining() else 1.0))
		m.set_shader_parameter("drift", Vector2(4.0, 1.2) * (1.0 + wind * 2.0))
		_clouds.queue_redraw()
	var h := DayLight.hours()
	var mist := smoothstep(4.25, 5.5, h) * (1.0 - smoothstep(7.25, 9.0, h)) if h < 12.0 else 0.0
	mist *= 1.0 if Weather.is_wet() else 0.55
	_mist.visible = rich and mist > 0.02
	if _mist.visible:
		_mist.material.set_shader_parameter("amount", mist)
		_mist.queue_redraw()
	_vignette.modulate.a = 0.7 + 0.3 * dark
	_rainbow.visible = rich and Weather.rainbow() * day > 0.01
	if _rainbow.visible:
		_rainbow.queue_redraw()
	var lamps := DayLight.lamps() if rich else 0.0
	for l: PointLight2D in get_tree().get_nodes_in_group(&"lamp_lights"):
		var e: float = l.get_meta(&"base", 0.6) * lamps
		l.enabled = e > 0.01
		l.energy = e
	for l: PointLight2D in get_tree().get_nodes_in_group(&"fire_lights"):
		var e: float = l.get_meta(&"base", 0.8) * dark * (0.86 + 0.14 * sin(_t * 13.0 + l.position.x)) if rich else 0.0
		l.enabled = e > 0.01 and l.is_visible_in_tree()
		l.energy = e


## A faint rainbow arching across the sky after the rain.
func _draw_rainbow() -> void:
	var a := Weather.rainbow() * (1.0 - DayLight.darkness())
	var size := _rainbow.size
	var r := size.x * 0.9   # (from the width, so it arcs the same on a wide or a tall screen)
	var c := Vector2(size.x * 0.62, size.y * 0.16 + r)
	var bands := [Color("d0584f"), Color("ee9a52"), Color("f4d265"), Color("8dc06a"), Color("6cb2d4"), Color("8a7ad1")]
	for i in bands.size():
		_rainbow.draw_arc(c, r - i * 2.0, PI * 1.05, PI * 1.95, 96, Color(bands[i], 0.15 * a), 2.0)


## On phones only: if the rich effects keep the frame rate under FPS_MIN, use simple ones.
func _check_speed() -> void:
	if not OS.has_feature("mobile") or Settings.effects_chosen or not Settings.effects or _t > FPS_CHECK_TO + 1.0:
		return
	if _t >= FPS_CHECK_FROM and _t < FPS_CHECK_TO:
		_fps_sum += Engine.get_frames_per_second()
		_fps_n += 1
	elif _t >= FPS_CHECK_TO and _fps_n > 0:
		var avg := _fps_sum / _fps_n
		_fps_n = 0
		if avg < FPS_MIN:
			Settings.fall_back_to_simple()
			if Game.current:
				Game.current.toast(tr("MSG_EFFECTS_SIMPLE"))


## A lightning flash (soft, so it is never harsh on the eyes) and thunder a moment later.
func _strike() -> void:
	var t := create_tween()
	t.tween_property(_flash, "color:a", 0.32, 0.05)
	t.tween_property(_flash, "color:a", 0.04, 0.12)
	t.tween_property(_flash, "color:a", 0.22, 0.05)
	t.tween_property(_flash, "color:a", 0.0, 0.45)
	await get_tree().create_timer(randf_range(0.5, 1.8), false).timeout
	if is_inside_tree() and Game.current:
		Game.current.sfx(&"thunder", -3.0)
		world.player.shake(1.5, 0.4)
