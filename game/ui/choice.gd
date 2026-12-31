extends CanvasLayer
## One question and up to six answers, for keys 1 to 6, the arrows and Enter, or the mouse. The words are the story's.
##
##   choice.ask("finale.ask", [{"text": "finale.broadcast", "note": "finale.broadcast.hint"}, …], func(i): …)
##   choice.ask(row.ask, answers, chosen, {"over": "train.title", "leave": "hud.prompt.leave", "seconds": 12.0})
##
## `leave` adds a last answer that says -1, and so do Esc and the clock when it runs out.

signal closed

const Kit := preload("res://ui/kit.gd")

var loc
var _plate := Kit.panel(Kit.plate(Color(Kit.PLATE, 0.96), 16, Vector2(28, 22), Kit.GOLD, 2))
var _over := Kit.label(15, Kit.GOLD, 620)
var _ask := Kit.label(24, Kit.INK, 620)
var _bar := ColorRect.new()
var _list := Kit.box(false, 8)
var _now := {}
var _left := INF


func _init() -> void:
	layer = 28
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.06, 0.35)
	add_child(Kit.full(dim))
	var middle := CenterContainer.new()
	add_child(Kit.full(middle))
	middle.add_child(_plate)
	var rows := Kit.box(false, 12)
	_plate.add_child(rows)
	_bar.custom_minimum_size = Vector2(620, 4)
	_bar.color = Kit.GOLD
	for part in [_over, _ask, _bar, _list]: rows.add_child(part)


func setup(for_loc) -> void:
	loc = for_loc
	loc.changed.connect(func(_lang): if visible: _redraw())


func ask(question, answers: Array, chosen: Callable, more := {}) -> void:
	_now = {"ask": question, "answers": answers, "chosen": chosen, "more": more}
	_left = more.get("seconds", INF)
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
	if not visible or not is_finite(_left): return
	_left -= dt
	_bar.custom_minimum_size.x = 620.0 * clampf(_left / _now.more.seconds, 0.0, 1.0)
	if _left <= 0.0: answer(-1)


func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or not event.pressed or event.echo: return
	var code: int = event.physical_keycode if event.physical_keycode else event.keycode
	if code >= KEY_1 and code <= KEY_6:
		get_viewport().set_input_as_handled()
		answer(code - KEY_1)
	elif code == KEY_ESCAPE and _now.more.has("leave"):
		get_viewport().set_input_as_handled()
		answer(-1)


func _redraw() -> void:
	Kit.empty(_list)
	_over.visible = _now.more.has("over")
	if _over.visible: _over.text = Kit.words(loc, _now.more.over, _now.more.get("vars", {}))
	_ask.text = Kit.words(loc, _now.ask, _now.more.get("vars", {}))
	_bar.visible = is_finite(_left)
	var first: Button
	for i in _now.answers.size():
		var row: Dictionary = _now.answers[i]
		var button := _button("%d   %s" % [i + 1, Kit.words(loc, row.text, row.get("vars", {}))], row.get("note"), row.get("vars", {}))
		button.disabled = not row.get("on", true)
		button.pressed.connect(answer.bind(i))
		if not first and not button.disabled: first = button
	if _now.more.has("leave"):
		var button := _button(Kit.words(loc, _now.more.leave).trim_prefix("[E] "), null, {})
		button.pressed.connect(answer.bind(-1))
		if not first: first = button
	if first and is_inside_tree(): first.grab_focus()


func _button(text: String, note, vars: Dictionary) -> Button:
	var out := Kit.button(19, Vector2(620, 46))
	out.alignment = HORIZONTAL_ALIGNMENT_LEFT
	out.text = text
	out.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_list.add_child(out)
	if note:
		var small := Kit.label(15, Kit.MUTE, 600)
		small.text = Kit.words(loc, note, vars)
		_list.add_child(small)
	return out
