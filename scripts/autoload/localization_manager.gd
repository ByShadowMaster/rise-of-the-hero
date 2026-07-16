extends Node
## Loads UI translations from CSV and applies the active locale.

signal language_changed(locale_code: String)

const CSV_PATH: String = "res://locale/ui_strings.csv"
const FALLBACK_LOCALE: String = "en"

var _loaded: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_translations()
	# Default until SettingsManager applies the saved preference.
	TranslationServer.set_locale(FALLBACK_LOCALE)


func _load_translations() -> void:
	if _loaded:
		return
	if not FileAccess.file_exists(CSV_PATH):
		push_warning("LocalizationManager: missing %s" % CSV_PATH)
		return
	var file := FileAccess.open(CSV_PATH, FileAccess.READ)
	if file == null:
		push_warning("LocalizationManager: could not open %s" % CSV_PATH)
		return

	var header_line: String = file.get_line().strip_edges()
	var headers: PackedStringArray = _parse_csv_line(header_line)
	if headers.size() < 2 or headers[0] != "keys":
		push_warning("LocalizationManager: invalid CSV header")
		return

	var translations: Dictionary = {} ## locale -> Translation
	for i in range(1, headers.size()):
		var locale: String = headers[i].strip_edges()
		if locale.is_empty():
			continue
		var tr_res := Translation.new()
		tr_res.locale = locale
		translations[locale] = tr_res

	while not file.eof_reached():
		var line: String = file.get_line()
		if line.strip_edges().is_empty():
			continue
		var cols: PackedStringArray = _parse_csv_line(line)
		if cols.is_empty():
			continue
		var key: String = cols[0].strip_edges()
		if key.is_empty():
			continue
		for i in range(1, headers.size()):
			var locale: String = headers[i].strip_edges()
			if not translations.has(locale):
				continue
			var message: String = cols[i] if i < cols.size() else ""
			(translations[locale] as Translation).add_message(key, message.replace("\\n", "\n"))

	for locale in translations.keys():
		TranslationServer.add_translation(translations[locale] as Translation)
	_loaded = true


func set_locale(locale_code: String) -> void:
	var code: String = locale_code.strip_edges()
	if code.is_empty():
		code = FALLBACK_LOCALE
	if not _loaded:
		_load_translations()
	TranslationServer.set_locale(code)
	language_changed.emit(code)


func get_locale() -> String:
	return TranslationServer.get_locale()


func t(key: String, default_english: String = "") -> String:
	var translated: String = tr(key)
	if translated == key and not default_english.is_empty():
		return default_english
	return translated


func _parse_csv_line(line: String) -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	var current := ""
	var in_quotes := false
	var i := 0
	while i < line.length():
		var ch: String = line[i]
		if ch == "\"":
			if in_quotes and i + 1 < line.length() and line[i + 1] == "\"":
				current += "\""
				i += 2
				continue
			in_quotes = not in_quotes
			i += 1
			continue
		if ch == "," and not in_quotes:
			result.append(current)
			current = ""
			i += 1
			continue
		current += ch
		i += 1
	result.append(current)
	return result
