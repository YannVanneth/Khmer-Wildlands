extends Control
## Start-up sequence: animated "Developed by Hexanine Team" logo, then a notice
## that this is a test version, then the title screen. Tap / any key skips a step.

const BG := Color("1b1510")
const GOLD := Color("e6bd6a")
const GOLD_DK := Color("a67a38")
const CREAM := Color("f4e8cc")
const TEAM := "HEXANINE TEAM"

var _t := 0.0
var _step := 0          # 0 = logo, 1 = test notice
var _fade := 1.0        # overlay alpha (1 = black)
var _leaving := false
var _notice: VBoxContainer
var _fireflies: Array[Vector3] = []   # x, y, phase


func _ready() -> void:
	theme = UI.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in 14:
		_fireflies.append(Vector3(rng.randf(), rng.randf_range(0.15, 0.95), rng.randf() * TAU))
	_build_notice()


func _build_notice() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UI.box(Color("2b2118"), GOLD, 10))
	center.add_child(panel)
	_notice = UI.vbox(6)
	_notice.custom_minimum_size = Vector2(300, 0)
	panel.add_child(_notice)
	panel.modulate.a = 0.0
	panel.visible = false
	var title := UI.label(tr("UI_TEST_TITLE"), GOLD, 14)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice.add_child(title)
	var version := UI.label(tr("UI_VERSION") % ProjectSettings.get_setting("application/config/version", "0.1.0"), UI.MUTED, 8)
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice.add_child(version)
	var body := UI.label(tr("UI_TEST_TEXT"), CREAM)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice.add_child(body)
	var thanks := UI.label(tr("UI_TEST_THANKS"), UI.GOOD)
	thanks.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	thanks.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notice.add_child(thanks)
	var hint := UI.label(tr("UI_TAP_CONTINUE"), UI.MUTED, 8)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice.add_child(hint)


func _process(delta: float) -> void:
	_t += minf(delta, 1.0 / 30.0)   # a slow first frame must not skip the animation
	if _step == 0:
		_fade = clampf(1.0 - _t / 0.6, 0.0, 1.0)
		if _t > 5.2:
			_fade = clampf((_t - 5.2) / 0.5, 0.0, 1.0)
		if _t > 5.8:
			_show_notice()
	elif _step == 1 and _t > 9.0:
		_go_to_title()
	queue_redraw()


func _show_notice() -> void:
	if _step == 1:
		return
	_step = 1
	_t = 0.0
	_fade = 0.0
	var panel := _notice.get_parent() as Control
	panel.visible = true
	create_tween().tween_property(panel, "modulate:a", 1.0, 0.5)


func _go_to_title() -> void:
	if _leaving:
		return
	_leaving = true
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.5)
	t.tween_callback(func() -> void: get_tree().change_scene_to_file("res://scenes/title.tscn"))


func _skip() -> void:
	if _step == 0:
		if _t < 4.0:
			_t = 4.0          # jump to the finished logo
		else:
			_show_notice()
	elif _t > 0.6:            # don't skip the notice by accident
		_go_to_title()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		accept_event()
		_skip()


func _unhandled_input(event: InputEvent) -> void:
	if (event is InputEventKey or event is InputEventJoypadButton) and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		_skip()


# --- drawing ------------------------------------------------------------------------

func _draw() -> void:
	var r := get_viewport_rect()
	draw_rect(r, BG)
	_draw_fireflies(r)
	if _step == 0:
		_draw_logo(r.size / 2.0 + Vector2(0, -22))
	draw_rect(r, Color(BG, _fade))


func _draw_fireflies(r: Rect2) -> void:
	for f in _fireflies:
		var x := fmod(f.x * r.size.x + _t * 6.0 + sin(_t * 0.7 + f.z) * 10.0, r.size.x)
		var y := f.y * r.size.y + sin(_t * 1.3 + f.z * 2.0) * 6.0
		var glow := 0.35 + 0.35 * sin(_t * 2.5 + f.z)
		draw_rect(Rect2(x, y, 1, 1), Color(1.0, 0.9, 0.5, glow))
		draw_rect(Rect2(x - 1, y - 1, 3, 3), Color(1.0, 0.85, 0.4, glow * 0.25))


## Hexagon outline draws itself, then nine little hexagons pop in (hexa-nine),
## then the team name types out under it.
func _draw_logo(c: Vector2) -> void:
	var R := 30.0
	var pts: Array[Vector2] = []
	for i in 7:
		var a := deg_to_rad(60.0 * i - 90.0)
		pts.append(c + Vector2(cos(a), sin(a)) * R)
	# 1) outline, drawn segment by segment (0.2 s – 1.2 s)
	var prog := clampf((_t - 0.2) / 1.0, 0.0, 1.0) * 6.0
	for i in 6:
		var seg := clampf(prog - i, 0.0, 1.0)
		if seg <= 0.0:
			break
		var a := pts[i].round()
		var b := a.lerp(pts[i + 1].round(), seg)
		draw_line(a + Vector2(1, 1), b + Vector2(1, 1), GOLD_DK, 3.0)
		draw_line(a, b, GOLD, 3.0)
	# 2) nine honeycomb cells pop in one by one (1.2 s – 2.6 s)
	var cells := [Vector2(-1, -1), Vector2(0, -1.15), Vector2(1, -1), Vector2(-1, 0), Vector2(0, 0),
		Vector2(1, 0), Vector2(-1, 1), Vector2(0, 1.15), Vector2(1, 1)]
	for i in cells.size():
		var k := clampf((_t - 1.2 - i * 0.15) / 0.25, 0.0, 1.0)
		if k <= 0.0:
			continue
		var pop := k + sin(k * PI) * 0.35          # small overshoot = bouncy
		var cc: Vector2 = c + cells[i] * Vector2(13, 11)
		var col := GOLD if i % 2 == 0 else Color("c4534a")
		_hexagon(cc, 5.5 * pop, col)
		_hexagon(cc + Vector2(-1, -1), 2.0 * pop, Color(1, 1, 1, 0.35 * k))
	# 3) "Developed by" fades in, the team name types out (2.4 s – 3.8 s)
	var font := get_theme_default_font()
	var by_a := clampf((_t - 2.4) / 0.5, 0.0, 1.0)
	_centered(font, tr("UI_DEVELOPED_BY"), c + Vector2(0, R + 18), 9, Color(UI.MUTED, by_a))
	var letters := int(clampf((_t - 2.7) / 1.0, 0.0, 1.0) * TEAM.length())
	if letters > 0:
		var shown := TEAM.substr(0, letters)
		var full_w := font.get_string_size(TEAM, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		var pos := c + Vector2(-full_w / 2.0, R + 38)
		draw_string(font, pos + Vector2(1, 1), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, GOLD_DK)
		draw_string(font, pos, shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, GOLD)
	var sub_a := clampf((_t - 3.8) / 0.6, 0.0, 1.0)
	_centered(font, tr("UI_GAME_TITLE") + " · " + tr("UI_GAME_SUBTITLE"), c + Vector2(0, R + 56), 8, Color(CREAM, sub_a * 0.8))


func _hexagon(center: Vector2, radius: float, col: Color) -> void:
	var poly := PackedVector2Array()
	for i in 6:
		var a := deg_to_rad(60.0 * i - 90.0)
		poly.append((center + Vector2(cos(a), sin(a)) * radius).round())
	draw_colored_polygon(poly, col)


func _centered(font: Font, text: String, at: Vector2, size: int, col: Color) -> void:
	if col.a <= 0.0:
		return
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string(font, at - Vector2(w / 2.0, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
