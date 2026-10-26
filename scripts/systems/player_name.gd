class_name PlayerName
## The name the player gives the main character (Dara by default). The story text is
## written with "Dara" / "ដារ៉ា"; this swaps the loaded translations for copies with
## the player's name in, so every tr() in the game says it without knowing.
## (strings.csv is imported uncompressed so its messages can be listed.)

const DEFAULT := "Dara"
const DEFAULT_KM := "ដារ៉ា"
const MAX_LENGTH := 14

static var _originals: Array[Translation] = []
static var _patched: Array[Translation] = []
static var _applied := DEFAULT


## A tidy name from what was typed: trimmed, short, never empty.
static func clean(text: String) -> String:
	var n := text.strip_edges().replace("\n", " ").left(MAX_LENGTH).strip_edges()
	return DEFAULT if n == "" or n == DEFAULT_KM else n


static func apply(player_name: String) -> void:
	player_name = clean(player_name)
	if player_name == _applied:
		return
	if _originals.is_empty():
		for path: String in ProjectSettings.get_setting("internationalization/locale/translations", PackedStringArray()):
			var t := load(path) as Translation
			if t:
				_originals.append(t)
	for t in _patched:
		TranslationServer.remove_translation(t)
	_patched.clear()
	for t in _originals:
		if player_name == DEFAULT:
			TranslationServer.add_translation(t)
		else:
			TranslationServer.remove_translation(t)
			_patched.append(_renamed(t, player_name))
			TranslationServer.add_translation(_patched[-1])
	if player_name == DEFAULT:
		_patched.clear()
	_applied = player_name


static func _renamed(t: Translation, player_name: String) -> Translation:
	var out := Translation.new()
	out.locale = t.locale
	var en := RegEx.create_from_string("\\bDara\\b")
	for key in t.get_message_list():
		var msg := String(t.get_message(key))
		msg = en.sub(msg, player_name, true).replace(DEFAULT_KM, player_name)
		out.add_message(key, msg)
	return out
