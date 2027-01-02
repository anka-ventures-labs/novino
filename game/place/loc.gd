extends "res://addons/anka_world/interface/loc.gd"
## The two story tables, permitted names, action labels and local money format.

const Keep := preload("res://addons/anka_world/interface/keep.gd")
const Web := preload("res://web.gd")
const CAPS := {"[E]": "use", "[F]": "ride", "[Esc]": "skip"}
const SAVING := {"Could not save": "car.save_failed", "The last save was damaged": "car.save_damaged", "Part of the last save could not be read": "car.save_partial",
	Keep.SHUT: "car.save_locked", Keep.NEWER: "car.save_newer", "This browser blocked saving": "car.save_browser_blocked"}
const VARIABLES := ["player", "amount", "fine", "item", "job", "subject", "vehicle", "who",
	"price", "pay", "tips", "style", "move", "place", "stop", "metres", "seconds", "percent", "done", "of", "left", "from", "to", "n", "key"]
# One Vietnamese letter per cluster, including decomposed tone and vowel marks.
const LETTER := ("(?:[b-dđghklmnpqrstvx]|[àáảãạằắẳẵặầấẩẫậèéẻẽẹềếểễệìíỉĩịòóỏõọồốổỗộờớởỡợùúủũụừứửữựỳýỷỹỵ]"
	+ "|(?:a[\u0306\u0302]?|e\u0302?|o[\u0302\u031B]?|u\u031B?|[iyăâêôơư])"
	+ "[\u0300\u0301\u0309\u0303\u0323]?|[aeo]\u0323\u0302|a\u0323\u0306)")


const NAMES_PATH := "res://data/novino/names.json"
var _parody_entries := {}
var _parody_order := []
var _parody_zones := []
var _parody_loaded := false
var _tower_re := RegEx.create_from_string("\\bS([12])(\\.\\d+)?\\b")


func _init() -> void:
	super({
		"languages": ["en", "vi"],
		"tables": "res://story/loc/ui_%s.json",
		"variables": VARIABLES,
		"money": ["amount", "fine", "price", "pay", "tips"],
		"grouping": {"en": ",", "vi": "."},
		"caps": CAPS,
		"default_name": "Phong",
		"name_pattern": "\\A(?=\\S)(?:" + LETTER + "| ){1,12}(?<! )\\z",
		"saving": SAVING,
	})


func format_vnd(amount: int) -> String:
	return format_number(amount)


## Maps pinned real place, street, or vehicle names through data/novino/names.json.
func parody(text: String) -> String:
	if text.is_empty(): return ""
	_load_parody()
	if _parody_entries.has(text):
		var hit: Dictionary = _parody_entries[text]
		return str(hit.get(language, hit.get("en", text)))
	var out := text
	for pair in _parody_zones:
		if out.findn(pair[0]) >= 0: out = out.replacen(pair[0], pair[1])
	for key in _parody_order:
		if out.find(key) >= 0:
			var row: Dictionary = _parody_entries[key]
			out = out.replace(key, str(row.get(language, row.get("en", key))))
	out = _tower_re.sub(out, "B$1$2", true)
	return out


func _load_parody() -> void:
	if _parody_loaded: return
	_parody_loaded = true
	if not FileAccess.file_exists(NAMES_PATH): return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(NAMES_PATH))
	if not parsed is Dictionary: return
	_parody_entries = parsed.get("entries", {})
	for zone in parsed.get("street_rule", {}).get("zones", []):
		_parody_zones.append([str(zone.real), str(zone.vi)])
		_parody_zones.append([str(zone.ascii), str(zone.vi)])
	# Longest keys first so compound names match before single words, excluding single-code or ambiguous Vietnamese words.
	var keys := []
	for key in _parody_entries:
		if str(key).length() >= 3 and not str(key) in ["S1", "S2", "Evo", "Kia"]: keys.append(str(key))
	keys.sort_custom(func(a: String, b: String): return a.length() > b.length())
	_parody_order = keys


func _render(template: String, vars: Dictionary, resolve: Callable) -> String:
	return Web.safe_text(super(template, vars, resolve))
