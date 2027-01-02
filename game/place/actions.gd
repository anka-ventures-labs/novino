extends RefCounted
## Every action of the game, said once: its keys and mouse buttons, and where a finger finds it. The town, the streets' fights, the practice, questions,
## cards and cutscenes all ask the same table, so a key, a mouse button and a finger reach the same thing.
##
##   keys = Actions.keys()
##   match keys.pressed(event, "fight"): "strike": …
##
## States: "foot", "car" (scooters too), "fight", "over" (the card after a fight), "scene", "choice" and "card". A row without `in` works in all of them.
## `touch` is the place of the button, in the words of interface/touch.gd. A row with "listed": false is not in the list of keys on F1, which has no room for it.
## `word` is the text that says what it does, if that is not "key." and its id. Buttons bear pictures and no words (`short` is empty): the words of the
## story are too long for a thumb's button, and docs/TOUCH_WORDS_WANTED.md asks for short ones. They are used as soon as they are there, see `short_word`.

const Keys := preload("res://addons/anka_world/interface/keys.gd")

const ROWS := [
	{"id": "move", "keys": [KEY_W, KEY_A, KEY_S, KEY_D], "says": "Move", "group": "Move", "hint": true, "touch": {"foot": "move", "car": "move", "fight": "move"}},
	{"id": "arrows", "keys": [KEY_UP, KEY_LEFT, KEY_DOWN, KEY_RIGHT], "says": "Move as well", "group": "Move", "shows": "Arrows"},
	{"id": "run", "keys": [KEY_SHIFT], "says": "Run", "in": ["foot"], "group": "Move", "hint": true, "touch": "edge"},
	{"id": "brake", "keys": [KEY_SPACE], "says": "Handbrake", "in": ["car"], "group": "Move", "touch": "near", "icon": "handbrake"},
	{"id": "reverse", "keys": [KEY_X], "says": "Reverse or drive", "in": ["car"], "group": "Move"},
	{"id": "rescue", "keys": [KEY_R], "says": "Back on the road", "in": ["car"], "group": "Move", "touch": "top", "icon": "rescue"},
	{"id": "back_to_car", "keys": [KEY_R], "says": "Back to the car", "in": ["foot"], "group": "Move", "hint": true, "touch": "top", "icon": "rescue"},
	{"id": "self", "keys": [KEY_G], "says": "Drive for me", "in": ["car"], "group": "Car", "hint": true, "touch": "top", "icon": "self"},
	{"id": "where", "keys": [KEY_T], "says": "Where to", "in": ["car"], "group": "Car", "hint": true, "touch": "hold:self"},
	{"id": "view", "keys": [KEY_C], "says": "Camera", "in": ["car", "foot"], "group": "Car", "hint": true, "touch": "top", "icon": "view"},
	{"id": "enter", "keys": [KEY_F], "says": "Get in", "in": ["foot"], "group": "Car"},
	{"id": "leave", "keys": [KEY_F], "says": "Get out", "in": ["car"], "group": "Car", "hint": true, "touch": "top", "icon": "leave"},
	{"id": "left", "keys": [KEY_Q], "says": "Signal left", "in": ["car"], "group": "Car"},
	{"id": "right", "keys": [KEY_E], "says": "Signal right", "in": ["car"], "group": "Car"},
	{"id": "hazard", "keys": [KEY_Z], "says": "Hazard lights", "in": ["car"], "group": "Car"},
	{"id": "lamps", "keys": [KEY_B], "says": "Headlights", "in": ["car"], "group": "Car"},
	{"id": "horn", "keys": [KEY_H], "says": "Horn", "in": ["car"], "group": "Car", "touch": "near", "icon": "horn"},
	{"id": "later", "keys": [KEY_L], "says": "A quarter later", "group": "World", "shift": false},
	{"id": "hour_later", "keys": [KEY_L], "says": "An hour later", "group": "World", "shift": true},
	{"id": "dial", "keys": [KEY_Y], "says": "Time and rain", "group": "World"},
	{"id": "traffic", "keys": [KEY_N], "says": "How much traffic", "group": "World"},
	{"id": "mute", "keys": [KEY_M], "says": "Mute", "group": "World"},
	{"id": "save", "keys": [KEY_F5], "says": "Save", "group": "World"},
	{"id": "load", "keys": [KEY_F9], "says": "Load", "group": "World"},
	{"id": "numbers", "keys": [KEY_I], "says": "Frame rate and cost", "group": "Picture"},
	{"id": "photo", "keys": [KEY_P], "says": "Take a photo", "group": "Picture"},
	# In a fight Tab holds it for the settings.
	{"id": "hide", "keys": [KEY_TAB], "says": "Hide everything", "in": ["foot", "car"], "group": "Picture"},
	{"id": "guide", "keys": [KEY_SLASH, KEY_F1], "says": "All keys", "group": "Picture", "hint": true, "shows": "?"}]

