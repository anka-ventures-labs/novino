extends RefCounted
## Keep the key or pair and its arguments until draw time. Bind changed to redraw.

signal changed(lang: String)

const Keep := preload("res://addons/anka_world/interface/keep.gd")
const CAPS := {"[E]": "use", "[F]": "ride", "[Esc]": "skip"}
const SAVING := {"Could not save": "car.save_failed", "The last save was damaged": "car.save_damaged", "Part of the last save could not be read": "car.save_partial",
	Keep.SHUT: "car.save_locked", Keep.NEWER: "car.save_newer"}
const VARIABLES := ["player", "amount", "fine", "item", "job", "subject", "vehicle", "who",
	"price", "pay", "tips", "style", "move", "place", "metres", "seconds", "percent", "done", "of", "left", "from", "to", "n", "key"]
# One Vietnamese letter per cluster, including decomposed tone and vowel marks.
const LETTER := ("(?:[b-dđghklmnpqrstvx]|[àáảãạằắẳẵặầấẩẫậèéẻẽẹềếểễệìíỉĩịòóỏõọồốổỗộờớởỡợùúủũụừứửữựỳýỷỹỵ]"
	+ "|(?:a[\u0306\u0302]?|e\u0302?|o[\u0302\u031B]?|u\u031B?|[iyăâêôơư])"
	+ "[\u0300\u0301\u0309\u0303\u0323]?|[aeo]\u0323\u0302|a\u0323\u0306)")

var language: String = "en":
	set(lang):
		if lang in ["en", "vi"] and lang != language:
			language = lang
			changed.emit(lang)
var player_name: String = "Phong":
	set(value):
		if _name.search(value.to_lower()):
			player_name = value

var _ui := {}
var _name := RegEx.create_from_string("\\A(?=\\S)(?:" + LETTER + "| ){1,12}(?<! )\\z")
var _tokens := RegEx.create_from_string(r"\[E\]|\[F\]|\[Esc\]|\{([a-z][a-z0-9_]*)\}")


func _init() -> void:
	for lang in ["en", "vi"]:
		var path := "res://story/loc/ui_%s.json" % lang
		var data = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not data is Dictionary:
			push_error("Missing or invalid %s. Run tools/stage_story.py." % path)
			data = {}
		_ui[lang] = data


func set_language(lang: String) -> void:
	language = lang


func set_player_name(value: String) -> bool:
	player_name = value
	return player_name == value


func format_vnd(amount: int) -> String:
	var digits := str(amount).trim_prefix("-")
	var separator := "." if language == "vi" else ","
	for i in range(digits.length() - 3, 0, -3):
		digits = digits.insert(i, separator)
	return ("-" if amount < 0 else "") + digits


func t(key: String, vars := {}, action_resolver := Callable()) -> String:
	return _render(_ui[language].get(key, key), vars, action_resolver)


func pick(pair: Dictionary, vars := {}, action_resolver := Callable()) -> String:
	return _render(pair[language], vars, action_resolver)


func _render(template: String, vars: Dictionary, resolve: Callable) -> String:
	# Keep action slots separate so neither missing variables nor inserted text
	# can accidentally become bindings.
	var pieces := PackedStringArray()
	var slots := {}
	var start := 0
	for token in _tokens.search_all(template):
		pieces.append(template.substr(start, token.get_start() - start))
		start = token.get_end()
		var raw := token.get_string()
		var key := token.get_string(1)
		if key == "player":
			pieces.append(player_name)
		elif key in VARIABLES:
			var value = vars.get(key, raw)
			if key in ["amount", "fine", "price", "pay", "tips"] and (value is int or value is float):
				value = format_vnd(int(value))
			pieces.append(str(value))
		else:
			slots[pieces.size()] = CAPS.get(raw, key)
			pieces.append(raw)
	pieces.append(template.substr(start))
	if resolve.is_valid():
		for i in slots:
			var cap: String = resolve.call(slots[i])
			if not cap.is_empty():
				pieces[i] = "[%s]" % cap if pieces[i] in CAPS else cap
	return "".join(pieces)


## What the engine says about a save, addons/anka_world/interface/keep.gd, in the words of the game.
func saving(trouble: String) -> String:
	return t(SAVING[trouble]) if SAVING.has(trouble) else trouble
