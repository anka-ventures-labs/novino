extends RefCounted
## The colours, plates and words all Novino screens share. No copy lives here: words come from place/loc.gd and the staged story.

const Picture := preload("res://ui/picture.gd")
const Hand := preload("res://ui/hand.gd")
const Look := preload("res://addons/anka_world/interface/look.gd")
const INK := Color("fffaf2")
const MUTE := Color("c3cedb")
const PLATE := Color(0.035, 0.065, 0.11, 0.9)
const LIFT := Color(0.13, 0.19, 0.28, 0.96)
const GOLD := Color("ffc83d")
const RED := Color("ff5257")
const TEAL := Color("35d6bb")
const AMBER := Color("ff9f43")
const NIGHT := Color("0b1220")
## Whether fingers play, and what room they leave.
static var hand := Hand.new()
## Where the story already says what somebody is called.
const BOSSES := {"duc": "m4_court_rules", "tu": "m8_midnight_haiau", "long": "m12_under_the_star", "khanh": "m16_last_bell_pier"}


## `what` is an {en, vi} pair, a UI key, or a name that is the same in both. So is every value in `vars`, apart from numbers.
static func words(loc, what, vars := {}, caps := Callable()) -> String:
	var filled := {}
	for id in vars:
		var value = vars[id]
		filled[id] = words(loc, value) if value is Dictionary or value is String else value
	return loc.pick(what, filled, caps) if what is Dictionary else loc.t(str(what), filled, caps)


## What the cap of an action says, for the prompts whose cap stands alone.
static func cap(caps: Callable, action: String, otherwise: String) -> String:
	var said: String = caps.call(action) if caps.is_valid() else ""
	return said if said else otherwise


static func story(file: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string("res://story/%s.json" % file))


static func by_id(rows: Array) -> Dictionary:
	var out := {}
	for row in rows: out[row.id] = row
	return out


## Speaker id to display name, as far as the locked story names them.
static func names() -> Dictionary:
	var out := {"player": "{player}"}
	for person in story("regards"): out[person.id] = person.name
	for act in story("missions").acts:
		var id = BOSSES.find_key(act.boss.mission)
		if id: out[id] = act.boss.name
	return out


static func plate(fill := PLATE, radius := 10, pad := Vector2(14, 9), edge := Color.TRANSPARENT, width := 0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(radius)
	for side in [SIDE_LEFT, SIDE_RIGHT]: box.set_content_margin(side, pad.x)
	for side in [SIDE_TOP, SIDE_BOTTOM]: box.set_content_margin(side, pad.y)
	box.border_color = edge
	box.set_border_width_all(width)
	return box


static func panel(box: StyleBox) -> PanelContainer:
	var out := PanelContainer.new()
	out.add_theme_stylebox_override("panel", box)
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return out


## `width` over 0 wraps the text at that width.
static func label(size: int, color := INK, width := 0.0) -> Label:
	var out := Label.new()
	out.add_theme_font_size_override("font_size", size)
	out.add_theme_color_override("font_color", color)
	out.add_theme_constant_override("line_spacing", 1)
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if width > 0.0:
		out.custom_minimum_size.x = width
		out.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return out


static func box(across := false, gap := 8) -> BoxContainer:
	var out := BoxContainer.new()
	out.vertical = not across
	out.add_theme_constant_override("separation", gap)
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return out


static func icon(kind: String, side := 20.0, color := INK) -> Picture:
	return picture(Vector2(side, side), func(size): return Picture.icon(kind, size, color))


static func picture(size: Vector2, shapes: Callable) -> Picture:
	var out := Picture.new()
	out.custom_minimum_size = size
	out.shapes = shapes
	out.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	out.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return out


static func button(size := 19, least := Vector2(0, 44)) -> Button:
	var out := Button.new()
	out.custom_minimum_size = least
	out.add_theme_font_size_override("font_size", size)
	for kind in ["font_color", "font_pressed_color", "font_hover_color", "font_focus_color", "font_hover_pressed_color"]:
		out.add_theme_color_override(kind, INK)
	out.add_theme_color_override("font_disabled_color", Color(INK, 0.38))
	out.add_theme_stylebox_override("normal", plate(LIFT))
	out.add_theme_stylebox_override("hover", plate(LIFT.lightened(0.12)))
	out.add_theme_stylebox_override("disabled", plate(Color(LIFT, 0.45)))
	for kind in ["pressed", "hover_pressed"]: out.add_theme_stylebox_override(kind, plate(Color("3d3520"), 10, Vector2(14, 9), GOLD, 2))
	out.add_theme_stylebox_override("focus", plate(Color.TRANSPARENT, 10, Vector2(14, 9), INK, 2))
	return out


static func full(node: Control) -> Control:
	node.set_anchors_preset(Control.PRESET_FULL_RECT)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


## One of the pictures of the thumbs' buttons, `side` wide.
static func sign(id: String, side: float) -> TextureRect:
	var out := TextureRect.new()
	out.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	out.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	out.custom_minimum_size = Vector2(side, side)
	out.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if Look.icons.has(id): out.texture = Look.icon(id, side)
	return out


# Upstream interface/pulled.gd with vertical-only scrolling and focus-out release so a lost touch never snaps a slider.
class _Roll extends "res://addons/anka_world/interface/pulled.gd":
	func _init() -> void: horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	func _notification(what: int) -> void:
		if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_VISIBILITY_CHANGED, NOTIFICATION_RESIZED]:
			if _finger >= 0 and _means == "pull": propagate_notification(NOTIFICATION_SCROLL_END)
			_speed = 0.0
			_finger = -1
			_slider = null


## A list that a finger pulls. Put what it holds into it, and say with custom_minimum_size how high it is at most.
static func roll() -> ScrollContainer: return _Roll.new()


## Words of a prompt without the cap of its key, for where a finger reads them.
static func bare(text: String) -> String: return text.substr(text.find("] ") + 2) if hand.on and text.begins_with("[") and "] " in text else text


## Puts a picture into a button, in its middle or `left` from its left edge. Said in offsets, for outside of the tree nothing knows its size yet.
static func into(button: Button, picture: Picture, left := -1.0) -> void:
	var half := picture.custom_minimum_size * 0.5
	button.add_child(picture)
	picture.set_anchors_preset(Control.PRESET_CENTER if left < 0.0 else Control.PRESET_CENTER_LEFT)
	picture.offset_left = -half.x if left < 0.0 else left
	picture.offset_right = picture.offset_left + half.x * 2.0
	picture.offset_top = -half.y
	picture.offset_bottom = half.y


static func empty(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()