## What the story adds to the town: sandbox.gd merges them in. Without it the place is only a town to walk and drive in.
const STORY := [
	{"id": "use", "keys": [KEY_E], "in": ["foot"], "says": "Use", "touch": "main", "icon": "hand"},
	{"id": "ride", "keys": [KEY_F], "in": ["foot"], "says": "Hop on / borrow", "touch": "near", "icon": "scooter"},
	{"id": "skip", "keys": [KEY_ESCAPE], "in": ["scene", "fight", "over"], "says": "Skip", "touch": {"scene": "top", "fight": "top"}, "icon": "skip"},
	{"id": "counter", "keys": [KEY_C], "in": ["fight"], "says": "Counter", "touch": "near", "icon": "shield"},
	{"id": "dodge", "keys": [KEY_SPACE], "in": ["fight"], "says": "Dodge", "touch": "near", "icon": "dodge"},
	{"id": "heavy", "keys": [KEY_R], "in": ["fight"], "says": "Heavy", "touch": "near", "icon": "heavy"},
	{"id": "lang", "keys": [KEY_F8], "says": "EN / VI"},
	{"id": "menu", "keys": [KEY_ESCAPE], "in": ["foot", "car"], "says": "Menu", "touch": "top", "icon": "pause"},
	{"id": "artifacts", "keys": [KEY_J], "says": "Artifacts", "touch": {"foot": "top"}, "icon": "papers"},
	{"id": "arena", "keys": [KEY_B], "in": ["foot"], "says": "Practice"}]

## What was asked by its key code before, or only exists for a finger.
const MORE := [
	# A passer-by is struck on foot, and that begins the fight.
	{"id": "strike", "keys": [], "mouse": [MOUSE_BUTTON_LEFT], "in": ["foot", "fight"], "word": "help.strike", "touch": {"foot": "near", "fight": "main"}, "icon": "fist"},
	{"id": "grab", "keys": [KEY_F], "in": ["fight"], "word": "help.prop", "touch": "far", "icon": "grab"},
	{"id": "finish", "keys": [KEY_E], "in": ["fight"], "word": "help.heavy", "touch": "far", "icon": "finish"},
	{"id": "sprint", "keys": [KEY_SHIFT], "in": ["fight"], "word": "key.run", "touch": "edge"},
	{"id": "boxing", "keys": [KEY_1], "in": ["fight", "over"], "word": "hud.style.boxing"},
	{"id": "muay_thai", "keys": [KEY_2], "in": ["fight", "over"], "word": "hud.style.muay_thai"},
	{"id": "wing_chun", "keys": [KEY_3], "in": ["fight", "over"], "word": "hud.style.wing_chun"},
	{"id": "style", "keys": [KEY_Q], "in": ["fight"], "word": "help.styles", "touch": "far", "icon": "style"},
	{"id": "hold", "keys": [KEY_4], "in": ["fight"], "word": "help.prop"},
	{"id": "settings", "keys": [KEY_TAB], "in": ["fight"], "word": "menu.settings", "touch": "top", "icon": "pause"},
	{"id": "again", "keys": [KEY_ENTER, KEY_KP_ENTER], "shows": "Enter", "in": ["over"], "word": "fail.retry"},
	{"id": "first", "keys": [KEY_1], "in": ["choice"], "word": "help.talk"},
	{"id": "second", "keys": [KEY_2], "in": ["choice"], "word": "help.talk"},
	{"id": "third", "keys": [KEY_3], "in": ["choice"], "word": "help.talk"},
	{"id": "fourth", "keys": [KEY_4], "in": ["choice"], "word": "help.talk"},
	{"id": "fifth", "keys": [KEY_5], "in": ["choice"], "word": "help.talk"},
	{"id": "sixth", "keys": [KEY_6], "in": ["choice"], "word": "help.talk"},
	{"id": "no_answer", "keys": [KEY_ESCAPE], "in": ["choice"], "word": "hud.prompt.leave"},
	{"id": "dismiss", "keys": [KEY_ESCAPE], "in": ["card"], "word": "menu.continue", "touch": "tap"},
	# A thumb has no W and S of its own beside the steering: see docs/TOUCH.md for how that was tried out.
	{"id": "gas", "keys": [], "in": ["car"], "word": "car.drive", "touch": "main", "icon": "gas"},
	{"id": "slow", "keys": [], "in": ["car"], "word": "car.reverse", "touch": "near", "icon": "slow"},
	{"id": "look", "keys": [], "in": ["foot", "car", "fight"], "word": "help.look", "touch": "look"},
	{"id": "point", "keys": [], "in": ["foot", "car"], "word": "help.talk", "touch": "tap"},
	{"id": "go_on", "keys": [], "in": ["scene"], "word": "menu.continue", "touch": "tap"}]

