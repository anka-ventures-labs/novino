extends CanvasLayer
## Shows one thing out of story/artifacts.json as what it is: a form, a camera still, a flyer, a page, a chat, a badge, an account, a keepsake.
## `inspected` comes once per open(): the host then applies the entry's `gives`, which happens only the first time.

signal inspected(id: String)
signal closed(id: String)

const Kit := preload("res://ui/kit.gd")
const Picture := preload("res://ui/picture.gd")
## Paper, ink, accent, width.
const SHEETS := {
	"memo": [Color("fff1b8"), Color("2b2618"), Color("c62f3b"), 720],
	"photo_print": [Color("e4e6e2"), Color("23282a"), Color("48605a"), 680],
	"flyer": [Color("101c40"), Color("f7e6b4"), Color("f0c14b"), 620],
	"notebook": [Color("f8f3e4"), Color("27345c"), Color("9a5a24"), 700],
	"chat_print": [Color("161b26"), Color("f2f5fa"), Color("4b9dff"), 620],
	"pass": [Color("ffffff"), Color("1e2733"), Color("e8671b"), 580],
	"ledger": [Color("fbfaf5"), Color("20262e"), Color("1f8a5b"), 800],
	"keepsake": [Color("e3f4e4"), Color("1d3b2c"), Color("1c8c5a"), 760],
}
const WRISTBAND := [Color("f2c84f"), Color("3a2a06"), Color("8a5a00"), 620]

var loc
var entries := {}
var root := Control.new()
var title := Kit.label(24)
var about := Kit.label(15, Kit.MUTE, 760)
var exit := Kit.button(16, Vector2(44, 40))
var scroll := Kit.roll()
var middle := CenterContainer.new()
var note := Kit.panel(Kit.plate(Color("ffe27a"), 4, Vector2(18, 11)))
var reaction := Kit.label(17, Color("33290a"), 720)
var _open := ""
var _slant := FontVariation.new()
var _rows: BoxContainer
var _pulled := Kit.box(false, 10)


func _init() -> void:
	layer = 40
	process_mode = PROCESS_MODE_ALWAYS
	visible = false
	_slant.variation_transform = Transform2D(Vector2(1, 0.18), Vector2(0, 1), Vector2.ZERO)
	add_child(Kit.full(root))
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.06, 0.8)
	root.add_child(Kit.full(dim))
	# What lies behind must not be clicked through the page.
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	var rows := Kit.box(false, 12)
	_rows = rows
	root.add_child(Kit.full(rows))
	for side in [[SIDE_LEFT, 40], [SIDE_TOP, 22], [SIDE_RIGHT, -40], [SIDE_BOTTOM, -22]]: rows.set_offset(side[0], side[1])
	var top := Kit.box(true, 16)
	rows.add_child(top)
	var words := Kit.box(false, 1)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(title)
	words.add_child(about)
	top.add_child(words)
	Kit.into(exit, Kit.icon("close", 18))
	exit.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	exit.pressed.connect(close)
	top.add_child(exit)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rows.add_child(scroll)
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll.add_child(middle)
	reaction.add_theme_font_override("font", _slant)
	note.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	note.add_child(reaction)
	rows.add_child(note)


func setup(for_loc) -> void:
	loc = for_loc
	entries = Kit.by_id(Kit.story("artifacts"))
	loc.changed.connect(func(_lang): _redraw())
	Kit.hand.changed.connect(_fit)
	_fit()


## False when there is no such thing.
func open(id: String) -> bool:
	if not entries.has(id): return false
	_open = id
	visible = true
	_redraw()
	scroll.scroll_vertical = 0
	if is_inside_tree() and not Kit.hand.on: exit.grab_focus()
	inspected.emit(id)
	return true


func close() -> void:
	if not _open: return
	var id := _open
	_open = ""
	visible = false
	closed.emit(id)


