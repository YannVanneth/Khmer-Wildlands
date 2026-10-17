extends Modal
## Pause menu with three pages: main, settings and history notes.

enum Page { MAIN, SETTINGS, NOTES }

var _page := Page.MAIN


func open() -> void:
	_page = Page.MAIN
	super()


func rebuild() -> void:
	UI.clear(body)
	match _page:
		Page.MAIN: _build_main()
		Page.SETTINGS: _build_settings()
		Page.NOTES: _build_notes()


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
	v.add_child(UI.button(tr("UI_NOTES") + " (%d)" % Progress.notes.size(), _go.bind(Page.NOTES)))
	v.add_child(UI.button(tr("UI_SETTINGS"), _go.bind(Page.SETTINGS)))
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
	v.add_child(UI.button(tr("UI_TOUCH") % (tr("UI_ON") if Settings.touch_controls else tr("UI_OFF")), func() -> void:
		Settings.set_touch_controls(not Settings.touch_controls)
		Game.current.touch.visible = Settings.touch_controls
		rebuild()))
	v.add_child(UI.button(tr("UI_BACK"), _go.bind(Page.MAIN)))


func _column() -> VBoxContainer:
	var v := UI.vbox(3)
	v.custom_minimum_size = Vector2(190, 0)
	body.add_child(v)
	return v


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
		list.add_child(UI.label(tr("NOTE_KIND_FACT") if fact else tr("NOTE_KIND_FICTION"), UI.GOOD if fact else UI.MUTED, 8))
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
