extends Modal
## "Good morning" summary: yesterday's results, overnight events, today's outlook.

var _yesterday: PackedStringArray = []
var _today: PackedStringArray = []


func _ready() -> void:
	Store.changed.connect(refresh)


func show_summary(yesterday: PackedStringArray, today: PackedStringArray) -> void:
	_yesterday = yesterday
	_today = today
	open()


func rebuild() -> void:
	title_label.text = UI.num(tr("MORNING_TITLE") % GameClock.day)
	UI.clear(body)
	var v := UI.vbox(2)
	v.custom_minimum_size = Vector2(260, 0)
	body.add_child(v)
	if not _yesterday.is_empty():
		v.add_child(UI.label(tr("MORNING_YESTERDAY"), UI.GOLD, UI.SMALL_SIZE))
		for line in _yesterday:
			v.add_child(_line(line))
	v.add_child(UI.label(tr("MORNING_TODAY"), UI.GOLD, UI.SMALL_SIZE))
	for line in _today:
		v.add_child(_line(line))
	if Store.can_watch(&"storm_help"):   # optional: neighbours bring bundles of fallen wood
		var help := UI.button(tr("AD_STORM_HELP") % Store.DATA.storm_help_wood, func() -> void: Store.watch(&"storm_help"))
		help.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(help)
	var ok := UI.button(tr("MORNING_OK"), close, 70)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ok)


func _line(text: String) -> Label:
	var l := UI.label("• " + text, UI.CREAM, UI.SMALL_SIZE)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(250, 0)
	return l


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("interact") or event.is_action_pressed("ui_accept")):
		get_viewport().set_input_as_handled()
		close()
		return
	super(event)
