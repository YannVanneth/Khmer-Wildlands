extends Modal
## "Report a problem" for testers: they describe what happened, then copy the
## report (to paste into Telegram/email) or save it as a file with their save game.

const LOG_LINES := 40

var _text: TextEdit
var _status: Label


func rebuild() -> void:
	title_label.text = tr("UI_REPORT")
	UI.clear(body)
	var v := UI.vbox(4)
	v.custom_minimum_size = Vector2(320, 0)
	body.add_child(v)
	var hint := UI.label(tr("REPORT_HINT"), UI.CREAM, 8)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(310, 0)
	v.add_child(hint)
	_text = TextEdit.new()
	_text.custom_minimum_size = Vector2(310, 70)
	_text.placeholder_text = tr("REPORT_PLACEHOLDER")
	_text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	v.add_child(_text)
	var row := UI.hbox(4)
	row.add_child(UI.button(tr("REPORT_COPY"), _copy, 100))
	row.add_child(UI.button(tr("REPORT_SAVE"), _save, 100))
	v.add_child(row)
	_status = UI.label("", UI.GOOD, 8)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(310, 0)
	v.add_child(_status)


## Everything a developer needs to reproduce the problem.
func report_text() -> String:
	var lines: PackedStringArray = [
		"Khmer Wildlands bug report",
		"Version: %s" % ProjectSettings.get_setting("application/config/version", "?"),
		"Date: %s" % Time.get_datetime_string_from_system(false, true),
		"Device: %s / %s %s" % [OS.get_model_name(), OS.get_name(), OS.get_version()],
		"Screen: %s  Locale: %s" % [DisplayServer.screen_get_size(), Settings.locale],
		"Game: day %d %s, chapter %d, slot %d" % [GameClock.day, GameClock.time_text(), Story.chapter, SaveManager.slot],
		"Player at: %s  Money: %d  Debt: %d" % [Progress.player_pos.round(), Inventory.money, Inventory.debt],
		"",
		"What happened:",
		_text.text if _text and _text.text.strip_edges() != "" else "(no description)",
		"",
		"Last log lines:",
	]
	lines.append_array(_log_tail())
	return "\n".join(lines)


func _log_tail() -> PackedStringArray:
	var path := "user://logs/godot.log"
	if not FileAccess.file_exists(path):
		return PackedStringArray(["(no log file on this device)"])
	var all := FileAccess.get_file_as_string(path).split("\n")
	return all.slice(maxi(all.size() - LOG_LINES, 0))


func _copy() -> void:
	SaveManager.save()
	DisplayServer.clipboard_set(report_text())
	_status.text = tr("REPORT_COPIED")


func _save() -> void:
	SaveManager.save()
	DirAccess.make_dir_recursive_absolute("user://bug_reports")
	var stamp := Time.get_datetime_string_from_system(false, false).replace(":", "-")
	var path := "user://bug_reports/report_%s.txt" % stamp
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		_status.text = tr("REPORT_FAILED")
		return
	f.store_string(report_text())
	if FileAccess.file_exists(SaveManager.path):
		f.store_string("\n\nSave game:\n" + FileAccess.get_file_as_string(SaveManager.path))
	f.close()
	_status.text = tr("REPORT_SAVED") % ProjectSettings.globalize_path(path)