const ANSWERS := ["first", "second", "third", "fourth", "fifth", "sixth"]
## The actions of a fight, in the order in which place/arena.gd has always named them.
const FIGHT := ["strike", "heavy", "counter", "dodge", "grab", "finish", "sprint", "boxing", "muay_thai", "wing_chun", "style", "hold", "lang", "settings", "again", "skip"]

## Who stands first where several share a place for fingers: the corner at the top, the left of the large button. The rest follows as it is listed.
## The large buttons come first of all: where a small screen is so full that Atum World moves buttons apart, those that come later move.
const ORDER := ["gas", "strike", "use", "menu", "settings", "leave", "artifacts", "self", "view", "slow", "dodge", "counter", "ride"]


## The same table that keeps its rows in the order of ORDER for the fingers, and shows hints and the list of keys in the order in which they stand above.
class Table extends Keys:
	var listed := []

	func _init(all: Array) -> void:
		super(all)
		listed = rows.duplicate()
		var at := func(row: Dictionary) -> int: return ORDER.find(row.id) if row.id in ORDER else ORDER.size() + listed.find(row)
		rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return at.call(a) < at.call(b))

	func hint(state: String, also := []) -> Array:
		var usual := rows
		rows = listed
		var out := super(state, also)
		rows = usual
		return out

	func guide(words := {}, for_device := "") -> Array:
		var usual := rows
		rows = listed.filter(func(row: Dictionary) -> bool: return row.get("listed", true))
		var out := super(words, for_device)
		rows = usual
		return out


	## How a vehicle is meant to go: `way` by the keys. A thumb only steers with the stick, and gas and brake are buttons.
	func drives(way: Vector2) -> Vector2:
		return Vector2(way.x, strength("gas", "car") - strength("slow", "car")) if using_touch() else way


## The town's own rows, or those of the story as well.
static func keys(story := true) -> Table:
	var rows := ROWS.duplicate(true)
	if not story: return Table.new(rows)
	# Only `ride` handles F on foot, and the hint still asks for the cap of `enter`.
	for row in rows: if row.id == "enter": row["in"] = ["legacy"]
	for row in STORY: rows.append(row.merged({"group": "Fight" if row.get("in") == ["fight"] else "World"}))
	for row in MORE: rows.append(row.merged({"says": row.id, "group": "Fight", "listed": false}))
	return Table.new(rows)


## What a row says in the language of now: Neon's words without the key that some of them begin with.
static func says(loc, row: Dictionary) -> String:
	var words: String = loc.t(row.get("word", "key." + row.id))
	return words.get_slice("] ", 1) if words.begins_with("[") else words


## The short word for its button, once the story has one.
static func short_word(loc, row: Dictionary) -> String:
	var key: String = "touch." + row.id
	var words: String = loc.t(key)
	return "" if words == key else words


## The picture on its button.
static func icon_of(id: String) -> String:
	for row in ROWS + STORY + MORE: if row.id == id: return row.get("icon", "")
	return ""


## Key codes by action, for whoever shows or checks them without a table of their own.
static func codes(ids: Array) -> Dictionary:
	var by := {}
	for row in ROWS + STORY + MORE: by[row.id] = row
	var out := {}
	for id in ids: out[id] = by[id]["keys"][0] if by[id]["keys"] else by[id].mouse[0]
	return out
