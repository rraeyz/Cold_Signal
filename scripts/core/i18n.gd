class_name I18nService
extends Node

## Bilingual localization service (EN default + TR) with zero hardcoded UI strings.
## Zero Node3D dependencies; usable both as Autoload (`I18n`) and standalone instance.

signal locale_changed(new_locale: String)

const DEFAULT_LOCALE := "en"
const SUPPORTED_LOCALES: Array[String] = ["en", "tr"]
const LOCALE_PATHS := {
	"en": "res://data/i18n/en.json",
	"tr": "res://data/i18n/tr.json",
}

var _current_locale: String = DEFAULT_LOCALE
var _tables: Dictionary = {}


func _ready() -> void:
	load_all_tables()
	# ProjectSettings loads custom_font before the first import scan has created
	# the font resource. Install it at runtime, before any screen is built.
	if self == get_node_or_null("/root/I18n"):
		var window := get_tree().root
		if window.theme == null:
			window.theme = Theme.new()
		window.theme.default_font = load("res://assets/fonts/LiberationSans-Regular.ttf") as Font


func load_all_tables() -> bool:
	_tables.clear()
	var all_ok := true
	for loc in SUPPORTED_LOCALES:
		var path: String = LOCALE_PATHS[loc]
		if not FileAccess.file_exists(path):
			all_ok = false
			continue
		var raw := FileAccess.get_file_as_string(path)
		var parsed: Variant = JSON.parse_string(raw)
		if typeof(parsed) == TYPE_DICTIONARY:
			_tables[loc] = parsed as Dictionary
		else:
			all_ok = false
	return all_ok


func get_locale() -> String:
	return _current_locale


func set_locale(loc: String) -> bool:
	if not SUPPORTED_LOCALES.has(loc):
		return false
	if _tables.is_empty():
		load_all_tables()
	if _current_locale == loc:
		return true
	_current_locale = loc
	locale_changed.emit(_current_locale)
	return true


func toggle_locale() -> String:
	var next_loc := "tr" if _current_locale == "en" else "en"
	set_locale(next_loc)
	return _current_locale


func has_key(key: String, loc: String = "") -> bool:
	if _tables.is_empty():
		load_all_tables()
	var target := _current_locale if loc.is_empty() else loc
	var table: Dictionary = _tables.get(target, {})
	return table.has(key)


func field_observation(source: String, guided: bool) -> String:
	return t(("observe." if guided else "detail.") + source)


func t(key: String, params: Dictionary = {}) -> String:
	if _tables.is_empty():
		load_all_tables()
	var table: Dictionary = _tables.get(_current_locale, {})
	var text: String = ""
	if table.has(key):
		text = str(table[key])
	else:
		var fallback: Dictionary = _tables.get(DEFAULT_LOCALE, {})
		text = str(fallback.get(key, key))
	for k in params.keys():
		text = text.replace("{%s}" % str(k), str(params[k]))
	return text


func validate_parity() -> Dictionary:
	if _tables.is_empty():
		load_all_tables()
	var en_table: Dictionary = _tables.get("en", {})
	var tr_table: Dictionary = _tables.get("tr", {})
	var missing_in_tr: Array[String] = []
	var missing_in_en: Array[String] = []

	for k in en_table.keys():
		if not tr_table.has(k):
			missing_in_tr.append(str(k))
	for k in tr_table.keys():
		if not en_table.has(k):
			missing_in_en.append(str(k))

	return {
		"ok": missing_in_tr.is_empty() and missing_in_en.is_empty() and not en_table.is_empty(),
		"en_count": en_table.size(),
		"tr_count": tr_table.size(),
		"missing_in_tr": missing_in_tr,
		"missing_in_en": missing_in_en,
	}


## Preserve explicit directions in the guide and in the optional hint system.
func field_text(key: String) -> String:
	var session := get_node_or_null("/root/GameSession")
	var alternate := "field."+key
	if session and not session.settings.get("guided_play",false) and has_key(alternate):
		return t(alternate)
	return t(key)