# On a phone the paper needs all of the height: what it is about and what one thinks of it are pulled along with it.
func _fit() -> void:
	var hand := Kit.hand
	var safe: Rect2 = hand.safe()
	var inset := [safe.position.x, safe.position.y, safe.end.x - hand.room.x, safe.end.y - hand.room.y] if hand.on else [40, 22, -40, -22]
	for side in 4: _rows.set_offset(side, inset[side])
	title.add_theme_font_size_override("font_size", 19 if hand.low else 24)
	exit.custom_minimum_size = Vector2.ONE * (hand.least() + 4.0) if hand.on else Vector2(44, 40)
	about.custom_minimum_size.x = minf(760.0, safe.size.x - 80.0) if hand.on else 760.0
	reaction.custom_minimum_size.x = minf(720.0, safe.size.x - 80.0) if hand.on else 720.0
	var low: bool = hand.low
	if low == (middle.get_parent() == scroll):
		if low:
			scroll.remove_child(middle)
			scroll.add_child(_pulled)
			_pulled.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			about.reparent(_pulled, false)
			_pulled.add_child(middle)
			note.reparent(_pulled, false)
		else:
			about.reparent(title.get_parent(), false)
			note.reparent(_rows, false)
			_pulled.remove_child(middle)
			scroll.remove_child(_pulled)
			scroll.add_child(middle)
	about.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if low else HORIZONTAL_ALIGNMENT_LEFT
	_redraw()


func _exit_tree() -> void: if not _pulled.get_parent(): _pulled.queue_free()


func showing() -> String:
	return _open


func _unhandled_input(event: InputEvent) -> void:
	if not _open or not event.is_action_pressed("ui_cancel"): return
	get_viewport().set_input_as_handled()
	close()


func _redraw() -> void:
	if not _open: return
	var it: Dictionary = entries[_open]
	title.text = Kit.words(loc, it.title)
	about.text = Kit.words(loc, it.about)
	reaction.text = Kit.words(loc, it.reaction)
	Kit.empty(middle)
	middle.add_child(_sheet(it))


func _sheet(it: Dictionary) -> Control:
	var look: Array = WRISTBAND if it.visual == "wristband" else SHEETS.get(it.kind, SHEETS.memo)
	var ink: Color = look[1]
	var accent: Color = look[2]
	var pad := Vector2(26, 20)
	var width: float = (minf(look[3], Kit.hand.safe().size.x - 24.0) if Kit.hand.on else float(look[3])) - pad.x * 2
	var paper := Kit.plate(look[0], 22 if it.kind in ["chat_print", "pass"] else 4, pad, accent, 3 if it.kind in ["flyer", "pass", "chat_print"] else 0)
	if it.kind in ["memo", "ledger", "keepsake"]:
		paper.border_color = accent
		paper.border_width_top = 6
	paper.shadow_color = Color(0, 0, 0, 0.45)
	paper.shadow_size = 12
	var sheet := Kit.panel(paper)
	var rows := Kit.box(false, 10)
	sheet.add_child(rows)
	if it.kind == "notebook":
		# Under the writing, as ruled lines are.
		var ruled := Kit.picture(Vector2.ZERO, _ruled)
		ruled.size_flags_horizontal = Control.SIZE_FILL
		ruled.size_flags_vertical = Control.SIZE_FILL
		sheet.add_child(ruled)
		sheet.move_child(ruled, 0)
	if it.kind == "pass": rows.add_child(Kit.picture(Vector2(64, 12), func(size): return [["rect", Rect2(Vector2.ZERO, size), Color(ink, 0.3)]]))
	var stamp := _stamp(Kit.words(loc, it.stamp), accent)
	# A letter of the school has its crest before the name.
	var crest: Control = Kit.picture(Vector2(40, 44), func(size: Vector2): return Picture.crest(size * Vector2(0.5, 0.48), size.x * 0.43)) if it.visual == "vinschool_form" else null
	var heading := Kit.label(19, accent if it.kind in ["flyer", "chat_print"] else ink, width - stamp.custom_minimum_size.x - 16 - (56 if crest else 0))
	heading.text = Kit.words(loc, it.heading)
	var top := Kit.box(true, 16)
	if crest: top.add_child(crest)
	top.add_child(heading)
	top.add_child(stamp)
	rows.add_child(top)
	match it.visual:
		"cctv_still": rows.add_child(Kit.picture(Vector2(width, 190), Picture.gate_camera))
		"polaroid_and_ticket": rows.add_child(Kit.picture(Vector2(270, 200), Picture.class_photo))
	if it.has("columns"): rows.add_child(_table(it, ink, accent, width))
	elif it.has("rows"):
		var first: String = it.rows[0].label[loc.language].get_slice(" (", 0)
		for row in it.rows: rows.add_child(_bubble(row, first, width) if it.kind == "chat_print" else _field(row, ink, accent, width))
	if it.has("text"):
		var text := Kit.label(17, ink, width)
		text.text = Kit.words(loc, it.text)
		if it.kind == "flyer": text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rows.add_child(text)
	if it.has("sign"):
		var sign_line := Kit.label(16, accent, width)
		sign_line.add_theme_font_override("font", _slant)
		sign_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		sign_line.text = Kit.words(loc, it.sign)
		rows.add_child(sign_line)
	return sheet


