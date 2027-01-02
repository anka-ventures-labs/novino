extends "res://addons/anka_world/interface/loc.gd"
## The two story tables, permitted names, action labels and local money format.

const Keep := preload("res://addons/anka_world/interface/keep.gd")
const Web := preload("res://web.gd")
const CAPS := {"[E]": "use", "[F]": "ride", "[Esc]": "skip"}
const SAVING := {"Could not save": "car.save_failed", "The last save was damaged": "car.save_damaged", "Part of the last save could not be read": "car.save_partial",
	Keep.SHUT: "car.save_locked", Keep.NEWER: "car.save_newer", "This browser blocked saving": "car.save_browser_blocked"}
const VARIABLES := ["player", "amount", "fine", "item", "job", "subject", "vehicle", "who",
	"price", "pay", "tips", "style", "move", "place", "metres", "seconds", "percent", "done", "of", "left", "from", "to", "n", "key"]
# One Vietnamese letter per cluster, including decomposed tone and vowel marks.
const LETTER := ("(?:[b-dđghklmnpqrstvx]|[àáảãạằắẳẵặầấẩẫậèéẻẽẹềếểễệìíỉĩịòóỏõọồốổỗộờớởỡợùúủũụừứửữựỳýỷỹỵ]"
	+ "|(?:a[\u0306\u0302]?|e\u0302?|o[\u0302\u031B]?|u\u031B?|[iyăâêôơư])"
	+ "[\u0300\u0301\u0309\u0303\u0323]?|[aeo]\u0323\u0302|a\u0323\u0306)")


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


func _render(template: String, vars: Dictionary, resolve: Callable) -> String:
	return Web.safe_text(super(template, vars, resolve))
