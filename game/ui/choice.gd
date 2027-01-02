extends CanvasLayer
## One question and up to six answers, for keys 1 to 6, the arrows and Enter, or the mouse. The words are the story's.
##
##   choice.ask("finale.ask", [{"text": "finale.broadcast", "note": "finale.broadcast.hint"}, …], func(i): …)
##   choice.ask(row.ask, answers, chosen, {"over": "train.title", "leave": "hud.prompt.leave", "seconds": 12.0})
##
## `leave` adds a last answer that says -1, and so do Esc and the clock when it runs out.

signal closed

const Kit := preload("res://ui/kit.gd")
const Actions := preload("res://place/actions.gd")

var loc
## The game's table of actions, in which the answers have their keys.
var keys
var _plate := Kit.panel(Kit.plate(Color(Kit.PLATE, 0.96), 16, Vector2(28, 22), Kit.GOLD, 2))
var _over := Kit.label(15, Kit.GOLD, 620)
var _ask := Kit.label(24, Kit.INK, 620)
var _bar := ColorRect.new()
var _list := Kit.box(false, 8)
var _grid := GridContainer.new()
var _roll := Kit.roll()
var _rows: BoxContainer
var _since := 0.0
## Whoever still taps for the fight or the line before must not answer with it: so many seconds a finger chooses nothing.
const SETTLES := 0.35
var _now := {}
var _left := INF
var _middle: CenterContainer


func _init() -> void:
	layer = 28
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.06, 0.35)
	add_child(Kit.full(dim))
	var middle := CenterContainer.new()
	add_child(Kit.full(middle))
	_middle = middle
	middle.add_child(_plate)
	var rows := Kit.box(false, 12)
	_rows = rows
	_plate.add_child(rows)
	_bar.custom_minimum_size = Vector2(620, 4)
	_bar.color = Kit.GOLD
	for part in [_over, _ask, _bar, _list]: rows.add_child(part)


func setup(for_loc) -> void:
	loc = for_loc
	if not keys: keys = Actions.keys()
	Kit.hand.changed.connect(func(): if visible: _redraw())
	loc.changed.connect(func(_lang): if visible: _redraw())


func ask(question, answers: Array, chosen: Callable, more := {}) -> void:
	_now = {"ask": question, "answers": answers, "chosen": chosen, "more": more}
	_left = more.get("seconds", INF)
	_since = 0.0
	_roll.scroll_vertical = 0
	visible = true
	_redraw()


func answer(i: int) -> void:
	if not visible or i >= _now.answers.size(): return
	if i < 0 and not _now.more.has("leave") and not _now.more.has("seconds"): return
	if i >= 0 and not _now.answers[i].get("on", true): return
	visible = false
	var chosen: Callable = _now.chosen
	_now = {}
	closed.emit()
	chosen.call(i)


func close() -> void:
	visible = false
	_now = {}


func _process(dt: float) -> void:
	_since += dt
	if not visible or not is_finite(_left): return
	_left -= dt
	_bar.custom_minimum_size.x = _wide() * clampf(_left / _now.more.seconds, 0.0, 1.0)
	if _left <= 0.0: answer(-1)


func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey: return
	var id: String = keys.pressed(event, "choice")
	if id in Actions.ANSWERS:
		get_viewport().set_input_as_handled()
		answer(Actions.ANSWERS.find(id))
	elif id == "no_answer" and _now.more.has("leave"):
		get_viewport().set_input_as_handled()
		answer(-1)


func _wide() -> float: return minf(620.0, Kit.hand.safe().size.x - 50.0) if Kit.hand.on else 620.0


func _by_finger(i: int) -> void:
	if not Kit.hand.on or _since >= SETTLES: answer(i)