# A container straightens whatever it holds, so the crooked stamp hangs in a plain box of its own.
func _stamp(text: String, color: Color) -> Control:
	var out := Control.new()
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	out.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var plate := Kit.panel(Kit.plate(Color(color, 0.1), 5, Vector2(10, 4), color, 3))
	var label := Kit.label(16, color)
	label.text = text
	plate.add_child(label)
	out.add_child(plate)
	plate.size = plate.get_combined_minimum_size()
	plate.pivot_offset = plate.size * 0.5
	plate.rotation = -0.06
	out.custom_minimum_size = plate.size + Vector2(6, 10)
	plate.position = Vector2(3, 5)
	return out


static func _ruled(size: Vector2) -> Array:
	var out := [["line", PackedVector2Array([Vector2(-12, -20), Vector2(-12, size.y + 20)]), Color("d9767f", 0.6), 1.5]]
	for y in range(32, int(size.y) + 12, 24): out.append(["rect", Rect2(-26, y, size.x + 52, 1), Color("7f9cc9", 0.35)])
	out += [["disc", Vector2(size.x - 30, size.y - 14), 26.0, Color("6b4a1e", 0.13)], ["disc", Vector2(size.x - 62, size.y + 2), 11.0, Color("6b4a1e", 0.13)]]
	return out


func _field(row: Dictionary, ink: Color, accent: Color, width: float) -> Control:
	var marked: bool = row.get("mark", false)
	var out := Kit.panel(Kit.plate(Color(accent, 0.13) if marked else Color(ink, 0.05), 4, Vector2(12, 8), accent, 2 if marked else 0))
	var both := Kit.box(true, 12)
	for part in [["label", 15, 150.0, Color(ink, 0.75)], ["value", 17, width - 186, ink]]:
		var text := Kit.label(part[1], part[3], part[2])
		text.text = Kit.words(loc, row[part[0]])
		both.add_child(text)
	out.add_child(both)
	return out


# The first to write is whose phone it is, so that one stands on the right.
func _bubble(row: Dictionary, first: String, width: float) -> Control:
	var from := Kit.words(loc, row.label)
	var own := from.get_slice(" (", 0) == first
	var marked: bool = row.get("mark", false)
	var out := Kit.box(false, 2)
	out.size_flags_horizontal = Control.SIZE_SHRINK_END if own else Control.SIZE_SHRINK_BEGIN
	var who := Kit.label(13, Color("9fb0c6"))
	who.text = from
	who.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if own else HORIZONTAL_ALIGNMENT_LEFT
	out.add_child(who)
	var bubble := Kit.panel(Kit.plate(Color("2467c9") if own else Color("333c4d"), 16, Vector2(14, 9), Kit.GOLD, 2 if marked else 0))
	var text := Kit.label(16, Kit.INK, width * 0.76)
	text.text = Kit.words(loc, row.value)
	bubble.add_child(text)
	out.add_child(bubble)
	return out


func _table(it: Dictionary, ink: Color, accent: Color, width: float) -> Control:
	var grid := GridContainer.new()
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.columns = it.columns.en.size()
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 3)
	var lines: Array = [{"cells": it.columns, "head": true}] + it.rows
	for line in lines:
		var head: bool = line.get("head", false)
		var marked: bool = line.get("mark", false)
		for i in grid.columns:
			var cell := Kit.panel(Kit.plate(accent if head else Color(Kit.GOLD, 0.45) if marked else Color(ink, 0.05), 0, Vector2(10, 7)))
			cell.size_flags_vertical = Control.SIZE_FILL
			var text := Kit.label(15 if head else 16, Kit.INK if head else ink, width / grid.columns - 20)
			text.text = Kit.words(loc, {"en": line.cells.en[i], "vi": line.cells.vi[i]})
			# Money lines up at its last digit.
			if i == 1: text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			cell.add_child(text)
			grid.add_child(cell)
	return grid
