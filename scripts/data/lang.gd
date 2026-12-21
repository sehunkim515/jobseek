class_name Lang
extends RefCounted

const SOURCE := "ko"
const DEFAULT := "en"
const PSEUDO := "pseudo"
const DIR := "res://localization/"
const SETTINGS_PATH := "user://settings.cfg"

static var _code := ""
static var _data_map: Dictionary = {}
static var _ui_ready := false
static var _won_per_unit := 0
static var _domains := {}
static var _one_re: RegEx
const PLURAL_NOUNS := ["applications", "interviews", "rejections", "times", "months", "payments", "chances", "years",
		"centuries", "hours", "seconds", "points", "listings", "errors", "rewrites", "openings", "days", "weeks"]


static func code() -> String:
	if _code == "":
		_code = _arg_code()
		if _code == "" and (_is_capture_run() or DisplayServer.get_name() == "headless"):
			_code = SOURCE
		if _code == "":
			var cfg := ConfigFile.new()
			cfg.load(SETTINGS_PATH)
			_code = cfg.get_value("settings", "language", DEFAULT)
		if _code == "" or (_code != PSEUDO and not _names().has(_code)):
			_code = SOURCE
		if _code != SOURCE:
			_load_data_map()
	return _code


static func available() -> Array:
	var out := []
	var names := _names()
	for c in names:
		out.append([c, names[c]])
	return out


static func plural(text: String) -> String:
	if code() == SOURCE or code() == PSEUDO or not text.contains("1 "):
		return text
	if _one_re == null:
		_one_re = RegEx.create_from_string("(?<![0-9.,$\\-–])1 (" + "|".join(PLURAL_NOUNS) + ")\\b")
	var out := text
	var matches := _one_re.search_all(text)
	matches.reverse()
	for m in matches:
		var noun := m.get_string(1)
		var one := noun.left(-3) + "y" if noun.ends_with("ies") else noun.left(-1)
		out = out.left(m.get_start(1)) + one + out.substr(m.get_end(1))
	return out


static func won_per_unit() -> int:
	if _won_per_unit == 0:
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + "currency.json"))
		_won_per_unit = 1
		if parsed is Dictionary and parsed.get(code(), {}) is Dictionary:
			_won_per_unit = maxi(1, int(parsed.get(code(), {}).get("won_per_unit", 1)))
	return _won_per_unit


static func address(a: String) -> String:
	if _domains.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + "mail_domains.json"))
		_domains = {"_": true}
		if parsed is Dictionary and parsed.get(code(), {}) is Dictionary:
			_domains.merge(parsed.get(code(), {}))
	for k in _domains:
		if k != "_":
			a = a.replace(k, _domains[k])
	return a


static func _names() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + "languages.json"))
	var out := {}
	if parsed is Dictionary:
		for k in parsed:
			if not String(k).begins_with("_"):
				out[k] = parsed[k]
	return out


static func _is_capture_run() -> bool:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--autoshot"):
			return true
	return false


static func setup_ui() -> void:
	if _ui_ready:
		return
	_ui_ready = true
	var lang := code()
	if lang == SOURCE:
		TranslationServer.set_locale(SOURCE)
		return
	var t := Translation.new()
	t.locale = lang
	var done: Dictionary = {}
	if lang != PSEUDO:
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + lang + "/ui.json"))
		if parsed is Dictionary:
			done = parsed
	for row in source_ui():
		var text: String = pseudo(row[1]) if lang == PSEUDO else String(done.get(row[0], ""))
		t.add_message(StringName(row[0]), text if text != "" else row[1])
	TranslationServer.add_translation(t)
	TranslationServer.set_locale(lang)


static func source_ui() -> Array:
	var rows := []
	var f := FileAccess.open(DIR + "strings.csv", FileAccess.READ)
	if f == null:
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + SOURCE + "/ui.json"))
		if parsed is Dictionary:
			for k in parsed:
				rows.append([String(k), String(parsed[k])])
		return rows
	f.get_csv_line()
	while not f.eof_reached():
		var line := f.get_csv_line()
		if line.size() >= 2 and line[0] != "":
			rows.append([line[0], line[1]])
	return rows


static func localize(value: Variant) -> Variant:
	if code() == SOURCE:
		return value
	return _swap(value)


static func _swap(value: Variant) -> Variant:
	match typeof(value):
		TYPE_STRING:
			return _text(value)
		TYPE_ARRAY:
			var out := []
			for v in value:
				out.append(_swap(v))
			return out
		TYPE_DICTIONARY:
			var out := {}
			for k in value:
				var key: Variant = k
				if k is String and not String(k).begins_with("_"):
					key = _text(k)
				out[key] = value[k] if (k is String and String(k).begins_with("_")) else _swap(value[k])
			return out
	return value


static func _text(s: String) -> String:
	if not has_hangul(s):
		return s
	if _code == PSEUDO:
		return pseudo(s)
	var t: String = _data_map.get(s, "")
	return t if t != "" else s


static func _load_data_map() -> void:
	_data_map = {}
	if _code == PSEUDO:
		return
	var dir := DIR + _code + "/"
	for f in DirAccess.get_files_at(dir):
		if not f.ends_with(".json") or f == "ui.json":
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir + f))
		if parsed is Dictionary:
			_data_map.merge(parsed)


static func has_hangul(s: String) -> bool:
	for i in s.length():
		var c := s.unicode_at(i)
		if c >= 0xAC00 and c <= 0xD7A3:
			return true
	return false


@warning_ignore("integer_division")
static func pseudo(s: String) -> String:
	var out := ""
	for i in s.length():
		var c := s.unicode_at(i)
		if c >= 0xAC00 and c <= 0xD7A3:
			var n := c - 0xAC00
			out += char(97 + n % 26) + char(97 + (n / 26) % 26) + char(97 + n / 676)
		else:
			out += s[i]
	return out


static func _arg_code() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lang="):
			return a.substr(7)
	return ""