# Under fingers the answers are as high as a finger needs, short ones stand in two columns, and what is still too much is pulled. Otherwise all is as it was.
func _fit() -> void:
	var low: bool = Kit.hand.low
	var safe: Rect2 = Kit.hand.safe(8.0) if Kit.hand.on else Rect2()
	_middle.offset_left = safe.position.x
	_middle.offset_top = safe.position.y
	_middle.offset_right = safe.end.x - Kit.hand.room.x if Kit.hand.on else 0.0
	# The line of the map's makers stays free.
	_middle.offset_bottom = minf(safe.end.y - Kit.hand.room.y, -Kit.hand.cut.w - 15.0) if Kit.hand.on else 0.0
	_plate.add_theme_stylebox_override("panel", Kit.plate(Color(Kit.PLATE, 0.96), 16, Vector2(18, 14) if low else Vector2(28, 22), Kit.GOLD, 2))
	_rows.add_theme_constant_override("separation", 8 if low else 12)
	for label in [_over, _ask]: label.custom_minimum_size.x = _wide()
	_ask.add_theme_font_size_override("font_size", 19 if low else 24)
	_bar.custom_minimum_size.x = _wide()
	var inside: Node = _roll if Kit.hand.on else _rows
	if _list.get_parent() == inside: return
	_list.reparent(inside, false)
	if Kit.hand.on: _rows.add_child(_roll)
	elif _roll.get_parent(): _rows.remove_child(_roll)


# As high as it is, or as the picture leaves.
func _height() -> void:
	if not Kit.hand.on: return
	Kit.pulls(_list, true)
	var rest := 0.0
	for part in [_over, _ask, _bar]: if part.visible: rest += part.get_combined_minimum_size().y + _rows.get_theme_constant("separation")
	# Out of what the glass leaves and not out of the size of the container: that grows with what it holds, and the plate grew with it at every question.
	var room: float = Kit.hand.room.y + _middle.offset_bottom - _middle.offset_top
	_roll.custom_minimum_size = Vector2(_wide(), minf(_list.get_combined_minimum_size().y, room - rest - _plate.get_theme_stylebox("panel").get_minimum_size().y))


func _exit_tree() -> void: if not _roll.get_parent(): _roll.queue_free()


func _redraw() -> void:
	_fit()
	Kit.empty(_list)
	_grid = GridContainer.new()
	_grid.columns = 2
	for side in ["h_separation", "v_separation"]: _grid.add_theme_constant_override(side, 8)
	var two: bool = Kit.hand.low and _now.answers.size() > 3 and _now.answers.all(func(row): return not row.get("note") and Kit.words(loc, row.text, row.get("vars", {})).length() < 30)
	if two: _list.add_child(_grid)
	else: _grid.free()
	_over.visible = _now.more.has("over")
	if _over.visible: _over.text = Kit.words(loc, _now.more.over, _now.more.get("vars", {}))
	_ask.text = Kit.words(loc, _now.ask, _now.more.get("vars", {}))
	_bar.visible = is_finite(_left)
	var first: Button
	for i in _now.answers.size():
		var row: Dictionary = _now.answers[i]
		var button := _button("%d   %s" % [i + 1, Kit.words(loc, row.text, row.get("vars", {}))], row.get("note"), row.get("vars", {}), two)
		button.disabled = not row.get("on", true)
		button.pressed.connect(_by_finger.bind(i))
		if not first and not button.disabled: first = button
	if _now.more.has("leave"):
		var button := _button(Kit.words(loc, _now.more.leave).trim_prefix("[E] "), null, {})
		button.pressed.connect(_by_finger.bind(-1))
		if not first: first = button
	if first and is_inside_tree() and not Kit.hand.on: first.grab_focus()
	_height()


func _button(text: String, note, vars: Dictionary, two := false) -> Button:
	var out := Kit.button(17 if Kit.hand.low else 19, Vector2(_wide() if not two else (_wide() - 8.0) * 0.5, maxf(46.0, Kit.hand.least() + 2.0) if Kit.hand.on else 46.0))
	out.alignment = HORIZONTAL_ALIGNMENT_LEFT
	out.text = text
	out.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	(_grid if two else _list).add_child(out)
	if note:
		var small := Kit.label(15, Kit.MUTE, _wide() - 20.0)
		small.text = Kit.words(loc, note, vars)
		_list.add_child(small)
	return out
